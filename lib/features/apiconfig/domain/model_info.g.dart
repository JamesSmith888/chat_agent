// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'model_info.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$ModelInfoImpl _$$ModelInfoImplFromJson(Map<String, dynamic> json) =>
    _$ModelInfoImpl(
      id: json['id'] as String,
      displayName: json['name'] as String,
      supportsVision: json['supportsVision'] as bool? ?? true,
      contextWindow: (json['contextWindow'] as num?)?.toInt(),
    );

Map<String, dynamic> _$$ModelInfoImplToJson(_$ModelInfoImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.displayName,
      'supportsVision': instance.supportsVision,
      'contextWindow': instance.contextWindow,
    };
