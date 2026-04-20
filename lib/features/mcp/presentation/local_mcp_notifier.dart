import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../features/chat/data/conversation_repository.dart'
    show sharedPreferencesProvider;
import '../data/local_mcp_storage.dart';
import '../domain/local_mcp_server_config.dart';
import '../../../core/services/local_mcp_manager.dart';

// ---------------------------------------------------------------------------
// State
// ---------------------------------------------------------------------------

class LocalMcpState {
  const LocalMcpState({
    required this.servers,
    required this.statuses,
  });

  /// All saved server configurations.
  final List<LocalMcpServerConfig> servers;

  /// Current runtime status keyed by [LocalMcpServerConfig.id].
  final Map<String, LocalMcpServerStatus> statuses;

  LocalMcpState copyWith({
    List<LocalMcpServerConfig>? servers,
    Map<String, LocalMcpServerStatus>? statuses,
  }) =>
      LocalMcpState(
        servers: servers ?? this.servers,
        statuses: statuses ?? this.statuses,
      );
}

// ---------------------------------------------------------------------------
// Notifier
// ---------------------------------------------------------------------------

class LocalMcpNotifier extends StateNotifier<LocalMcpState> {
  LocalMcpNotifier(this._storage, this._manager)
      : super(const LocalMcpState(servers: [], statuses: {})) {
    _load();
    _sub = _manager.onChanged.listen((_) => _syncStatuses());
  }

  final LocalMcpStorage _storage;
  final LocalMcpManager _manager;
  StreamSubscription<void>? _sub;

  void _load() {
    final servers = _storage.loadAll();
    state = LocalMcpState(servers: servers, statuses: _buildStatuses(servers));
  }

  void _syncStatuses() {
    final statuses = _buildStatuses(state.servers);
    state = state.copyWith(statuses: statuses);
  }

  Map<String, LocalMcpServerStatus> _buildStatuses(List<LocalMcpServerConfig> servers) =>
      {for (final s in servers) s.id: _manager.getServerStatus(s.id)};

  // ---------------------------------------------------------------------------
  // CRUD
  // ---------------------------------------------------------------------------

  Future<void> add(LocalMcpServerConfig config) async {
    await _storage.save(config);
    _load();
  }

  Future<void> update(LocalMcpServerConfig config) async {
    await _storage.update(config);
    _load();
  }

  Future<void> delete(String id) async {
    await _manager.stopServer(id).catchError((_) {});
    await _storage.delete(id);
    _load();
  }

  Future<void> setEnabled(String id, {required bool enabled}) async {
    await _storage.setEnabled(id, enabled: enabled);
    if (!enabled) {
      await _manager.stopServer(id).catchError((_) {});
    }
    _load();
  }

  // ---------------------------------------------------------------------------
  // Runtime
  // ---------------------------------------------------------------------------

  Future<void> start(String id) => _manager.startServer(id);

  Future<void> stop(String id) => _manager.stopServer(id);

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}

// ---------------------------------------------------------------------------
// Providers
// ---------------------------------------------------------------------------

final _localMcpStorageProvider = Provider<LocalMcpStorage>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return LocalMcpStorage(prefs);
});

/// Shared singleton [LocalMcpManager].  Disposed when the container is torn
/// down (app shutdown).
final localMcpManagerProvider = Provider<LocalMcpManager>((ref) {
  final storage = ref.watch(_localMcpStorageProvider);
  final manager = LocalMcpManager(storage);
  ref.onDispose(manager.dispose);
  return manager;
});

final localMcpNotifierProvider =
    StateNotifierProvider<LocalMcpNotifier, LocalMcpState>((ref) {
  final storage = ref.watch(_localMcpStorageProvider);
  final manager = ref.watch(localMcpManagerProvider);
  return LocalMcpNotifier(storage, manager);
});
