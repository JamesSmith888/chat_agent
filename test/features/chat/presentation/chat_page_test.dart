import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:chat_agent/features/auth/data/auth_repository.dart';
import 'package:chat_agent/features/chat/domain/chat_message.dart';
import 'package:chat_agent/features/chat/presentation/chat_notifier.dart';
import 'package:chat_agent/features/chat/presentation/pages/chat_page.dart';
import 'package:chat_agent/features/subscriptions/presentation/subscription_notifier.dart';
import 'package:chat_agent/l10n/app_localizations.dart';

class FakeChatNotifier extends ChatNotifier {
  static ChatState initialState = const ChatState();
  static String? editedMessageId;
  static String? editedText;
  static String? regeneratedAssistantId;
  static String? sentText;

  static void reset(ChatState state) {
    initialState = state;
    editedMessageId = null;
    editedText = null;
    regeneratedAssistantId = null;
    sentText = null;
  }

  @override
  ChatState build() => initialState;

  @override
  Future<void> sendMessage(
    String text, {
    List<ChatAttachment> attachments = const [],
  }) async {
    sentText = text;
  }

  @override
  Future<void> editUserMessageAndResend({
    required String messageId,
    required String text,
  }) async {
    editedMessageId = messageId;
    editedText = text;
  }

  @override
  Future<void> regenerateAssistantResponse(String assistantMessageId) async {
    regeneratedAssistantId = assistantMessageId;
  }
}

void main() {
  final userMessage = ChatMessage(
    id: 'user-1',
    role: MessageRole.user,
    content: 'Original prompt',
    createdAt: DateTime(2026, 3, 13, 10, 30),
  );
  final assistantMessage = ChatMessage(
    id: 'user-1_response',
    role: MessageRole.assistant,
    content: '**Hello** [Docs](https://example.com)',
    createdAt: DateTime(2026, 3, 13, 10, 31),
  );

  Future<void> pumpChatPage(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          chatProvider.overrideWith(FakeChatNotifier.new),
          authHasTokenProvider.overrideWith((ref) async => true),
          inboxUnreadCountProvider.overrideWithValue(0),
        ],
        child: MaterialApp(
          locale: const Locale('zh'),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('zh'), Locale('en')],
          home: const ChatPage(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  setUp(() {
    FakeChatNotifier.reset(
      ChatState(messages: [userMessage, assistantMessage]),
    );
  });

  testWidgets('user message can enter edit mode and resend', (tester) async {
    await pumpChatPage(tester);

    await tester.longPress(find.text('Original prompt').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('编辑并重发'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('正在编辑消息'), findsOneWidget);
    expect(find.text('Original prompt'), findsWidgets);

    await tester.enterText(find.byType(TextField), 'Updated prompt');
    await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
    await tester.pump();

    expect(FakeChatNotifier.editedMessageId, 'user-1');
    expect(FakeChatNotifier.editedText, 'Updated prompt');
  });

  testWidgets('assistant message supports copy and regenerate actions', (
    tester,
  ) async {
    await pumpChatPage(tester);

    // Open the "more actions" popup (copy options)
    await tester.tap(find.byTooltip('消息操作'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('复制纯文本'), findsOneWidget);
    expect(find.text('复制 Markdown'), findsOneWidget);

    // Dismiss the popup before tapping the regenerate icon button
    await tester.tapAt(Offset.zero);
    await tester.pump();

    // Regenerate is a standalone icon button with its own tooltip
    await tester.tap(find.byTooltip('重新生成'));
    await tester.pump();

    expect(FakeChatNotifier.regeneratedAssistantId, 'user-1_response');
  });
}
