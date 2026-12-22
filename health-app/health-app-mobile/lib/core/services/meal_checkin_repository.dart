import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/app_constants.dart';
import '../models/meal_checkin.dart';

/// Shared local + backend persistence for 1-tap meal check-ins.
/// Safe to call from both the main UI isolate and the background
/// notification action isolate (when the app is terminated).
class MealCheckinRepository {
  static const String kStorageKey = 'daily_meal_checkins_v1';
  static const String kExtraCaloriesKey = 'daily_extra_calories_v1';
  static const String kPortionsKey = 'daily_meal_portions_v1';
  static const String kPendingSyncKey = 'pending_meal_checkin_sync_v1';
  static const String kNotifLogsKey = 'meal_notif_logs_v1';
  static const String kNativeNotifLogsKey = 'meal_notif_native_logs_v1';

  static String todayKey() => DateFormat('yyyy-MM-dd').format(DateTime.now());

  static Future<Map<String, int>> loadExtraCalories() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    final raw = prefs.getString(kExtraCaloriesKey);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map((k, v) => MapEntry(k, (v as num).toInt()));
    } catch (_) {
      return {};
    }
  }

  static Future<Map<String, int>> saveExtraCalories(
    String dateKey,
    int calories,
  ) async {
    final map = await loadExtraCalories();
    if (calories <= 0) {
      map.remove(dateKey);
    } else {
      map[dateKey] = calories;
    }
    final sorted = map.keys.toList()..sort();
    while (sorted.length > 30) {
      map.remove(sorted.removeAt(0));
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(kExtraCaloriesKey, jsonEncode(map));
    return map;
  }

  static Future<Map<String, Map<MealSlot, double>>> loadPortions() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    final raw = prefs.getString(kPortionsKey);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final result = <String, Map<MealSlot, double>>{};
      for (final entry in decoded.entries) {
        if (entry.value is Map) {
          final slotMap = <MealSlot, double>{};
          for (final inner in (entry.value as Map).entries) {
            final slot = MealSlotInfo.fromKey(inner.key.toString());
            if (slot != null && inner.value is num) {
              slotMap[slot] = (inner.value as num).toDouble();
            }
          }
          if (slotMap.isNotEmpty) result[entry.key] = slotMap;
        }
      }
      return result;
    } catch (_) {
      return {};
    }
  }

  static Future<Map<String, Map<MealSlot, double>>> savePortion(
    String dateKey,
    MealSlot slot,
    double multiplier,
  ) async {
    final map = await loadPortions();
    final dayMap = Map<MealSlot, double>.from(map[dateKey] ?? const {});
    if ((multiplier - 1.0).abs() < 0.01) {
      dayMap.remove(slot);
    } else {
      dayMap[slot] = multiplier;
    }
    if (dayMap.isEmpty) {
      map.remove(dateKey);
    } else {
      map[dateKey] = dayMap;
    }
    final prefs = await SharedPreferences.getInstance();
    final encoded = <String, Map<String, double>>{};
    for (final e in map.entries) {
      encoded[e.key] = {for (final s in e.value.entries) s.key.key: s.value};
    }
    await prefs.setString(kPortionsKey, jsonEncode(encoded));
    return map;
  }

  static Future<Map<String, Map<MealSlot, String>>> loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    final raw = prefs.getString(kStorageKey);
    final history = <String, Map<MealSlot, String>>{};

    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        for (final entry in decoded.entries) {
          final slotMap = <MealSlot, String>{};
          final inner = entry.value;
          if (inner is Map<String, dynamic>) {
            for (final item in inner.entries) {
              final slot = MealSlotInfo.fromKey(item.key);
              if (slot != null && item.value is String) {
                slotMap[slot] = item.value as String;
              }
            }
          }
          if (slotMap.isNotEmpty) {
            history[entry.key] = slotMap;
          }
        }
      } catch (_) {}
    }
    return history;
  }

  static Future<int> getTodayEatenCalories() async {
    final history = await loadHistory();
    final todayMap = history[todayKey()] ?? const <MealSlot, String>{};
    var total = 0;
    for (final entry in todayMap.entries) {
      total += MealCheckinCatalog.findOption(entry.key, entry.value)?.approxCalories ?? 0;
    }
    return total;
  }

  static Future<Map<String, Map<MealSlot, String>>> saveLocalAndEnqueue(
    MealSlot slot,
    MealOption option, {
    String source = 'app',
    String? dateKey,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    final history = await loadHistory();
    final targetDate = dateKey ?? todayKey();
    final updatedDay = Map<MealSlot, String>.from(history[targetDate] ?? const {})
      ..[slot] = option.id;
    history[targetDate] = updatedDay;

    final sortedKeys = history.keys.toList()..sort();
    while (sortedKeys.length > 30) {
      history.remove(sortedKeys.removeAt(0));
    }

    final encoded = <String, Map<String, String>>{};
    for (final dayEntry in history.entries) {
      encoded[dayEntry.key] = {
        for (final s in dayEntry.value.entries) s.key.key: s.value,
      };
    }
    await prefs.setString(kStorageKey, jsonEncode(encoded));

    // Queue for backend DB sync
    final pending = _decodePending(prefs.getString(kPendingSyncKey));
    final key = '${targetDate}_${slot.key}';
    pending[key] = {
      'date': targetDate,
      'slot': slot.key,
      'optionId': option.id,
      'optionTitle': option.title,
      'approxCalories': option.approxCalories,
      'isSkipped': option.isSkipped,
    };
    await prefs.setString(kPendingSyncKey, jsonEncode(pending));

    await appendLog('[$source] Saved $targetDate ${slot.shortLabel}=${option.title} (${option.approxCalories} kcal)');
    return history;
  }

  static Future<bool> syncPendingToBackend({Dio? dioOverride}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    final pending = _decodePending(prefs.getString(kPendingSyncKey));
    if (pending.isEmpty) return true;

    const secureStorage = FlutterSecureStorage();
    final accessToken = await secureStorage.read(key: 'access_token');
    if (accessToken == null || accessToken.isEmpty) {
      return false;
    }

    final dio = dioOverride ??
        Dio(
          BaseOptions(
            baseUrl: AppConstants.defaultBaseUrl,
            connectTimeout: const Duration(seconds: 10),
            receiveTimeout: const Duration(seconds: 10),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $accessToken',
            },
          ),
        );

    var currentToken = accessToken;
    final remaining = Map<String, Map<String, dynamic>>.from(pending);
    for (final entry in pending.entries) {
      try {
        await dio.post(
          '/activity/meal-checkin',
          data: entry.value,
          options: dioOverride != null
              ? null
              : Options(headers: {'Authorization': 'Bearer $currentToken'}),
        );
        remaining.remove(entry.key);
        await appendLog('[DB_SYNC_OK] ${entry.value['date']} ${entry.value['slot']}=${entry.value['optionId']}');
      } on DioException catch (e) {
        if (e.response?.statusCode == 401 && dioOverride == null) {
          final refreshed = await _refreshBackgroundToken(dio, secureStorage);
          if (refreshed != null) {
            currentToken = refreshed;
            try {
              await dio.post(
                '/activity/meal-checkin',
                data: entry.value,
                options: Options(headers: {'Authorization': 'Bearer $currentToken'}),
              );
              remaining.remove(entry.key);
              await appendLog('[DB_SYNC_OK_REFRESHED] ${entry.value['date']} ${entry.value['slot']}=${entry.value['optionId']}');
              continue;
            } catch (retryErr) {
              await appendLog('[DB_SYNC_DEFERRED] ${entry.value['slot']}: $retryErr');
              continue;
            }
          }
        }
        debugPrint('MealCheckin backend sync deferred: $e');
        await appendLog('[DB_SYNC_DEFERRED] ${entry.value['slot']}: $e');
      } catch (e) {
        debugPrint('MealCheckin backend sync deferred: $e');
        await appendLog('[DB_SYNC_DEFERRED] ${entry.value['slot']}: $e');
      }
    }

    if (remaining.isEmpty) {
      await prefs.remove(kPendingSyncKey);
      return true;
    } else {
      await prefs.setString(kPendingSyncKey, jsonEncode(remaining));
      return false;
    }
  }

  static Future<String?> _refreshBackgroundToken(
    Dio dio,
    FlutterSecureStorage secureStorage,
  ) async {
    try {
      final refreshToken = await secureStorage.read(key: 'refresh_token');
      if (refreshToken == null ||
          refreshToken.isEmpty ||
          refreshToken == 'google_auth_refresh' ||
          refreshToken.startsWith('demo_') ||
          refreshToken.startsWith('apple_demo_') ||
          refreshToken.startsWith('mock_')) {
        return null;
      }
      final res = await dio.post(
        '/auth/refresh',
        data: {'refreshToken': refreshToken},
      );
      final raw = res.data;
      final data = (raw is Map && raw['data'] is Map)
          ? Map<String, dynamic>.from(raw['data'] as Map)
          : (raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{});
      final newAccess = data['accessToken']?.toString();
      final newRefresh = data['refreshToken']?.toString();
      if (newAccess != null && newAccess.isNotEmpty) {
        await secureStorage.write(key: 'access_token', value: newAccess);
        if (newRefresh != null && newRefresh.isNotEmpty) {
          await secureStorage.write(key: 'refresh_token', value: newRefresh);
        }
        await appendLog('[TOKEN_REFRESH_OK] Refreshed access token in background');
        return newAccess;
      }
    } catch (e) {
      await appendLog('[TOKEN_REFRESH_ERR] $e');
    }
    return null;
  }

  static Future<Map<String, Map<MealSlot, String>>> fetchAndMergeFromBackend(
    Dio dio,
  ) async {
    final local = await loadHistory();
    try {
      final now = DateTime.now();
      final from = DateFormat('yyyy-MM-dd')
          .format(now.subtract(const Duration(days: 29)));
      final to = todayKey();
      final response = await dio.get(
        '/activity/meal-checkins',
        queryParameters: {'from': from, 'to': to},
      );
      final raw = response.data;
      final list = (raw is Map && raw['data'] is List)
          ? raw['data'] as List<dynamic>
          : (raw is List ? raw : const <dynamic>[]);

      var changed = false;
      for (final item in list) {
        if (item is! Map) continue;
        final rawDate = item['date']?.toString();
        final slot = MealSlotInfo.fromKey(item['slot']?.toString());
        final optionId = item['optionId']?.toString();
        if (rawDate == null || rawDate.length < 10 || slot == null || optionId == null) {
          continue;
        }
        final dateStr = rawDate.substring(0, 10);
        final dayMap = local.putIfAbsent(dateStr, () => <MealSlot, String>{});
        if (!dayMap.containsKey(slot)) {
          dayMap[slot] = optionId;
          changed = true;
        }
      }

      if (changed) {
        final prefs = await SharedPreferences.getInstance();
        final encoded = <String, Map<String, String>>{};
        for (final dayEntry in local.entries) {
          encoded[dayEntry.key] = {
            for (final s in dayEntry.value.entries) s.key.key: s.value,
          };
        }
        await prefs.setString(kStorageKey, jsonEncode(encoded));
      }
    } catch (e) {
      debugPrint('Could not fetch meal check-ins from backend: $e');
    }
    return local;
  }

  static Future<void> appendLog(String message) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final ts = DateFormat('MM-dd HH:mm:ss').format(DateTime.now());
      final existing = prefs.getStringList(kNotifLogsKey) ?? <String>[];
      final updated = [...existing, '$ts $message'];
      while (updated.length > 60) {
        updated.removeAt(0);
      }
      await prefs.setStringList(kNotifLogsKey, updated);
    } catch (_) {}
  }

  static Future<List<String>> getLogs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    final flutterLogs = prefs.getStringList(kNotifLogsKey) ?? <String>[];
    final nativeLogs = <String>[];
    final rawNative = prefs.getString(kNativeNotifLogsKey);
    if (rawNative != null && rawNative.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawNative) as List<dynamic>;
        for (final item in decoded) {
          if (item is String) nativeLogs.add(item);
        }
      } catch (_) {}
    }
    final merged = [...flutterLogs, ...nativeLogs]..sort();
    return merged.reversed.toList();
  }

  static Future<void> clearLogs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(kNotifLogsKey);
    await prefs.remove(kNativeNotifLogsKey);
  }

  static Map<String, Map<String, dynamic>> _decodePending(String? raw) {
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map(
        (k, v) => MapEntry(k, Map<String, dynamic>.from(v as Map)),
      );
    } catch (_) {
      return {};
    }
  }
}
