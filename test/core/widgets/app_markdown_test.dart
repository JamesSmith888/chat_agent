import 'package:chat_agent/core/widgets/app_markdown.dart';
import 'package:chat_agent/core/widgets/code_block_widget.dart';
import 'package:chat_agent/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pumpMarkdown(WidgetTester tester, String markdown) async {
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
            child: AppMarkdown(data: markdown),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('renders headings and body text', (tester) async {
    await pumpMarkdown(tester, '# 标题\n\n这是一段 **Markdown** 内容。');

    expect(find.text('标题'), findsOneWidget);
    expect(find.textContaining('这是一段'), findsWidgets);
  });

  testWidgets('renders fenced code through the shared code block widget', (
    tester,
  ) async {
    await pumpMarkdown(tester, '```dart\nvoid main() {}\n```');

    expect(find.byType(CodeBlockWidget), findsOneWidget);
    expect(find.text('dart'), findsOneWidget);
  });
}
