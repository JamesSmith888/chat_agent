import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/chat_message.dart';

// ---------------------------------------------------------------------------
// Models
// ---------------------------------------------------------------------------

class Conversation {
  Conversation({
    required this.id,
    required this.title,
    required this.messages,
    required this.createdAt,
    required this.updatedAt,
    this.workspaceId,
  });

  final String id;
  final String title;
  final List<ChatMessage> messages;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// ID of the user-defined Agent Workspace bound to this conversation.
  /// Null when no workspace is bound.  Persisted across app restarts.
  final String? workspaceId;

  Conversation copyWith({
    String? title,
    List<ChatMessage>? messages,
    DateTime? updatedAt,
    String? workspaceId,
    bool clearWorkspaceId = false,
  }) {
    return Conversation(
      id: id,
      title: title ?? this.title,
      messages: messages ?? this.messages,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      workspaceId: clearWorkspaceId ? null : workspaceId ?? this.workspaceId,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    'messages': messages.map(_messageToJson).toList(),
    if (workspaceId != null) 'workspaceId': workspaceId,
  };

  factory Conversation.fromJson(Map<String, dynamic> json) => Conversation(
    id: json['id'] as String,
    title: json['title'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String),
    updatedAt: DateTime.parse(json['updatedAt'] as String),
    workspaceId: json['workspaceId'] as String?,
    messages: (json['messages'] as List<dynamic>)
        .map((m) => _messageFromJson(m as Map<String, dynamic>))
        .toList(),
  );
}

Map<String, dynamic> _messageToJson(ChatMessage m) => {
  'id': m.id,
  'role': m.role.name,
  'content': m.content,
  'createdAt': m.createdAt.toIso8601String(),
  'toolCalls': m.toolCalls.map(_toolCallToJson).toList(),
  'attachments': m.attachments.map(_attachmentToJson).toList(),
  if (m.usage != null) 'usage': _usageToJson(m.usage!),
  if (m.citations.isNotEmpty)
    'citations': m.citations.map((c) => c.toJson()).toList(),
  if (m.activatedSkills.isNotEmpty) 'activatedSkills': m.activatedSkills,
  if (m.planSteps.isNotEmpty)
    'planSteps': m.planSteps.map((s) => s.toJson()).toList(),
  if (m.thinkingContent != null && m.thinkingContent!.isNotEmpty)
    'thinkingContent': m.thinkingContent,
  if (m.relatedImages.isNotEmpty)
    'relatedImages': m.relatedImages.map((i) => i.toJson()).toList(),
  if (m.relatedVideos.isNotEmpty)
    'relatedVideos': m.relatedVideos.map((v) => v.toJson()).toList(),
  if (m.generatedImages.isNotEmpty)
    'generatedImages': m.generatedImages.map((i) => i.toJson()).toList(),
  if (m.autoApprovals.isNotEmpty)
    'autoApprovals': m.autoApprovals.map((a) => a.toJson()).toList(),
  if (m.workflowSteps.isNotEmpty)
    'workflowSteps': m.workflowSteps.map((s) => s.toJson()).toList(),
  if (m.totalDurationMs != null) 'totalDurationMs': m.totalDurationMs,
  if (m.isSupplement) 'isSupplement': true,
  if (m.supplementId != null) 'supplementId': m.supplementId,
  if (m.supplementMode != null) 'supplementMode': m.supplementMode,
  if (m.supplementAcknowledged) 'supplementAcknowledged': true,
  if (m.supplementAutoSent) 'supplementAutoSent': true,
};

Map<String, dynamic> _usageToJson(UsageInfo u) => {
  'totalTokens': u.totalTokens,
  'requestTokens': u.requestTokens,
  'responseTokens': u.responseTokens,
  if (u.contextWindow != null) 'contextWindow': u.contextWindow,
  if (u.lastRequestInputTokens != null)
    'lastRequestInputTokens': u.lastRequestInputTokens,
  if (u.thinkingTokens != null && u.thinkingTokens! > 0)
    'thinkingTokens': u.thinkingTokens,
};

Map<String, dynamic> _toolCallToJson(ToolCallItem item) => {
  'toolCallId': item.toolCallId,
  'toolName': item.toolName,
  'args': item.args,
  'result': item.result,
  'textOffset': item.textOffset,
  if (item.backupId != null) 'backupId': item.backupId,
  if (item.reverted) 'reverted': true,
};

ChatMessage _messageFromJson(Map<String, dynamic> json) => ChatMessage(
  id: json['id'] as String,
  role: MessageRole.values.byName(json['role'] as String),
  content: json['content'] as String,
  createdAt: DateTime.parse(json['createdAt'] as String),
  toolCalls: ((json['toolCalls'] as List<dynamic>?) ?? const [])
      .map((item) => _toolCallFromJson(item as Map<String, dynamic>))
      .toList(),
  attachments: ((json['attachments'] as List<dynamic>?) ?? const [])
      .map((item) => _attachmentFromJson(item as Map<String, dynamic>))
      .toList(),
  usage: json['usage'] != null
      ? _usageFromJson(json['usage'] as Map<String, dynamic>)
      : null,
  citations: ((json['citations'] as List<dynamic>?) ?? const [])
      .map((item) => CitationItem.fromJson(item as Map<String, dynamic>))
      .toList(),
  activatedSkills: ((json['activatedSkills'] as List<dynamic>?) ?? const [])
      .map((e) => e as String)
      .toList(),
  planSteps: ((json['planSteps'] as List<dynamic>?) ?? const [])
      .map((item) => PlanStep.fromJson(item as Map<String, dynamic>))
      .toList(),
  thinkingContent: json['thinkingContent'] as String?,
  relatedImages: ((json['relatedImages'] as List<dynamic>?) ?? const [])
      .map((item) => RelatedImageItem.fromJson(item as Map<String, dynamic>))
      .toList(),
  relatedVideos: ((json['relatedVideos'] as List<dynamic>?) ?? const [])
      .map((item) => RelatedVideoItem.fromJson(item as Map<String, dynamic>))
      .toList(),
  generatedImages: ((json['generatedImages'] as List<dynamic>?) ?? const [])
      .map((item) => GeneratedImageItem.fromJson(item as Map<String, dynamic>))
      .toList(),
  autoApprovals: ((json['autoApprovals'] as List<dynamic>?) ?? const [])
      .map((item) => AutoApprovalItem.fromJson(item as Map<String, dynamic>))
      .toList(),
  workflowSteps: ((json['workflowSteps'] as List<dynamic>?) ?? const [])
      .map((item) => WorkflowStep.fromJson(item as Map<String, dynamic>))
      .toList(),
  totalDurationMs: (json['totalDurationMs'] as num?)?.toInt(),
  isSupplement: json['isSupplement'] as bool? ?? false,
  supplementId: json['supplementId'] as String?,
  supplementMode: json['supplementMode'] as String?,
  supplementAcknowledged: json['supplementAcknowledged'] as bool? ?? false,
  supplementAutoSent: json['supplementAutoSent'] as bool? ?? false,
);

UsageInfo _usageFromJson(Map<String, dynamic> json) => UsageInfo(
  totalTokens: (json['totalTokens'] as num?)?.toInt() ?? 0,
  requestTokens: (json['requestTokens'] as num?)?.toInt() ?? 0,
  responseTokens: (json['responseTokens'] as num?)?.toInt() ?? 0,
  contextWindow: (json['contextWindow'] as num?)?.toInt(),
  lastRequestInputTokens: (json['lastRequestInputTokens'] as num?)?.toInt(),
  thinkingTokens: (json['thinkingTokens'] as num?)?.toInt(),
);

ToolCallItem _toolCallFromJson(Map<String, dynamic> json) => ToolCallItem(
  toolCallId: json['toolCallId'] as String,
  toolName: json['toolName'] as String,
  args: json['args'] as String,
  result: json['result'] as String?,
  textOffset: (json['textOffset'] as int?) ?? 0,
  backupId: json['backupId'] as String?,
  reverted: json['reverted'] as bool? ?? false,
);

/// Attachment metadata serialization — bytes are intentionally excluded.
Map<String, dynamic> _attachmentToJson(ChatAttachment a) => {
  'id': a.id,
  'type': a.type.name,
  'filePath': a.filePath,
  'mimeType': a.mimeType,
  'fileSize': a.fileSize,
  'fileName': a.fileName,
};

ChatAttachment _attachmentFromJson(Map<String, dynamic> json) => ChatAttachment(
  id: json['id'] as String,
  type: AttachmentType.values.byName(json['type'] as String),
  filePath: json['filePath'] as String,
  mimeType: json['mimeType'] as String,
  fileSize: json['fileSize'] as int,
  fileName: json['fileName'] as String?,
  // bytes intentionally not persisted
);

// ---------------------------------------------------------------------------
// Repository
// ---------------------------------------------------------------------------

const _kConversationsKey = 'conversations_v1';

class ConversationRepository {
  ConversationRepository(this._prefs);

  final SharedPreferences _prefs;
  List<Conversation>? _cache;

  List<Conversation> loadAll() {
    if (_cache != null) return _cache!;
    final raw = _prefs.getString(_kConversationsKey);
    if (raw == null) {
      _cache = [];
      return _cache!;
    }
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      _cache =
          list
              .map((e) => Conversation.fromJson(e as Map<String, dynamic>))
              .toList()
            ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return _cache!;
    } catch (_) {
      _cache = [];
      return _cache!;
    }
  }

  Future<void> save(Conversation conversation) async {
    final all = List<Conversation>.of(loadAll());
    final index = all.indexWhere((c) => c.id == conversation.id);
    if (index >= 0) {
      all[index] = conversation;
    } else {
      all.insert(0, conversation);
    }
    all.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    // Keep only the 50 most recently updated conversations to bound
    // SharedPreferences JSON size (large tool outputs accumulate quickly).
    final capped = all.length > 50 ? all.sublist(0, 50) : all;
    _cache = capped;
    await _persist(capped);
  }

  Future<void> delete(String conversationId) async {
    final all = List<Conversation>.of(loadAll())
      ..removeWhere((c) => c.id == conversationId);
    _cache = all;
    await _persist(all);
  }

  Future<void> _persist(List<Conversation> conversations) async {
    await _prefs.setString(
      _kConversationsKey,
      jsonEncode(conversations.map((c) => c.toJson()).toList()),
    );
  }
}

// ---------------------------------------------------------------------------
// Providers
// ---------------------------------------------------------------------------

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError(
    'Override sharedPreferencesProvider in ProviderScope',
  );
});

final conversationRepositoryProvider = Provider<ConversationRepository>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return ConversationRepository(prefs);
});
