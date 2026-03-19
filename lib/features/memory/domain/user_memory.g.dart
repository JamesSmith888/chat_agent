// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_memory.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$UserMemoryImpl _$$UserMemoryImplFromJson(Map<String, dynamic> json) =>
    _$UserMemoryImpl(
      id: json['id'] as String,
      memoryType: json['memoryType'] as String,
      namespace: json['namespace'] as String,
      memKey: json['memKey'] as String,
      value: json['value'] as Map<String, dynamic>,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );

Map<String, dynamic> _$$UserMemoryImplToJson(_$UserMemoryImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'memoryType': instance.memoryType,
      'namespace': instance.namespace,
      'memKey': instance.memKey,
      'value': instance.value,
      'createdAt': instance.createdAt.toIso8601String(),
      'updatedAt': instance.updatedAt.toIso8601String(),
    };
