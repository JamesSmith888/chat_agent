import 'package:freezed_annotation/freezed_annotation.dart';

part 'mcp_server_detail.freezed.dart';
part 'mcp_server_detail.g.dart';

@freezed
class McpToolInfo with _$McpToolInfo {
  const factory McpToolInfo({
    required String name,
    String? description,
    Map<String, dynamic>? inputSchema,
  }) = _McpToolInfo;

  factory McpToolInfo.fromJson(Map<String, dynamic> json) =>
      _$McpToolInfoFromJson(json);
}

@freezed
class McpResourceInfo with _$McpResourceInfo {
  const factory McpResourceInfo({
    required String uri,
    String? name,
    String? description,
    String? mimeType,
  }) = _McpResourceInfo;

  factory McpResourceInfo.fromJson(Map<String, dynamic> json) =>
      _$McpResourceInfoFromJson(json);
}

@freezed
class McpPromptInfo with _$McpPromptInfo {
  const factory McpPromptInfo({
    required String name,
    String? description,
  }) = _McpPromptInfo;

  factory McpPromptInfo.fromJson(Map<String, dynamic> json) =>
      _$McpPromptInfoFromJson(json);
}

@freezed
class McpServerDetail with _$McpServerDetail {
  const factory McpServerDetail({
    required List<McpToolInfo> tools,
    required List<McpResourceInfo> resources,
    required List<McpPromptInfo> prompts,
  }) = _McpServerDetail;

  factory McpServerDetail.fromJson(Map<String, dynamic> json) =>
      _$McpServerDetailFromJson(json);
}
