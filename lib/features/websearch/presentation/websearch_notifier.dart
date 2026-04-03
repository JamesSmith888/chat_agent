import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/websearch_repository.dart';
import '../domain/user_search_config.dart';

/// Sealed state for the web search settings page.
sealed class WebSearchState {
  const WebSearchState();
}

class WebSearchLoading extends WebSearchState {
  const WebSearchLoading();
}

class WebSearchLoaded extends WebSearchState {
  const WebSearchLoaded(this.configs);
  final List<UserSearchConfig> configs;
  UserSearchConfig? get activeConfig =>
      configs.where((c) => c.active).firstOrNull;
}

class WebSearchError extends WebSearchState {
  const WebSearchError(this.message);
  final String message;
}

class WebSearchNotifier extends StateNotifier<WebSearchState> {
  WebSearchNotifier(this._repository) : super(const WebSearchLoading()) {
    load();
  }

  final WebSearchRepository _repository;

  Future<void> load() async {
    state = const WebSearchLoading();
    try {
      final configs = await _repository.list();
      state = WebSearchLoaded(configs);
    } catch (e) {
      state = WebSearchError(e.toString());
    }
  }

  /// Save (upsert) an API key for [provider] and refresh state.
  Future<bool> save({required String provider, required String apiKey}) async {
    try {
      await _repository.save(provider: provider, apiKey: apiKey);
      await load();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Activate the config with [id].
  Future<bool> activate(String id) async {
    try {
      await _repository.activate(id);
      // Optimistic activate: update the active flag locally
      final current = state;
      if (current is WebSearchLoaded) {
        state = WebSearchLoaded(
          current.configs
              .map(
                (c) => UserSearchConfig(
                  id: c.id,
                  provider: c.provider,
                  maskedApiKey: c.maskedApiKey,
                  active: c.id == id,
                  createdAt: c.createdAt,
                  updatedAt: c.updatedAt,
                ),
              )
              .toList(),
        );
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Deactivate all configs (revert to free DuckDuckGo).
  Future<bool> deactivateAll() async {
    try {
      await _repository.deactivateAll();
      final current = state;
      if (current is WebSearchLoaded) {
        state = WebSearchLoaded(
          current.configs
              .map(
                (c) => UserSearchConfig(
                  id: c.id,
                  provider: c.provider,
                  maskedApiKey: c.maskedApiKey,
                  active: false,
                  createdAt: c.createdAt,
                  updatedAt: c.updatedAt,
                ),
              )
              .toList(),
        );
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Delete the config with [id].
  Future<bool> delete(String id) async {
    try {
      await _repository.delete(id);
      final current = state;
      if (current is WebSearchLoaded) {
        state = WebSearchLoaded(
          current.configs.where((c) => c.id != id).toList(),
        );
      }
      return true;
    } catch (_) {
      return false;
    }
  }
}

final webSearchProvider =
    StateNotifierProvider.autoDispose<WebSearchNotifier, WebSearchState>((ref) {
      return WebSearchNotifier(ref.watch(webSearchRepositoryProvider));
    });
