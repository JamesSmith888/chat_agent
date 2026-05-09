import 'package:flutter_test/flutter_test.dart';

import 'package:chat_agent/features/chat/data/chat_repository.dart';

void main() {
  group('parseChatStreamEvent', () {
    test('parses client tool dispatch events', () {
      final silent = parseChatStreamEvent({
        'type': 'silent_tool_call',
        'tool_call_id': 'call-1',
        'tool_name': 'desktop__save_generated_image',
        'args': '{"path":"/tmp/a.png"}',
      });

      expect(silent, isA<SilentToolCallEvent>());
      final event = silent as SilentToolCallEvent;
      expect(event.toolCallId, 'call-1');
      expect(event.toolName, 'desktop__save_generated_image');
      expect(event.args, '{"path":"/tmp/a.png"}');
    });

    test('parses sub-agent progress events', () {
      final parsed = parseChatStreamEvent({
        'type': 'subagent_progress',
        'tool_call_id': 'parent-1',
        'phase': 'tool_end',
        'tool': 'web_search',
        'preview': 'agent workspace',
        'iter': 3,
        'elapsed_ms': 4210,
        'ok': true,
        'hits': 8,
      });

      expect(parsed, isA<SubagentProgressEvent>());
      final event = parsed as SubagentProgressEvent;
      expect(event.toolCallId, 'parent-1');
      expect(event.phase, 'tool_end');
      expect(event.tool, 'web_search');
      expect(event.preview, 'agent workspace');
      expect(event.iter, 3);
      expect(event.elapsedMs, 4210);
      expect(event.ok, isTrue);
      expect(event.hits, 8);
    });

    test('parses supplement events', () {
      final ack =
          parseChatStreamEvent({
                'type': 'supplement_acknowledged',
                'supplement_id': 'sup-1',
                'mode': 'steer',
                'injected_at_round': 2,
                'queue_remaining': 1,
              })
              as SupplementAcknowledgedEvent;
      expect(ack.supplementId, 'sup-1');
      expect(ack.mode, 'steer');
      expect(ack.injectedAtRound, 2);
      expect(ack.queueRemaining, 1);

      final followup =
          parseChatStreamEvent({
                'type': 'supplement_followup_queued',
                'supplement_id': 'sup-2',
                'text': 'please continue with this constraint',
              })
              as SupplementFollowupQueuedEvent;
      expect(followup.supplementId, 'sup-2');
      expect(followup.text, 'please continue with this constraint');

      final rejected =
          parseChatStreamEvent({
                'type': 'supplement_rejected',
                'supplement_id': 'sup-3',
                'reason': 'queue_full',
                'message': 'Too many pending supplements',
              })
              as SupplementRejectedEvent;
      expect(rejected.supplementId, 'sup-3');
      expect(rejected.reason, 'queue_full');
      expect(rejected.message, 'Too many pending supplements');
    });

    test('parses generated image events and skips empty urls', () {
      final parsed = parseChatStreamEvent({
        'type': 'generated_image',
        'image_url': 'file:///tmp/generated.png',
        'prompt': 'a precise interface mockup',
        'model': 'image-01',
        'aspect_ratio': '16:9',
        'cached': true,
      });

      expect(parsed, isA<GeneratedImageEvent>());
      final event = parsed as GeneratedImageEvent;
      expect(event.imageUrl, 'file:///tmp/generated.png');
      expect(event.prompt, 'a precise interface mockup');
      expect(event.model, 'image-01');
      expect(event.aspectRatio, '16:9');
      expect(event.cached, isTrue);

      expect(parseChatStreamEvent({'type': 'generated_image'}), isNull);
    });

    test('parses auto-approval audit events', () {
      final parsed = parseChatStreamEvent({
        'type': 'auto_approved',
        'tool_name': 'desktop__write_file',
        'decision': 'APPROVED',
        'source': 'llm',
        'reasoning': 'The target path is inside the workspace.',
        'mode': 'permissive',
        'confidence': 0.92,
        'risk_level': 'medium',
        'description': 'Write a generated report file',
        'ts': 1714000000.0,
      });

      expect(parsed, isA<AutoApprovedEvent>());
      final event = parsed as AutoApprovedEvent;
      expect(event.toolName, 'desktop__write_file');
      expect(event.decision, 'APPROVED');
      expect(event.source, 'llm');
      expect(event.confidence, 0.92);
      expect(event.toItem().riskLevel, 'medium');
    });

    test('parses content filter errors with machine-readable code', () {
      final parsed = parseChatStreamEvent({
        'type': 'error',
        'message': 'Content rejected',
        'code': 'content_filter',
      });

      expect(parsed, isA<ErrorEvent>());
      final event = parsed as ErrorEvent;
      expect(event.message, 'Content rejected');
      expect(event.code, 'content_filter');
    });

    test('parses usage, warning and interrupt events', () {
      final usage =
          parseChatStreamEvent({
                'type': 'usage',
                'total_tokens': 120,
                'request_tokens': 80,
                'response_tokens': 40,
                'context_window': 128000,
              })
              as UsageEvent;
      expect(usage.totalTokens, 120);
      expect(usage.requestTokens, 80);
      expect(usage.responseTokens, 40);
      expect(usage.contextWindow, 128000);

      final warning =
          parseChatStreamEvent({
                'type': 'warning',
                'message': 'Context is getting tight',
              })
              as WarnEvent;
      expect(warning.message, 'Context is getting tight');

      final interrupt =
          parseChatStreamEvent({
                'type': 'interrupt',
                'interrupt_type': 'tool_authorization',
                'tool_name': 'desktop__write_file',
                'description': 'Write file',
                'risk_level': 'medium',
              }, fallbackThreadId: 'thread-fallback')
              as InterruptEvent;
      expect(interrupt.threadId, 'thread-fallback');
      expect(interrupt.toolName, 'desktop__write_file');
      expect(interrupt.riskLevel, 'medium');
    });

    test('returns null for unknown or empty delta events', () {
      expect(parseChatStreamEvent({'type': 'unknown_event'}), isNull);
      expect(parseChatStreamEvent({'type': 'text', 'content': ''}), isNull);
      expect(
        parseChatStreamEvent({'type': 'tool_call_delta', 'args_delta': ''}),
        isNull,
      );
    });
  });
}
