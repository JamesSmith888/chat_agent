import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/apiconfig_repository.dart';
import '../data/model_list_repository.dart';
import '../domain/model_info.dart';
import '../domain/user_api_config.dart';

sealed class ApiConfigState {}

class ApiConfigLoading extends ApiConfigState {}

class ApiConfigLoaded extends ApiConfigState {
  ApiConfigLoaded(this.configs);
  final List<UserApiConfig> configs;
}

class ApiConfigError extends ApiConfigState {
  ApiConfigError(this.message);
  final String message;
}

/// State for the model list fetch sub-operation (displayed in the save dialog).
sealed class ModelListState {}

class ModelListIdle extends ModelListState {}

class ModelListLoading extends ModelListState {}

class ModelListLoaded extends ModelListState {
  ModelListLoaded(this.models);
  final List<ModelInfo> models;
}

class ModelListError extends ModelListState {
  ModelListError(this.message);
  final String message;
}

class ApiConfigNotifier extends StateNotifier<ApiConfigState> {
  ApiConfigNotifier(this._repo, this._modelListRepo) : super(ApiConfigLoading());

  final ApiConfigRepository _repo;
  final ModelListRepository _modelListRepo;

  ModelListState modelListState = ModelListIdle();

  Future<void> load() async {
    state = ApiConfigLoading();
    try {
      final configs = await _repo.list();
      state = ApiConfigLoaded(configs);
    } catch (e) {
      state = ApiConfigError(e.toString());
    }
  }

  /// Fetches available models for [provider].
  /// When [apiKey] is null the server uses the user's stored active config.
  /// Updates [modelListState] during the operation.
  Future<void> fetchModels({
    required String provider,
    String? apiKey,
    String? baseUrl,
  }) async {
    modelListState = ModelListLoading();
    // notify re-render via a no-op state reassignment
    if (state is ApiConfigLoaded) state = ApiConfigLoaded((state as ApiConfigLoaded).configs);

    try {
      final models = await _modelListRepo.listModels(
        provider: provider,
        apiKey: apiKey,
        baseUrl: baseUrl,
      );
      modelListState = ModelListLoaded(models);
    } catch (e) {
      modelListState = ModelListError(e.toString());
    }
    // force rebuild
    if (state is ApiConfigLoaded) state = ApiConfigLoaded((state as ApiConfigLoaded).configs);
    if (state is ApiConfigLoading) state = ApiConfigLoading();
  }

  void seedCurrentModel(String model) {
    modelListState = ModelListLoaded([ModelInfo(id: model, displayName: model)]);
    // force rebuild
    if (state is ApiConfigLoaded) state = ApiConfigLoaded((state as ApiConfigLoaded).configs);
    if (state is ApiConfigLoading) state = ApiConfigLoading();
  }

  void resetModelList() {
    modelListState = ModelListIdle();
  }

  /// Saves (upserts) an API config for [provider] with the given [apiKey] and
  /// [model]. The saved config is automatically activated server-side.
  /// Returns an error message string on failure, or null on success.
  Future<String?> save({
    required String provider,
    String? apiKey,           // null = keep existing key (edit mode)
    required String model,
    String? baseUrl,
    String? displayName,
    bool supportsVision = true,
  }) async {
    try {
      await _repo.save(
        provider: provider,
        apiKey: apiKey,
        model: model,
        baseUrl: baseUrl,
        displayName: displayName,
        supportsVision: supportsVision,
      );
      // Reload to get the updated list (other configs now deactivated).
      final configs = await _repo.list();
      state = ApiConfigLoaded(configs);
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> activate(String id) async {
    try {
      final updated = await _repo.activate(id);
      final current = state;
      if (current is ApiConfigLoaded) {
        // Mark only the activated one as active.
        state = ApiConfigLoaded(
          current.configs.map((c) => c.id == id ? updated : c.copyWith(active: false)).toList(),
        );
      }
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> delete(String id) async {
    try {
      await _repo.delete(id);
      final current = state;
      if (current is ApiConfigLoaded) {
        state = ApiConfigLoaded(current.configs.where((c) => c.id != id).toList());
      }
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> deactivate() async {
    try {
      await _repo.deactivate();
      final current = state;
      if (current is ApiConfigLoaded) {
        // Mark all as inactive locally.
        state = ApiConfigLoaded(
          current.configs.map((c) => c.copyWith(active: false)).toList(),
        );
      }
      return null;
    } catch (e) {
      return e.toString();
    }
  }
}

final apiConfigNotifierProvider =
    StateNotifierProvider<ApiConfigNotifier, ApiConfigState>((ref) {
  return ApiConfigNotifier(
    ref.watch(apiConfigRepositoryProvider),
    ref.watch(modelListRepositoryProvider),
  );
});
