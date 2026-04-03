// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'skill_file_info.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

SkillFileInfo _$SkillFileInfoFromJson(Map<String, dynamic> json) {
  return _SkillFileInfo.fromJson(json);
}

/// @nodoc
mixin _$SkillFileInfo {
  String get id => throw _privateConstructorUsedError;
  String get filename => throw _privateConstructorUsedError;
  DateTime get createdAt => throw _privateConstructorUsedError;
  DateTime get updatedAt => throw _privateConstructorUsedError;

  /// Serializes this SkillFileInfo to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of SkillFileInfo
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $SkillFileInfoCopyWith<SkillFileInfo> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $SkillFileInfoCopyWith<$Res> {
  factory $SkillFileInfoCopyWith(
    SkillFileInfo value,
    $Res Function(SkillFileInfo) then,
  ) = _$SkillFileInfoCopyWithImpl<$Res, SkillFileInfo>;
  @useResult
  $Res call({
    String id,
    String filename,
    DateTime createdAt,
    DateTime updatedAt,
  });
}

/// @nodoc
class _$SkillFileInfoCopyWithImpl<$Res, $Val extends SkillFileInfo>
    implements $SkillFileInfoCopyWith<$Res> {
  _$SkillFileInfoCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of SkillFileInfo
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? filename = null,
    Object? createdAt = null,
    Object? updatedAt = null,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            filename: null == filename
                ? _value.filename
                : filename // ignore: cast_nullable_to_non_nullable
                      as String,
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
abstract class _$$SkillFileInfoImplCopyWith<$Res>
    implements $SkillFileInfoCopyWith<$Res> {
  factory _$$SkillFileInfoImplCopyWith(
    _$SkillFileInfoImpl value,
    $Res Function(_$SkillFileInfoImpl) then,
  ) = __$$SkillFileInfoImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String filename,
    DateTime createdAt,
    DateTime updatedAt,
  });
}

/// @nodoc
class __$$SkillFileInfoImplCopyWithImpl<$Res>
    extends _$SkillFileInfoCopyWithImpl<$Res, _$SkillFileInfoImpl>
    implements _$$SkillFileInfoImplCopyWith<$Res> {
  __$$SkillFileInfoImplCopyWithImpl(
    _$SkillFileInfoImpl _value,
    $Res Function(_$SkillFileInfoImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of SkillFileInfo
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? filename = null,
    Object? createdAt = null,
    Object? updatedAt = null,
  }) {
    return _then(
      _$SkillFileInfoImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        filename: null == filename
            ? _value.filename
            : filename // ignore: cast_nullable_to_non_nullable
                  as String,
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
class _$SkillFileInfoImpl implements _SkillFileInfo {
  const _$SkillFileInfoImpl({
    required this.id,
    required this.filename,
    required this.createdAt,
    required this.updatedAt,
  });

  factory _$SkillFileInfoImpl.fromJson(Map<String, dynamic> json) =>
      _$$SkillFileInfoImplFromJson(json);

  @override
  final String id;
  @override
  final String filename;
  @override
  final DateTime createdAt;
  @override
  final DateTime updatedAt;

  @override
  String toString() {
    return 'SkillFileInfo(id: $id, filename: $filename, createdAt: $createdAt, updatedAt: $updatedAt)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$SkillFileInfoImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.filename, filename) ||
                other.filename == filename) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
            (identical(other.updatedAt, updatedAt) ||
                other.updatedAt == updatedAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode =>
      Object.hash(runtimeType, id, filename, createdAt, updatedAt);

  /// Create a copy of SkillFileInfo
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$SkillFileInfoImplCopyWith<_$SkillFileInfoImpl> get copyWith =>
      __$$SkillFileInfoImplCopyWithImpl<_$SkillFileInfoImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$SkillFileInfoImplToJson(this);
  }
}

abstract class _SkillFileInfo implements SkillFileInfo {
  const factory _SkillFileInfo({
    required final String id,
    required final String filename,
    required final DateTime createdAt,
    required final DateTime updatedAt,
  }) = _$SkillFileInfoImpl;

  factory _SkillFileInfo.fromJson(Map<String, dynamic> json) =
      _$SkillFileInfoImpl.fromJson;

  @override
  String get id;
  @override
  String get filename;
  @override
  DateTime get createdAt;
  @override
  DateTime get updatedAt;

  /// Create a copy of SkillFileInfo
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$SkillFileInfoImplCopyWith<_$SkillFileInfoImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
