// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'local_mcp_server_config.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

LocalMcpServerConfig _$LocalMcpServerConfigFromJson(Map<String, dynamic> json) {
  return _LocalMcpServerConfig.fromJson(json);
}

/// @nodoc
mixin _$LocalMcpServerConfig {
  /// Stable UUID generated on first creation (persisted to local storage).
  String get id => throw _privateConstructorUsedError;

  /// Human-readable name shown in the Settings UI (e.g. "Filesystem").
  String get name => throw _privateConstructorUsedError;

  /// The executable to run.  Must be one of the allowed commands:
  /// npx, uvx, node, python, python3, deno, bun, or an absolute path.
  String get command => throw _privateConstructorUsedError;

  /// Arguments passed to [command] (e.g. ["-y", "@modelcontextprotocol/server-filesystem", "~/Desktop"]).
  List<String> get args => throw _privateConstructorUsedError;

  /// Extra environment variables merged on top of the clean baseline env.
  /// The baseline always contains PATH, HOME, LANG.
  Map<String, String> get env => throw _privateConstructorUsedError;

  /// Whether this server is enabled.  Disabled servers are not started
  /// when the worker connects.
  bool get enabled => throw _privateConstructorUsedError;

  /// Whether to start this server automatically when the worker connects.
  bool get autoStart => throw _privateConstructorUsedError;

  /// Creation timestamp.
  DateTime get createdAt => throw _privateConstructorUsedError;

  /// Serializes this LocalMcpServerConfig to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of LocalMcpServerConfig
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $LocalMcpServerConfigCopyWith<LocalMcpServerConfig> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $LocalMcpServerConfigCopyWith<$Res> {
  factory $LocalMcpServerConfigCopyWith(
    LocalMcpServerConfig value,
    $Res Function(LocalMcpServerConfig) then,
  ) = _$LocalMcpServerConfigCopyWithImpl<$Res, LocalMcpServerConfig>;
  @useResult
  $Res call({
    String id,
    String name,
    String command,
    List<String> args,
    Map<String, String> env,
    bool enabled,
    bool autoStart,
    DateTime createdAt,
  });
}

/// @nodoc
class _$LocalMcpServerConfigCopyWithImpl<
  $Res,
  $Val extends LocalMcpServerConfig
>
    implements $LocalMcpServerConfigCopyWith<$Res> {
  _$LocalMcpServerConfigCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of LocalMcpServerConfig
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? command = null,
    Object? args = null,
    Object? env = null,
    Object? enabled = null,
    Object? autoStart = null,
    Object? createdAt = null,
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
            command: null == command
                ? _value.command
                : command // ignore: cast_nullable_to_non_nullable
                      as String,
            args: null == args
                ? _value.args
                : args // ignore: cast_nullable_to_non_nullable
                      as List<String>,
            env: null == env
                ? _value.env
                : env // ignore: cast_nullable_to_non_nullable
                      as Map<String, String>,
            enabled: null == enabled
                ? _value.enabled
                : enabled // ignore: cast_nullable_to_non_nullable
                      as bool,
            autoStart: null == autoStart
                ? _value.autoStart
                : autoStart // ignore: cast_nullable_to_non_nullable
                      as bool,
            createdAt: null == createdAt
                ? _value.createdAt
                : createdAt // ignore: cast_nullable_to_non_nullable
                      as DateTime,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$LocalMcpServerConfigImplCopyWith<$Res>
    implements $LocalMcpServerConfigCopyWith<$Res> {
  factory _$$LocalMcpServerConfigImplCopyWith(
    _$LocalMcpServerConfigImpl value,
    $Res Function(_$LocalMcpServerConfigImpl) then,
  ) = __$$LocalMcpServerConfigImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String name,
    String command,
    List<String> args,
    Map<String, String> env,
    bool enabled,
    bool autoStart,
    DateTime createdAt,
  });
}

/// @nodoc
class __$$LocalMcpServerConfigImplCopyWithImpl<$Res>
    extends _$LocalMcpServerConfigCopyWithImpl<$Res, _$LocalMcpServerConfigImpl>
    implements _$$LocalMcpServerConfigImplCopyWith<$Res> {
  __$$LocalMcpServerConfigImplCopyWithImpl(
    _$LocalMcpServerConfigImpl _value,
    $Res Function(_$LocalMcpServerConfigImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of LocalMcpServerConfig
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? command = null,
    Object? args = null,
    Object? env = null,
    Object? enabled = null,
    Object? autoStart = null,
    Object? createdAt = null,
  }) {
    return _then(
      _$LocalMcpServerConfigImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        name: null == name
            ? _value.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        command: null == command
            ? _value.command
            : command // ignore: cast_nullable_to_non_nullable
                  as String,
        args: null == args
            ? _value._args
            : args // ignore: cast_nullable_to_non_nullable
                  as List<String>,
        env: null == env
            ? _value._env
            : env // ignore: cast_nullable_to_non_nullable
                  as Map<String, String>,
        enabled: null == enabled
            ? _value.enabled
            : enabled // ignore: cast_nullable_to_non_nullable
                  as bool,
        autoStart: null == autoStart
            ? _value.autoStart
            : autoStart // ignore: cast_nullable_to_non_nullable
                  as bool,
        createdAt: null == createdAt
            ? _value.createdAt
            : createdAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$LocalMcpServerConfigImpl implements _LocalMcpServerConfig {
  const _$LocalMcpServerConfigImpl({
    required this.id,
    required this.name,
    required this.command,
    final List<String> args = const [],
    final Map<String, String> env = const {},
    this.enabled = true,
    this.autoStart = true,
    required this.createdAt,
  }) : _args = args,
       _env = env;

  factory _$LocalMcpServerConfigImpl.fromJson(Map<String, dynamic> json) =>
      _$$LocalMcpServerConfigImplFromJson(json);

  /// Stable UUID generated on first creation (persisted to local storage).
  @override
  final String id;

  /// Human-readable name shown in the Settings UI (e.g. "Filesystem").
  @override
  final String name;

  /// The executable to run.  Must be one of the allowed commands:
  /// npx, uvx, node, python, python3, deno, bun, or an absolute path.
  @override
  final String command;

  /// Arguments passed to [command] (e.g. ["-y", "@modelcontextprotocol/server-filesystem", "~/Desktop"]).
  final List<String> _args;

  /// Arguments passed to [command] (e.g. ["-y", "@modelcontextprotocol/server-filesystem", "~/Desktop"]).
  @override
  @JsonKey()
  List<String> get args {
    if (_args is EqualUnmodifiableListView) return _args;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_args);
  }

  /// Extra environment variables merged on top of the clean baseline env.
  /// The baseline always contains PATH, HOME, LANG.
  final Map<String, String> _env;

  /// Extra environment variables merged on top of the clean baseline env.
  /// The baseline always contains PATH, HOME, LANG.
  @override
  @JsonKey()
  Map<String, String> get env {
    if (_env is EqualUnmodifiableMapView) return _env;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableMapView(_env);
  }

  /// Whether this server is enabled.  Disabled servers are not started
  /// when the worker connects.
  @override
  @JsonKey()
  final bool enabled;

  /// Whether to start this server automatically when the worker connects.
  @override
  @JsonKey()
  final bool autoStart;

  /// Creation timestamp.
  @override
  final DateTime createdAt;

  @override
  String toString() {
    return 'LocalMcpServerConfig(id: $id, name: $name, command: $command, args: $args, env: $env, enabled: $enabled, autoStart: $autoStart, createdAt: $createdAt)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$LocalMcpServerConfigImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.command, command) || other.command == command) &&
            const DeepCollectionEquality().equals(other._args, _args) &&
            const DeepCollectionEquality().equals(other._env, _env) &&
            (identical(other.enabled, enabled) || other.enabled == enabled) &&
            (identical(other.autoStart, autoStart) ||
                other.autoStart == autoStart) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    name,
    command,
    const DeepCollectionEquality().hash(_args),
    const DeepCollectionEquality().hash(_env),
    enabled,
    autoStart,
    createdAt,
  );

  /// Create a copy of LocalMcpServerConfig
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$LocalMcpServerConfigImplCopyWith<_$LocalMcpServerConfigImpl>
  get copyWith =>
      __$$LocalMcpServerConfigImplCopyWithImpl<_$LocalMcpServerConfigImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$LocalMcpServerConfigImplToJson(this);
  }
}

abstract class _LocalMcpServerConfig implements LocalMcpServerConfig {
  const factory _LocalMcpServerConfig({
    required final String id,
    required final String name,
    required final String command,
    final List<String> args,
    final Map<String, String> env,
    final bool enabled,
    final bool autoStart,
    required final DateTime createdAt,
  }) = _$LocalMcpServerConfigImpl;

  factory _LocalMcpServerConfig.fromJson(Map<String, dynamic> json) =
      _$LocalMcpServerConfigImpl.fromJson;

  /// Stable UUID generated on first creation (persisted to local storage).
  @override
  String get id;

  /// Human-readable name shown in the Settings UI (e.g. "Filesystem").
  @override
  String get name;

  /// The executable to run.  Must be one of the allowed commands:
  /// npx, uvx, node, python, python3, deno, bun, or an absolute path.
  @override
  String get command;

  /// Arguments passed to [command] (e.g. ["-y", "@modelcontextprotocol/server-filesystem", "~/Desktop"]).
  @override
  List<String> get args;

  /// Extra environment variables merged on top of the clean baseline env.
  /// The baseline always contains PATH, HOME, LANG.
  @override
  Map<String, String> get env;

  /// Whether this server is enabled.  Disabled servers are not started
  /// when the worker connects.
  @override
  bool get enabled;

  /// Whether to start this server automatically when the worker connects.
  @override
  bool get autoStart;

  /// Creation timestamp.
  @override
  DateTime get createdAt;

  /// Create a copy of LocalMcpServerConfig
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$LocalMcpServerConfigImplCopyWith<_$LocalMcpServerConfigImpl>
  get copyWith => throw _privateConstructorUsedError;
}
