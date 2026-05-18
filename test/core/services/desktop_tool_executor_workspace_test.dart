// Tests for DesktopToolExecutor.setWorkspaceRoots — the runtime
// extension hook that lets the active Agent Workspace whitelist
// extra root paths beyond the built-in defaults.
//
// Constraint #12 red line: the *blacklist* layer (per-call
// _resolveAndValidatePath + _systemDirPrefixes) is the authoritative
// gate; setWorkspaceRoots only manages the whitelist union.

import 'dart:io';

import 'package:chat_agent/core/services/desktop_tool_executor.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    DesktopToolExecutor.setWorkspaceRoots(const <String>[]);
  });

  tearDown(() {
    DesktopToolExecutor.setWorkspaceRoots(const <String>[]);
  });

  group('DesktopToolExecutor.setWorkspaceRoots', () {
    test('empty list yields just the default roots', () {
      DesktopToolExecutor.setWorkspaceRoots(const <String>[]);
      final roots = DesktopToolExecutor.debugCurrentAllowedRoots();
      expect(
        roots,
        isNotEmpty,
        reason: 'default roots like \$HOME/Documents must remain',
      );
    });

    test('valid path is added to the union', () {
      const path = '/tmp/agent-workspace-test-roots';
      DesktopToolExecutor.setWorkspaceRoots(const [path]);
      final roots = DesktopToolExecutor.debugCurrentAllowedRoots();
      expect(roots, contains(path));
    });

    test('clearing removes the workspace contribution', () {
      DesktopToolExecutor.setWorkspaceRoots(const ['/tmp/agent-x']);
      expect(
        DesktopToolExecutor.debugCurrentAllowedRoots(),
        contains('/tmp/agent-x'),
      );
      DesktopToolExecutor.setWorkspaceRoots(const <String>[]);
      expect(
        DesktopToolExecutor.debugCurrentAllowedRoots(),
        isNot(contains('/tmp/agent-x')),
      );
    });

    test('duplicate entries are deduped after canonicalization', () {
      DesktopToolExecutor.setWorkspaceRoots(const [
        '/tmp/agent-y',
        '/tmp/agent-y',
        '/tmp/./agent-y',
      ]);
      final roots = DesktopToolExecutor.debugCurrentAllowedRoots();
      final occurrences = roots.where((r) => r == '/tmp/agent-y').length;
      expect(occurrences, 1);
    });

    test(
      'editFile accepts search/replace edit schema from Python tool',
      () async {
        final dir = Directory(
          '${Directory.current.path}/build/agent_edit_contract_test',
        );
        if (await dir.exists()) {
          await dir.delete(recursive: true);
        }
        await dir.create(recursive: true);
        addTearDown(() async {
          if (await dir.exists()) {
            await dir.delete(recursive: true);
          }
        });
        DesktopToolExecutor.setWorkspaceRoots([dir.path]);
        final file = File('${dir.path}/sample.txt');
        await file.writeAsString('hello world\n');

        final result = await DesktopToolExecutor.editFile({
          'path': file.path,
          'edits': [
            {'search': 'hello world', 'replace': 'hello agent'},
          ],
          'dry_run': false,
        });

        expect(result['ok'], isTrue);
        expect(await file.readAsString(), 'hello agent\n');
      },
    );
  });
}
