import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';

String currentPlatformId() {
  if (kIsWeb) return 'web';
  if (Platform.isAndroid) return 'android';
  if (Platform.isIOS) return 'ios';
  if (Platform.isMacOS) return 'macos';
  if (Platform.isWindows) return 'windows';
  if (Platform.isLinux) return 'linux';
  return 'unknown';
}

String currentPlatformVersion() {
  if (kIsWeb) return '';
  return _cleanString(Platform.operatingSystemVersion, maxChars: 160);
}

String currentMachineDisplayName() {
  if (kIsWeb) return '';
  return _cleanString(Platform.localHostname, maxChars: 80);
}

Map<String, String> desktopWorkerRegistrationMetadata() {
  return {
    'platform': currentPlatformId(),
    'platform_version': currentPlatformVersion(),
    'display_name': currentMachineDisplayName(),
    'app_surface': 'desktop_worker',
  };
}

Map<String, dynamic> buildExecutionEnvironmentPayload({
  required bool accessibilityConnected,
  required bool desktopConnected,
  String? targetDeviceId,
  String? targetPlatform,
  String? targetPlatformVersion,
  String? targetDisplayName,
}) {
  final clientPlatform = currentPlatformId();
  final target = _cleanString(targetDeviceId, maxChars: 64);
  final isRemote = target.isNotEmpty;
  final localDesktopPlatform = desktopConnected ? clientPlatform : 'unknown';
  final remotePlatform = _canonicalPlatform(targetPlatform);

  return {
    'client': {
      'platform': clientPlatform,
      'platform_version': currentPlatformVersion(),
      'display_name': currentMachineDisplayName(),
      'app_surface': kIsWeb ? 'web' : 'flutter',
    },
    'desktop_execution': {
      'mode': isRemote
          ? 'remote_desktop'
          : desktopConnected
          ? 'local_desktop'
          : accessibilityConnected
          ? 'mobile_only'
          : 'desktop_unavailable',
      'platform': isRemote ? remotePlatform : localDesktopPlatform,
      'platform_version': isRemote
          ? _cleanString(targetPlatformVersion, maxChars: 160)
          : (desktopConnected ? currentPlatformVersion() : ''),
      'device_id': isRemote ? target : '',
      'display_name': isRemote
          ? _cleanString(targetDisplayName, maxChars: 80)
          : (desktopConnected ? currentMachineDisplayName() : ''),
      'app_surface': isRemote ? 'desktop_worker' : 'local_flutter',
    },
    'capabilities': {
      'android_accessibility': accessibilityConnected,
      'desktop_tools': desktopConnected || isRemote,
      'remote_desktop': isRemote,
      'local_desktop': desktopConnected && !isRemote,
    },
  };
}

String _canonicalPlatform(String? value) {
  final raw = _cleanString(
    value,
    maxChars: 64,
  ).toLowerCase().replaceAll('_', '-').replaceAll(' ', '-');
  switch (raw) {
    case 'android':
    case 'ios':
    case 'macos':
    case 'windows':
    case 'linux':
    case 'web':
      return raw;
    case 'mac':
    case 'mac-os':
    case 'mac-os-x':
    case 'osx':
    case 'darwin':
      return 'macos';
    case 'win':
    case 'win32':
    case 'win64':
    case 'windows-nt':
      return 'windows';
    case 'gnu-linux':
    case 'linux-gnu':
      return 'linux';
    default:
      return 'unknown';
  }
}

String _cleanString(String? value, {required int maxChars}) {
  if (value == null) return '';
  final cleaned = value.trim().replaceAll('\u0000', '').replaceAll('\x00', '');
  if (cleaned.length <= maxChars) return cleaned;
  return cleaned.substring(0, maxChars);
}
