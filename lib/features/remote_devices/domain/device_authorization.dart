/// Domain model for a device authorization record.
class DeviceAuthorization {
  const DeviceAuthorization({
    required this.id,
    required this.ownerUserId,
    required this.controllerUserId,
    required this.deviceId,
    required this.deviceName,
    required this.grantType,
    required this.active,
    this.expiresAt,
    this.createdAt,
  });

  factory DeviceAuthorization.fromJson(Map<String, dynamic> json) {
    return DeviceAuthorization(
      id: json['id'] as String,
      ownerUserId: json['ownerUserId'] as int,
      controllerUserId: json['controllerUserId'] as int,
      deviceId: json['deviceId'] as String,
      deviceName: json['deviceName'] as String? ?? '',
      grantType: json['grantType'] as String? ?? 'same_account',
      active: json['active'] as bool? ?? true,
      expiresAt: json['expiresAt'] != null
          ? DateTime.parse(json['expiresAt'] as String)
          : null,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : null,
    );
  }

  final String id;
  final int ownerUserId;
  final int controllerUserId;
  final String deviceId;
  final String deviceName;
  final String grantType;
  final bool active;
  final DateTime? expiresAt;
  final DateTime? createdAt;

  /// Whether this is a same-account authorization.
  bool get isSameAccount => ownerUserId == controllerUserId;

  /// Short device ID for display.
  String get shortDeviceId => deviceId.length > 8
      ? deviceId.substring(deviceId.length - 8)
      : deviceId;

  /// Human-readable grant type label.
  String get grantTypeLabel {
    switch (grantType) {
      case 'same_account':
        return '同账号';
      case 'pairing_code':
        return '配对码';
      default:
        return grantType;
    }
  }
}
