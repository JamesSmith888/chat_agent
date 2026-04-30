import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/di/dio_client.dart';
import '../../../core/services/desktop_worker_service.dart';
import '../domain/remote_device.dart';

/// Fetches connected desktop devices and manages device connections.
class RemoteDeviceRepository {
  RemoteDeviceRepository(Ref ref) : _dio = ref.read(agentDioProvider);

  final Dio _dio;

  /// Fetch all desktop devices currently connected for the authenticated user.
  ///
  /// Returns an empty list when not logged in or when no devices are connected.
  /// **Includes** the local host when the current platform itself runs a
  /// desktop worker — use [fetchConnectedRemoteDevices] when the calling
  /// surface should hide "this machine" from the list.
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

  /// Fetch connected devices, **excluding the local host** when this machine
  /// itself is registered as a desktop worker (chat_agent running on macOS /
  /// Windows / Linux).  On iOS/Android the local-device-id is `null` and
  /// the result is identical to [fetchConnectedDevices].
  ///
  /// This is the correct surface for the chat-page "remote PC" selector:
  /// presenting the local Mac as a remote device is misleading.
  Future<List<RemoteDevice>> fetchConnectedRemoteDevices() async {
    final all = await fetchConnectedDevices();
    final selfId = await DesktopWorkerService.localHostDeviceId();
    if (selfId == null || selfId.isEmpty) return all;
    return all.where((d) => d.deviceId != selfId).toList(growable: false);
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

/// Polling interval for the remote-devices live stream.
///
/// Conservative cadence — each poll is a single tiny HTTP POST returning at
/// most a handful of UUIDs.  30 s is fast enough for a freshly-connected PC
/// to show up in the chat-page selector without paying for a tighter loop.
const Duration _remoteDevicesPollInterval = Duration(seconds: 30);

/// Live list of *remote* connected desktop devices for the current user.
///
/// Excludes the local host (see [RemoteDeviceRepository.fetchConnectedRemoteDevices]).
/// Re-fetches on subscribe and then every [_remoteDevicesPollInterval].  The
/// chat page uses this to decide whether to surface the device-selector chip
/// in the top bar — the chip stays hidden when the user has no remote PCs
/// connected, keeping the home screen uncluttered.
final connectedRemoteDevicesProvider =
    StreamProvider.autoDispose<List<RemoteDevice>>((ref) async* {
  final repo = ref.watch(remoteDeviceRepositoryProvider);
  // Emit immediately so the chip can render (or hide) without waiting for the
  // first periodic tick.
  yield await repo.fetchConnectedRemoteDevices();
  // Then poll on a steady cadence.  Stream cancellation is automatic via
  // autoDispose when the chat page is no longer in the widget tree.
  await for (final _ in Stream<void>.periodic(_remoteDevicesPollInterval)) {
    yield await repo.fetchConnectedRemoteDevices();
  }
});

