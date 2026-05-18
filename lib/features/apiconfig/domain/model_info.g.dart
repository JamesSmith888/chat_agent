// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'model_info.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$ModelInfoImpl _$$ModelInfoImplFromJson(Map<String, dynamic> json) =>
    _$ModelInfoImpl(
      id: json['id'] as String,
      displayName: json['name'] as String,
      supportsVision: json['supports_vision'] as bool? ?? true,
      contextWindow: (json['context_window'] as num?)?.toInt(),
      contextWindowSource:
          json['context_window_source'] as String? ?? 'unknown',
      inputModalities:
          (json['input_modalities'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const ['text'],
      outputModalities:
          (json['output_modalities'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const ['text'],
      supportsToolUse: json['supports_tool_use'] as bool? ?? true,
      supportsReasoning: json['supports_reasoning'] as bool? ?? false,
      upstreamId: json['upstream_id'] as String?,
    );

Map<String, dynamic> _$$ModelInfoImplToJson(_$ModelInfoImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.displayName,
      'supports_vision': instance.supportsVision,
      'context_window': instance.contextWindow,
      'context_window_source': instance.contextWindowSource,
      'input_modalities': instance.inputModalities,
      'output_modalities': instance.outputModalities,
      'supports_tool_use': instance.supportsToolUse,
      'supports_reasoning': instance.supportsReasoning,
      'upstream_id': instance.upstreamId,
    };
