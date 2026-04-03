// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'mcp_server_config.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$McpServerConfigImpl _$$McpServerConfigImplFromJson(
  Map<String, dynamic> json,
) => _$McpServerConfigImpl(
  id: json['id'] as String,
  name: json['name'] as String,
  url: json['url'] as String,
  enabled: json['enabled'] as bool,
  requiresAuth: json['requiresAuth'] as bool? ?? false,
  createdAt: DateTime.parse(json['createdAt'] as String),
  headersMasked:
      (json['headersMasked'] as Map<String, dynamic>?)?.map(
        (k, e) => MapEntry(k, e as String),
      ) ??
      const {},
);

Map<String, dynamic> _$$McpServerConfigImplToJson(
  _$McpServerConfigImpl instance,
) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'url': instance.url,
  'enabled': instance.enabled,
  'requiresAuth': instance.requiresAuth,
  'createdAt': instance.createdAt.toIso8601String(),
  'headersMasked': instance.headersMasked,
};
