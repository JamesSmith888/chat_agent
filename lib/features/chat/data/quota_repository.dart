import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/di/dio_client.dart';

class QuotaRepository {
  QuotaRepository(this._dio, this._storage);

  final Dio _dio;
  final FlutterSecureStorage _storage;

  static const _uuid = Uuid();
  String? _cachedDeviceId;

  /// Return the stable device ID, creating and persisting one if not yet set.
  Future<String> getDeviceId() async {
    if (_cachedDeviceId != null) return _cachedDeviceId!;
    final stored = await _storage.read(key: AppConstants.deviceIdKey);
    if (stored != null && stored.isNotEmpty) {
      _cachedDeviceId = stored;
      return stored;
    }
    final newId = _uuid.v4();
    await _storage.write(key: AppConstants.deviceIdKey, value: newId);
    _cachedDeviceId = newId;
    return newId;
  }

  /// Fetch the current anonymous message count from the server.
  /// Returns 0 on any network failure so the app can still function offline.
  Future<int> fetchAnonymousCount() async {
    try {
      final deviceId = await getDeviceId();
      final response = await _dio.post(
        '${AppConstants.apiPrefix}/quota/anonymous/get',
        data: {'deviceId': deviceId},
      );
      final data =
          (response.data as Map<String, dynamic>)['data']
              as Map<String, dynamic>;
      return (data['messageCount'] as num).toInt();
    } catch (_) {
      return 0;
    }
  }

  /// Increment the anonymous count on the server and return the new count.
  /// Returns the locally-computed increment on failure so UX is not blocked.
  Future<int> incrementAnonymousCount({required int currentCount}) async {
    try {
      final deviceId = await getDeviceId();
      final response = await _dio.post(
        '${AppConstants.apiPrefix}/quota/anonymous/increment',
        data: {'deviceId': deviceId},
      );
      final data =
          (response.data as Map<String, dynamic>)['data']
              as Map<String, dynamic>;
      return (data['messageCount'] as num).toInt();
    } catch (_) {
      return currentCount + 1;
    }
  }

  /// Transfer the anonymous count to the authenticated session and return
  /// how many messages were already used before login/register.
  Future<int> transferAnonymousCount() async {
    try {
      final deviceId = await getDeviceId();
      final response = await _dio.post(
        '${AppConstants.apiPrefix}/quota/anonymous/transfer',
        data: {'deviceId': deviceId},
      );
      final data =
          (response.data as Map<String, dynamic>)['data']
              as Map<String, dynamic>;
      return (data['messageCount'] as num).toInt();
    } catch (_) {
      return 0;
    }
  }
}

final quotaRepositoryProvider = Provider<QuotaRepository>((ref) {
  return QuotaRepository(
    ref.read(dioProvider),
    ref.read(secureStorageProvider),
  );
});
