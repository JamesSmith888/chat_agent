import 'dart:convert';
import 'dart:io';

import 'package:chat_agent/core/services/shell_environment.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => ShellEnvironment.resetForTesting());

  group('parseNulDelimited', () {
    test('parses standard NUL-delimited env output', () {
      // HOME=/Users/test\0SHELL=/bin/zsh\0
      final bytes = utf8.encode('HOME=/Users/test\x00SHELL=/bin/zsh\x00');
      final result = ShellEnvironment.parseNulDelimited(bytes);
      expect(result, {'HOME': '/Users/test', 'SHELL': '/bin/zsh'});
    });

    test('handles missing trailing NUL', () {
      // Some shells omit the final NUL byte.
      final bytes = utf8.encode('A=1\x00B=2');
      final result = ShellEnvironment.parseNulDelimited(bytes);
      expect(result, {'A': '1', 'B': '2'});
    });

    test('handles empty value', () {
      final bytes = utf8.encode('EMPTY=\x00X=y\x00');
      final result = ShellEnvironment.parseNulDelimited(bytes);
      expect(result['EMPTY'], '');
      expect(result['X'], 'y');
    });

    test('handles value containing equals sign', () {
      // e.g. LS_COLORS=di=01;34:ln=01;36
      final bytes = utf8.encode('LS_COLORS=di=01;34:ln=01;36\x00');
      final result = ShellEnvironment.parseNulDelimited(bytes);
      expect(result['LS_COLORS'], 'di=01;34:ln=01;36');
    });

    test('handles value containing newlines (multi-line PS1)', () {
      // This is the whole point of using env -0 instead of env.
      final bytes = utf8.encode('PS1=\\n\\\$ \x00HOME=/Users/x\x00');
      final result = ShellEnvironment.parseNulDelimited(bytes);
      expect(result['PS1'], '\\n\\\$ ');
      expect(result['HOME'], '/Users/x');
    });

    test('handles literal newlines in value', () {
      // A real multi-line value: newlines embedded in the value.
      const value = 'line1\nline2\nline3';
      final bytes = utf8.encode('MULTI=$value\x00NEXT=ok\x00');
      final result = ShellEnvironment.parseNulDelimited(bytes);
      expect(result['MULTI'], value);
      expect(result['NEXT'], 'ok');
    });

    test('skips segments without equals sign', () {
      // Malformed segments (no '=') are silently ignored.
      final bytes = utf8.encode('GOOD=yes\x00noseparator\x00OK=1\x00');
      final result = ShellEnvironment.parseNulDelimited(bytes);
      expect(result, {'GOOD': 'yes', 'OK': '1'});
    });

    test('skips segments with equals at position 0 (empty key)', () {
      // '=value' has key '' which eq==0, condition is eq > 0 → skip.
      final bytes = utf8.encode('=nokey\x00A=1\x00');
      final result = ShellEnvironment.parseNulDelimited(bytes);
      expect(result, {'A': '1'});
    });

    test('handles empty input', () {
      final result = ShellEnvironment.parseNulDelimited([]);
      expect(result, isEmpty);
    });

    test('handles single NUL byte', () {
      final result = ShellEnvironment.parseNulDelimited([0]);
      expect(result, isEmpty);
    });

    test('handles consecutive NUL bytes', () {
      final bytes = utf8.encode('A=1\x00\x00B=2\x00');
      final result = ShellEnvironment.parseNulDelimited(bytes);
      expect(result, {'A': '1', 'B': '2'});
    });

    test('last key wins for duplicate keys', () {
      final bytes = utf8.encode('DUP=first\x00DUP=second\x00');
      final result = ShellEnvironment.parseNulDelimited(bytes);
      expect(result['DUP'], 'second');
    });

    test('handles BASH_FUNC_ export entries', () {
      // bash exports functions as BASH_FUNC_foo%%=() { ... }
      // These contain newlines and special chars.
      const funcBody = '() {  echo hello\n}';
      final bytes = utf8.encode('BASH_FUNC_foo%%=$funcBody\x00PATH=/usr/bin\x00');
      final result = ShellEnvironment.parseNulDelimited(bytes);
      expect(result['BASH_FUNC_foo%%'], funcBody);
      expect(result['PATH'], '/usr/bin');
    });
  });

  group('sourceLabel', () {
    test('returns shell_login_env on macOS/Linux, desktop_process_env elsewhere',
        () async {
      final label = await ShellEnvironment.sourceLabel;
      if (Platform.isMacOS || Platform.isLinux) {
        expect(label, 'shell_login_env');
      } else {
        expect(label, 'desktop_process_env');
      }
    });
  });
}
