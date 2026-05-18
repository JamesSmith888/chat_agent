// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'model_info.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

ModelInfo _$ModelInfoFromJson(Map<String, dynamic> json) {
  return _ModelInfo.fromJson(json);
}

/// @nodoc
mixin _$ModelInfo {
  String get id => throw _privateConstructorUsedError;
  @JsonKey(name: 'name')
  String get displayName => throw _privateConstructorUsedError;
  @JsonKey(name: 'supports_vision')
  bool get supportsVision => throw _privateConstructorUsedError;
  @JsonKey(name: 'context_window')
  int? get contextWindow => throw _privateConstructorUsedError;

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
  String get contextWindowSource => throw _privateConstructorUsedError;
  @JsonKey(name: 'input_modalities')
  List<String> get inputModalities => throw _privateConstructorUsedError;
  @JsonKey(name: 'output_modalities')
  List<String> get outputModalities => throw _privateConstructorUsedError;
  @JsonKey(name: 'supports_tool_use')
  bool get supportsToolUse => throw _privateConstructorUsedError;
  @JsonKey(name: 'supports_reasoning')
  bool get supportsReasoning => throw _privateConstructorUsedError;

  /// Raw upstream ID from the provider's `/models` response, only set
  /// when the effective [id] was derived from `display_name` and differs
  /// from the original listing ID (e.g. gateway routing prefix).
  @JsonKey(name: 'upstream_id')
  String? get upstreamId => throw _privateConstructorUsedError;

  /// Serializes this ModelInfo to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of ModelInfo
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $ModelInfoCopyWith<ModelInfo> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ModelInfoCopyWith<$Res> {
  factory $ModelInfoCopyWith(ModelInfo value, $Res Function(ModelInfo) then) =
      _$ModelInfoCopyWithImpl<$Res, ModelInfo>;
  @useResult
  $Res call({
    String id,
    @JsonKey(name: 'name') String displayName,
    @JsonKey(name: 'supports_vision') bool supportsVision,
    @JsonKey(name: 'context_window') int? contextWindow,
    @JsonKey(name: 'context_window_source') String contextWindowSource,
    @JsonKey(name: 'input_modalities') List<String> inputModalities,
    @JsonKey(name: 'output_modalities') List<String> outputModalities,
    @JsonKey(name: 'supports_tool_use') bool supportsToolUse,
    @JsonKey(name: 'supports_reasoning') bool supportsReasoning,
    @JsonKey(name: 'upstream_id') String? upstreamId,
  });
}

/// @nodoc
class _$ModelInfoCopyWithImpl<$Res, $Val extends ModelInfo>
    implements $ModelInfoCopyWith<$Res> {
  _$ModelInfoCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of ModelInfo
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? displayName = null,
    Object? supportsVision = null,
    Object? contextWindow = freezed,
    Object? contextWindowSource = null,
    Object? inputModalities = null,
    Object? outputModalities = null,
    Object? supportsToolUse = null,
    Object? supportsReasoning = null,
    Object? upstreamId = freezed,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            displayName: null == displayName
                ? _value.displayName
                : displayName // ignore: cast_nullable_to_non_nullable
                      as String,
            supportsVision: null == supportsVision
                ? _value.supportsVision
                : supportsVision // ignore: cast_nullable_to_non_nullable
                      as bool,
            contextWindow: freezed == contextWindow
                ? _value.contextWindow
                : contextWindow // ignore: cast_nullable_to_non_nullable
                      as int?,
            contextWindowSource: null == contextWindowSource
                ? _value.contextWindowSource
                : contextWindowSource // ignore: cast_nullable_to_non_nullable
                      as String,
            inputModalities: null == inputModalities
                ? _value.inputModalities
                : inputModalities // ignore: cast_nullable_to_non_nullable
                      as List<String>,
            outputModalities: null == outputModalities
                ? _value.outputModalities
                : outputModalities // ignore: cast_nullable_to_non_nullable
                      as List<String>,
            supportsToolUse: null == supportsToolUse
                ? _value.supportsToolUse
                : supportsToolUse // ignore: cast_nullable_to_non_nullable
                      as bool,
            supportsReasoning: null == supportsReasoning
                ? _value.supportsReasoning
                : supportsReasoning // ignore: cast_nullable_to_non_nullable
                      as bool,
            upstreamId: freezed == upstreamId
                ? _value.upstreamId
                : upstreamId // ignore: cast_nullable_to_non_nullable
                      as String?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$ModelInfoImplCopyWith<$Res>
    implements $ModelInfoCopyWith<$Res> {
  factory _$$ModelInfoImplCopyWith(
    _$ModelInfoImpl value,
    $Res Function(_$ModelInfoImpl) then,
  ) = __$$ModelInfoImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    @JsonKey(name: 'name') String displayName,
    @JsonKey(name: 'supports_vision') bool supportsVision,
    @JsonKey(name: 'context_window') int? contextWindow,
    @JsonKey(name: 'context_window_source') String contextWindowSource,
    @JsonKey(name: 'input_modalities') List<String> inputModalities,
    @JsonKey(name: 'output_modalities') List<String> outputModalities,
    @JsonKey(name: 'supports_tool_use') bool supportsToolUse,
    @JsonKey(name: 'supports_reasoning') bool supportsReasoning,
    @JsonKey(name: 'upstream_id') String? upstreamId,
  });
}

/// @nodoc
class __$$ModelInfoImplCopyWithImpl<$Res>
    extends _$ModelInfoCopyWithImpl<$Res, _$ModelInfoImpl>
    implements _$$ModelInfoImplCopyWith<$Res> {
  __$$ModelInfoImplCopyWithImpl(
    _$ModelInfoImpl _value,
    $Res Function(_$ModelInfoImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of ModelInfo
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? displayName = null,
    Object? supportsVision = null,
    Object? contextWindow = freezed,
    Object? contextWindowSource = null,
    Object? inputModalities = null,
    Object? outputModalities = null,
    Object? supportsToolUse = null,
    Object? supportsReasoning = null,
    Object? upstreamId = freezed,
  }) {
    return _then(
      _$ModelInfoImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        displayName: null == displayName
            ? _value.displayName
            : displayName // ignore: cast_nullable_to_non_nullable
                  as String,
        supportsVision: null == supportsVision
            ? _value.supportsVision
            : supportsVision // ignore: cast_nullable_to_non_nullable
                  as bool,
        contextWindow: freezed == contextWindow
            ? _value.contextWindow
            : contextWindow // ignore: cast_nullable_to_non_nullable
                  as int?,
        contextWindowSource: null == contextWindowSource
            ? _value.contextWindowSource
            : contextWindowSource // ignore: cast_nullable_to_non_nullable
                  as String,
        inputModalities: null == inputModalities
            ? _value._inputModalities
            : inputModalities // ignore: cast_nullable_to_non_nullable
                  as List<String>,
        outputModalities: null == outputModalities
            ? _value._outputModalities
            : outputModalities // ignore: cast_nullable_to_non_nullable
                  as List<String>,
        supportsToolUse: null == supportsToolUse
            ? _value.supportsToolUse
            : supportsToolUse // ignore: cast_nullable_to_non_nullable
                  as bool,
        supportsReasoning: null == supportsReasoning
            ? _value.supportsReasoning
            : supportsReasoning // ignore: cast_nullable_to_non_nullable
                  as bool,
        upstreamId: freezed == upstreamId
            ? _value.upstreamId
            : upstreamId // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$ModelInfoImpl extends _ModelInfo {
  const _$ModelInfoImpl({
    required this.id,
    @JsonKey(name: 'name') required this.displayName,
    @JsonKey(name: 'supports_vision') this.supportsVision = true,
    @JsonKey(name: 'context_window') this.contextWindow,
    @JsonKey(name: 'context_window_source')
    this.contextWindowSource = 'unknown',
    @JsonKey(name: 'input_modalities')
    final List<String> inputModalities = const ['text'],
    @JsonKey(name: 'output_modalities')
    final List<String> outputModalities = const ['text'],
    @JsonKey(name: 'supports_tool_use') this.supportsToolUse = true,
    @JsonKey(name: 'supports_reasoning') this.supportsReasoning = false,
    @JsonKey(name: 'upstream_id') this.upstreamId,
  }) : _inputModalities = inputModalities,
       _outputModalities = outputModalities,
       super._();

  factory _$ModelInfoImpl.fromJson(Map<String, dynamic> json) =>
      _$$ModelInfoImplFromJson(json);

  @override
  final String id;
  @override
  @JsonKey(name: 'name')
  final String displayName;
  @override
  @JsonKey(name: 'supports_vision')
  final bool supportsVision;
  @override
  @JsonKey(name: 'context_window')
  final int? contextWindow;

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
  @override
  @JsonKey(name: 'context_window_source')
  final String contextWindowSource;
  final List<String> _inputModalities;
  @override
  @JsonKey(name: 'input_modalities')
  List<String> get inputModalities {
    if (_inputModalities is EqualUnmodifiableListView) return _inputModalities;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_inputModalities);
  }

  final List<String> _outputModalities;
  @override
  @JsonKey(name: 'output_modalities')
  List<String> get outputModalities {
    if (_outputModalities is EqualUnmodifiableListView)
      return _outputModalities;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_outputModalities);
  }

  @override
  @JsonKey(name: 'supports_tool_use')
  final bool supportsToolUse;
  @override
  @JsonKey(name: 'supports_reasoning')
  final bool supportsReasoning;

  /// Raw upstream ID from the provider's `/models` response, only set
  /// when the effective [id] was derived from `display_name` and differs
  /// from the original listing ID (e.g. gateway routing prefix).
  @override
  @JsonKey(name: 'upstream_id')
  final String? upstreamId;

  @override
  String toString() {
    return 'ModelInfo(id: $id, displayName: $displayName, supportsVision: $supportsVision, contextWindow: $contextWindow, contextWindowSource: $contextWindowSource, inputModalities: $inputModalities, outputModalities: $outputModalities, supportsToolUse: $supportsToolUse, supportsReasoning: $supportsReasoning, upstreamId: $upstreamId)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ModelInfoImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.displayName, displayName) ||
                other.displayName == displayName) &&
            (identical(other.supportsVision, supportsVision) ||
                other.supportsVision == supportsVision) &&
            (identical(other.contextWindow, contextWindow) ||
                other.contextWindow == contextWindow) &&
            (identical(other.contextWindowSource, contextWindowSource) ||
                other.contextWindowSource == contextWindowSource) &&
            const DeepCollectionEquality().equals(
              other._inputModalities,
              _inputModalities,
            ) &&
            const DeepCollectionEquality().equals(
              other._outputModalities,
              _outputModalities,
            ) &&
            (identical(other.supportsToolUse, supportsToolUse) ||
                other.supportsToolUse == supportsToolUse) &&
            (identical(other.supportsReasoning, supportsReasoning) ||
                other.supportsReasoning == supportsReasoning) &&
            (identical(other.upstreamId, upstreamId) ||
                other.upstreamId == upstreamId));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    displayName,
    supportsVision,
    contextWindow,
    contextWindowSource,
    const DeepCollectionEquality().hash(_inputModalities),
    const DeepCollectionEquality().hash(_outputModalities),
    supportsToolUse,
    supportsReasoning,
    upstreamId,
  );

  /// Create a copy of ModelInfo
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$ModelInfoImplCopyWith<_$ModelInfoImpl> get copyWith =>
      __$$ModelInfoImplCopyWithImpl<_$ModelInfoImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$ModelInfoImplToJson(this);
  }
}

abstract class _ModelInfo extends ModelInfo {
  const factory _ModelInfo({
    required final String id,
    @JsonKey(name: 'name') required final String displayName,
    @JsonKey(name: 'supports_vision') final bool supportsVision,
    @JsonKey(name: 'context_window') final int? contextWindow,
    @JsonKey(name: 'context_window_source') final String contextWindowSource,
    @JsonKey(name: 'input_modalities') final List<String> inputModalities,
    @JsonKey(name: 'output_modalities') final List<String> outputModalities,
    @JsonKey(name: 'supports_tool_use') final bool supportsToolUse,
    @JsonKey(name: 'supports_reasoning') final bool supportsReasoning,
    @JsonKey(name: 'upstream_id') final String? upstreamId,
  }) = _$ModelInfoImpl;
  const _ModelInfo._() : super._();

  factory _ModelInfo.fromJson(Map<String, dynamic> json) =
      _$ModelInfoImpl.fromJson;

  @override
  String get id;
  @override
  @JsonKey(name: 'name')
  String get displayName;
  @override
  @JsonKey(name: 'supports_vision')
  bool get supportsVision;
  @override
  @JsonKey(name: 'context_window')
  int? get contextWindow;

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
  @override
  @JsonKey(name: 'context_window_source')
  String get contextWindowSource;
  @override
  @JsonKey(name: 'input_modalities')
  List<String> get inputModalities;
  @override
  @JsonKey(name: 'output_modalities')
  List<String> get outputModalities;
  @override
  @JsonKey(name: 'supports_tool_use')
  bool get supportsToolUse;
  @override
  @JsonKey(name: 'supports_reasoning')
  bool get supportsReasoning;

  /// Raw upstream ID from the provider's `/models` response, only set
  /// when the effective [id] was derived from `display_name` and differs
  /// from the original listing ID (e.g. gateway routing prefix).
  @override
  @JsonKey(name: 'upstream_id')
  String? get upstreamId;

  /// Create a copy of ModelInfo
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$ModelInfoImplCopyWith<_$ModelInfoImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
