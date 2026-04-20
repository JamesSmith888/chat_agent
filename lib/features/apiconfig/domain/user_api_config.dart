import 'package:freezed_annotation/freezed_annotation.dart';

part 'user_api_config.freezed.dart';
part 'user_api_config.g.dart';

@freezed
class UserApiConfig with _$UserApiConfig {
  const factory UserApiConfig({
    required String id,
    required String provider,
    required String maskedApiKey,
    required String model,
    String? baseUrl,
    String? label,
    required bool active,
    required bool needsUpdate,
    @Default(true) bool supportsVision,
    @Default(false) bool enableThinking,
    String? visionModel,
    int? contextWindow,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) = _UserApiConfig;

  factory UserApiConfig.fromJson(Map<String, dynamic> json) =>
      _$UserApiConfigFromJson(json);
}
