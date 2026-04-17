import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import '../../../../core/theme/app_markdown_style.dart';
import '../../legal_content.dart';

/// A full-screen scrollable page that renders legal text (Privacy Policy or
/// Terms of Service) in Markdown.  The correct language is selected
/// automatically based on the current app locale.
class LegalPage extends StatelessWidget {
  const LegalPage.privacyPolicy({super.key}) : _type = _LegalType.privacy;
  const LegalPage.termsOfService({super.key}) : _type = _LegalType.terms;

  final _LegalType _type;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode;
    final isZh = locale == 'zh';

    final String title;
    final String content;

    switch (_type) {
      case _LegalType.privacy:
        title = isZh ? '隐私政策' : 'Privacy Policy';
        content = isZh
            ? LegalContent.privacyPolicyZh
            : LegalContent.privacyPolicyEn;
      case _LegalType.terms:
        title = isZh ? '服务条款' : 'Terms of Service';
        content = isZh
            ? LegalContent.termsOfServiceZh
            : LegalContent.termsOfServiceEn;
    }

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Markdown(
        data: content,
        selectable: true,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        styleSheet: buildAppMarkdownStyleSheet(context),
      ),
    );
  }
}

enum _LegalType { privacy, terms }
