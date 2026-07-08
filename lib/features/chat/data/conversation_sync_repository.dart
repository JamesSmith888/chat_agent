import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/dio_client.dart';
import '../domain/chat_message.dart';
import 'conversation_repository.dart';

final conversationSyncRepositoryProvider = Provider<ConversationSyncRepository>(
  (ref) => ConversationSyncRepository(ref.read(dioProvider)),
);

class ConversationSyncRepository {
  ConversationSyncRepository(this._dio);

  static const int _maxMessagesPerRequest = 200;
  static const int _summaryChars = 600;
  static const int _maxContentChars = 65536;
  static const int _maxListItems = 12;
  static const int _maxMetadataChars = 18000;

  final Dio _dio;
  final Map<String, Future<void>> _syncQueues = {};

  Future<void> syncConversation(Conversation conversation) async {
    final previous = _syncQueues[conversation.id] ?? Future<void>.value();
    final current = previous
        .catchError((_) {})
        .then((_) => _syncConversationNow(conversation));
    _syncQueues[conversation.id] = current;
    return current.whenComplete(() {
      if (identical(_syncQueues[conversation.id], current)) {
        _syncQueues.remove(conversation.id);
      }
    });
  }

  Future<void> _syncConversationNow(Conversation conversation) async {
    final messages = conversation.messages
        .where((m) => !m.isStreaming)
        .toList();
    if (messages.isEmpty) return;

    for (
      var start = 0;
      start < messages.length;
      start += _maxMessagesPerRequest
    ) {
      final end = (start + _maxMessagesPerRequest).clamp(0, messages.length);
      final chunk = messages.sublist(start, end);
      await _dio.post<Map<String, dynamic>>(
        '/api/v1/conversations/sync',
        data: {
          'threadId': conversation.id,
          'title': _truncateTo(
            conversation.title.trim(),
            256,
            fallback: 'Untitled',
          ),
          if (conversation.workspaceId != null &&
              conversation.workspaceId!.isNotEmpty)
            'workspaceId': _truncateTo(conversation.workspaceId!.trim(), 128),
          'source': 'chat',
          'messages': chunk.map(_messagePayload).toList(),
        },
      );
    }
  }

  Future<void> syncAll(List<Conversation> conversations) async {
    for (final conversation in conversations) {
      try {
        await syncConversation(conversation);
      } catch (error) {
        debugPrint(
          '[ConversationSync] syncAll failed for ${conversation.id}: ${_describeError(error)}',
        );
      }
    }
  }

  Future<void> deleteConversation(String conversationId) async {
    await _dio.post<Map<String, dynamic>>(
      '/api/v1/conversations/delete',
      data: {'threadId': conversationId},
    );
  }

  Map<String, dynamic> _messagePayload(ChatMessage message) => {
    'clientMessageId': message.id,
    'role': switch (message.role) {
      MessageRole.user => 'user',
      MessageRole.assistant => 'assistant',
    },
    'content': _truncateTo(message.content, _maxContentChars),
    'createdAt': message.createdAt.toUtc().toIso8601String(),
    'metadata': _metadata(message),
    'toolCallsSummary': message.toolCalls
        .take(_maxListItems)
        .map(_toolCallSummary)
        .toList(),
    'generatedImages': message.generatedImages
        .take(_maxListItems)
        .map((image) => image.toJson())
        .toList(),
    if (message.citations.isNotEmpty)
      'citations': message.citations
          .take(_maxListItems)
          .map((citation) => citation.toJson())
          .toList(),
    if (message.usage != null) 'usageMetadata': _usageMetadata(message),
    if (message.planSteps.isNotEmpty) 'planMetadata': _planMetadata(message),
  };

  Map<String, dynamic> _metadata(ChatMessage message) {
    final metadata = <String, dynamic>{
      if (message.isSupplement) 'isSupplement': true,
      if (message.supplementId != null) 'supplementId': message.supplementId,
      if (message.supplementMode != null)
        'supplementMode': message.supplementMode,
      if (message.supplementAcknowledged) 'supplementAcknowledged': true,
      if (message.supplementAutoSent) 'supplementAutoSent': true,
    };
    return _fitMetadata(metadata);
  }

  Map<String, dynamic> _usageMetadata(ChatMessage message) => {
    'totalTokens': message.usage!.totalTokens,
    'requestTokens': message.usage!.requestTokens,
    'responseTokens': message.usage!.responseTokens,
    if (message.usage!.contextWindow != null)
      'contextWindow': message.usage!.contextWindow,
    if (message.usage!.thinkingTokens != null &&
        message.usage!.thinkingTokens! > 0)
      'thinkingTokens': message.usage!.thinkingTokens,
  };

  Map<String, dynamic> _planMetadata(ChatMessage message) => {
    'totalSteps': message.planSteps.length,
    if (message.planSteps.isNotEmpty)
      'status':
          message.planSteps.every((step) => step.status == PlanStepStatus.done)
          ? 'done'
          : message.planSteps.any(
              (step) => step.status == PlanStepStatus.failed,
            )
          ? 'failed'
          : 'active',
    'planSteps': message.planSteps
        .take(_maxListItems)
        .map((step) => step.toJson())
        .toList(),
  };

  Map<String, dynamic> _toolCallSummary(ToolCallItem item) => {
    'toolCallId': item.toolCallId,
    'toolName': item.toolName,
    'argsPreview': _truncate(_redactSensitive(item.args)),
    if (item.result != null)
      'resultSummary': _truncate(_redactSensitive(item.result!)),
  };

  String _redactSensitive(String value) {
    return value.replaceAllMapped(
      RegExp(
        r'(password|passwd|token|api[_-]?key|secret|authorization)(\s*[=:]\s*)([^,}\]\s]+)',
        caseSensitive: false,
      ),
      (match) => '${match.group(1)}${match.group(2)}[REDACTED]',
    );
  }

  String _truncate(String value) {
    final normalised = value.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (normalised.length <= _summaryChars) return normalised;
    return '${normalised.substring(0, _summaryChars)}...';
  }

  Map<String, dynamic> _fitMetadata(Map<String, dynamic> metadata) {
    if (_jsonLength(metadata) <= _maxMetadataChars) return metadata;
    final reduced = Map<String, dynamic>.of(metadata)..remove('planSteps');
    if (_jsonLength(reduced) <= _maxMetadataChars) return reduced;
    reduced.remove('citations');
    if (_jsonLength(reduced) <= _maxMetadataChars) return reduced;
    reduced.remove('activatedSkills');
    return _jsonLength(reduced) <= _maxMetadataChars
        ? reduced
        : <String, dynamic>{};
  }

  int _jsonLength(Object value) {
    try {
      return jsonEncode(value).length;
    } catch (_) {
      return value.toString().length;
    }
  }

  String _truncateTo(String value, int maxChars, {String fallback = ''}) {
    final normalised = value.trim();
    final source = normalised.isEmpty ? fallback : normalised;
    if (source.length <= maxChars) return source;
    return source.substring(0, maxChars);
  }

  String _describeError(Object error) {
    if (error is DioException) {
      final status = error.response?.statusCode;
      final body = error.response?.data;
      return 'status=$status message=${error.message} body=${_truncate(body?.toString() ?? '')}';
    }
    return error.toString();
  }
}
