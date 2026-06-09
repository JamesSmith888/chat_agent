// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'workspace.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$WorkspaceImpl _$$WorkspaceImplFromJson(
  Map<String, dynamic> json,
) => _$WorkspaceImpl(
  id: json['id'] as String,
  name: json['name'] as String,
  description: json['description'] as String? ?? '',
  platformKind:
      $enumDecodeNullable(
        _$WorkspacePlatformKindEnumMap,
        json['platformKind'],
      ) ??
      WorkspacePlatformKind.pc,
  storageKind:
      $enumDecodeNullable(_$WorkspaceStorageKindEnumMap, json['storageKind']) ??
      WorkspaceStorageKind.local,
  rootPaths:
      (json['rootPaths'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const <String>[],
  imageSourcePath: json['imageSourcePath'] as String? ?? '',
  outputPath: json['outputPath'] as String? ?? '',
  notes: json['notes'] as String? ?? '',
  projectContext:
      json['projectContext'] as Map<String, dynamic>? ??
      const <String, dynamic>{},
  preferredSkills:
      (json['preferredSkills'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      const <String>[],
  preferredModelProvider: json['preferredModelProvider'] as String? ?? '',
  preferredModel: json['preferredModel'] as String? ?? '',
  createdAt: DateTime.parse(json['createdAt'] as String),
  updatedAt: DateTime.parse(json['updatedAt'] as String),
  lastUsedAt: json['lastUsedAt'] == null
      ? null
      : DateTime.parse(json['lastUsedAt'] as String),
);

Map<String, dynamic> _$$WorkspaceImplToJson(_$WorkspaceImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'description': instance.description,
      'platformKind': _$WorkspacePlatformKindEnumMap[instance.platformKind]!,
      'storageKind': _$WorkspaceStorageKindEnumMap[instance.storageKind]!,
      'rootPaths': instance.rootPaths,
      'imageSourcePath': instance.imageSourcePath,
      'outputPath': instance.outputPath,
      'notes': instance.notes,
      'projectContext': instance.projectContext,
      'preferredSkills': instance.preferredSkills,
      'preferredModelProvider': instance.preferredModelProvider,
      'preferredModel': instance.preferredModel,
      'createdAt': instance.createdAt.toIso8601String(),
      'updatedAt': instance.updatedAt.toIso8601String(),
      'lastUsedAt': instance.lastUsedAt?.toIso8601String(),
    };

const _$WorkspacePlatformKindEnumMap = {
  WorkspacePlatformKind.pc: 'pc',
  WorkspacePlatformKind.android: 'android',
};

const _$WorkspaceStorageKindEnumMap = {
  WorkspaceStorageKind.local: 'local',
  WorkspaceStorageKind.cloud: 'cloud',
};
