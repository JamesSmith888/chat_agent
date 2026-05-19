/// Domain model for a connected remote desktop device.
class RemoteDevice {
  const RemoteDevice({
    required this.deviceId,
    required this.connectedAt,
    this.platform,
    this.platformVersion,
    this.displayName,
  });

  factory RemoteDevice.fromJson(Map<String, dynamic> json) => RemoteDevice(
    deviceId: json['device_id'] as String,
    connectedAt: DateTime.fromMillisecondsSinceEpoch(
      ((json['connected_at'] as num) * 1000).toInt(),
    ),
    platform: json['platform'] as String?,
    platformVersion: json['platform_version'] as String?,
    displayName: json['display_name'] as String?,
  );

  final String deviceId;
  final DateTime connectedAt;
  final String? platform;
  final String? platformVersion;
  final String? displayName;

  /// Short display label — last 8 characters of the device ID.
  String get shortId =>
      deviceId.length > 8 ? deviceId.substring(deviceId.length - 8) : deviceId;

  String get platformLabel {
    final p = (platform ?? '').trim().toLowerCase();
    switch (p) {
      case 'macos':
        return 'macOS';
      case 'windows':
        return 'Windows';
      case 'linux':
        return 'Linux';
      default:
        return 'PC';
    }
  }

  String get displayLabel {
    final name = (displayName ?? '').trim();
    if (name.isNotEmpty) return '$platformLabel · $name';
    return '$platformLabel · $shortId';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RemoteDevice && other.deviceId == deviceId);

  @override
  int get hashCode => deviceId.hashCode;
}
