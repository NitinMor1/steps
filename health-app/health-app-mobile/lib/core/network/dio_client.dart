import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../constants/app_constants.dart';

final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(BaseOptions(
    baseUrl: AppConstants.defaultBaseUrl,
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 15),
    headers: {'Content-Type': 'application/json'},
  ));

  const storage = FlutterSecureStorage();

  dio.interceptors.add(InterceptorsWrapper(
    onRequest: (options, handler) async {
      final token = await storage.read(key: 'access_token');
      if (token != null) {
        options.headers['Authorization'] = 'Bearer $token';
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

      return handler.next(error);
    },
  ));

  return dio;
});
