// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'workspace.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

Workspace _$WorkspaceFromJson(Map<String, dynamic> json) {
  return _Workspace.fromJson(json);
}

/// @nodoc
mixin _$Workspace {
  /// Stable identifier (UUID v4).  Persisted in
  /// `Conversation.workspaceId` so each conversation remembers its
  /// workspace selection.
  String get id => throw _privateConstructorUsedError;
  String get name => throw _privateConstructorUsedError;
  String get description => throw _privateConstructorUsedError;

  /// Execution surface this workspace targets.  Decided automatically at
  /// creation time and immutable afterwards — a PC workspace cannot be
  /// activated on a mobile-only Android surface and vice-versa.
  /// Defaults to [WorkspacePlatformKind.pc] for backward compatibility
  /// with records persisted before the field existed.
  WorkspacePlatformKind get platformKind => throw _privateConstructorUsedError;

  /// Where the workspace's files live.  Only
  /// [WorkspaceStorageKind.local] is implemented today;
  /// [WorkspaceStorageKind.cloud] is a reserved seam.
  WorkspaceStorageKind get storageKind => throw _privateConstructorUsedError;

  /// Absolute directories the user explicitly grants the desktop
  /// executor access to.  Each entry is **sandbox-validated** against
  /// the system-dir blacklist before being stored (see
  /// [WorkspaceRepository.create] / [WorkspaceRepository.update]).
  /// Combined with the default user folders (Home / Desktop / Documents
  /// / Downloads / Projects / IdeaProjects) at runtime — workspace
  /// roots only **extend** the whitelist, never replace it.
  List<String> get rootPaths => throw _privateConstructorUsedError;

  /// Default directory for `desktop__find_images_matching` /
  /// `desktop__index_images` when the model omits an explicit path.
  String get imageSourcePath => throw _privateConstructorUsedError;

  /// Default directory the agent uses for exported documents and
  /// freshly generated images (Python priority 0.5 — beats
  /// long-term memory preference, loses to inline per-call override).
  String get outputPath => throw _privateConstructorUsedError;

  /// Freeform user-provided notes the agent should keep in mind
  /// (constraints, terminology, target audience, etc.).
  String get notes => throw _privateConstructorUsedError;

  /// Compact developer context collected by the desktop client / PC worker:
  /// git branch/status, build-system hints, rules-file previews, and a
  /// dependency summary.  Full files, diffs, stdout, and lockfiles do not
  /// belong here; Python applies a second allow-list and size cap before
  /// rendering this into the dynamic prompt tail.
  Map<String, dynamic> get projectContext => throw _privateConstructorUsedError;

  /// Optional skill names the user prefers in this workspace.  Surfaced
  /// to the model in the workspace block; not enforced.
  List<String> get preferredSkills => throw _privateConstructorUsedError;

  /// Optional preferred provider / model for this workspace.  UI hides
  /// these for anonymous users (no API config available).
  String get preferredModelProvider => throw _privateConstructorUsedError;
  String get preferredModel => throw _privateConstructorUsedError;
  DateTime get createdAt => throw _privateConstructorUsedError;
  DateTime get updatedAt => throw _privateConstructorUsedError;
  DateTime? get lastUsedAt => throw _privateConstructorUsedError;

  /// Serializes this Workspace to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of Workspace
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $WorkspaceCopyWith<Workspace> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $WorkspaceCopyWith<$Res> {
  factory $WorkspaceCopyWith(Workspace value, $Res Function(Workspace) then) =
      _$WorkspaceCopyWithImpl<$Res, Workspace>;
  @useResult
  $Res call({
    String id,
    String name,
    String description,
    WorkspacePlatformKind platformKind,
    WorkspaceStorageKind storageKind,
    List<String> rootPaths,
    String imageSourcePath,
    String outputPath,
    String notes,
    Map<String, dynamic> projectContext,
    List<String> preferredSkills,
    String preferredModelProvider,
    String preferredModel,
    DateTime createdAt,
    DateTime updatedAt,
    DateTime? lastUsedAt,
  });
}

/// @nodoc
class _$WorkspaceCopyWithImpl<$Res, $Val extends Workspace>
    implements $WorkspaceCopyWith<$Res> {
  _$WorkspaceCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of Workspace
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? description = null,
    Object? platformKind = null,
    Object? storageKind = null,
    Object? rootPaths = null,
    Object? imageSourcePath = null,
    Object? outputPath = null,
    Object? notes = null,
    Object? projectContext = null,
    Object? preferredSkills = null,
    Object? preferredModelProvider = null,
    Object? preferredModel = null,
    Object? createdAt = null,
    Object? updatedAt = null,
    Object? lastUsedAt = freezed,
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
            platformKind: null == platformKind
                ? _value.platformKind
                : platformKind // ignore: cast_nullable_to_non_nullable
                      as WorkspacePlatformKind,
            storageKind: null == storageKind
                ? _value.storageKind
                : storageKind // ignore: cast_nullable_to_non_nullable
                      as WorkspaceStorageKind,
            rootPaths: null == rootPaths
                ? _value.rootPaths
                : rootPaths // ignore: cast_nullable_to_non_nullable
                      as List<String>,
            imageSourcePath: null == imageSourcePath
                ? _value.imageSourcePath
                : imageSourcePath // ignore: cast_nullable_to_non_nullable
                      as String,
            outputPath: null == outputPath
                ? _value.outputPath
                : outputPath // ignore: cast_nullable_to_non_nullable
                      as String,
            notes: null == notes
                ? _value.notes
                : notes // ignore: cast_nullable_to_non_nullable
                      as String,
            projectContext: null == projectContext
                ? _value.projectContext
                : projectContext // ignore: cast_nullable_to_non_nullable
                      as Map<String, dynamic>,
            preferredSkills: null == preferredSkills
                ? _value.preferredSkills
                : preferredSkills // ignore: cast_nullable_to_non_nullable
                      as List<String>,
            preferredModelProvider: null == preferredModelProvider
                ? _value.preferredModelProvider
                : preferredModelProvider // ignore: cast_nullable_to_non_nullable
                      as String,
            preferredModel: null == preferredModel
                ? _value.preferredModel
                : preferredModel // ignore: cast_nullable_to_non_nullable
                      as String,
            createdAt: null == createdAt
                ? _value.createdAt
                : createdAt // ignore: cast_nullable_to_non_nullable
                      as DateTime,
            updatedAt: null == updatedAt
                ? _value.updatedAt
                : updatedAt // ignore: cast_nullable_to_non_nullable
                      as DateTime,
            lastUsedAt: freezed == lastUsedAt
                ? _value.lastUsedAt
                : lastUsedAt // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$WorkspaceImplCopyWith<$Res>
    implements $WorkspaceCopyWith<$Res> {
  factory _$$WorkspaceImplCopyWith(
    _$WorkspaceImpl value,
    $Res Function(_$WorkspaceImpl) then,
  ) = __$$WorkspaceImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String name,
    String description,
    WorkspacePlatformKind platformKind,
    WorkspaceStorageKind storageKind,
    List<String> rootPaths,
    String imageSourcePath,
    String outputPath,
    String notes,
    Map<String, dynamic> projectContext,
    List<String> preferredSkills,
    String preferredModelProvider,
    String preferredModel,
    DateTime createdAt,
    DateTime updatedAt,
    DateTime? lastUsedAt,
  });
}

/// @nodoc
class __$$WorkspaceImplCopyWithImpl<$Res>
    extends _$WorkspaceCopyWithImpl<$Res, _$WorkspaceImpl>
    implements _$$WorkspaceImplCopyWith<$Res> {
  __$$WorkspaceImplCopyWithImpl(
    _$WorkspaceImpl _value,
    $Res Function(_$WorkspaceImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of Workspace
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? description = null,
    Object? platformKind = null,
    Object? storageKind = null,
    Object? rootPaths = null,
    Object? imageSourcePath = null,
    Object? outputPath = null,
    Object? notes = null,
    Object? projectContext = null,
    Object? preferredSkills = null,
    Object? preferredModelProvider = null,
    Object? preferredModel = null,
    Object? createdAt = null,
    Object? updatedAt = null,
    Object? lastUsedAt = freezed,
  }) {
    return _then(
      _$WorkspaceImpl(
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
        platformKind: null == platformKind
            ? _value.platformKind
            : platformKind // ignore: cast_nullable_to_non_nullable
                  as WorkspacePlatformKind,
        storageKind: null == storageKind
            ? _value.storageKind
            : storageKind // ignore: cast_nullable_to_non_nullable
                  as WorkspaceStorageKind,
        rootPaths: null == rootPaths
            ? _value._rootPaths
            : rootPaths // ignore: cast_nullable_to_non_nullable
                  as List<String>,
        imageSourcePath: null == imageSourcePath
            ? _value.imageSourcePath
            : imageSourcePath // ignore: cast_nullable_to_non_nullable
                  as String,
        outputPath: null == outputPath
            ? _value.outputPath
            : outputPath // ignore: cast_nullable_to_non_nullable
                  as String,
        notes: null == notes
            ? _value.notes
            : notes // ignore: cast_nullable_to_non_nullable
                  as String,
        projectContext: null == projectContext
            ? _value._projectContext
            : projectContext // ignore: cast_nullable_to_non_nullable
                  as Map<String, dynamic>,
        preferredSkills: null == preferredSkills
            ? _value._preferredSkills
            : preferredSkills // ignore: cast_nullable_to_non_nullable
                  as List<String>,
        preferredModelProvider: null == preferredModelProvider
            ? _value.preferredModelProvider
            : preferredModelProvider // ignore: cast_nullable_to_non_nullable
                  as String,
        preferredModel: null == preferredModel
            ? _value.preferredModel
            : preferredModel // ignore: cast_nullable_to_non_nullable
                  as String,
        createdAt: null == createdAt
            ? _value.createdAt
            : createdAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        updatedAt: null == updatedAt
            ? _value.updatedAt
            : updatedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        lastUsedAt: freezed == lastUsedAt
            ? _value.lastUsedAt
            : lastUsedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$WorkspaceImpl implements _Workspace {
  const _$WorkspaceImpl({
    required this.id,
    required this.name,
    this.description = '',
    this.platformKind = WorkspacePlatformKind.pc,
    this.storageKind = WorkspaceStorageKind.local,
    final List<String> rootPaths = const <String>[],
    this.imageSourcePath = '',
    this.outputPath = '',
    this.notes = '',
    final Map<String, dynamic> projectContext = const <String, dynamic>{},
    final List<String> preferredSkills = const <String>[],
    this.preferredModelProvider = '',
    this.preferredModel = '',
    required this.createdAt,
    required this.updatedAt,
    this.lastUsedAt,
  }) : _rootPaths = rootPaths,
       _projectContext = projectContext,
       _preferredSkills = preferredSkills;

  factory _$WorkspaceImpl.fromJson(Map<String, dynamic> json) =>
      _$$WorkspaceImplFromJson(json);

  /// Stable identifier (UUID v4).  Persisted in
  /// `Conversation.workspaceId` so each conversation remembers its
  /// workspace selection.
  @override
  final String id;
  @override
  final String name;
  @override
  @JsonKey()
  final String description;

  /// Execution surface this workspace targets.  Decided automatically at
  /// creation time and immutable afterwards — a PC workspace cannot be
  /// activated on a mobile-only Android surface and vice-versa.
  /// Defaults to [WorkspacePlatformKind.pc] for backward compatibility
  /// with records persisted before the field existed.
  @override
  @JsonKey()
  final WorkspacePlatformKind platformKind;

  /// Where the workspace's files live.  Only
  /// [WorkspaceStorageKind.local] is implemented today;
  /// [WorkspaceStorageKind.cloud] is a reserved seam.
  @override
  @JsonKey()
  final WorkspaceStorageKind storageKind;

  /// Absolute directories the user explicitly grants the desktop
  /// executor access to.  Each entry is **sandbox-validated** against
  /// the system-dir blacklist before being stored (see
  /// [WorkspaceRepository.create] / [WorkspaceRepository.update]).
  /// Combined with the default user folders (Home / Desktop / Documents
  /// / Downloads / Projects / IdeaProjects) at runtime — workspace
  /// roots only **extend** the whitelist, never replace it.
  final List<String> _rootPaths;

  /// Absolute directories the user explicitly grants the desktop
  /// executor access to.  Each entry is **sandbox-validated** against
  /// the system-dir blacklist before being stored (see
  /// [WorkspaceRepository.create] / [WorkspaceRepository.update]).
  /// Combined with the default user folders (Home / Desktop / Documents
  /// / Downloads / Projects / IdeaProjects) at runtime — workspace
  /// roots only **extend** the whitelist, never replace it.
  @override
  @JsonKey()
  List<String> get rootPaths {
    if (_rootPaths is EqualUnmodifiableListView) return _rootPaths;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_rootPaths);
  }

  /// Default directory for `desktop__find_images_matching` /
  /// `desktop__index_images` when the model omits an explicit path.
  @override
  @JsonKey()
  final String imageSourcePath;

  /// Default directory the agent uses for exported documents and
  /// freshly generated images (Python priority 0.5 — beats
  /// long-term memory preference, loses to inline per-call override).
  @override
  @JsonKey()
  final String outputPath;

  /// Freeform user-provided notes the agent should keep in mind
  /// (constraints, terminology, target audience, etc.).
  @override
  @JsonKey()
  final String notes;

  /// Compact developer context collected by the desktop client / PC worker:
  /// git branch/status, build-system hints, rules-file previews, and a
  /// dependency summary.  Full files, diffs, stdout, and lockfiles do not
  /// belong here; Python applies a second allow-list and size cap before
  /// rendering this into the dynamic prompt tail.
  final Map<String, dynamic> _projectContext;

  /// Compact developer context collected by the desktop client / PC worker:
  /// git branch/status, build-system hints, rules-file previews, and a
  /// dependency summary.  Full files, diffs, stdout, and lockfiles do not
  /// belong here; Python applies a second allow-list and size cap before
  /// rendering this into the dynamic prompt tail.
  @override
  @JsonKey()
  Map<String, dynamic> get projectContext {
    if (_projectContext is EqualUnmodifiableMapView) return _projectContext;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableMapView(_projectContext);
  }

  /// Optional skill names the user prefers in this workspace.  Surfaced
  /// to the model in the workspace block; not enforced.
  final List<String> _preferredSkills;

  /// Optional skill names the user prefers in this workspace.  Surfaced
  /// to the model in the workspace block; not enforced.
  @override
  @JsonKey()
  List<String> get preferredSkills {
    if (_preferredSkills is EqualUnmodifiableListView) return _preferredSkills;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_preferredSkills);
  }

  /// Optional preferred provider / model for this workspace.  UI hides
  /// these for anonymous users (no API config available).
  @override
  @JsonKey()
  final String preferredModelProvider;
  @override
  @JsonKey()
  final String preferredModel;
  @override
  final DateTime createdAt;
  @override
  final DateTime updatedAt;
  @override
  final DateTime? lastUsedAt;

  @override
  String toString() {
    return 'Workspace(id: $id, name: $name, description: $description, platformKind: $platformKind, storageKind: $storageKind, rootPaths: $rootPaths, imageSourcePath: $imageSourcePath, outputPath: $outputPath, notes: $notes, projectContext: $projectContext, preferredSkills: $preferredSkills, preferredModelProvider: $preferredModelProvider, preferredModel: $preferredModel, createdAt: $createdAt, updatedAt: $updatedAt, lastUsedAt: $lastUsedAt)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$WorkspaceImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.description, description) ||
                other.description == description) &&
            (identical(other.platformKind, platformKind) ||
                other.platformKind == platformKind) &&
            (identical(other.storageKind, storageKind) ||
                other.storageKind == storageKind) &&
            const DeepCollectionEquality().equals(
              other._rootPaths,
              _rootPaths,
            ) &&
            (identical(other.imageSourcePath, imageSourcePath) ||
                other.imageSourcePath == imageSourcePath) &&
            (identical(other.outputPath, outputPath) ||
                other.outputPath == outputPath) &&
            (identical(other.notes, notes) || other.notes == notes) &&
            const DeepCollectionEquality().equals(
              other._projectContext,
              _projectContext,
            ) &&
            const DeepCollectionEquality().equals(
              other._preferredSkills,
              _preferredSkills,
            ) &&
            (identical(other.preferredModelProvider, preferredModelProvider) ||
                other.preferredModelProvider == preferredModelProvider) &&
            (identical(other.preferredModel, preferredModel) ||
                other.preferredModel == preferredModel) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
            (identical(other.updatedAt, updatedAt) ||
                other.updatedAt == updatedAt) &&
            (identical(other.lastUsedAt, lastUsedAt) ||
                other.lastUsedAt == lastUsedAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    name,
    description,
    platformKind,
    storageKind,
    const DeepCollectionEquality().hash(_rootPaths),
    imageSourcePath,
    outputPath,
    notes,
    const DeepCollectionEquality().hash(_projectContext),
    const DeepCollectionEquality().hash(_preferredSkills),
    preferredModelProvider,
    preferredModel,
    createdAt,
    updatedAt,
    lastUsedAt,
  );

  /// Create a copy of Workspace
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$WorkspaceImplCopyWith<_$WorkspaceImpl> get copyWith =>
      __$$WorkspaceImplCopyWithImpl<_$WorkspaceImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$WorkspaceImplToJson(this);
  }
}

abstract class _Workspace implements Workspace {
  const factory _Workspace({
    required final String id,
    required final String name,
    final String description,
    final WorkspacePlatformKind platformKind,
    final WorkspaceStorageKind storageKind,
    final List<String> rootPaths,
    final String imageSourcePath,
    final String outputPath,
    final String notes,
    final Map<String, dynamic> projectContext,
    final List<String> preferredSkills,
    final String preferredModelProvider,
    final String preferredModel,
    required final DateTime createdAt,
    required final DateTime updatedAt,
    final DateTime? lastUsedAt,
  }) = _$WorkspaceImpl;

  factory _Workspace.fromJson(Map<String, dynamic> json) =
      _$WorkspaceImpl.fromJson;

  /// Stable identifier (UUID v4).  Persisted in
  /// `Conversation.workspaceId` so each conversation remembers its
  /// workspace selection.
  @override
  String get id;
  @override
  String get name;
  @override
  String get description;

  /// Execution surface this workspace targets.  Decided automatically at
  /// creation time and immutable afterwards — a PC workspace cannot be
  /// activated on a mobile-only Android surface and vice-versa.
  /// Defaults to [WorkspacePlatformKind.pc] for backward compatibility
  /// with records persisted before the field existed.
  @override
  WorkspacePlatformKind get platformKind;

  /// Where the workspace's files live.  Only
  /// [WorkspaceStorageKind.local] is implemented today;
  /// [WorkspaceStorageKind.cloud] is a reserved seam.
  @override
  WorkspaceStorageKind get storageKind;

  /// Absolute directories the user explicitly grants the desktop
  /// executor access to.  Each entry is **sandbox-validated** against
  /// the system-dir blacklist before being stored (see
  /// [WorkspaceRepository.create] / [WorkspaceRepository.update]).
  /// Combined with the default user folders (Home / Desktop / Documents
  /// / Downloads / Projects / IdeaProjects) at runtime — workspace
  /// roots only **extend** the whitelist, never replace it.
  @override
  List<String> get rootPaths;

  /// Default directory for `desktop__find_images_matching` /
  /// `desktop__index_images` when the model omits an explicit path.
  @override
  String get imageSourcePath;

  /// Default directory the agent uses for exported documents and
  /// freshly generated images (Python priority 0.5 — beats
  /// long-term memory preference, loses to inline per-call override).
  @override
  String get outputPath;

  /// Freeform user-provided notes the agent should keep in mind
  /// (constraints, terminology, target audience, etc.).
  @override
  String get notes;

  /// Compact developer context collected by the desktop client / PC worker:
  /// git branch/status, build-system hints, rules-file previews, and a
  /// dependency summary.  Full files, diffs, stdout, and lockfiles do not
  /// belong here; Python applies a second allow-list and size cap before
  /// rendering this into the dynamic prompt tail.
  @override
  Map<String, dynamic> get projectContext;

  /// Optional skill names the user prefers in this workspace.  Surfaced
  /// to the model in the workspace block; not enforced.
  @override
  List<String> get preferredSkills;

  /// Optional preferred provider / model for this workspace.  UI hides
  /// these for anonymous users (no API config available).
  @override
  String get preferredModelProvider;
  @override
  String get preferredModel;
  @override
  DateTime get createdAt;
  @override
  DateTime get updatedAt;
  @override
  DateTime? get lastUsedAt;

  /// Create a copy of Workspace
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$WorkspaceImplCopyWith<_$WorkspaceImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
