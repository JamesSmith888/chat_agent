import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/dio_client.dart' show secureStorageProvider;
import '../../../core/services/desktop_tool_executor.dart';
import '../data/workspace_repository.dart';
import '../domain/workspace.dart';

/// DI provider for the singleton [WorkspaceRepository].
final workspaceRepositoryProvider = Provider<WorkspaceRepository>((ref) {
  return WorkspaceRepository(ref.read(secureStorageProvider));
});

/// Riverpod state for the user's saved workspaces.
@immutable
class WorkspaceState {
  const WorkspaceState({
    this.workspaces = const <Workspace>[],
    this.activeId,
    this.loading = false,
    this.error,
  });

  /// All workspaces, in insertion order.
  final List<Workspace> workspaces;

  /// ID of the workspace currently bound to the active conversation
  /// (`null` when no workspace is active or no conversation is open).
  final String? activeId;

  final bool loading;
  final String? error;

  Workspace? get active {
    if (activeId == null) return null;
    for (final w in workspaces) {
      if (w.id == activeId) return w;
    }
    return null;
  }

  WorkspaceState copyWith({
    List<Workspace>? workspaces,
    Object? activeId = _sentinel,
    bool? loading,
    Object? error = _sentinel,
  }) {
    return WorkspaceState(
      workspaces: workspaces ?? this.workspaces,
      activeId: identical(activeId, _sentinel) ? this.activeId : activeId as String?,
      loading: loading ?? this.loading,
      error: identical(error, _sentinel) ? this.error : error as String?,
    );
  }

  static const _sentinel = Object();
}

class WorkspaceNotifier extends StateNotifier<WorkspaceState> {
  WorkspaceNotifier(this._ref) : super(const WorkspaceState(loading: true)) {
    _refresh();
  }

  final Ref _ref;

  WorkspaceRepository get _repo => _ref.read(workspaceRepositoryProvider);

  Future<void> _refresh() async {
    state = state.copyWith(loading: true, error: null);
    try {
      final all = await _repo.listAll();
      state = state.copyWith(workspaces: all, loading: false, error: null);
    } on Object catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
    }
  }

  Future<void> reload() => _refresh();

  /// Create a new workspace.  Throws [WorkspaceValidationError] on
  /// duplicate name / blocked path / cap violation.
  Future<Workspace> create({
    required String name,
    String description = '',
    List<String> rootPaths = const <String>[],
    String imageSourcePath = '',
    String outputPath = '',
    String notes = '',
    List<String> preferredSkills = const <String>[],
    String preferredModelProvider = '',
    String preferredModel = '',
    WorkspacePlatformKind platformKind = WorkspacePlatformKind.pc,
    WorkspaceStorageKind storageKind = WorkspaceStorageKind.local,
  }) async {
    final ws = await _repo.create(
      name: name,
      description: description,
      rootPaths: rootPaths,
      imageSourcePath: imageSourcePath,
      outputPath: outputPath,
      notes: notes,
      preferredSkills: preferredSkills,
      preferredModelProvider: preferredModelProvider,
      preferredModel: preferredModel,
      platformKind: platformKind,
      storageKind: storageKind,
    );
    state = state.copyWith(workspaces: [...state.workspaces, ws]);
    return ws;
  }

  Future<Workspace> update(Workspace next) async {
    final updated = await _repo.update(next);
    state = state.copyWith(
      workspaces: state.workspaces
          .map((w) => w.id == updated.id ? updated : w)
          .toList(growable: false),
    );
    return updated;
  }

  Future<void> delete(String id) async {
    await _repo.delete(id);
    state = state.copyWith(
      workspaces: state.workspaces.where((w) => w.id != id).toList(),
      activeId: state.activeId == id ? null : state.activeId,
    );
    if (state.activeId == null) {
      DesktopToolExecutor.setWorkspaceRoots(const <String>[]);
    }
  }

  /// Bind [workspaceId] (or `null` to clear) as the workspace for the
  /// active conversation.  This:
  ///
  /// 1. Updates [WorkspaceState.activeId] so the chat header shows the badge.
  /// 2. Pushes the workspace's `rootPaths` into [DesktopToolExecutor] so
  ///    desktop tool calls executed during this conversation can reach
  ///    the user-granted directories.
  /// 3. Touches the workspace's `lastUsedAt` field so the picker can
  ///    surface recently used items first.
  ///
  /// Caller (typically `ChatNotifier`) is responsible for re-invoking
  /// this when switching between conversations or clearing on logout.
  Future<void> setActive(String? workspaceId) async {
    if (workspaceId == null) {
      DesktopToolExecutor.setWorkspaceRoots(const <String>[]);
      state = state.copyWith(activeId: null);
      return;
    }
    final ws = await _repo.touchLastUsed(workspaceId);
    if (ws == null) {
      DesktopToolExecutor.setWorkspaceRoots(const <String>[]);
      state = state.copyWith(activeId: null);
      return;
    }
    DesktopToolExecutor.setWorkspaceRoots(ws.rootPaths);
    state = state.copyWith(
      activeId: ws.id,
      workspaces: state.workspaces
          .map((w) => w.id == ws.id ? ws : w)
          .toList(growable: false),
    );
  }
}

final workspaceNotifierProvider =
    StateNotifierProvider<WorkspaceNotifier, WorkspaceState>((ref) {
  return WorkspaceNotifier(ref);
});
