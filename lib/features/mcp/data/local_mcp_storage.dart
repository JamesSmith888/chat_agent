import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/local_mcp_server_config.dart';

/// Persists [LocalMcpServerConfig] items to [SharedPreferences].
///
/// All data is stored on-device only — configs contain machine-specific
/// executable paths / arguments that must NOT be synced to the Java backend.
class LocalMcpStorage {
  static const _kKey = 'local_mcp_servers';

  final SharedPreferences _prefs;

  const LocalMcpStorage(this._prefs);

  // ---------------------------------------------------------------------------
  // Read
  // ---------------------------------------------------------------------------

  /// Returns all saved server configurations (may be empty).
  List<LocalMcpServerConfig> loadAll() {
    final raw = _prefs.getString(_kKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = json.decode(raw) as List<dynamic>;
      return list
          .map((e) => LocalMcpServerConfig.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  // ---------------------------------------------------------------------------
  // Write
  // ---------------------------------------------------------------------------

  /// Appends [config] to the stored list (replacing if [config.id] already exists).
  Future<void> save(LocalMcpServerConfig config) async {
    final items = loadAll();
    final idx = items.indexWhere((e) => e.id == config.id);
    if (idx >= 0) {
      items[idx] = config;
    } else {
      items.add(config);
    }
    await _persist(items);
  }

  /// Replaces the entry with matching [id].  No-op if not found.
  Future<void> update(LocalMcpServerConfig config) => save(config);

  /// Removes the entry with matching [id].
  Future<void> delete(String id) async {
    final items = loadAll()..removeWhere((e) => e.id == id);
    await _persist(items);
  }

  /// Toggles the [enabled] flag on the entry with matching [id].
  Future<void> setEnabled(String id, {required bool enabled}) async {
    final items = loadAll();
    final idx = items.indexWhere((e) => e.id == id);
    if (idx < 0) return;
    items[idx] = items[idx].copyWith(enabled: enabled);
    await _persist(items);
  }

  // ---------------------------------------------------------------------------
  // Internal
  // ---------------------------------------------------------------------------

  Future<void> _persist(List<LocalMcpServerConfig> items) async {
    final encoded = json.encode(items.map((e) => e.toJson()).toList());
    await _prefs.setString(_kKey, encoded);
  }
}
