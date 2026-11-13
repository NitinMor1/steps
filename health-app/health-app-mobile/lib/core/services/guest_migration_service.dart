import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../network/dio_client.dart';
import 'local_health_storage.dart';

/// Called right after a guest user signs in or registers.
/// Reads all locally stored guest data and POSTs it to the backend
/// so it gets migrated into their new cloud account.
class GuestMigrationService {
  final Dio _dio;
  final LocalHealthStorage _local;

  GuestMigrationService(this._dio, this._local);

  Future<MigrationResult> migrate({required String guestId}) async {
    final allData = _local.exportAll();
    if (_isEmpty(allData)) {
      return MigrationResult(success: true, message: 'No local data to migrate');
    }

    try {
      final response = await _dio.post('/sync/guest-migrate', data: {
        'guestId': guestId,
        'data': allData,
      });

      if (response.statusCode == 200 || response.statusCode == 201) {
        // Clear local data after successful migration
        await _local.clearAll();
        return MigrationResult(success: true, message: 'Data migrated successfully');
      }

      return MigrationResult(success: false, message: 'Migration returned ${response.statusCode}');
    } catch (e) {
      // Migration failed — keep local data, user can retry later
      return MigrationResult(success: false, message: e.toString());
    }
  }

  bool _isEmpty(Map<String, dynamic> data) {
    return data.values.every((v) => v is List && v.isEmpty);
  }
}

class MigrationResult {
  final bool success;
  final String message;
  MigrationResult({required this.success, required this.message});
}

/// Provider — available throughout the app
final guestMigrationProvider = Provider<GuestMigrationService>((ref) {
  final dio = ref.watch(dioProvider);
  // LocalHealthStorage.init() is async; for simplicity use a lazy singleton
  // In production, initialize at app boot and pass via override
  throw UnimplementedError('Initialize with ProviderScope override at bootstrap');
});
