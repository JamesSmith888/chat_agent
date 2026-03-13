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
    );

Map<String, dynamic> _$$UserSkillImplToJson(_$UserSkillImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'description': instance.description,
      'body': instance.body,
      'enabled': instance.enabled,
      'createdAt': instance.createdAt.toIso8601String(),
    };
