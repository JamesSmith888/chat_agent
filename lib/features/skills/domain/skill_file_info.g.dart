// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'skill_file_info.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$SkillFileInfoImpl _$$SkillFileInfoImplFromJson(Map<String, dynamic> json) =>
    _$SkillFileInfoImpl(
      id: json['id'] as String,
      filename: json['filename'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );

Map<String, dynamic> _$$SkillFileInfoImplToJson(_$SkillFileInfoImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'filename': instance.filename,
      'createdAt': instance.createdAt.toIso8601String(),
      'updatedAt': instance.updatedAt.toIso8601String(),
    };
