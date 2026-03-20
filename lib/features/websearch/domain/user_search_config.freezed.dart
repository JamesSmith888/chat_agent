// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'user_search_config.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

UserSearchConfig _$UserSearchConfigFromJson(Map<String, dynamic> json) {
  return _UserSearchConfig.fromJson(json);
}

/// @nodoc
mixin _$UserSearchConfig {
  String get id => throw _privateConstructorUsedError;
  String get provider => throw _privateConstructorUsedError;
  String get maskedApiKey => throw _privateConstructorUsedError;
  bool get active => throw _privateConstructorUsedError;
  DateTime get createdAt => throw _privateConstructorUsedError;
  DateTime get updatedAt => throw _privateConstructorUsedError;

  /// Serializes this UserSearchConfig to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of UserSearchConfig
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $UserSearchConfigCopyWith<UserSearchConfig> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $UserSearchConfigCopyWith<$Res> {
  factory $UserSearchConfigCopyWith(
    UserSearchConfig value,
    $Res Function(UserSearchConfig) then,
  ) = _$UserSearchConfigCopyWithImpl<$Res, UserSearchConfig>;
  @useResult
  $Res call({
    String id,
    String provider,
    String maskedApiKey,
    bool active,
    DateTime createdAt,
    DateTime updatedAt,
  });
}

/// @nodoc
class _$UserSearchConfigCopyWithImpl<$Res, $Val extends UserSearchConfig>
    implements $UserSearchConfigCopyWith<$Res> {
  _$UserSearchConfigCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of UserSearchConfig
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? provider = null,
    Object? maskedApiKey = null,
    Object? active = null,
    Object? createdAt = null,
    Object? updatedAt = null,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            provider: null == provider
                ? _value.provider
                : provider // ignore: cast_nullable_to_non_nullable
                      as String,
            maskedApiKey: null == maskedApiKey
                ? _value.maskedApiKey
                : maskedApiKey // ignore: cast_nullable_to_non_nullable
                      as String,
            active: null == active
                ? _value.active
                : active // ignore: cast_nullable_to_non_nullable
                      as bool,
            createdAt: null == createdAt
                ? _value.createdAt
                : createdAt // ignore: cast_nullable_to_non_nullable
                      as DateTime,
            updatedAt: null == updatedAt
                ? _value.updatedAt
                : updatedAt // ignore: cast_nullable_to_non_nullable
                      as DateTime,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$UserSearchConfigImplCopyWith<$Res>
    implements $UserSearchConfigCopyWith<$Res> {
  factory _$$UserSearchConfigImplCopyWith(
    _$UserSearchConfigImpl value,
    $Res Function(_$UserSearchConfigImpl) then,
  ) = __$$UserSearchConfigImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String provider,
    String maskedApiKey,
    bool active,
    DateTime createdAt,
    DateTime updatedAt,
  });
}

/// @nodoc
class __$$UserSearchConfigImplCopyWithImpl<$Res>
    extends _$UserSearchConfigCopyWithImpl<$Res, _$UserSearchConfigImpl>
    implements _$$UserSearchConfigImplCopyWith<$Res> {
  __$$UserSearchConfigImplCopyWithImpl(
    _$UserSearchConfigImpl _value,
    $Res Function(_$UserSearchConfigImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of UserSearchConfig
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? provider = null,
    Object? maskedApiKey = null,
    Object? active = null,
    Object? createdAt = null,
    Object? updatedAt = null,
  }) {
    return _then(
      _$UserSearchConfigImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        provider: null == provider
            ? _value.provider
            : provider // ignore: cast_nullable_to_non_nullable
                  as String,
        maskedApiKey: null == maskedApiKey
            ? _value.maskedApiKey
            : maskedApiKey // ignore: cast_nullable_to_non_nullable
                  as String,
        active: null == active
            ? _value.active
            : active // ignore: cast_nullable_to_non_nullable
                  as bool,
        createdAt: null == createdAt
            ? _value.createdAt
            : createdAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        updatedAt: null == updatedAt
            ? _value.updatedAt
            : updatedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$UserSearchConfigImpl implements _UserSearchConfig {
  const _$UserSearchConfigImpl({
    required this.id,
    required this.provider,
    required this.maskedApiKey,
    required this.active,
    required this.createdAt,
    required this.updatedAt,
  });

  factory _$UserSearchConfigImpl.fromJson(Map<String, dynamic> json) =>
      _$$UserSearchConfigImplFromJson(json);

  @override
  final String id;
  @override
  final String provider;
  @override
  final String maskedApiKey;
  @override
  final bool active;
  @override
  final DateTime createdAt;
  @override
  final DateTime updatedAt;

  @override
  String toString() {
    return 'UserSearchConfig(id: $id, provider: $provider, maskedApiKey: $maskedApiKey, active: $active, createdAt: $createdAt, updatedAt: $updatedAt)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$UserSearchConfigImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.provider, provider) ||
                other.provider == provider) &&
            (identical(other.maskedApiKey, maskedApiKey) ||
                other.maskedApiKey == maskedApiKey) &&
            (identical(other.active, active) || other.active == active) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
            (identical(other.updatedAt, updatedAt) ||
                other.updatedAt == updatedAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    provider,
    maskedApiKey,
    active,
    createdAt,
    updatedAt,
  );

  /// Create a copy of UserSearchConfig
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$UserSearchConfigImplCopyWith<_$UserSearchConfigImpl> get copyWith =>
      __$$UserSearchConfigImplCopyWithImpl<_$UserSearchConfigImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$UserSearchConfigImplToJson(this);
  }
}

abstract class _UserSearchConfig implements UserSearchConfig {
  const factory _UserSearchConfig({
    required final String id,
    required final String provider,
    required final String maskedApiKey,
    required final bool active,
    required final DateTime createdAt,
    required final DateTime updatedAt,
  }) = _$UserSearchConfigImpl;

  factory _UserSearchConfig.fromJson(Map<String, dynamic> json) =
      _$UserSearchConfigImpl.fromJson;

  @override
  String get id;
  @override
  String get provider;
  @override
  String get maskedApiKey;
  @override
  bool get active;
  @override
  DateTime get createdAt;
  @override
  DateTime get updatedAt;

  /// Create a copy of UserSearchConfig
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$UserSearchConfigImplCopyWith<_$UserSearchConfigImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
