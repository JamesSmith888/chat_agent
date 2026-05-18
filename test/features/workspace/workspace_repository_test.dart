// Unit tests for WorkspaceRepository (Phase 1 backbone).
//
// Validates the sandbox red lines that mirror DesktopToolExecutor:
//   - Names enforced (≤64 chars, non-empty, dedup)
//   - Root paths capped at 8 + dedup + system-dir blacklist
//   - Index ↔ entry persistence is consistent

import 'dart:io';

import 'package:chat_agent/features/workspace/data/workspace_repository.dart';
import 'package:chat_agent/features/workspace/domain/workspace.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // In-memory fake storage that satisfies the surface used by
  // WorkspaceRepository (read/write/delete + readAll).
  late Map<String, String> store;

  setUp(() {
    store = <String, String>{};
    FlutterSecureStorage.setMockInitialValues(store);
  });

  WorkspaceRepository newRepo() =>
      WorkspaceRepository(const FlutterSecureStorage());

  group('WorkspaceRepository', () {
    test('Workspace request payload includes compact project context', () {
      final now = DateTime.utc(2026, 5, 14);
      final workspace = Workspace(
        id: 'ws-1',
        name: 'developer workspace',
        projectContext: const {
          'git': {'branch': 'main'},
          'build_system': {'type': 'flutter'},
        },
        createdAt: now,
        updatedAt: now,
      );

      final payload = workspace.toRequestPayload();

      expect(payload['project_context'], workspace.projectContext);
      expect(payload.containsKey('projectContext'), isFalse);
    });

    test('create + listAll round-trips a workspace', () async {
      final repo = newRepo();
      final created = await repo.create(
        name: 'project-a',
        description: 'demo',
        rootPaths: const [],
        notes: '',
      );
      expect(created.id.length, greaterThan(8));
      expect(created.name, 'project-a');

      final list = await repo.listAll();
      expect(list, hasLength(1));
      expect(list.first.id, created.id);
    });

    test('create rejects empty name', () async {
      final repo = newRepo();
      expect(
        () => repo.create(name: '   ', rootPaths: const []),
        throwsA(
          isA<WorkspaceValidationError>().having(
            (e) => e.code,
            'code',
            WorkspaceValidationCode.emptyName,
          ),
        ),
      );
    });

    test('create rejects name > 64 chars', () async {
      final repo = newRepo();
      final tooLong = 'x' * 65;
      expect(
        () => repo.create(name: tooLong, rootPaths: const []),
        throwsA(
          isA<WorkspaceValidationError>().having(
            (e) => e.code,
            'code',
            WorkspaceValidationCode.nameTooLong,
          ),
        ),
      );
    });

    test('create rejects duplicate name', () async {
      final repo = newRepo();
      await repo.create(name: 'Alpha', rootPaths: const []);
      expect(
        () => repo.create(name: 'Alpha', rootPaths: const []),
        throwsA(
          isA<WorkspaceValidationError>().having(
            (e) => e.code,
            'code',
            WorkspaceValidationCode.duplicateName,
          ),
        ),
      );
    });

    test('create rejects > 8 root paths', () async {
      final repo = newRepo();
      final tmp = Directory.systemTemp.createTempSync('ws_roots_').path;
      final roots = List.generate(9, (i) => '$tmp/r$i');
      expect(
        () => repo.create(name: 'too-many', rootPaths: roots),
        throwsA(
          isA<WorkspaceValidationError>().having(
            (e) => e.code,
            'code',
            WorkspaceValidationCode.tooManyRoots,
          ),
        ),
      );
    });

    test('create rejects system-dir paths', () async {
      final repo = newRepo();
      // /etc is in the macOS/Linux blacklist mirrored from
      // DesktopToolExecutor._systemDirPrefixes.
      final blocked = Platform.isWindows ? r'C:\Windows\System32' : '/etc';
      expect(
        () => repo.create(name: 'bad', rootPaths: [blocked]),
        throwsA(
          isA<WorkspaceValidationError>().having(
            (e) => e.code,
            'code',
            WorkspaceValidationCode.systemPathBlocked,
          ),
        ),
      );
    });

    test('update on missing id throws notFound', () async {
      final repo = newRepo();
      expect(
        () => repo.update(
          Workspace(
            id: 'does-not-exist',
            name: 'x',
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
        ),
        throwsA(
          isA<WorkspaceValidationError>().having(
            (e) => e.code,
            'code',
            WorkspaceValidationCode.notFound,
          ),
        ),
      );
    });

    test('delete removes workspace + index entry', () async {
      final repo = newRepo();
      final w = await repo.create(name: 'todelete', rootPaths: const []);
      await repo.delete(w.id);
      final list = await repo.listAll();
      expect(list, isEmpty);
    });

    test('lastUsedId is cleared when active workspace deleted', () async {
      final repo = newRepo();
      final w = await repo.create(name: 'pin', rootPaths: const []);
      await repo.setLastUsedId(w.id);
      expect(await repo.getLastUsedId(), w.id);
      await repo.delete(w.id);
      expect(await repo.getLastUsedId(), isNull);
    });
  });
}
