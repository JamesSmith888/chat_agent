import 'package:freezed_annotation/freezed_annotation.dart';

import 'workspace_kind.dart';

export 'workspace_kind.dart';

part 'workspace.freezed.dart';
part 'workspace.g.dart';

/// User-declared **Agent Workspace** (project / context profile).
///
/// Distinct from the chat-internal "draft workspace" used by `save_draft` /
/// `verify_draft` (that one lives entirely on the Python side and is
/// invisible to the user).  The Workspace below is a UI-first concept the
/// user can create / pick / edit, that:
///
/// 1. Adds [rootPaths] to `DesktopToolExecutor`'s allow-listed sandbox so
///    desktop tools can read / write inside project folders the user
///    explicitly opted in to.
/// 2. Provides default save / source paths the agent uses when generating
///    images or exporting documents.
/// 3. Surfaces freeform [notes] and an optional name / description to the
///    Python instructions preamble so the model keeps the project context
///    in mind across turns.
///
/// All fields are optional except [id], [name], [createdAt], [updatedAt]
/// — UI flows can render meaningful empty states for everything else.
@freezed
class Workspace with _$Workspace {
  const factory Workspace({
    /// Stable identifier (UUID v4).  Persisted in
    /// `Conversation.workspaceId` so each conversation remembers its
    /// workspace selection.
    required String id,
    required String name,
    @Default('') String description,

    /// Execution surface this workspace targets.  Decided automatically at
    /// creation time and immutable afterwards — a PC workspace cannot be
    /// activated on a mobile-only Android surface and vice-versa.
    /// Defaults to [WorkspacePlatformKind.pc] for backward compatibility
    /// with records persisted before the field existed.
    @Default(WorkspacePlatformKind.pc) WorkspacePlatformKind platformKind,

    /// Where the workspace's files live.  Only
    /// [WorkspaceStorageKind.local] is implemented today;
    /// [WorkspaceStorageKind.cloud] is a reserved seam.
    @Default(WorkspaceStorageKind.local) WorkspaceStorageKind storageKind,

    /// Absolute directories the user explicitly grants the desktop
    /// executor access to.  Each entry is **sandbox-validated** against
    /// the system-dir blacklist before being stored (see
    /// [WorkspaceRepository.create] / [WorkspaceRepository.update]).
    /// Combined with the default user folders (Home / Desktop / Documents
    /// / Downloads / Projects / IdeaProjects) at runtime — workspace
    /// roots only **extend** the whitelist, never replace it.
    @Default(<String>[]) List<String> rootPaths,

    /// Default directory for `desktop__find_images_matching` /
    /// `desktop__index_images` when the model omits an explicit path.
    @Default('') String imageSourcePath,

    /// Default directory the agent uses for exported documents and
    /// freshly generated images (Python priority 0.5 — beats
    /// long-term memory preference, loses to inline per-call override).
    @Default('') String outputPath,

    /// Freeform user-provided notes the agent should keep in mind
    /// (constraints, terminology, target audience, etc.).
    @Default('') String notes,

    /// Compact developer context collected by the desktop client / PC worker:
    /// git branch/status, build-system hints, rules-file previews, and a
    /// dependency summary.  Full files, diffs, stdout, and lockfiles do not
    /// belong here; Python applies a second allow-list and size cap before
    /// rendering this into the dynamic prompt tail.
    @Default(<String, dynamic>{}) Map<String, dynamic> projectContext,

    /// Optional skill names the user prefers in this workspace.  Surfaced
    /// to the model in the workspace block; not enforced.
    @Default(<String>[]) List<String> preferredSkills,

    /// Optional preferred provider / model for this workspace.  UI hides
    /// these for anonymous users (no API config available).
    @Default('') String preferredModelProvider,
    @Default('') String preferredModel,

    required DateTime createdAt,
    required DateTime updatedAt,
    DateTime? lastUsedAt,
  }) = _Workspace;

  factory Workspace.fromJson(Map<String, dynamic> json) =>
      _$WorkspaceFromJson(json);
}

extension WorkspaceX on Workspace {
  /// Convert to the JSON envelope sent to Python on every chat request.
  ///
  /// Mirrors the allow-list enforced server-side by
  /// `app/agent/workspace.py::validate_workspace_payload` — fields that
  /// the server would drop are simply omitted here to keep network
  /// payloads minimal.  Empty strings collapse to absent keys.
  Map<String, dynamic> toRequestPayload() {
    final out = <String, dynamic>{
      'id': id,
      'name': name,
      // Surface-routing facts: required by the agent's tool-gate filter to
      // decide whether ``workspace__*`` tools are reachable.  Always emitted
      // (the server allow-lists them and ignores unknown values).
      'platform_kind': platformKind.isAndroid ? 'android' : 'pc',
      'storage_kind': storageKind.isCloud ? 'cloud' : 'local',
    };
    if (description.isNotEmpty) out['description'] = description;
    if (rootPaths.isNotEmpty) out['root_paths'] = rootPaths;
    if (imageSourcePath.isNotEmpty) out['image_source_path'] = imageSourcePath;
    if (outputPath.isNotEmpty) out['output_path'] = outputPath;
    if (notes.isNotEmpty) out['notes'] = notes;
    if (projectContext.isNotEmpty) out['project_context'] = projectContext;
    if (preferredSkills.isNotEmpty) out['preferred_skills'] = preferredSkills;
    if (preferredModelProvider.isNotEmpty) {
      out['preferred_model_provider'] = preferredModelProvider;
    }
    if (preferredModel.isNotEmpty) out['preferred_model'] = preferredModel;
    return out;
  }
}
