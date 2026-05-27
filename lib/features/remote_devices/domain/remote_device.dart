/// Domain model for a connected remote desktop device.
class RemoteDevice {
  const RemoteDevice({
    required this.deviceId,
    required this.connectedAt,
    this.platform,
    this.platformVersion,
    this.displayName,
    this.ownerUserId,
    this.grantType,
  });

  factory RemoteDevice.fromJson(Map<String, dynamic> json) => RemoteDevice(
    deviceId: json['device_id'] as String,
    connectedAt: DateTime.fromMillisecondsSinceEpoch(
      ((json['connected_at'] as num) * 1000).toInt(),
    ),
    platform: json['platform'] as String?,
    platformVersion: json['platform_version'] as String?,
    displayName: json['display_name'] as String?,
    ownerUserId: json['owner_user_id'] as String?,
    grantType: json['grant_type'] as String?,
  );

  final String deviceId;
  final DateTime connectedAt;
  final String? platform;
  final String? platformVersion;
  final String? displayName;

  /// Non-null when this device belongs to a different account (cross-account
  /// pairing-code authorization).  Contains the numeric user-id string of
  /// the PC's owner account.
  final String? ownerUserId;

  /// Grant type from Java `device_authorizations` — `"permanent"` or
  /// `"temporary"`.  Null for same-account devices.
  final String? grantType;

  /// Returns `true` when this device is controlled cross-account (the device
  /// owner is a different user than [currentUserId]).
  bool isCrossAccount(String currentUserId) =>
      ownerUserId != null && ownerUserId != currentUserId;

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
