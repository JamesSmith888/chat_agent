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
  ApiConfigNotifier(this._repo, this._modelListRepo)
    : super(ApiConfigLoading());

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
    String? configId,
  }) async {
    modelListState = ModelListLoading();
    // notify re-render via a no-op state reassignment
    if (state is ApiConfigLoaded)
      state = ApiConfigLoaded((state as ApiConfigLoaded).configs);

    try {
      final models = await _modelListRepo.listModels(
        provider: provider,
        apiKey: apiKey,
        baseUrl: baseUrl,
        configId: configId,
      );
      modelListState = ModelListLoaded(models);
    } catch (e) {
      modelListState = ModelListError(e.toString());
    }
    // force rebuild
    if (state is ApiConfigLoaded)
      state = ApiConfigLoaded((state as ApiConfigLoaded).configs);
    if (state is ApiConfigLoading) state = ApiConfigLoading();
  }

  void seedCurrentModel(String model) {
    modelListState = ModelListLoaded([
      ModelInfo(id: model, displayName: model),
    ]);
    // force rebuild
    if (state is ApiConfigLoaded)
      state = ApiConfigLoaded((state as ApiConfigLoaded).configs);
    if (state is ApiConfigLoading) state = ApiConfigLoading();
  }

  void resetModelList() {
    modelListState = ModelListIdle();
  }

  /// Creates a new API config for [provider] with the given [apiKey].
  /// Does NOT auto-activate — call [activate] if the new config should be active.
  /// Returns (errorMessage, newConfigId): on success errorMessage is null and
  /// newConfigId holds the server-assigned id; on failure errorMessage is set.
  Future<(String?, String?)> create({
    required String provider,
    required String apiKey,
    String? model,
    String? baseUrl,
    String? label,
    bool supportsVision = true,
    bool enableThinking = false,
    String? visionModel,
    int? contextWindow,
  }) async {
    try {
      final newConfig = await _repo.create(
        provider: provider,
        apiKey: apiKey,
        model: model,
        baseUrl: baseUrl,
        label: label,
        supportsVision: supportsVision,
        enableThinking: enableThinking,
        visionModel: visionModel,
        contextWindow: contextWindow,
      );
      final configs = await _repo.list();
      state = ApiConfigLoaded(configs);
      return (null, newConfig.id);
    } catch (e) {
      return (e.toString(), null);
    }
  }

  /// Updates an existing API config by [id].  All fields are optional —
  /// null means keep the existing value.
  ///
  /// [clearContextWindow] = `true` instructs the backend to clear any
  /// user-supplied context-window override so the Python agent will
  /// re-resolve it from the provider response or its built-in heuristic
  /// table.  When set, [contextWindow] is ignored.
  ///
  /// Returns an error message string on failure, or null on success.
  Future<String?> update({
    required String id,
    String? apiKey,
    String? model,
    String? baseUrl,
    String? label,
    bool? supportsVision,
    bool? enableThinking,
    String? visionModel,
    int? contextWindow,
    bool clearContextWindow = false,
  }) async {
    try {
      final updated = await _repo.update(
        id: id,
        apiKey: apiKey,
        model: model,
        baseUrl: baseUrl,
        label: label,
        supportsVision: supportsVision,
        enableThinking: enableThinking,
        visionModel: visionModel,
        contextWindow: contextWindow,
        clearContextWindow: clearContextWindow,
      );
      final current = state;
      if (current is ApiConfigLoaded) {
        state = ApiConfigLoaded(
          current.configs.map((c) => c.id == id ? updated : c).toList(),
        );
      }
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> activate(String id) async {
    final previous = state;
    // Optimistic update: switch active flag immediately so the UI feels instant.
    if (previous is ApiConfigLoaded) {
      state = ApiConfigLoaded(
        previous.configs.map((c) => c.copyWith(active: c.id == id)).toList(),
      );
    }
    try {
      final updated = await _repo.activate(id);
      // Reconcile with the authoritative server response.
      final current = state;
      if (current is ApiConfigLoaded) {
        state = ApiConfigLoaded(
          current.configs.map((c) => c.id == id ? updated : c).toList(),
        );
      }
      return null;
    } catch (e) {
      // Revert on failure.
      state = previous;
      return e.toString();
    }
  }

  Future<String?> delete(String id) async {
    try {
      await _repo.delete(id);
      final current = state;
      if (current is ApiConfigLoaded) {
        state = ApiConfigLoaded(
          current.configs.where((c) => c.id != id).toList(),
        );
      }
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> deactivate() async {
    final previous = state;
    // Optimistic update: mark all inactive immediately.
    if (previous is ApiConfigLoaded) {
      state = ApiConfigLoaded(
        previous.configs.map((c) => c.copyWith(active: false)).toList(),
      );
    }
    try {
      await _repo.deactivate();
      return null;
    } catch (e) {
      state = previous;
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
