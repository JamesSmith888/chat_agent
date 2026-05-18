import 'package:freezed_annotation/freezed_annotation.dart';

part 'model_info.freezed.dart';
part 'model_info.g.dart';

@freezed
class ModelInfo with _$ModelInfo {
  const ModelInfo._();

  const factory ModelInfo({
    required String id,
    @JsonKey(name: 'name') required String displayName,
    @JsonKey(name: 'supports_vision') @Default(true) bool supportsVision,
    @JsonKey(name: 'context_window') int? contextWindow,
    /// Provenance of [contextWindow] as reported by the agent’s
    /// `/models/list` endpoint:
    ///   - `api`      — supplied by the provider’s `/models` response field
    ///                  (most reliable; some providers don’t expose it).
    ///   - `inferred` — resolved from the agent’s static lookup table /
    ///                  keyword heuristics. Best-effort, may be wrong for
    ///                  fine-tuned variants.
    ///   - `unknown`  — no value could be determined; the UI hides the
    ///                  percentage indicator and prompts the user to enter
    ///                  the value manually.
    @JsonKey(name: 'context_window_source')
    @Default('unknown')
    String contextWindowSource,
    @JsonKey(name: 'input_modalities') @Default(['text']) List<String> inputModalities,
    @JsonKey(name: 'output_modalities') @Default(['text']) List<String> outputModalities,
    @JsonKey(name: 'supports_tool_use') @Default(true) bool supportsToolUse,
    @JsonKey(name: 'supports_reasoning') @Default(false) bool supportsReasoning,
    /// Raw upstream ID from the provider's `/models` response, only set
    /// when the effective [id] was derived from `display_name` and differs
    /// from the original listing ID (e.g. gateway routing prefix).
    @JsonKey(name: 'upstream_id') String? upstreamId,
  }) = _ModelInfo;

  factory ModelInfo.fromJson(Map<String, dynamic> json) =>
      _$ModelInfoFromJson(json);

  // ── Derived capability getters ──────────────────────────────────────────
  bool get supportsAudio => inputModalities.contains('audio');
  bool get supportsVideo => inputModalities.contains('video');
  bool get supportsImageGeneration => outputModalities.contains('image');

  /// Secondary identifier shown when the upstream API uses a different ID
  /// than what gets sent to chat completions (e.g. gateway routing prefixes),
  /// or when the API identifier differs from the display name.
  String? get modelSubtitle {
    if (upstreamId != null) return upstreamId;
    if (id != displayName) return id;
    return null;
  }
}
