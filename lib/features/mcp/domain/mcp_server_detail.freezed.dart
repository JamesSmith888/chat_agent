// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'mcp_server_detail.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

McpToolInfo _$McpToolInfoFromJson(Map<String, dynamic> json) {
  return _McpToolInfo.fromJson(json);
}

/// @nodoc
mixin _$McpToolInfo {
  String get name => throw _privateConstructorUsedError;
  String? get description => throw _privateConstructorUsedError;
  Map<String, dynamic>? get inputSchema => throw _privateConstructorUsedError;

  /// Serializes this McpToolInfo to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of McpToolInfo
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $McpToolInfoCopyWith<McpToolInfo> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $McpToolInfoCopyWith<$Res> {
  factory $McpToolInfoCopyWith(
    McpToolInfo value,
    $Res Function(McpToolInfo) then,
  ) = _$McpToolInfoCopyWithImpl<$Res, McpToolInfo>;
  @useResult
  $Res call({
    String name,
    String? description,
    Map<String, dynamic>? inputSchema,
  });
}

/// @nodoc
class _$McpToolInfoCopyWithImpl<$Res, $Val extends McpToolInfo>
    implements $McpToolInfoCopyWith<$Res> {
  _$McpToolInfoCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of McpToolInfo
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? name = null,
    Object? description = freezed,
    Object? inputSchema = freezed,
  }) {
    return _then(
      _value.copyWith(
            name: null == name
                ? _value.name
                : name // ignore: cast_nullable_to_non_nullable
                      as String,
            description: freezed == description
                ? _value.description
                : description // ignore: cast_nullable_to_non_nullable
                      as String?,
            inputSchema: freezed == inputSchema
                ? _value.inputSchema
                : inputSchema // ignore: cast_nullable_to_non_nullable
                      as Map<String, dynamic>?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$McpToolInfoImplCopyWith<$Res>
    implements $McpToolInfoCopyWith<$Res> {
  factory _$$McpToolInfoImplCopyWith(
    _$McpToolInfoImpl value,
    $Res Function(_$McpToolInfoImpl) then,
  ) = __$$McpToolInfoImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String name,
    String? description,
    Map<String, dynamic>? inputSchema,
  });
}

/// @nodoc
class __$$McpToolInfoImplCopyWithImpl<$Res>
    extends _$McpToolInfoCopyWithImpl<$Res, _$McpToolInfoImpl>
    implements _$$McpToolInfoImplCopyWith<$Res> {
  __$$McpToolInfoImplCopyWithImpl(
    _$McpToolInfoImpl _value,
    $Res Function(_$McpToolInfoImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of McpToolInfo
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? name = null,
    Object? description = freezed,
    Object? inputSchema = freezed,
  }) {
    return _then(
      _$McpToolInfoImpl(
        name: null == name
            ? _value.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        description: freezed == description
            ? _value.description
            : description // ignore: cast_nullable_to_non_nullable
                  as String?,
        inputSchema: freezed == inputSchema
            ? _value._inputSchema
            : inputSchema // ignore: cast_nullable_to_non_nullable
                  as Map<String, dynamic>?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$McpToolInfoImpl implements _McpToolInfo {
  const _$McpToolInfoImpl({
    required this.name,
    this.description,
    final Map<String, dynamic>? inputSchema,
  }) : _inputSchema = inputSchema;

  factory _$McpToolInfoImpl.fromJson(Map<String, dynamic> json) =>
      _$$McpToolInfoImplFromJson(json);

  @override
  final String name;
  @override
  final String? description;
  final Map<String, dynamic>? _inputSchema;
  @override
  Map<String, dynamic>? get inputSchema {
    final value = _inputSchema;
    if (value == null) return null;
    if (_inputSchema is EqualUnmodifiableMapView) return _inputSchema;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableMapView(value);
  }

  @override
  String toString() {
    return 'McpToolInfo(name: $name, description: $description, inputSchema: $inputSchema)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$McpToolInfoImpl &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.description, description) ||
                other.description == description) &&
            const DeepCollectionEquality().equals(
              other._inputSchema,
              _inputSchema,
            ));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    name,
    description,
    const DeepCollectionEquality().hash(_inputSchema),
  );

  /// Create a copy of McpToolInfo
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$McpToolInfoImplCopyWith<_$McpToolInfoImpl> get copyWith =>
      __$$McpToolInfoImplCopyWithImpl<_$McpToolInfoImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$McpToolInfoImplToJson(this);
  }
}

abstract class _McpToolInfo implements McpToolInfo {
  const factory _McpToolInfo({
    required final String name,
    final String? description,
    final Map<String, dynamic>? inputSchema,
  }) = _$McpToolInfoImpl;

  factory _McpToolInfo.fromJson(Map<String, dynamic> json) =
      _$McpToolInfoImpl.fromJson;

  @override
  String get name;
  @override
  String? get description;
  @override
  Map<String, dynamic>? get inputSchema;

  /// Create a copy of McpToolInfo
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$McpToolInfoImplCopyWith<_$McpToolInfoImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

McpResourceInfo _$McpResourceInfoFromJson(Map<String, dynamic> json) {
  return _McpResourceInfo.fromJson(json);
}

/// @nodoc
mixin _$McpResourceInfo {
  String get uri => throw _privateConstructorUsedError;
  String? get name => throw _privateConstructorUsedError;
  String? get description => throw _privateConstructorUsedError;
  String? get mimeType => throw _privateConstructorUsedError;

  /// Serializes this McpResourceInfo to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of McpResourceInfo
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $McpResourceInfoCopyWith<McpResourceInfo> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $McpResourceInfoCopyWith<$Res> {
  factory $McpResourceInfoCopyWith(
    McpResourceInfo value,
    $Res Function(McpResourceInfo) then,
  ) = _$McpResourceInfoCopyWithImpl<$Res, McpResourceInfo>;
  @useResult
  $Res call({String uri, String? name, String? description, String? mimeType});
}

/// @nodoc
class _$McpResourceInfoCopyWithImpl<$Res, $Val extends McpResourceInfo>
    implements $McpResourceInfoCopyWith<$Res> {
  _$McpResourceInfoCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of McpResourceInfo
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? uri = null,
    Object? name = freezed,
    Object? description = freezed,
    Object? mimeType = freezed,
  }) {
    return _then(
      _value.copyWith(
            uri: null == uri
                ? _value.uri
                : uri // ignore: cast_nullable_to_non_nullable
                      as String,
            name: freezed == name
                ? _value.name
                : name // ignore: cast_nullable_to_non_nullable
                      as String?,
            description: freezed == description
                ? _value.description
                : description // ignore: cast_nullable_to_non_nullable
                      as String?,
            mimeType: freezed == mimeType
                ? _value.mimeType
                : mimeType // ignore: cast_nullable_to_non_nullable
                      as String?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$McpResourceInfoImplCopyWith<$Res>
    implements $McpResourceInfoCopyWith<$Res> {
  factory _$$McpResourceInfoImplCopyWith(
    _$McpResourceInfoImpl value,
    $Res Function(_$McpResourceInfoImpl) then,
  ) = __$$McpResourceInfoImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({String uri, String? name, String? description, String? mimeType});
}

/// @nodoc
class __$$McpResourceInfoImplCopyWithImpl<$Res>
    extends _$McpResourceInfoCopyWithImpl<$Res, _$McpResourceInfoImpl>
    implements _$$McpResourceInfoImplCopyWith<$Res> {
  __$$McpResourceInfoImplCopyWithImpl(
    _$McpResourceInfoImpl _value,
    $Res Function(_$McpResourceInfoImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of McpResourceInfo
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? uri = null,
    Object? name = freezed,
    Object? description = freezed,
    Object? mimeType = freezed,
  }) {
    return _then(
      _$McpResourceInfoImpl(
        uri: null == uri
            ? _value.uri
            : uri // ignore: cast_nullable_to_non_nullable
                  as String,
        name: freezed == name
            ? _value.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String?,
        description: freezed == description
            ? _value.description
            : description // ignore: cast_nullable_to_non_nullable
                  as String?,
        mimeType: freezed == mimeType
            ? _value.mimeType
            : mimeType // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$McpResourceInfoImpl implements _McpResourceInfo {
  const _$McpResourceInfoImpl({
    required this.uri,
    this.name,
    this.description,
    this.mimeType,
  });

  factory _$McpResourceInfoImpl.fromJson(Map<String, dynamic> json) =>
      _$$McpResourceInfoImplFromJson(json);

  @override
  final String uri;
  @override
  final String? name;
  @override
  final String? description;
  @override
  final String? mimeType;

  @override
  String toString() {
    return 'McpResourceInfo(uri: $uri, name: $name, description: $description, mimeType: $mimeType)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$McpResourceInfoImpl &&
            (identical(other.uri, uri) || other.uri == uri) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.description, description) ||
                other.description == description) &&
            (identical(other.mimeType, mimeType) ||
                other.mimeType == mimeType));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode =>
      Object.hash(runtimeType, uri, name, description, mimeType);

  /// Create a copy of McpResourceInfo
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$McpResourceInfoImplCopyWith<_$McpResourceInfoImpl> get copyWith =>
      __$$McpResourceInfoImplCopyWithImpl<_$McpResourceInfoImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$McpResourceInfoImplToJson(this);
  }
}

abstract class _McpResourceInfo implements McpResourceInfo {
  const factory _McpResourceInfo({
    required final String uri,
    final String? name,
    final String? description,
    final String? mimeType,
  }) = _$McpResourceInfoImpl;

  factory _McpResourceInfo.fromJson(Map<String, dynamic> json) =
      _$McpResourceInfoImpl.fromJson;

  @override
  String get uri;
  @override
  String? get name;
  @override
  String? get description;
  @override
  String? get mimeType;

  /// Create a copy of McpResourceInfo
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$McpResourceInfoImplCopyWith<_$McpResourceInfoImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

McpPromptInfo _$McpPromptInfoFromJson(Map<String, dynamic> json) {
  return _McpPromptInfo.fromJson(json);
}

/// @nodoc
mixin _$McpPromptInfo {
  String get name => throw _privateConstructorUsedError;
  String? get description => throw _privateConstructorUsedError;

  /// Serializes this McpPromptInfo to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of McpPromptInfo
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $McpPromptInfoCopyWith<McpPromptInfo> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $McpPromptInfoCopyWith<$Res> {
  factory $McpPromptInfoCopyWith(
    McpPromptInfo value,
    $Res Function(McpPromptInfo) then,
  ) = _$McpPromptInfoCopyWithImpl<$Res, McpPromptInfo>;
  @useResult
  $Res call({String name, String? description});
}

/// @nodoc
class _$McpPromptInfoCopyWithImpl<$Res, $Val extends McpPromptInfo>
    implements $McpPromptInfoCopyWith<$Res> {
  _$McpPromptInfoCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of McpPromptInfo
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? name = null, Object? description = freezed}) {
    return _then(
      _value.copyWith(
            name: null == name
                ? _value.name
                : name // ignore: cast_nullable_to_non_nullable
                      as String,
            description: freezed == description
                ? _value.description
                : description // ignore: cast_nullable_to_non_nullable
                      as String?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$McpPromptInfoImplCopyWith<$Res>
    implements $McpPromptInfoCopyWith<$Res> {
  factory _$$McpPromptInfoImplCopyWith(
    _$McpPromptInfoImpl value,
    $Res Function(_$McpPromptInfoImpl) then,
  ) = __$$McpPromptInfoImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({String name, String? description});
}

/// @nodoc
class __$$McpPromptInfoImplCopyWithImpl<$Res>
    extends _$McpPromptInfoCopyWithImpl<$Res, _$McpPromptInfoImpl>
    implements _$$McpPromptInfoImplCopyWith<$Res> {
  __$$McpPromptInfoImplCopyWithImpl(
    _$McpPromptInfoImpl _value,
    $Res Function(_$McpPromptInfoImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of McpPromptInfo
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({Object? name = null, Object? description = freezed}) {
    return _then(
      _$McpPromptInfoImpl(
        name: null == name
            ? _value.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        description: freezed == description
            ? _value.description
            : description // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$McpPromptInfoImpl implements _McpPromptInfo {
  const _$McpPromptInfoImpl({required this.name, this.description});

  factory _$McpPromptInfoImpl.fromJson(Map<String, dynamic> json) =>
      _$$McpPromptInfoImplFromJson(json);

  @override
  final String name;
  @override
  final String? description;

  @override
  String toString() {
    return 'McpPromptInfo(name: $name, description: $description)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$McpPromptInfoImpl &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.description, description) ||
                other.description == description));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, name, description);

  /// Create a copy of McpPromptInfo
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$McpPromptInfoImplCopyWith<_$McpPromptInfoImpl> get copyWith =>
      __$$McpPromptInfoImplCopyWithImpl<_$McpPromptInfoImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$McpPromptInfoImplToJson(this);
  }
}

abstract class _McpPromptInfo implements McpPromptInfo {
  const factory _McpPromptInfo({
    required final String name,
    final String? description,
  }) = _$McpPromptInfoImpl;

  factory _McpPromptInfo.fromJson(Map<String, dynamic> json) =
      _$McpPromptInfoImpl.fromJson;

  @override
  String get name;
  @override
  String? get description;

  /// Create a copy of McpPromptInfo
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$McpPromptInfoImplCopyWith<_$McpPromptInfoImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

McpServerDetail _$McpServerDetailFromJson(Map<String, dynamic> json) {
  return _McpServerDetail.fromJson(json);
}

/// @nodoc
mixin _$McpServerDetail {
  List<McpToolInfo> get tools => throw _privateConstructorUsedError;
  List<McpResourceInfo> get resources => throw _privateConstructorUsedError;
  List<McpPromptInfo> get prompts => throw _privateConstructorUsedError;

  /// Serializes this McpServerDetail to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of McpServerDetail
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $McpServerDetailCopyWith<McpServerDetail> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $McpServerDetailCopyWith<$Res> {
  factory $McpServerDetailCopyWith(
    McpServerDetail value,
    $Res Function(McpServerDetail) then,
  ) = _$McpServerDetailCopyWithImpl<$Res, McpServerDetail>;
  @useResult
  $Res call({
    List<McpToolInfo> tools,
    List<McpResourceInfo> resources,
    List<McpPromptInfo> prompts,
  });
}

/// @nodoc
class _$McpServerDetailCopyWithImpl<$Res, $Val extends McpServerDetail>
    implements $McpServerDetailCopyWith<$Res> {
  _$McpServerDetailCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of McpServerDetail
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? tools = null,
    Object? resources = null,
    Object? prompts = null,
  }) {
    return _then(
      _value.copyWith(
            tools: null == tools
                ? _value.tools
                : tools // ignore: cast_nullable_to_non_nullable
                      as List<McpToolInfo>,
            resources: null == resources
                ? _value.resources
                : resources // ignore: cast_nullable_to_non_nullable
                      as List<McpResourceInfo>,
            prompts: null == prompts
                ? _value.prompts
                : prompts // ignore: cast_nullable_to_non_nullable
                      as List<McpPromptInfo>,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$McpServerDetailImplCopyWith<$Res>
    implements $McpServerDetailCopyWith<$Res> {
  factory _$$McpServerDetailImplCopyWith(
    _$McpServerDetailImpl value,
    $Res Function(_$McpServerDetailImpl) then,
  ) = __$$McpServerDetailImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    List<McpToolInfo> tools,
    List<McpResourceInfo> resources,
    List<McpPromptInfo> prompts,
  });
}

/// @nodoc
class __$$McpServerDetailImplCopyWithImpl<$Res>
    extends _$McpServerDetailCopyWithImpl<$Res, _$McpServerDetailImpl>
    implements _$$McpServerDetailImplCopyWith<$Res> {
  __$$McpServerDetailImplCopyWithImpl(
    _$McpServerDetailImpl _value,
    $Res Function(_$McpServerDetailImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of McpServerDetail
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? tools = null,
    Object? resources = null,
    Object? prompts = null,
  }) {
    return _then(
      _$McpServerDetailImpl(
        tools: null == tools
            ? _value._tools
            : tools // ignore: cast_nullable_to_non_nullable
                  as List<McpToolInfo>,
        resources: null == resources
            ? _value._resources
            : resources // ignore: cast_nullable_to_non_nullable
                  as List<McpResourceInfo>,
        prompts: null == prompts
            ? _value._prompts
            : prompts // ignore: cast_nullable_to_non_nullable
                  as List<McpPromptInfo>,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$McpServerDetailImpl implements _McpServerDetail {
  const _$McpServerDetailImpl({
    required final List<McpToolInfo> tools,
    required final List<McpResourceInfo> resources,
    required final List<McpPromptInfo> prompts,
  }) : _tools = tools,
       _resources = resources,
       _prompts = prompts;

  factory _$McpServerDetailImpl.fromJson(Map<String, dynamic> json) =>
      _$$McpServerDetailImplFromJson(json);

  final List<McpToolInfo> _tools;
  @override
  List<McpToolInfo> get tools {
    if (_tools is EqualUnmodifiableListView) return _tools;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_tools);
  }

  final List<McpResourceInfo> _resources;
  @override
  List<McpResourceInfo> get resources {
    if (_resources is EqualUnmodifiableListView) return _resources;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_resources);
  }

  final List<McpPromptInfo> _prompts;
  @override
  List<McpPromptInfo> get prompts {
    if (_prompts is EqualUnmodifiableListView) return _prompts;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_prompts);
  }

  @override
  String toString() {
    return 'McpServerDetail(tools: $tools, resources: $resources, prompts: $prompts)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$McpServerDetailImpl &&
            const DeepCollectionEquality().equals(other._tools, _tools) &&
            const DeepCollectionEquality().equals(
              other._resources,
              _resources,
            ) &&
            const DeepCollectionEquality().equals(other._prompts, _prompts));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    const DeepCollectionEquality().hash(_tools),
    const DeepCollectionEquality().hash(_resources),
    const DeepCollectionEquality().hash(_prompts),
  );

  /// Create a copy of McpServerDetail
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$McpServerDetailImplCopyWith<_$McpServerDetailImpl> get copyWith =>
      __$$McpServerDetailImplCopyWithImpl<_$McpServerDetailImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$McpServerDetailImplToJson(this);
  }
}

abstract class _McpServerDetail implements McpServerDetail {
  const factory _McpServerDetail({
    required final List<McpToolInfo> tools,
    required final List<McpResourceInfo> resources,
    required final List<McpPromptInfo> prompts,
  }) = _$McpServerDetailImpl;

  factory _McpServerDetail.fromJson(Map<String, dynamic> json) =
      _$McpServerDetailImpl.fromJson;

  @override
  List<McpToolInfo> get tools;
  @override
  List<McpResourceInfo> get resources;
  @override
  List<McpPromptInfo> get prompts;

  /// Create a copy of McpServerDetail
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$McpServerDetailImplCopyWith<_$McpServerDetailImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
