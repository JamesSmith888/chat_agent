import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/di/dio_client.dart';
import '../domain/remote_device.dart';

/// Fetches connected desktop devices and manages device connections.
class RemoteDeviceRepository {
  RemoteDeviceRepository(Ref ref) : _dio = ref.read(agentDioProvider);

  final Dio _dio;

  /// Fetch all desktop devices currently connected for the authenticated user.
  ///
  /// Returns an empty list when not logged in or when no devices are connected.
  Future<List<RemoteDevice>> fetchConnectedDevices() async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        AppConstants.desktopDevicesPath,
      );
      final data = response.data;
      if (data == null) return const [];
      final list = data['devices'] as List<dynamic>? ?? const [];
      return list
          .whereType<Map<String, dynamic>>()
          .map(RemoteDevice.fromJson)
          .toList();
    } on DioException {
      return const [];
    }
  }

  /// Force-disconnect a specific device.
  Future<void> disconnectDevice(String deviceId) async {
    await _dio.post<void>(
      AppConstants.desktopDisconnectPath,
      data: {'device_id': deviceId},
    );
  }
}

final remoteDeviceRepositoryProvider = Provider<RemoteDeviceRepository>(
  RemoteDeviceRepository.new,
);
