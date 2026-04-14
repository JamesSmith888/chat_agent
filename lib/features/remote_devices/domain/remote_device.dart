/// Domain model for a connected remote desktop device.
class RemoteDevice {
  const RemoteDevice({
    required this.deviceId,
    required this.connectedAt,
  });

  factory RemoteDevice.fromJson(Map<String, dynamic> json) => RemoteDevice(
        deviceId: json['device_id'] as String,
        connectedAt: DateTime.fromMillisecondsSinceEpoch(
          ((json['connected_at'] as num) * 1000).toInt(),
        ),
      );

  final String deviceId;
  final DateTime connectedAt;

  /// Short display label — last 8 characters of the device ID.
  String get shortId => deviceId.length > 8 ? deviceId.substring(deviceId.length - 8) : deviceId;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is RemoteDevice && other.deviceId == deviceId);

  @override
  int get hashCode => deviceId.hashCode;
}
