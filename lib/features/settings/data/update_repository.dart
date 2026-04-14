import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../core/constants/app_constants.dart';
import '../domain/app_release.dart';

/// Provider for the installed app's package info (version, build number, etc.).
final packageInfoProvider = FutureProvider<PackageInfo>((ref) {
  return PackageInfo.fromPlatform();
});

final updateRepositoryProvider = Provider<UpdateRepository>((ref) {
  return UpdateRepository();
});

/// Repository responsible for querying Gitee / GitHub release APIs and
/// determining whether a newer version of the app is available.
///
/// Strategy: Gitee is tried first (default); on any error, GitHub is used as
/// fallback. Both APIs are queried with the same semver comparison logic.
class UpdateRepository {
  static const _connectTimeout = Duration(seconds: 15);
  static const _receiveTimeout = Duration(seconds: 15);

  /// A dedicated Dio instance for external update APIs. This intentionally
  /// does NOT use [dioProvider] so that the app's auth interceptors are not
  /// applied to Gitee / GitHub requests.
  late final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: _connectTimeout,
      receiveTimeout: _receiveTimeout,
      headers: {
        'Accept': 'application/json',
        'User-Agent': '${AppConstants.giteeRepo}-flutter-app',
      },
    ),
  );

  /// Returns an [AppRelease] if a stable release newer than [currentVersion]
  /// is found, or `null` if the app is already up-to-date.
  ///
  /// Queries Gitee first; falls back to GitHub on any failure.
  /// Throws the last error if both sources fail.
  Future<AppRelease?> checkForUpdate(String currentVersion) async {
    try {
      return await _checkGitee(currentVersion);
    } catch (_) {
      return await _checkGithub(currentVersion);
    }
  }

  Future<AppRelease?> _checkGitee(String currentVersion) async {
    final url =
        'https://gitee.com/api/v5/repos/${AppConstants.giteeOwner}/${AppConstants.giteeRepo}'
        '/releases?page=1&per_page=20&direction=desc';
    final res = await _dio.get<List<dynamic>>(url);
    return _latestRelease(
      res.data ?? [],
      currentVersion,
      urlOf: (r) {
        final tag = r['tag_name'] as String;
        return 'https://gitee.com/${AppConstants.giteeOwner}/${AppConstants.giteeRepo}/releases/tag/$tag';
      },
    );
  }

  Future<AppRelease?> _checkGithub(String currentVersion) async {
    final url =
        'https://api.github.com/repos/${AppConstants.githubOwner}/${AppConstants.githubRepo}'
        '/releases?per_page=20';
    final res = await _dio.get<List<dynamic>>(
      url,
      options: Options(
        headers: {
          'Accept': 'application/vnd.github+json',
          'X-GitHub-Api-Version': '2022-11-28',
        },
      ),
    );
    return _latestRelease(
      res.data ?? [],
      currentVersion,
      urlOf: (r) =>
          r['html_url'] as String? ??
          'https://github.com/${AppConstants.githubOwner}/${AppConstants.githubRepo}/releases/tag/${r['tag_name']}',
    );
  }

  /// Finds the highest-version stable release from [releases] that is newer
  /// than [currentVersion]. Returns `null` if already up-to-date or no stable
  /// releases exist.
  AppRelease? _latestRelease(
    List<dynamic> releases,
    String currentVersion, {
    required String Function(Map<String, dynamic> r) urlOf,
  }) {
    final stable = releases
        .whereType<Map<String, dynamic>>()
        .where((r) => r['prerelease'] == false)
        .toList();

    if (stable.isEmpty) return null;

    final latest = stable.reduce((a, b) {
      final tagA = a['tag_name'] as String? ?? '';
      final tagB = b['tag_name'] as String? ?? '';
      return compareVersions(tagA, tagB) > 0 ? a : b;
    });

    final tag = latest['tag_name'] as String? ?? '';
    if (tag.isEmpty) return null;
    if (compareVersions(tag, currentVersion) <= 0) return null;

    return AppRelease(
      tagName: tag,
      releaseName: latest['name'] as String? ?? tag,
      releaseNotes: latest['body'] as String? ?? '',
      releaseUrl: urlOf(latest),
      preRelease: false,
      apkDownloadUrl: _findApkUrl(latest),
      dmgDownloadUrl: _findDmgUrl(latest),
    );
  }

  /// Extracts the direct download URL for the first .apk asset in a release,
  /// or returns null if no APK asset is attached.
  String? _findApkUrl(Map<String, dynamic> release) {
    return _findAssetUrl(release, '.apk');
  }

  /// Extracts the direct download URL for the first .dmg asset in a release,
  /// or returns null if no DMG asset is attached.
  String? _findDmgUrl(Map<String, dynamic> release) {
    return _findAssetUrl(release, '.dmg');
  }

  String? _findAssetUrl(Map<String, dynamic> release, String extension) {
    final assets = release['assets'];
    if (assets is! List) return null;
    for (final asset in assets) {
      if (asset is! Map<String, dynamic>) continue;
      final name = asset['name'] as String? ?? '';
      if (name.toLowerCase().endsWith(extension)) {
        final url = asset['browser_download_url'] as String?;
        if (url != null && url.isNotEmpty) return url;
      }
    }
    return null;
  }

  /// Compares two version strings semantically (e.g. "v1.2.3" vs "1.2.0").
  ///
  /// Leading `v` is stripped before comparison. Returns a positive number if
  /// [v1] > [v2], a negative number if [v1] < [v2], or 0 if equal.
  static int compareVersions(String v1, String v2) {
    final parts1 = _parseParts(v1);
    final parts2 = _parseParts(v2);
    final length = parts1.length > parts2.length
        ? parts1.length
        : parts2.length;
    for (var i = 0; i < length; i++) {
      final a = i < parts1.length ? parts1[i] : 0;
      final b = i < parts2.length ? parts2[i] : 0;
      if (a != b) return a - b;
    }
    return 0;
  }

  static List<int> _parseParts(String version) => version
      .replaceFirst(RegExp(r'^v'), '')
      .split('.')
      .map((s) => int.tryParse(s) ?? 0)
      .toList();
}
