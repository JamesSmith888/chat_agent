// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'local_mcp_server_config.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$LocalMcpServerConfigImpl _$$LocalMcpServerConfigImplFromJson(
  Map<String, dynamic> json,
) => _$LocalMcpServerConfigImpl(
  id: json['id'] as String,
  name: json['name'] as String,
  command: json['command'] as String,
  args:
      (json['args'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const [],
  env:
      (json['env'] as Map<String, dynamic>?)?.map(
        (k, e) => MapEntry(k, e as String),
      ) ??
      const {},
  enabled: json['enabled'] as bool? ?? true,
  autoStart: json['autoStart'] as bool? ?? true,
  createdAt: DateTime.parse(json['createdAt'] as String),
);

Map<String, dynamic> _$$LocalMcpServerConfigImplToJson(
  _$LocalMcpServerConfigImpl instance,
) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'command': instance.command,
  'args': instance.args,
  'env': instance.env,
  'enabled': instance.enabled,
  'autoStart': instance.autoStart,
  'createdAt': instance.createdAt.toIso8601String(),
};
