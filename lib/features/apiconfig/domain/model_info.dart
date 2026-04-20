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
    @JsonKey(name: 'input_modalities') @Default(['text']) List<String> inputModalities,
    @JsonKey(name: 'output_modalities') @Default(['text']) List<String> outputModalities,
    @JsonKey(name: 'supports_tool_use') @Default(true) bool supportsToolUse,
    @JsonKey(name: 'supports_reasoning') @Default(false) bool supportsReasoning,
  }) = _ModelInfo;

  factory ModelInfo.fromJson(Map<String, dynamic> json) =>
      _$ModelInfoFromJson(json);

  // ── Derived capability getters ──────────────────────────────────────────
  bool get supportsAudio => inputModalities.contains('audio');
  bool get supportsVideo => inputModalities.contains('video');
  bool get supportsImageGeneration => outputModalities.contains('image');
}
