import 'package:chat_agent/features/chat/data/conversation_repository.dart';
import 'package:chat_agent/features/chat/domain/chat_message.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test(
    'conversation repository persists auto-approval audit records',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repository = ConversationRepository(prefs);
      final now = DateTime.utc(2026, 5, 9, 10);

      await repository.save(
        Conversation(
          id: 'thread-auto-approval',
          title: 'Auto approval audit',
          createdAt: now,
          updatedAt: now,
          messages: [
            ChatMessage(
              id: 'assistant-1',
              role: MessageRole.assistant,
              content: 'Done',
              createdAt: now,
              autoApprovals: const [
                AutoApprovalItem(
                  toolName: 'desktop__write_file',
                  decision: 'APPROVED',
                  source: 'llm',
                  reasoning: 'Workspace-local write.',
                  mode: 'permissive',
                  confidence: 0.9,
                  riskLevel: 'medium',
                  description: 'Write report',
                  ts: 1714000000,
                ),
              ],
            ),
          ],
        ),
      );

      final restored = ConversationRepository(prefs).loadAll().single;
      final message = restored.messages.single;

      expect(message.autoApprovals, hasLength(1));
      expect(message.autoApprovals.single.toolName, 'desktop__write_file');
      expect(message.autoApprovals.single.decision, 'APPROVED');
      expect(message.autoApprovals.single.reasoning, 'Workspace-local write.');
    },
  );
}
