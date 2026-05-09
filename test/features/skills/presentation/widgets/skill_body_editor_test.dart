import 'package:chat_agent/features/skills/presentation/widgets/skill_body_editor.dart';
import 'package:chat_agent/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pumpEditor(
    WidgetTester tester, {
    required TextEditingController controller,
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
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: SkillBodyEditor(controller: controller),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('defaults to source mode and preserves raw text', (tester) async {
    final controller = TextEditingController(text: '# 标题\n\n- 条目');
    addTearDown(controller.dispose);

    await pumpEditor(tester, controller: controller);

    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('原文'), findsOneWidget);
    expect(controller.text, '# 标题\n\n- 条目');
  });

  testWidgets('switches to rendered Markdown preview', (tester) async {
    final controller = TextEditingController(text: '# 技能说明\n\n正文内容');
    addTearDown(controller.dispose);

    await pumpEditor(tester, controller: controller);
    await tester.tap(find.text('预览'));
    await tester.pumpAndSettle();

    expect(find.byType(TextField), findsNothing);
    expect(find.text('技能说明'), findsOneWidget);
    expect(find.textContaining('正文内容'), findsWidgets);
  });

  testWidgets('shows an empty preview placeholder', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await pumpEditor(tester, controller: controller);
    await tester.tap(find.text('预览'));
    await tester.pumpAndSettle();

    expect(find.text('暂无技能指令可预览'), findsOneWidget);
  });
}
