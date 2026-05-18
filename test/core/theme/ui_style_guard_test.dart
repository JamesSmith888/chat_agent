import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('chat page uses shared desktop platform helper', () {
    final source = File(
      'lib/features/chat/presentation/pages/chat_page.dart',
    ).readAsStringSync();

    expect(source, isNot(contains('kIsWeb || Platform.isMacOS')));
    expect(
      source,
      isNot(
        contains('Platform.isMacOS || Platform.isWindows || Platform.isLinux'),
      ),
    );
  });

  test('settings pages use notification helper terminology', () {
    final settingsPages = [
      File('lib/features/skills/presentation/pages/skill_settings_page.dart'),
      File('lib/features/mcp/presentation/pages/mcp_settings_page.dart'),
    ];

    for (final file in settingsPages) {
      final source = file.readAsStringSync();
      expect(source, isNot(contains('_showSnackBar')));
      expect(source, contains('_showNotification'));
      expect(source, isNot(contains('ScaffoldMessenger.of(')));
      expect(source, isNot(contains('SnackBar(')));
    }
  });
}
