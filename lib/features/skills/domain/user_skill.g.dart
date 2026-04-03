// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_skill.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$UserSkillImpl _$$UserSkillImplFromJson(Map<String, dynamic> json) =>
    _$UserSkillImpl(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String,
      body: json['body'] as String,
      enabled: json['enabled'] as bool,
      createdAt: DateTime.parse(json['createdAt'] as String),
      license: json['license'] as String?,
      compatibility: json['compatibility'] as String?,
      metadata: (json['metadata'] as Map<String, dynamic>?)?.map(
        (k, e) => MapEntry(k, e as String),
      ),
      allowedTools: json['allowedTools'] as String?,
      files:
          (json['files'] as List<dynamic>?)
              ?.map((e) => SkillFileInfo.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
    );

Map<String, dynamic> _$$UserSkillImplToJson(_$UserSkillImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'description': instance.description,
      'body': instance.body,
      'enabled': instance.enabled,
      'createdAt': instance.createdAt.toIso8601String(),
      'license': instance.license,
      'compatibility': instance.compatibility,
      'metadata': instance.metadata,
      'allowedTools': instance.allowedTools,
      'files': instance.files,
    };
