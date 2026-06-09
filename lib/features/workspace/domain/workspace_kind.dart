import 'package:freezed_annotation/freezed_annotation.dart';

/// Which class of execution surface a [Workspace] targets.
///
/// A workspace is usable only on a matching surface:
///
/// * [WorkspacePlatformKind.pc] — desktop tool execution (local macOS /
///   Windows / Linux **or** a remote PC worker reachable from a mobile
///   client).  Root paths are real on-disk project folders.
/// * [WorkspacePlatformKind.android] — Android client without a reachable
///   PC worker.  The workspace owns a single app-private sandbox directory
///   (granted automatically at creation time); files are moved / browsed
///   through `dart:io` rather than `DesktopToolExecutor`.
///
/// The kind is decided automatically at creation time from the current
/// execution capability (see [currentExecutionKind]) and is shown to the
/// user as a read-only badge — it is **never** a free-form user choice,
/// because picking the wrong kind would produce a workspace the user can
/// never open on their device.
enum WorkspacePlatformKind {
  @JsonValue('pc')
  pc,
  @JsonValue('android')
  android,
}

/// Where a workspace's files physically live.
///
/// * [WorkspaceStorageKind.local] — on the user's own device / reachable
///   PC worker.  The only kind implemented today.
/// * [WorkspaceStorageKind.cloud] — account-bound server-side storage
///   (files uploaded to the backend).  Reserved as a forward-compatibility
///   seam: the enum value, persistence and UI affordance exist so cloud can
///   ship without a data migration, but creation of cloud workspaces is
///   disabled in the UI until the upload pipeline lands.
enum WorkspaceStorageKind {
  @JsonValue('local')
  local,
  @JsonValue('cloud')
  cloud,
}

extension WorkspacePlatformKindX on WorkspacePlatformKind {
  bool get isPc => this == WorkspacePlatformKind.pc;
  bool get isAndroid => this == WorkspacePlatformKind.android;
}

extension WorkspaceStorageKindX on WorkspaceStorageKind {
  bool get isLocal => this == WorkspaceStorageKind.local;
  bool get isCloud => this == WorkspaceStorageKind.cloud;
}

/// Resolve the [WorkspacePlatformKind] that the current runtime can actually
/// operate.
///
/// [desktopReachable] should be true when desktop tools can run for the
/// active conversation — i.e. the host is a desktop platform
/// (`DesktopToolExecutor.isSupported`) **or** a remote PC worker is selected
/// (`ChatState.targetDeviceId != null`).  When neither holds we are on a
/// mobile-only surface and must produce an Android workspace.
WorkspacePlatformKind currentExecutionKind({required bool desktopReachable}) {
  return desktopReachable
      ? WorkspacePlatformKind.pc
      : WorkspacePlatformKind.android;
}
