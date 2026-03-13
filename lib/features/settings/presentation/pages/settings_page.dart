import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/locale/locale_provider.dart';
import '../../../../core/theme/theme_provider.dart';
import '../../../auth/data/auth_repository.dart';
import '../../data/update_repository.dart';
import '../../domain/app_release.dart';
import '../update_notifier.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  void _showHelpDialog(BuildContext context, String title, String content) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(MaterialLocalizations.of(context).okButtonLabel),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final themeMode = ref.watch(themeProvider);
    final locale = ref.watch(localeProvider);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final hasToken = ref.watch(_settingsHasTokenProvider);
    final isLoggedIn = hasToken.valueOrNull ?? false;
    final userInfo = ref.watch(_userInfoProvider);

    // Show update dialog when a new version is detected.
    ref.listen<UpdateState>(updateProvider, (previous, next) {
      if (next is UpdateAvailable && context.mounted) {
        _showUpdateDialog(context, next.release, l10n, colorScheme);
      }
    });

    final updateState = ref.watch(updateProvider);
    final currentVersionAsync = ref.watch(packageInfoProvider);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
        title: Text(l10n.settingsTitle),
      ),
      body: ListView(
        children: [
          const SizedBox(height: 8),

          // ── Account section ───────────────────────────────────────────────
          _SectionHeader(
              label: l10n.settingsAccount,
              colorScheme: colorScheme,
              theme: theme),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: isLoggedIn
                ? Column(
                    children: [
                      // User info header
                      Padding(
                        padding:
                            const EdgeInsets.fromLTRB(16, 16, 16, 12),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 24,
                              backgroundColor: colorScheme.primaryContainer,
                              child: Icon(
                                Icons.person_outline_rounded,
                                color: colorScheme.primary,
                                size: 26,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    userInfo.valueOrNull?.$1 ?? '',
                                    style: theme.textTheme.titleSmall
                                        ?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    userInfo.valueOrNull?.$2 ?? '',
                                    style: theme.textTheme.bodySmall
                                        ?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Divider(
                          indent: 16, endIndent: 16, height: 1),
                      ListTile(
                        leading: Icon(
                          Icons.extension_rounded,
                          color: colorScheme.primary,
                        ),
                        title: Row(
                          children: [
                            Text(l10n.mcpManageTools),
                            const SizedBox(width: 8),
                            InkWell(
                              onTap: () => _showHelpDialog(context, l10n.mcpHelpTitle, l10n.mcpHelpContent),
                              child: Icon(Icons.help_outline_rounded, size: 18, color: colorScheme.outline),
                            ),
                          ],
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => context.push(AppConstants.mcpSettingsPath),
                      ),
                      const Divider(
                          indent: 16, endIndent: 16, height: 1),
                      ListTile(
                        leading: Icon(
                          Icons.psychology_rounded,
                          color: colorScheme.primary,
                        ),
                        title: Row(
                          children: [
                            Text(l10n.skillsManageSkills),
                            const SizedBox(width: 8),
                            InkWell(
                              onTap: () => _showHelpDialog(context, l10n.skillsHelpTitle, l10n.skillsHelpContent),
                              child: Icon(Icons.help_outline_rounded, size: 18, color: colorScheme.outline),
                            ),
                          ],
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => context.push(AppConstants.skillsSettingsPath),
                      ),
                      const Divider(
                          indent: 16, endIndent: 16, height: 1),
                      ListTile(
                        leading: Icon(
                          Icons.key_rounded,
                          color: colorScheme.primary,
                        ),
                        title: Text(l10n.apiconfigManage),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => context.push(AppConstants.apiconfigSettingsPath),
                      ),
                      const Divider(
                          indent: 16, endIndent: 16, height: 1),
                      ListTile(
                        leading: Icon(Icons.logout_rounded,
                            color: colorScheme.error),
                        title: Text(
                          l10n.settingsLogout,
                          style: TextStyle(color: colorScheme.error),
                        ),
                        onTap: () => _confirmLogout(context, ref, l10n),
                      ),
                    ],
                  )
                : ListTile(
                    leading: CircleAvatar(
                      backgroundColor: colorScheme.primaryContainer,
                      child: Icon(
                        Icons.person_add_outlined,
                        color: colorScheme.primary,
                      ),
                    ),
                    title: Text(l10n.settingsLogin),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push(AppConstants.loginPath),
                  ),
          ),

          const SizedBox(height: 8),

          // ── Theme section ─────────────────────────────────────────────────
          _SectionHeader(
              label: l10n.settingsTheme,
              colorScheme: colorScheme,
              theme: theme),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Column(
              children: [
                _RadioOption(
                  icon: Icons.brightness_auto_rounded,
                  label: l10n.settingsThemeSystem,
                  value: ThemeMode.system,
                  groupValue: themeMode,
                  onTap: () => ref
                      .read(themeProvider.notifier)
                      .setTheme(ThemeMode.system),
                ),
                const Divider(indent: 20, endIndent: 20, height: 1),
                _RadioOption(
                  icon: Icons.light_mode_rounded,
                  label: l10n.settingsThemeLight,
                  value: ThemeMode.light,
                  groupValue: themeMode,
                  onTap: () => ref
                      .read(themeProvider.notifier)
                      .setTheme(ThemeMode.light),
                ),
                const Divider(indent: 20, endIndent: 20, height: 1),
                _RadioOption(
                  icon: Icons.dark_mode_rounded,
                  label: l10n.settingsThemeDark,
                  value: ThemeMode.dark,
                  groupValue: themeMode,
                  onTap: () => ref
                      .read(themeProvider.notifier)
                      .setTheme(ThemeMode.dark),
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // ── Language section ─────────────────────────────────────────────
          _SectionHeader(
              label: l10n.settingsLanguage,
              colorScheme: colorScheme,
              theme: theme),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Column(
              children: [
                _RadioOption<String>(
                  icon: Icons.language_rounded,
                  label: '中文',
                  value: 'zh',
                  groupValue: locale.languageCode,
                  onTap: () =>
                      ref.read(localeProvider.notifier).setLocale('zh'),
                ),
                const Divider(indent: 20, endIndent: 20, height: 1),
                _RadioOption<String>(
                  icon: Icons.language_rounded,
                  label: 'English',
                  value: 'en',
                  groupValue: locale.languageCode,
                  onTap: () =>
                      ref.read(localeProvider.notifier).setLocale('en'),
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // ── About section ──────────────────────────────────────────────────
          _SectionHeader(
              label: l10n.settingsAbout,
              colorScheme: colorScheme,
              theme: theme),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Column(
              children: [
                // Current version (read-only)
                ListTile(
                  leading: Icon(
                    Icons.info_outline_rounded,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  title: Text(l10n.settingsVersion),
                  trailing: Text(
                    currentVersionAsync.when(
                      data: (info) => 'v${info.version}',
                      loading: () => '',
                      error: (err, stack) => '',
                    ),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const Divider(indent: 16, endIndent: 16, height: 1),
                // Check for updates
                _buildCheckUpdateTile(
                    updateState, l10n, theme, colorScheme, ref),
              ],
            ),
          ),

          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildCheckUpdateTile(
    UpdateState updateState,
    AppLocalizations l10n,
    ThemeData theme,
    ColorScheme colorScheme,
    WidgetRef ref,
  ) {
    final isChecking = updateState is UpdateChecking;

    String? subtitle;
    Widget? trailing;
    Color? accentColor;

    switch (updateState) {
      case UpdateChecking():
        trailing = SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(
              strokeWidth: 2, color: colorScheme.primary),
        );
      case UpdateUpToDate():
        subtitle = l10n.settingsCheckUpdateUpToDate;
        trailing =
            Icon(Icons.check_circle_outline_rounded, color: Colors.green[600]);
      case UpdateAvailable(release: final rel):
        subtitle = l10n.settingsCheckUpdateNew(rel.tagName);
        trailing =
            Icon(Icons.new_releases_rounded, color: colorScheme.primary);
        accentColor = colorScheme.primary;
      case UpdateError():
        subtitle = l10n.settingsCheckUpdateError;
        trailing =
            Icon(Icons.error_outline_rounded, color: colorScheme.error);
      case UpdateIdle():
        trailing = const Icon(Icons.chevron_right_rounded);
    }

    return ListTile(
      leading:
          Icon(Icons.system_update_alt_rounded, color: accentColor),
      title: Text(
        l10n.settingsCheckUpdate,
        style:
            accentColor != null ? TextStyle(color: accentColor) : null,
      ),
      subtitle: subtitle != null ? Text(subtitle) : null,
      trailing: trailing,
      onTap: isChecking
          ? null
          : () => ref.read(updateProvider.notifier).checkForUpdate(),
    );
  }

  void _showUpdateDialog(
    BuildContext context,
    AppRelease release,
    AppLocalizations l10n,
    ColorScheme colorScheme,
  ) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.settingsUpdateAvailableTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.settingsUpdateAvailableContent(release.tagName)),
            if (release.releaseNotes.isNotEmpty) ...[
              const SizedBox(height: 12),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 200),
                child: SingleChildScrollView(
                  child: Text(
                    release.releaseNotes,
                    style: Theme.of(ctx).textTheme.bodySmall,
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l10n.settingsUpdateLater),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              final uri = Uri.parse(release.releaseUrl);
              try {
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              } catch (_) {
                // If the URL cannot be launched, silently ignore —
                // the user can visit the release URL manually.
              }
            },
            child: Text(l10n.settingsUpdateViewRelease),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmLogout(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.settingsLogoutConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.settingsLogoutConfirmNo),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              l10n.settingsLogoutConfirmYes,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        ],
      ),
    );

    if (confirm == true && context.mounted) {
      await ref.read(authRepositoryProvider).logout();
      ref.invalidate(authHasTokenProvider);
      ref.invalidate(_settingsHasTokenProvider);
      ref.invalidate(_userInfoProvider);
      if (context.mounted) context.pop();
    }
  }
}

final _settingsHasTokenProvider = FutureProvider<bool>((ref) async {
  return ref.watch(authRepositoryProvider).hasValidToken();
});

/// Returns (username, email) tuple from secure storage.
final _userInfoProvider = FutureProvider<(String, String)>((ref) async {
  final repo = ref.watch(authRepositoryProvider);
  final username = await repo.getUsername() ?? '';
  final email = await repo.getEmail() ?? '';
  return (username, email);
});

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.label,
    required this.colorScheme,
    required this.theme,
  });

  final String label;
  final ColorScheme colorScheme;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Text(
        label,
        style: theme.textTheme.labelLarge?.copyWith(
          color: colorScheme.primary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _RadioOption<T> extends StatelessWidget {
  const _RadioOption({
    required this.icon,
    required this.label,
    required this.value,
    required this.groupValue,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final T value;
  final T groupValue;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isSelected = value == groupValue;

    return ListTile(
      onTap: onTap,
      leading: Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: isSelected ? colorScheme.primary : colorScheme.outline,
            width: 2,
          ),
        ),
        child: isSelected
            ? Center(
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: colorScheme.primary,
                  ),
                ),
              )
            : null,
      ),
      title: Row(
        children: [
          Icon(
            icon,
            size: 22,
            color: isSelected
                ? colorScheme.primary
                : colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 12),
          Text(
            label,
            style: TextStyle(
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
              color: colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}
