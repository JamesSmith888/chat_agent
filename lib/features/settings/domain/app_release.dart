/// Represents a single release entry from Gitee or GitHub.
class AppRelease {
  const AppRelease({
    required this.tagName,
    required this.releaseName,
    required this.releaseNotes,
    required this.releaseUrl,
    required this.preRelease,
    this.apkDownloadUrl,
    this.dmgDownloadUrl,
  });

  /// Version tag, e.g. "v1.2.0".
  final String tagName;

  /// Human-readable release title.
  final String releaseName;

  /// Markdown changelog / release notes.
  final String releaseNotes;

  /// URL to the release page on Gitee or GitHub.
  final String releaseUrl;

  /// Whether this is a pre-release build.
  final bool preRelease;

  /// Direct download URL for the APK asset (Android only).
  /// Null when no .apk file is attached to the release.
  final String? apkDownloadUrl;

  /// Direct download URL for the DMG asset (macOS only).
  /// Null when no .dmg file is attached to the release.
  final String? dmgDownloadUrl;
}
