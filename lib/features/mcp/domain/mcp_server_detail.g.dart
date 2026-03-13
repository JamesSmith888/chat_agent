// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'mcp_server_detail.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$McpToolInfoImpl _$$McpToolInfoImplFromJson(Map<String, dynamic> json) =>
    _$McpToolInfoImpl(
      name: json['name'] as String,
      description: json['description'] as String?,
      inputSchema: json['inputSchema'] as Map<String, dynamic>?,
    );

Map<String, dynamic> _$$McpToolInfoImplToJson(_$McpToolInfoImpl instance) =>
    <String, dynamic>{
      'name': instance.name,
      'description': instance.description,
      'inputSchema': instance.inputSchema,
    };

_$McpResourceInfoImpl _$$McpResourceInfoImplFromJson(
  Map<String, dynamic> json,
) => _$McpResourceInfoImpl(
  uri: json['uri'] as String,
  name: json['name'] as String?,
  description: json['description'] as String?,
  mimeType: json['mimeType'] as String?,
);

Map<String, dynamic> _$$McpResourceInfoImplToJson(
  _$McpResourceInfoImpl instance,
) => <String, dynamic>{
  'uri': instance.uri,
  'name': instance.name,
  'description': instance.description,
  'mimeType': instance.mimeType,
};

_$McpPromptInfoImpl _$$McpPromptInfoImplFromJson(Map<String, dynamic> json) =>
    _$McpPromptInfoImpl(
      name: json['name'] as String,
      description: json['description'] as String?,
    );

Map<String, dynamic> _$$McpPromptInfoImplToJson(_$McpPromptInfoImpl instance) =>
    <String, dynamic>{
      'name': instance.name,
      'description': instance.description,
    };

_$McpServerDetailImpl _$$McpServerDetailImplFromJson(
  Map<String, dynamic> json,
) => _$McpServerDetailImpl(
  tools: (json['tools'] as List<dynamic>)
      .map((e) => McpToolInfo.fromJson(e as Map<String, dynamic>))
      .toList(),
  resources: (json['resources'] as List<dynamic>)
      .map((e) => McpResourceInfo.fromJson(e as Map<String, dynamic>))
      .toList(),
  prompts: (json['prompts'] as List<dynamic>)
      .map((e) => McpPromptInfo.fromJson(e as Map<String, dynamic>))
      .toList(),
);

Map<String, dynamic> _$$McpServerDetailImplToJson(
  _$McpServerDetailImpl instance,
) => <String, dynamic>{
  'tools': instance.tools,
  'resources': instance.resources,
  'prompts': instance.prompts,
};
