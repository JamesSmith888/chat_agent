// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_search_config.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$UserSearchConfigImpl _$$UserSearchConfigImplFromJson(
  Map<String, dynamic> json,
) => _$UserSearchConfigImpl(
  id: json['id'] as String,
  provider: json['provider'] as String,
  maskedApiKey: json['maskedApiKey'] as String,
  active: json['active'] as bool,
  createdAt: DateTime.parse(json['createdAt'] as String),
  updatedAt: DateTime.parse(json['updatedAt'] as String),
);

Map<String, dynamic> _$$UserSearchConfigImplToJson(
  _$UserSearchConfigImpl instance,
) => <String, dynamic>{
  'id': instance.id,
  'provider': instance.provider,
  'maskedApiKey': instance.maskedApiKey,
  'active': instance.active,
  'createdAt': instance.createdAt.toIso8601String(),
  'updatedAt': instance.updatedAt.toIso8601String(),
};
