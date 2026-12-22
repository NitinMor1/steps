import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../constants/app_constants.dart';
import '../providers/auth_provider.dart';

const _stepTrackingChannel = MethodChannel('com.nitin.mor/step_tracking');

final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(BaseOptions(
    baseUrl: AppConstants.defaultBaseUrl,
    connectTimeout: const Duration(seconds: 45),
    receiveTimeout: const Duration(seconds: 45),
  ));

  const storage = FlutterSecureStorage();
  Future<String?>? inFlightRefresh;

  Future<String?> refreshAccessToken() {
    final existing = inFlightRefresh;
    if (existing != null) return existing;

    final future = () async {
      try {
        final refreshToken = await storage.read(key: 'refresh_token');
        if (refreshToken == null ||
            refreshToken.isEmpty ||
            refreshToken == 'google_auth_refresh' ||
            refreshToken.startsWith('demo_') ||
            refreshToken.startsWith('apple_demo_') ||
            refreshToken.startsWith('mock_')) {
          return null;
        }

        print('🔄 [DIO] Access token expired. Attempting token refresh...');
        final refreshDio = Dio(BaseOptions(
          baseUrl: AppConstants.defaultBaseUrl,
          headers: {'Content-Type': 'application/json'},
        ));

        final refreshResponse = await refreshDio.post(
          '/auth/refresh',
          data: {'refreshToken': refreshToken},
        );

        if (refreshResponse.statusCode == 200 || refreshResponse.statusCode == 201) {
          final resData = refreshResponse.data;
          final data = (resData is Map && resData['data'] is Map)
              ? Map<String, dynamic>.from(resData['data'] as Map)
              : (resData is Map ? Map<String, dynamic>.from(resData) : {});

          final newAccessToken = data['accessToken']?.toString();
          final newRefreshToken = data['refreshToken']?.toString();

          if (newAccessToken != null && newAccessToken.isNotEmpty) {
            print('✅ [DIO] Token refresh successful. Retrying original request...');
            final effectiveRefresh =
                (newRefreshToken != null && newRefreshToken.isNotEmpty)
                    ? newRefreshToken
                    : refreshToken;
            await storage.write(key: 'access_token', value: newAccessToken);
            await storage.write(key: 'refresh_token', value: effectiveRefresh);

            // Update authNotifier with new tokens
            await ref.read(authProvider.notifier).saveTokens(
                  newAccessToken,
                  effectiveRefresh,
                );

            // Keep native Android step service in sync so it doesn't reuse the old refresh token
            if (defaultTargetPlatform == TargetPlatform.android) {
              try {
                await _stepTrackingChannel.invokeMethod<void>('updateCredentials', {
                  'accessToken': newAccessToken,
                  'refreshToken': effectiveRefresh,
                  'baseUrl': AppConstants.defaultBaseUrl,
                });
              } catch (_) {}
            }
            return newAccessToken;
          }
        }
        return null;
      } on DioException catch (refreshErr) {
        final status = refreshErr.response?.statusCode;
        print('❌ [DIO] Token refresh failed (status=$status): $refreshErr');
        if (status == 401 || status == 403) {
          // Check if the native Android step service already rotated the refresh token
          if (defaultTargetPlatform == TargetPlatform.android) {
            try {
              final nativeTokens = await _stepTrackingChannel
                  .invokeMapMethod<String, String>('consumeRefreshedTokens');
              final nativeAccess = nativeTokens?['accessToken'];
              final nativeRefresh = nativeTokens?['refreshToken'];
              if (nativeAccess != null &&
                  nativeAccess.isNotEmpty &&
                  nativeRefresh != null &&
                  nativeRefresh.isNotEmpty) {
                print('✅ [DIO] Recovered newer tokens rotated by native step service');
                await storage.write(key: 'access_token', value: nativeAccess);
                await storage.write(key: 'refresh_token', value: nativeRefresh);
                await ref
                    .read(authProvider.notifier)
                    .saveTokens(nativeAccess, nativeRefresh);
                return nativeAccess;
              }
            } catch (_) {}
          }
          await ref.read(authProvider.notifier).logout();
        }
        return null;
      } catch (refreshErr) {
        print('❌ [DIO] Token refresh error: $refreshErr');
        return null;
      } finally {
        inFlightRefresh = null;
      }
    }();

    inFlightRefresh = future;
    return future;
  }

  dio.interceptors.add(InterceptorsWrapper(
    onRequest: (options, handler) async {
      final token = await storage.read(key: 'access_token');
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }

      // Only attach Content-Type if request has a body (avoids unnecessary browser CORS preflight on GET)
      if (options.data != null) {
        options.headers['Content-Type'] = 'application/json';
      } else {
        options.headers.remove('Content-Type');
      }

      // 🔵 REQUEST LOG
      print('┌─────────────────────────────────────────');
      print('│ 🔵 REQUEST');
      print('│ ${options.method} ${options.uri}');
      print('│ Headers: ${options.headers}');
      if (options.data != null) print('│ Body: ${options.data}');
      print('└─────────────────────────────────────────');

      return handler.next(options);
    },
    onResponse: (response, handler) {
      // 🟢 RESPONSE LOG
      print('┌─────────────────────────────────────────');
      print('│ 🟢 RESPONSE');
      print('│ ${response.statusCode} ${response.requestOptions.uri}');
      print('│ Data: ${response.data}');
      print('└─────────────────────────────────────────');

      return handler.next(response);
    },
    onError: (DioException error, handler) async {
      // 🔴 ERROR LOG
      print('┌─────────────────────────────────────────');
      print('│ 🔴 ERROR');
      print('│ ${error.requestOptions.method} ${error.requestOptions.uri}');
      print('│ Status: ${error.response?.statusCode}');
      print('│ Message: ${error.message}');
      print('│ Response: ${error.response?.data}');
      print('└─────────────────────────────────────────');

      // 🔄 AUTOMATIC 401 TOKEN REFRESH & RETRY
      final isUnauthorized = error.response?.statusCode == 401;
      final isAuthEndpoint = error.requestOptions.path.contains('/auth/login') ||
          error.requestOptions.path.contains('/auth/register') ||
          error.requestOptions.path.contains('/auth/refresh') ||
          error.requestOptions.path.contains('/auth/google');

      final alreadyRetried = error.requestOptions.extra['_retried'] == true;
      if (isUnauthorized && !isAuthEndpoint && !alreadyRetried) {
        final newAccessToken = await refreshAccessToken();
        if (newAccessToken != null && newAccessToken.isNotEmpty) {
          final retryOptions = error.requestOptions;
          retryOptions.extra['_retried'] = true;
          retryOptions.headers['Authorization'] = 'Bearer $newAccessToken';

          final clonedResponse = await dio.fetch(retryOptions);
          return handler.resolve(clonedResponse);
        }
      }

      return handler.next(error);
    },
  ));

  return dio;
});

/// Alias for dioProvider
final dioClientProvider = dioProvider;

