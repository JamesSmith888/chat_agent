import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:chat_agent/core/responsive/breakpoints.dart';
import 'package:chat_agent/features/chat/data/conversation_repository.dart';
import 'package:chat_agent/features/chat/domain/chat_message.dart';
import 'package:chat_agent/features/chat/presentation/widgets/conversation_sidebar.dart';
import 'package:chat_agent/l10n/app_localizations.dart';

void main() {
  Conversation conversation(String id, String title, Duration age) {
    final updatedAt = DateTime.now().subtract(age);
    return Conversation(
      id: id,
      title: title,
      messages: const <ChatMessage>[],
      createdAt: updatedAt.subtract(const Duration(minutes: 5)),
      updatedAt: updatedAt,
    );
  }

  Future<void> pumpSidebar(
    WidgetTester tester, {
    required List<Conversation> conversations,
    String? activeId,
    bool isPanel = true,
    int unreadCount = 0,
    VoidCallback? onNewConversation,
    ValueChanged<Conversation>? onSelect,
    ValueChanged<String>? onDelete,
    VoidCallback? onInboxTap,
    VoidCallback? onSettingsTap,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('zh'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('zh'), Locale('en')],
        home: Scaffold(
          body: SizedBox(
            width: 800,
            height: 600,
            child: Builder(
              builder: (context) {
                final l10n = AppLocalizations.of(context)!;
                return ConversationSidebar(
                  conversations: conversations,
                  activeId: activeId,
                  unreadCount: unreadCount,
                  l10n: l10n,
                  isPanel: isPanel,
                  onNewConversation: onNewConversation ?? () {},
                  onSelect: onSelect ?? (_) {},
                  onDelete: onDelete ?? (_) {},
                  onInboxTap: onInboxTap ?? () {},
                  onSettingsTap: onSettingsTap ?? () {},
                );
              },
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('panel sidebar uses the shared width token and exposes actions', (
    tester,
  ) async {
    final conversations = [
      conversation('active', '正在使用的会话', const Duration(minutes: 1)),
      conversation('older', '稍早的一条历史对话', const Duration(hours: 2)),
    ];
    var newConversationCount = 0;
    Conversation? selected;
    var inboxTapped = false;
    var settingsTapped = false;

    await pumpSidebar(
      tester,
      conversations: conversations,
      activeId: 'active',
      unreadCount: 7,
      onNewConversation: () => newConversationCount++,
      onSelect: (conversation) => selected = conversation,
      onInboxTap: () => inboxTapped = true,
      onSettingsTap: () => settingsTapped = true,
    );

    expect(find.byType(Drawer), findsNothing);
    expect(
      find.byWidgetPredicate(
        (widget) => widget is SizedBox && widget.width == kSidebarWidth,
      ),
      findsOneWidget,
    );
    expect(find.text('历史对话'), findsOneWidget);
    expect(find.text('7'), findsOneWidget);

    await tester.tap(find.text('稍早的一条历史对话'));
    expect(selected?.id, 'older');

    await tester.tap(find.widgetWithText(FilledButton, '新对话'));
    expect(newConversationCount, 1);

    await tester.tap(find.byTooltip('消息收件箱'));
    expect(inboxTapped, isTrue);

    await tester.tap(find.byTooltip('设置'));
    expect(settingsTapped, isTrue);
  });

  testWidgets('drawer mode shows an actionable empty state', (tester) async {
    var newConversationCount = 0;

    await pumpSidebar(
      tester,
      conversations: const [],
      isPanel: false,
      onNewConversation: () => newConversationCount++,
    );

    expect(find.byType(Drawer), findsOneWidget);
    expect(find.text('暂无历史对话'), findsOneWidget);

    await tester.tap(find.widgetWithText(OutlinedButton, '新对话'));
    expect(newConversationCount, 1);
  });

  testWidgets('delete gesture asks for confirmation before deleting', (
    tester,
  ) async {
    final conversations = [
      conversation('delete-me', '准备删除的会话', const Duration(minutes: 2)),
    ];
    String? deletedId;

    await pumpSidebar(
      tester,
      conversations: conversations,
      onDelete: (id) => deletedId = id,
    );

    await tester.drag(
      find.byKey(const ValueKey('conversation-sidebar-delete-me')),
      const Offset(-500, 0),
    );
    await tester.pumpAndSettle();

    expect(find.text('确认删除这条对话？'), findsOneWidget);

    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(deletedId, isNull);

    await tester.drag(
      find.byKey(const ValueKey('conversation-sidebar-delete-me')),
      const Offset(-500, 0),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('删除'));
    await tester.pumpAndSettle();

    expect(deletedId, 'delete-me');
  });
}
