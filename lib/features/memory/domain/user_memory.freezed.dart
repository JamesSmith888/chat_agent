// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'user_memory.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

UserMemory _$UserMemoryFromJson(Map<String, dynamic> json) {
  return _UserMemory.fromJson(json);
}

/// @nodoc
mixin _$UserMemory {
  String get id => throw _privateConstructorUsedError;
  String get memoryType => throw _privateConstructorUsedError;
  String get namespace => throw _privateConstructorUsedError;
  String get memKey => throw _privateConstructorUsedError;
  Map<String, dynamic> get value => throw _privateConstructorUsedError;
  DateTime get createdAt => throw _privateConstructorUsedError;
  DateTime get updatedAt => throw _privateConstructorUsedError;

  /// Serializes this UserMemory to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of UserMemory
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $UserMemoryCopyWith<UserMemory> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $UserMemoryCopyWith<$Res> {
  factory $UserMemoryCopyWith(
    UserMemory value,
    $Res Function(UserMemory) then,
  ) = _$UserMemoryCopyWithImpl<$Res, UserMemory>;
  @useResult
  $Res call({
    String id,
    String memoryType,
    String namespace,
    String memKey,
    Map<String, dynamic> value,
    DateTime createdAt,
    DateTime updatedAt,
  });
}

/// @nodoc
class _$UserMemoryCopyWithImpl<$Res, $Val extends UserMemory>
    implements $UserMemoryCopyWith<$Res> {
  _$UserMemoryCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of UserMemory
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? memoryType = null,
    Object? namespace = null,
    Object? memKey = null,
    Object? value = null,
    Object? createdAt = null,
    Object? updatedAt = null,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            memoryType: null == memoryType
                ? _value.memoryType
                : memoryType // ignore: cast_nullable_to_non_nullable
                      as String,
            namespace: null == namespace
                ? _value.namespace
                : namespace // ignore: cast_nullable_to_non_nullable
                      as String,
            memKey: null == memKey
                ? _value.memKey
                : memKey // ignore: cast_nullable_to_non_nullable
                      as String,
            value: null == value
                ? _value.value
                : value // ignore: cast_nullable_to_non_nullable
                      as Map<String, dynamic>,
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
abstract class _$$UserMemoryImplCopyWith<$Res>
    implements $UserMemoryCopyWith<$Res> {
  factory _$$UserMemoryImplCopyWith(
    _$UserMemoryImpl value,
    $Res Function(_$UserMemoryImpl) then,
  ) = __$$UserMemoryImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String memoryType,
    String namespace,
    String memKey,
    Map<String, dynamic> value,
    DateTime createdAt,
    DateTime updatedAt,
  });
}

/// @nodoc
class __$$UserMemoryImplCopyWithImpl<$Res>
    extends _$UserMemoryCopyWithImpl<$Res, _$UserMemoryImpl>
    implements _$$UserMemoryImplCopyWith<$Res> {
  __$$UserMemoryImplCopyWithImpl(
    _$UserMemoryImpl _value,
    $Res Function(_$UserMemoryImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of UserMemory
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? memoryType = null,
    Object? namespace = null,
    Object? memKey = null,
    Object? value = null,
    Object? createdAt = null,
    Object? updatedAt = null,
  }) {
    return _then(
      _$UserMemoryImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        memoryType: null == memoryType
            ? _value.memoryType
            : memoryType // ignore: cast_nullable_to_non_nullable
                  as String,
        namespace: null == namespace
            ? _value.namespace
            : namespace // ignore: cast_nullable_to_non_nullable
                  as String,
        memKey: null == memKey
            ? _value.memKey
            : memKey // ignore: cast_nullable_to_non_nullable
                  as String,
        value: null == value
            ? _value._value
            : value // ignore: cast_nullable_to_non_nullable
                  as Map<String, dynamic>,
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
class _$UserMemoryImpl implements _UserMemory {
  const _$UserMemoryImpl({
    required this.id,
    required this.memoryType,
    required this.namespace,
    required this.memKey,
    required final Map<String, dynamic> value,
    required this.createdAt,
    required this.updatedAt,
  }) : _value = value;

  factory _$UserMemoryImpl.fromJson(Map<String, dynamic> json) =>
      _$$UserMemoryImplFromJson(json);

  @override
  final String id;
  @override
  final String memoryType;
  @override
  final String namespace;
  @override
  final String memKey;
  final Map<String, dynamic> _value;
  @override
  Map<String, dynamic> get value {
    if (_value is EqualUnmodifiableMapView) return _value;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableMapView(_value);
  }

  @override
  final DateTime createdAt;
  @override
  final DateTime updatedAt;

  @override
  String toString() {
    return 'UserMemory(id: $id, memoryType: $memoryType, namespace: $namespace, memKey: $memKey, value: $value, createdAt: $createdAt, updatedAt: $updatedAt)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$UserMemoryImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.memoryType, memoryType) ||
                other.memoryType == memoryType) &&
            (identical(other.namespace, namespace) ||
                other.namespace == namespace) &&
            (identical(other.memKey, memKey) || other.memKey == memKey) &&
            const DeepCollectionEquality().equals(other._value, _value) &&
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
    memoryType,
    namespace,
    memKey,
    const DeepCollectionEquality().hash(_value),
    createdAt,
    updatedAt,
  );

  /// Create a copy of UserMemory
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$UserMemoryImplCopyWith<_$UserMemoryImpl> get copyWith =>
      __$$UserMemoryImplCopyWithImpl<_$UserMemoryImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$UserMemoryImplToJson(this);
  }
}

abstract class _UserMemory implements UserMemory {
  const factory _UserMemory({
    required final String id,
    required final String memoryType,
    required final String namespace,
    required final String memKey,
    required final Map<String, dynamic> value,
    required final DateTime createdAt,
    required final DateTime updatedAt,
  }) = _$UserMemoryImpl;

  factory _UserMemory.fromJson(Map<String, dynamic> json) =
      _$UserMemoryImpl.fromJson;

  @override
  String get id;
  @override
  String get memoryType;
  @override
  String get namespace;
  @override
  String get memKey;
  @override
  Map<String, dynamic> get value;
  @override
  DateTime get createdAt;
  @override
  DateTime get updatedAt;

  /// Create a copy of UserMemory
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$UserMemoryImplCopyWith<_$UserMemoryImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
