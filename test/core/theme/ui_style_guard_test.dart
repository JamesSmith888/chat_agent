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
}
