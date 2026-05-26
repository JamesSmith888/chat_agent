import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../constants/app_constants.dart';
import '../di/dio_client.dart';

/// Represents a pending authorization request from the Python server.
///
/// When a mobile client attempts to control this PC remotely, the server
/// sends an `authorization_request` SSE event.  This object captures the
/// request details so the UI can show a consent dialog.
class DeviceAuthorizationRequest {
  const DeviceAuthorizationRequest({
    required this.deviceId,
    required this.controllerUserId,
    this.deviceName = '',
    this.requestedAt,
  });

  final String deviceId;
  final String controllerUserId;
  final String deviceName;
  final double? requestedAt;
}

/// Notifier that holds the current pending authorization request.
///
/// - `null` means no pending request.
/// - Non-null means the UI should show the consent dialog.
///
/// The [DesktopWorkerService] pushes requests into this notifier;
/// the [DeviceAuthorizationDialog] widget observes it and renders the
/// system dialog.  After user decision, [respond] is called which POSTs
/// to the Python server and clears the state.
class DeviceAuthorizationNotifier
    extends Notifier<DeviceAuthorizationRequest?> {
  @override
  DeviceAuthorizationRequest? build() => null;

  /// Called by [DesktopWorkerService] when an `authorization_request` event
  /// arrives from the Python SSE stream.
  void showRequest(DeviceAuthorizationRequest request) {
    state = request;
  }

  /// Called by the UI after the user approves or denies the request.
  ///
  /// POSTs the decision to `POST /api/v1/desktop/worker/auth-response`
  /// and clears the pending state.
  Future<void> respond({required bool approved}) async {
    final request = state;
    if (request == null) return;

    // Clear state immediately so the dialog dismisses.
    state = null;

    // If approved, activate the "remote control active" indicator.
    if (approved) {
      ref.read(remoteControlActiveProvider.notifier).state = true;
    }

    // POST decision to Python server.
    try {
      final dio = ref.read(dioProvider);
      await dio.post<void>(
        '${AppConstants.effectiveAgentBaseUrl}/api/v1/desktop/worker/auth-response',
        data: {
          'device_id': request.deviceId,
          'approved': approved,
        },
        options: Options(
          sendTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
        ),
      );
      debugPrint(
        '[DeviceAuth] Response posted: approved=$approved, device=${request.deviceId}',
      );
    } catch (e) {
      debugPrint('[DeviceAuth] Failed to post auth response: $e');
      // Even if the POST fails, we've already cleared the dialog.
      // The Python side will time out and deny.
    }
  }

  /// Dismiss the request without sending a response (e.g. timeout on UI side).
  void dismiss() {
    state = null;
  }
}

/// Provider for the device authorization request state.
final deviceAuthorizationProvider =
    NotifierProvider<DeviceAuthorizationNotifier, DeviceAuthorizationRequest?>(
  DeviceAuthorizationNotifier.new,
);

/// Whether this PC is currently under active remote control.
///
/// Set to `true` when a remote authorization is approved, cleared when
/// the desktop worker service disconnects or the session ends.
/// UI uses this to show a persistent "camera LED" style indicator.
final remoteControlActiveProvider = StateProvider<bool>((ref) => false);
