// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_subscription.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$UserSubscriptionImpl _$$UserSubscriptionImplFromJson(
  Map<String, dynamic> json,
) => _$UserSubscriptionImpl(
  id: (json['id'] as num).toInt(),
  name: json['name'] as String,
  prompt: json['prompt'] as String,
  frequency: json['frequency'] as String,
  hourUtc: (json['hourUtc'] as num).toInt(),
  minuteUtc: (json['minuteUtc'] as num).toInt(),
  dayOfWeek: (json['dayOfWeek'] as num?)?.toInt(),
  enabled: json['enabled'] as bool,
  lastExecutedAt: json['lastExecutedAt'] == null
      ? null
      : DateTime.parse(json['lastExecutedAt'] as String),
  nextExecuteAt: DateTime.parse(json['nextExecuteAt'] as String),
  createdAt: DateTime.parse(json['createdAt'] as String),
);

Map<String, dynamic> _$$UserSubscriptionImplToJson(
  _$UserSubscriptionImpl instance,
) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'prompt': instance.prompt,
  'frequency': instance.frequency,
  'hourUtc': instance.hourUtc,
  'minuteUtc': instance.minuteUtc,
  'dayOfWeek': instance.dayOfWeek,
  'enabled': instance.enabled,
  'lastExecutedAt': instance.lastExecutedAt?.toIso8601String(),
  'nextExecuteAt': instance.nextExecuteAt.toIso8601String(),
  'createdAt': instance.createdAt.toIso8601String(),
};
