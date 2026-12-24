import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';

// ─── Storage keys ───────────────────────────────────────────────────────────
const _kAccessToken = 'access_token';
const _kRefreshToken = 'refresh_token';
const _kUserJson = 'current_user';
const _kIsGuest = 'is_guest';
const _kGuestId = 'guest_id';

// ─── Provider ───────────────────────────────────────────────────────────────
final authProvider = StateNotifierProvider<AuthNotifier, AsyncValue<AppUser?>>((ref) {
  return AuthNotifier();
});

/// Convenience: quick check whether user is logged in (non-guest)
final isLoggedInProvider = Provider<bool>((ref) {
  final user = ref.watch(authProvider).valueOrNull;
  return user != null && !user.isGuest;
});

/// Convenience: quick check whether any session exists (guest or real)
final hasSessionProvider = Provider<bool>((ref) {
  return ref.watch(authProvider).valueOrNull != null;
});

// ─── Notifier ────────────────────────────────────────────────────────────────
class AuthNotifier extends StateNotifier<AsyncValue<AppUser?>> {
  final _secure = const FlutterSecureStorage();

  AuthNotifier() : super(const AsyncValue.loading()) {
    _init();
  }

  // ── Boot: restore session ─────────────────────────────────────────────────
  Future<void> _init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userJson = prefs.getString(_kUserJson);
      if (userJson != null) {
        final user = AppUser.fromJson(jsonDecode(userJson) as Map<String, dynamic>);
        state = AsyncValue.data(user);
        return;
      }
      state = const AsyncValue.data(null);
    } catch (_) {
      state = const AsyncValue.data(null);
    }
  }

  // ── Guest login ──────────────────────────────────────────────────────────
  Future<void> continueAsGuest() async {
    final prefs = await SharedPreferences.getInstance();

    // Reuse the same guest ID across app restarts
    String? guestId = prefs.getString(_kGuestId);
    if (guestId == null) {
      guestId = 'guest_${DateTime.now().millisecondsSinceEpoch}';
      await prefs.setString(_kGuestId, guestId);
    }

    final guest = AppUser(
      id: guestId,
      name: 'Guest',
      authMode: AuthMode.guest,
      isGuest: true,
    );
    await _persist(guest, prefs);
    state = AsyncValue.data(guest);
  }

  // ── Email / Password login ───────────────────────────────────────────────
  Future<void> loginWithEmail({
    required String accessToken,
    required String refreshToken,
    required Map<String, dynamic> userJson,
  }) async {
    final user = AppUser(
      id: userJson['id'] as String,
      name: userJson['name'] as String? ?? userJson['email'] as String? ?? 'User',
      email: userJson['email'] as String?,
      authMode: AuthMode.email,
      isGuest: false,
      accessToken: accessToken,
      refreshToken: refreshToken,
    );
    await _secure.write(key: _kAccessToken, value: accessToken);
    await _secure.write(key: _kRefreshToken, value: refreshToken);
    final prefs = await SharedPreferences.getInstance();
    await _persist(user, prefs);
    state = AsyncValue.data(user);
  }

  // ── Google Sign-In ───────────────────────────────────────────────────────
  Future<void> loginWithGoogle({
    required String accessToken,
    required String refreshToken,
    required Map<String, dynamic> userJson,
  }) async {
    final user = AppUser(
      id: userJson['id'] as String,
      name: userJson['name'] as String? ?? 'Google User',
      email: userJson['email'] as String?,
      avatarUrl: userJson['avatarUrl'] as String?,
      authMode: AuthMode.google,
      isGuest: false,
      accessToken: accessToken,
      refreshToken: refreshToken,
    );
    await _secure.write(key: _kAccessToken, value: accessToken);
    await _secure.write(key: _kRefreshToken, value: refreshToken);
    final prefs = await SharedPreferences.getInstance();
    await _persist(user, prefs);
    state = AsyncValue.data(user);
  }

  // ── Guest → Real account migration ──────────────────────────────────────
  /// Call this after a guest signs in/registers; pass their old guestId so
  /// the backend can merge local records to their new account.
  Future<void> upgradeGuestToAccount({
    required String accessToken,
    required String refreshToken,
    required Map<String, dynamic> userJson,
    required AuthMode mode,
  }) async {
    final user = AppUser(
      id: userJson['id'] as String,
      name: userJson['name'] as String? ?? 'User',
      email: userJson['email'] as String?,
      avatarUrl: userJson['avatarUrl'] as String?,
      authMode: mode,
      isGuest: false,
      accessToken: accessToken,
      refreshToken: refreshToken,
    );
    await _secure.write(key: _kAccessToken, value: accessToken);
    await _secure.write(key: _kRefreshToken, value: refreshToken);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kIsGuest);
    await prefs.remove(_kGuestId);
    await _persist(user, prefs);
    state = AsyncValue.data(user);
  }

  // ── Token refresh ────────────────────────────────────────────────────────
  Future<void> saveTokens(String accessToken, String refreshToken) async {
    await _secure.write(key: _kAccessToken, value: accessToken);
    await _secure.write(key: _kRefreshToken, value: refreshToken);
    final current = state.valueOrNull;
    if (current != null) {
      final updated = current.copyWith(accessToken: accessToken, refreshToken: refreshToken);
      final prefs = await SharedPreferences.getInstance();
      await _persist(updated, prefs);
      state = AsyncValue.data(updated);
    }
  }

  // ── Logout ───────────────────────────────────────────────────────────────
  Future<void> logout() async {
    await _secure.deleteAll();
    final prefs = await SharedPreferences.getInstance();
    for (final key in [
      _kUserJson,
      _kIsGuest,
      'profile_name',
      'profile_dob',
      'user_height_unit',
      'target_weight_kg',
      'target_weight_custom',
      'activity_level',
      'waist_cm',
      'body_fat_percent',
      'profile_sync_pending',
      'profile_pending_weight_sync',
    ]) {
      await prefs.remove(key);
    }
    state = const AsyncValue.data(null);
  }

  // ── Helpers ──────────────────────────────────────────────────────────────
  Future<void> _persist(AppUser user, SharedPreferences prefs) async {
    await prefs.setString(_kUserJson, jsonEncode(user.toJson()));
    await prefs.setBool(_kIsGuest, user.isGuest);
  }

  String? get accessToken => state.valueOrNull?.accessToken;

  /// Legacy compatibility — still used by dio_client.dart via secure storage
  Future<String?> readAccessToken() => _secure.read(key: _kAccessToken);
}

// ─── Legacy provider aliases (keep existing code working) ────────────────────
final authStateProvider = FutureProvider<String?>((ref) async {
  const storage = FlutterSecureStorage();
  return storage.read(key: _kAccessToken);
});

final authNotifierProvider = authProvider;
