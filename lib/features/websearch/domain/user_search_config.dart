import 'package:freezed_annotation/freezed_annotation.dart';

part 'user_search_config.freezed.dart';
part 'user_search_config.g.dart';

@freezed
class UserSearchConfig with _$UserSearchConfig {
  const factory UserSearchConfig({
    required String id,
    required String provider,
    required String maskedApiKey,
    required bool active,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) = _UserSearchConfig;

  factory UserSearchConfig.fromJson(Map<String, dynamic> json) =>
      _$UserSearchConfigFromJson(json);
}
