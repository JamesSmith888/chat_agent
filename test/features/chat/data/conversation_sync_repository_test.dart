import 'dart:async';
import 'dart:typed_data';

import 'package:chat_agent/features/chat/data/conversation_repository.dart';
import 'package:chat_agent/features/chat/data/conversation_sync_repository.dart';
import 'package:chat_agent/features/chat/domain/chat_message.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _CaptureAdapter implements HttpClientAdapter {
  final requests = <Map<String, dynamic>>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add({'path': options.path, 'data': options.data});
    return ResponseBody.fromString(
      '{"success":true,"data":{}}',
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test('syncConversation includes all supplement metadata fields', () async {
    final adapter = _CaptureAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'https://service.test'))
      ..httpClientAdapter = adapter;
    final repository = ConversationSyncRepository(dio);
    final now = DateTime.utc(2026, 5, 7, 12);
    final conversation = Conversation(
      id: 'thread-1',
      title: 'Supplement sync',
      createdAt: now,
      updatedAt: now,
      messages: [
        ChatMessage(
          id: 'msg-1',
          role: MessageRole.user,
          content: '补充一句约束',
          createdAt: now,
          isSupplement: true,
          supplementId: 'sup-1',
          supplementMode: 'steer',
          supplementAcknowledged: true,
          supplementAutoSent: true,
        ),
      ],
    );

    await repository.syncConversation(conversation);

    expect(adapter.requests, hasLength(1));
    final data = adapter.requests.single['data'] as Map<String, dynamic>;
    final messages = data['messages'] as List<dynamic>;
    final metadata =
        (messages.single as Map<String, dynamic>)['metadata']
            as Map<String, dynamic>;
    expect(metadata['isSupplement'], isTrue);
    expect(metadata['supplementId'], 'sup-1');
    expect(metadata['supplementMode'], 'steer');
    expect(metadata['supplementAcknowledged'], isTrue);
    expect(metadata['supplementAutoSent'], isTrue);
  });

  test(
    'syncConversation omits supplement metadata for regular messages',
    () async {
      final adapter = _CaptureAdapter();
      final dio = Dio(BaseOptions(baseUrl: 'https://service.test'))
        ..httpClientAdapter = adapter;
      final repository = ConversationSyncRepository(dio);
      final now = DateTime.utc(2026, 5, 7, 12);
      final conversation = Conversation(
        id: 'thread-2',
        title: 'Regular sync',
        createdAt: now,
        updatedAt: now,
        messages: [
          ChatMessage(
            id: 'msg-2',
            role: MessageRole.user,
            content: '普通消息',
            createdAt: now,
          ),
        ],
      );

      await repository.syncConversation(conversation);

      final data = adapter.requests.single['data'] as Map<String, dynamic>;
      final messages = data['messages'] as List<dynamic>;
      final metadata =
          (messages.single as Map<String, dynamic>)['metadata']
              as Map<String, dynamic>;
      expect(metadata.containsKey('isSupplement'), isFalse);
      expect(metadata.containsKey('supplementId'), isFalse);
      expect(metadata.containsKey('supplementMode'), isFalse);
      expect(metadata.containsKey('supplementAcknowledged'), isFalse);
      expect(metadata.containsKey('supplementAutoSent'), isFalse);
    },
  );

  test('syncConversation sends archive metadata as top-level fields', () async {
    final adapter = _CaptureAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'https://service.test'))
      ..httpClientAdapter = adapter;
    final repository = ConversationSyncRepository(dio);
    final now = DateTime.utc(2026, 5, 8, 9);
    final conversation = Conversation(
      id: 'thread-3',
      title: 'Structured archive sync',
      createdAt: now,
      updatedAt: now,
      messages: [
        ChatMessage(
          id: 'msg-3',
          role: MessageRole.assistant,
          content: '带引用和计划的回复',
          createdAt: now,
          citations: const [
            CitationItem(
              title: 'Source',
              url: 'https://example.test/source',
              snippet: 'Useful source',
            ),
          ],
          usage: const UsageInfo(
            totalTokens: 120,
            requestTokens: 80,
            responseTokens: 40,
            contextWindow: 128000,
          ),
          planSteps: const [
            PlanStep(
              id: 's1',
              title: 'Research',
              description: 'Find sources',
              status: PlanStepStatus.done,
              result: 'done',
            ),
          ],
        ),
      ],
    );

    await repository.syncConversation(conversation);

    final data = adapter.requests.single['data'] as Map<String, dynamic>;
    final message =
        (data['messages'] as List<dynamic>).single as Map<String, dynamic>;
    final metadata = message['metadata'] as Map<String, dynamic>;
    expect(metadata, isEmpty);
    expect(message['citations'], isA<List<dynamic>>());
    expect(
      (message['citations'] as List<dynamic>).single['url'],
      'https://example.test/source',
    );
    expect(message['usageMetadata']['totalTokens'], 120);
    expect(message['usageMetadata']['contextWindow'], 128000);
    expect(message['planMetadata']['totalSteps'], 1);
    expect(
      (message['planMetadata']['planSteps'] as List<dynamic>).single['title'],
      'Research',
    );
  });
}
