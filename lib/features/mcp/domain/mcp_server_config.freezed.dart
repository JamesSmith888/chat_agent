// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'mcp_server_config.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

McpServerConfig _$McpServerConfigFromJson(Map<String, dynamic> json) {
  return _McpServerConfig.fromJson(json);
}

/// @nodoc
mixin _$McpServerConfig {
  String get id => throw _privateConstructorUsedError;
  String get name => throw _privateConstructorUsedError;
  String get url => throw _privateConstructorUsedError;
  bool get enabled => throw _privateConstructorUsedError;
  bool get requiresAuth => throw _privateConstructorUsedError;
  DateTime get createdAt => throw _privateConstructorUsedError;
  Map<String, String> get headersMasked => throw _privateConstructorUsedError;

  /// Serializes this McpServerConfig to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of McpServerConfig
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $McpServerConfigCopyWith<McpServerConfig> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $McpServerConfigCopyWith<$Res> {
  factory $McpServerConfigCopyWith(
    McpServerConfig value,
    $Res Function(McpServerConfig) then,
  ) = _$McpServerConfigCopyWithImpl<$Res, McpServerConfig>;
  @useResult
  $Res call({
    String id,
    String name,
    String url,
    bool enabled,
    bool requiresAuth,
    DateTime createdAt,
    Map<String, String> headersMasked,
  });
}

/// @nodoc
class _$McpServerConfigCopyWithImpl<$Res, $Val extends McpServerConfig>
    implements $McpServerConfigCopyWith<$Res> {
  _$McpServerConfigCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of McpServerConfig
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? url = null,
    Object? enabled = null,
    Object? requiresAuth = null,
    Object? createdAt = null,
    Object? headersMasked = null,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            name: null == name
                ? _value.name
                : name // ignore: cast_nullable_to_non_nullable
                      as String,
            url: null == url
                ? _value.url
                : url // ignore: cast_nullable_to_non_nullable
                      as String,
            enabled: null == enabled
                ? _value.enabled
                : enabled // ignore: cast_nullable_to_non_nullable
                      as bool,
            requiresAuth: null == requiresAuth
                ? _value.requiresAuth
                : requiresAuth // ignore: cast_nullable_to_non_nullable
                      as bool,
            createdAt: null == createdAt
                ? _value.createdAt
                : createdAt // ignore: cast_nullable_to_non_nullable
                      as DateTime,
            headersMasked: null == headersMasked
                ? _value.headersMasked
                : headersMasked // ignore: cast_nullable_to_non_nullable
                      as Map<String, String>,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$McpServerConfigImplCopyWith<$Res>
    implements $McpServerConfigCopyWith<$Res> {
  factory _$$McpServerConfigImplCopyWith(
    _$McpServerConfigImpl value,
    $Res Function(_$McpServerConfigImpl) then,
  ) = __$$McpServerConfigImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String name,
    String url,
    bool enabled,
    bool requiresAuth,
    DateTime createdAt,
    Map<String, String> headersMasked,
  });
}

/// @nodoc
class __$$McpServerConfigImplCopyWithImpl<$Res>
    extends _$McpServerConfigCopyWithImpl<$Res, _$McpServerConfigImpl>
    implements _$$McpServerConfigImplCopyWith<$Res> {
  __$$McpServerConfigImplCopyWithImpl(
    _$McpServerConfigImpl _value,
    $Res Function(_$McpServerConfigImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of McpServerConfig
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? url = null,
    Object? enabled = null,
    Object? requiresAuth = null,
    Object? createdAt = null,
    Object? headersMasked = null,
  }) {
    return _then(
      _$McpServerConfigImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        name: null == name
            ? _value.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        url: null == url
            ? _value.url
            : url // ignore: cast_nullable_to_non_nullable
                  as String,
        enabled: null == enabled
            ? _value.enabled
            : enabled // ignore: cast_nullable_to_non_nullable
                  as bool,
        requiresAuth: null == requiresAuth
            ? _value.requiresAuth
            : requiresAuth // ignore: cast_nullable_to_non_nullable
                  as bool,
        createdAt: null == createdAt
            ? _value.createdAt
            : createdAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        headersMasked: null == headersMasked
            ? _value._headersMasked
            : headersMasked // ignore: cast_nullable_to_non_nullable
                  as Map<String, String>,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$McpServerConfigImpl implements _McpServerConfig {
  const _$McpServerConfigImpl({
    required this.id,
    required this.name,
    required this.url,
    required this.enabled,
    this.requiresAuth = false,
    required this.createdAt,
    final Map<String, String> headersMasked = const {},
  }) : _headersMasked = headersMasked;

  factory _$McpServerConfigImpl.fromJson(Map<String, dynamic> json) =>
      _$$McpServerConfigImplFromJson(json);

  @override
  final String id;
  @override
  final String name;
  @override
  final String url;
  @override
  final bool enabled;
  @override
  @JsonKey()
  final bool requiresAuth;
  @override
  final DateTime createdAt;
  final Map<String, String> _headersMasked;
  @override
  @JsonKey()
  Map<String, String> get headersMasked {
    if (_headersMasked is EqualUnmodifiableMapView) return _headersMasked;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableMapView(_headersMasked);
  }

  @override
  String toString() {
    return 'McpServerConfig(id: $id, name: $name, url: $url, enabled: $enabled, requiresAuth: $requiresAuth, createdAt: $createdAt, headersMasked: $headersMasked)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$McpServerConfigImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.url, url) || other.url == url) &&
            (identical(other.enabled, enabled) || other.enabled == enabled) &&
            (identical(other.requiresAuth, requiresAuth) ||
                other.requiresAuth == requiresAuth) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
            const DeepCollectionEquality().equals(
              other._headersMasked,
              _headersMasked,
            ));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    name,
    url,
    enabled,
    requiresAuth,
    createdAt,
    const DeepCollectionEquality().hash(_headersMasked),
  );

  /// Create a copy of McpServerConfig
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$McpServerConfigImplCopyWith<_$McpServerConfigImpl> get copyWith =>
      __$$McpServerConfigImplCopyWithImpl<_$McpServerConfigImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$McpServerConfigImplToJson(this);
  }
}

abstract class _McpServerConfig implements McpServerConfig {
  const factory _McpServerConfig({
    required final String id,
    required final String name,
    required final String url,
    required final bool enabled,
    final bool requiresAuth,
    required final DateTime createdAt,
    final Map<String, String> headersMasked,
  }) = _$McpServerConfigImpl;

  factory _McpServerConfig.fromJson(Map<String, dynamic> json) =
      _$McpServerConfigImpl.fromJson;

  @override
  String get id;
  @override
  String get name;
  @override
  String get url;
  @override
  bool get enabled;
  @override
  bool get requiresAuth;
  @override
  DateTime get createdAt;
  @override
  Map<String, String> get headersMasked;

  /// Create a copy of McpServerConfig
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$McpServerConfigImplCopyWith<_$McpServerConfigImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
