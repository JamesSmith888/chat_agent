import 'dart:io';

import 'package:chat_agent/core/services/desktop_tool_executor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory root;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('skill_pkg_test_');
    DesktopToolExecutor.setWorkspaceRoots([root.resolveSymbolicLinksSync()]);
  });

  tearDown(() async {
    DesktopToolExecutor.setWorkspaceRoots(const <String>[]);
    if (await root.exists()) {
      await root.delete(recursive: true);
    }
  });

  test(
    'packageSkillDirectory includes SKILL.md and bundled text files',
    () async {
      await File(p.join(root.path, 'SKILL.md')).writeAsString('''---
name: pkg-test
description: Package test skill
---
# Body
''');
      await Directory(p.join(root.path, 'scripts')).create();
      await File(
        p.join(root.path, 'scripts', 'hello.py'),
      ).writeAsString('print("hi")');
      await Directory(p.join(root.path, 'references')).create();
      await File(
        p.join(root.path, 'references', 'api.md'),
      ).writeAsString('# API');

      final result = await DesktopToolExecutor.packageSkillDirectory({
        'path': root.path,
        'max_files': 10,
        'max_file_chars': 1000,
        'max_total_chars': 5000,
      });

      expect(result['ok'], isTrue);
      final data = result['data'] as Map<String, dynamic>;
      expect(data['skill_markdown'] as String, contains('name: pkg-test'));
      final files = (data['files'] as List).cast<Map>();
      expect(
        files.map((e) => e['filename']),
        containsAll(['references/api.md', 'scripts/hello.py']),
      );
    },
  );

  test('runSkillScript materializes CLAUDE_SKILL_DIR package', () async {
    final result = await DesktopToolExecutor.runSkillScript({
      'skill_name': 'pkg-test',
      'script_path': 'scripts/echo.py',
      'interpreter': 'python',
      'timeout_seconds': 10,
      'args': ['ok'],
      'files': [
        {'filename': 'SKILL.md', 'content': '# Skill'},
        {
          'filename': 'scripts/echo.py',
          'content':
              'import os, sys\nprint(os.environ["CLAUDE_SKILL_DIR"].endswith("/"))\nprint(sys.argv[1])\n',
        },
      ],
    });

    expect(result['ok'], isTrue);
    expect(result['data'] as String, contains('ok'));
  });
}
