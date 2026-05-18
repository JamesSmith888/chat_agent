// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'user_skill.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

UserSkill _$UserSkillFromJson(Map<String, dynamic> json) {
  return _UserSkill.fromJson(json);
}

/// @nodoc
mixin _$UserSkill {
  String get id => throw _privateConstructorUsedError;
  String get name => throw _privateConstructorUsedError;
  String get description => throw _privateConstructorUsedError;
  String get body => throw _privateConstructorUsedError;
  bool get enabled => throw _privateConstructorUsedError;
  DateTime get createdAt =>
      throw _privateConstructorUsedError; // Optional Agent Skills frontmatter fields
  String? get license => throw _privateConstructorUsedError;
  String? get compatibility => throw _privateConstructorUsedError;
  Map<String, dynamic>? get metadata => throw _privateConstructorUsedError;
  String? get allowedTools =>
      throw _privateConstructorUsedError; // Bundled files (Tier-3 resources)
  List<SkillFileInfo> get files => throw _privateConstructorUsedError;

  /// Serializes this UserSkill to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of UserSkill
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $UserSkillCopyWith<UserSkill> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $UserSkillCopyWith<$Res> {
  factory $UserSkillCopyWith(UserSkill value, $Res Function(UserSkill) then) =
      _$UserSkillCopyWithImpl<$Res, UserSkill>;
  @useResult
  $Res call({
    String id,
    String name,
    String description,
    String body,
    bool enabled,
    DateTime createdAt,
    String? license,
    String? compatibility,
    Map<String, dynamic>? metadata,
    String? allowedTools,
    List<SkillFileInfo> files,
  });
}

/// @nodoc
class _$UserSkillCopyWithImpl<$Res, $Val extends UserSkill>
    implements $UserSkillCopyWith<$Res> {
  _$UserSkillCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of UserSkill
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? description = null,
    Object? body = null,
    Object? enabled = null,
    Object? createdAt = null,
    Object? license = freezed,
    Object? compatibility = freezed,
    Object? metadata = freezed,
    Object? allowedTools = freezed,
    Object? files = null,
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
            description: null == description
                ? _value.description
                : description // ignore: cast_nullable_to_non_nullable
                      as String,
            body: null == body
                ? _value.body
                : body // ignore: cast_nullable_to_non_nullable
                      as String,
            enabled: null == enabled
                ? _value.enabled
                : enabled // ignore: cast_nullable_to_non_nullable
                      as bool,
            createdAt: null == createdAt
                ? _value.createdAt
                : createdAt // ignore: cast_nullable_to_non_nullable
                      as DateTime,
            license: freezed == license
                ? _value.license
                : license // ignore: cast_nullable_to_non_nullable
                      as String?,
            compatibility: freezed == compatibility
                ? _value.compatibility
                : compatibility // ignore: cast_nullable_to_non_nullable
                      as String?,
            metadata: freezed == metadata
                ? _value.metadata
                : metadata // ignore: cast_nullable_to_non_nullable
                      as Map<String, dynamic>?,
            allowedTools: freezed == allowedTools
                ? _value.allowedTools
                : allowedTools // ignore: cast_nullable_to_non_nullable
                      as String?,
            files: null == files
                ? _value.files
                : files // ignore: cast_nullable_to_non_nullable
                      as List<SkillFileInfo>,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$UserSkillImplCopyWith<$Res>
    implements $UserSkillCopyWith<$Res> {
  factory _$$UserSkillImplCopyWith(
    _$UserSkillImpl value,
    $Res Function(_$UserSkillImpl) then,
  ) = __$$UserSkillImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String name,
    String description,
    String body,
    bool enabled,
    DateTime createdAt,
    String? license,
    String? compatibility,
    Map<String, dynamic>? metadata,
    String? allowedTools,
    List<SkillFileInfo> files,
  });
}

/// @nodoc
class __$$UserSkillImplCopyWithImpl<$Res>
    extends _$UserSkillCopyWithImpl<$Res, _$UserSkillImpl>
    implements _$$UserSkillImplCopyWith<$Res> {
  __$$UserSkillImplCopyWithImpl(
    _$UserSkillImpl _value,
    $Res Function(_$UserSkillImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of UserSkill
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? description = null,
    Object? body = null,
    Object? enabled = null,
    Object? createdAt = null,
    Object? license = freezed,
    Object? compatibility = freezed,
    Object? metadata = freezed,
    Object? allowedTools = freezed,
    Object? files = null,
  }) {
    return _then(
      _$UserSkillImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        name: null == name
            ? _value.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        description: null == description
            ? _value.description
            : description // ignore: cast_nullable_to_non_nullable
                  as String,
        body: null == body
            ? _value.body
            : body // ignore: cast_nullable_to_non_nullable
                  as String,
        enabled: null == enabled
            ? _value.enabled
            : enabled // ignore: cast_nullable_to_non_nullable
                  as bool,
        createdAt: null == createdAt
            ? _value.createdAt
            : createdAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        license: freezed == license
            ? _value.license
            : license // ignore: cast_nullable_to_non_nullable
                  as String?,
        compatibility: freezed == compatibility
            ? _value.compatibility
            : compatibility // ignore: cast_nullable_to_non_nullable
                  as String?,
        metadata: freezed == metadata
            ? _value._metadata
            : metadata // ignore: cast_nullable_to_non_nullable
                  as Map<String, dynamic>?,
        allowedTools: freezed == allowedTools
            ? _value.allowedTools
            : allowedTools // ignore: cast_nullable_to_non_nullable
                  as String?,
        files: null == files
            ? _value._files
            : files // ignore: cast_nullable_to_non_nullable
                  as List<SkillFileInfo>,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$UserSkillImpl implements _UserSkill {
  const _$UserSkillImpl({
    required this.id,
    required this.name,
    required this.description,
    required this.body,
    required this.enabled,
    required this.createdAt,
    this.license,
    this.compatibility,
    final Map<String, dynamic>? metadata,
    this.allowedTools,
    final List<SkillFileInfo> files = const [],
  }) : _metadata = metadata,
       _files = files;

  factory _$UserSkillImpl.fromJson(Map<String, dynamic> json) =>
      _$$UserSkillImplFromJson(json);

  @override
  final String id;
  @override
  final String name;
  @override
  final String description;
  @override
  final String body;
  @override
  final bool enabled;
  @override
  final DateTime createdAt;
  // Optional Agent Skills frontmatter fields
  @override
  final String? license;
  @override
  final String? compatibility;
  final Map<String, dynamic>? _metadata;
  @override
  Map<String, dynamic>? get metadata {
    final value = _metadata;
    if (value == null) return null;
    if (_metadata is EqualUnmodifiableMapView) return _metadata;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableMapView(value);
  }

  @override
  final String? allowedTools;
  // Bundled files (Tier-3 resources)
  final List<SkillFileInfo> _files;
  // Bundled files (Tier-3 resources)
  @override
  @JsonKey()
  List<SkillFileInfo> get files {
    if (_files is EqualUnmodifiableListView) return _files;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_files);
  }

  @override
  String toString() {
    return 'UserSkill(id: $id, name: $name, description: $description, body: $body, enabled: $enabled, createdAt: $createdAt, license: $license, compatibility: $compatibility, metadata: $metadata, allowedTools: $allowedTools, files: $files)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$UserSkillImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.description, description) ||
                other.description == description) &&
            (identical(other.body, body) || other.body == body) &&
            (identical(other.enabled, enabled) || other.enabled == enabled) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
            (identical(other.license, license) || other.license == license) &&
            (identical(other.compatibility, compatibility) ||
                other.compatibility == compatibility) &&
            const DeepCollectionEquality().equals(other._metadata, _metadata) &&
            (identical(other.allowedTools, allowedTools) ||
                other.allowedTools == allowedTools) &&
            const DeepCollectionEquality().equals(other._files, _files));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    name,
    description,
    body,
    enabled,
    createdAt,
    license,
    compatibility,
    const DeepCollectionEquality().hash(_metadata),
    allowedTools,
    const DeepCollectionEquality().hash(_files),
  );

  /// Create a copy of UserSkill
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$UserSkillImplCopyWith<_$UserSkillImpl> get copyWith =>
      __$$UserSkillImplCopyWithImpl<_$UserSkillImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$UserSkillImplToJson(this);
  }
}

abstract class _UserSkill implements UserSkill {
  const factory _UserSkill({
    required final String id,
    required final String name,
    required final String description,
    required final String body,
    required final bool enabled,
    required final DateTime createdAt,
    final String? license,
    final String? compatibility,
    final Map<String, dynamic>? metadata,
    final String? allowedTools,
    final List<SkillFileInfo> files,
  }) = _$UserSkillImpl;

  factory _UserSkill.fromJson(Map<String, dynamic> json) =
      _$UserSkillImpl.fromJson;

  @override
  String get id;
  @override
  String get name;
  @override
  String get description;
  @override
  String get body;
  @override
  bool get enabled;
  @override
  DateTime get createdAt; // Optional Agent Skills frontmatter fields
  @override
  String? get license;
  @override
  String? get compatibility;
  @override
  Map<String, dynamic>? get metadata;
  @override
  String? get allowedTools; // Bundled files (Tier-3 resources)
  @override
  List<SkillFileInfo> get files;

  /// Create a copy of UserSkill
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$UserSkillImplCopyWith<_$UserSkillImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
