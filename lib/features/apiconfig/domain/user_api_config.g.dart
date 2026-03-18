// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_api_config.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$UserApiConfigImpl _$$UserApiConfigImplFromJson(Map<String, dynamic> json) =>
    _$UserApiConfigImpl(
      id: json['id'] as String,
      provider: json['provider'] as String,
      maskedApiKey: json['maskedApiKey'] as String,
      model: json['model'] as String,
      baseUrl: json['baseUrl'] as String?,
      displayName: json['displayName'] as String?,
      active: json['active'] as bool,
      needsUpdate: json['needsUpdate'] as bool,
      supportsVision: json['supportsVision'] as bool? ?? true,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );

Map<String, dynamic> _$$UserApiConfigImplToJson(_$UserApiConfigImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'provider': instance.provider,
      'maskedApiKey': instance.maskedApiKey,
      'model': instance.model,
      'baseUrl': instance.baseUrl,
      'displayName': instance.displayName,
      'active': instance.active,
      'needsUpdate': instance.needsUpdate,
      'supportsVision': instance.supportsVision,
      'createdAt': instance.createdAt.toIso8601String(),
      'updatedAt': instance.updatedAt.toIso8601String(),
    };
