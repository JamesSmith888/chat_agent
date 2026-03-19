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
import 'system_prompt_page.dart';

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

    final hasToken = ref.watch(authHasTokenProvider);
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
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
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
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    userInfo.valueOrNull?.$1 ?? '',
                                    style: theme.textTheme.titleSmall
                                        ?.copyWith(fontWeight: FontWeight.w600),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    userInfo.valueOrNull?.$2 ?? '',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                        color: colorScheme.onSurfaceVariant),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Divider(indent: 16, endIndent: 16, height: 1),
                      ListTile(
                        leading: Icon(Icons.lock_outline_rounded,
                            color: colorScheme.onSurfaceVariant),
                        title: Text(l10n.settingsChangePassword),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () =>
                            context.push(AppConstants.changePasswordPath),
                      ),
                      const Divider(indent: 16, endIndent: 16, height: 1),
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

          // ── AI Config section (logged-in only) ───────────────────────────
          if (isLoggedIn) ...[
            const SizedBox(height: 8),
            _SectionHeader(
                label: l10n.settingsAiConfig,
                colorScheme: colorScheme,
                theme: theme),
            Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Column(
                children: [
                  Consumer(
                    builder: (context, ref, _) {
                      final currentPrompt = ref.watch(systemPromptProvider);
                      return ListTile(
                        leading: Icon(Icons.tune_rounded,
                            color: colorScheme.primary),
                        title: Row(
                          children: [
                            Text(l10n.systemPromptManage),
                            const SizedBox(width: 8),
                            InkWell(
                              onTap: () => _showHelpDialog(
                                  context,
                                  l10n.systemPromptHelpTitle,
                                  l10n.systemPromptHelpContent),
                              child: Icon(Icons.help_outline_rounded,
                                  size: 18, color: colorScheme.outline),
                            ),
                          ],
                        ),
                        subtitle: Text(
                          currentPrompt.isEmpty
                              ? l10n.systemPromptPlaceholder
                              : currentPrompt,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: currentPrompt.isEmpty
                                ? colorScheme.onSurfaceVariant
                                    .withValues(alpha: 0.6)
                                : colorScheme.onSurfaceVariant,
                            fontStyle: currentPrompt.isEmpty
                                ? FontStyle.italic
                                : FontStyle.normal,
                          ),
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => context
                            .push(AppConstants.systemPromptSettingsPath),
                      );
                    },
                  ),
                  const Divider(indent: 16, endIndent: 16, height: 1),
                  ListTile(
                    leading: Icon(Icons.extension_rounded,
                        color: colorScheme.primary),
                    title: Row(
                      children: [
                        Text(l10n.mcpManageTools),
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: () => _showHelpDialog(context,
                              l10n.mcpHelpTitle, l10n.mcpHelpContent),
                          child: Icon(Icons.help_outline_rounded,
                              size: 18, color: colorScheme.outline),
                        ),
                      ],
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push(AppConstants.mcpSettingsPath),
                  ),
                  const Divider(indent: 16, endIndent: 16, height: 1),
                  ListTile(
                    leading: Icon(Icons.psychology_rounded,
                        color: colorScheme.primary),
                    title: Row(
                      children: [
                        Text(l10n.skillsManageSkills),
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: () => _showHelpDialog(context,
                              l10n.skillsHelpTitle, l10n.skillsHelpContent),
                          child: Icon(Icons.help_outline_rounded,
                              size: 18, color: colorScheme.outline),
                        ),
                      ],
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () =>
                        context.push(AppConstants.skillsSettingsPath),
                  ),
                  const Divider(indent: 16, endIndent: 16, height: 1),
                  ListTile(
                    leading:
                        Icon(Icons.key_rounded, color: colorScheme.primary),
                    title: Text(l10n.apiconfigManage),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () =>
                        context.push(AppConstants.apiconfigSettingsPath),
                  ),
                  const Divider(indent: 16, endIndent: 16, height: 1),
                  ListTile(
                    leading: Icon(Icons.memory_rounded,
                        color: colorScheme.primary),
                    title: Text(l10n.memoryManage),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () =>
                        context.push(AppConstants.memorySettingsPath),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 8),

          // ── Appearance section (theme + language merged) ──────────────────
          _SectionHeader(
              label: l10n.settingsAppearance,
              colorScheme: colorScheme,
              theme: theme),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Column(
              children: [
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      Icon(Icons.palette_outlined,
                          color: colorScheme.onSurfaceVariant),
                      const SizedBox(width: 12),
                      Text(l10n.settingsTheme,
                          style: theme.textTheme.bodyMedium),
                      const Spacer(),
                      SegmentedButton<ThemeMode>(
                        showSelectedIcon: false,
                        style: const ButtonStyle(
                          visualDensity: VisualDensity.compact,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        segments: const [
                          ButtonSegment(
                            value: ThemeMode.system,
                            icon: Icon(Icons.brightness_auto_rounded,
                                size: 18),
                          ),
                          ButtonSegment(
                            value: ThemeMode.light,
                            icon:
                                Icon(Icons.light_mode_rounded, size: 18),
                          ),
                          ButtonSegment(
                            value: ThemeMode.dark,
                            icon: Icon(Icons.dark_mode_rounded, size: 18),
                          ),
                        ],
                        selected: {themeMode},
                        onSelectionChanged: (s) => ref
                            .read(themeProvider.notifier)
                            .setTheme(s.first),
                      ),
                    ],
                  ),
                ),
                const Divider(indent: 16, endIndent: 16, height: 1),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      Icon(Icons.language_rounded,
                          color: colorScheme.onSurfaceVariant),
                      const SizedBox(width: 12),
                      Text(l10n.settingsLanguage,
                          style: theme.textTheme.bodyMedium),
                      const Spacer(),
                      SegmentedButton<String>(
                        showSelectedIcon: false,
                        style: const ButtonStyle(
                          visualDensity: VisualDensity.compact,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        segments: const [
                          ButtonSegment(
                              value: 'zh', label: Text('中文')),
                          ButtonSegment(value: 'en', label: Text('EN')),
                        ],
                        selected: {locale.languageCode},
                        onSelectionChanged: (s) => ref
                            .read(localeProvider.notifier)
                            .setLocale(s.first),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),
          // ── Legal section ─────────────────────────────────────────────────────
          _SectionHeader(
              label: l10n.settingsLegal,
              colorScheme: colorScheme,
              theme: theme),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Column(
              children: [
                ListTile(
                  leading: Icon(
                    Icons.privacy_tip_outlined,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  title: Text(l10n.settingsPrivacyPolicy),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(AppConstants.privacyPolicyPath),
                ),
                const Divider(indent: 16, endIndent: 16, height: 1),
                ListTile(
                  leading: Icon(
                    Icons.gavel_rounded,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  title: Text(l10n.settingsTermsOfService),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(AppConstants.termsOfServicePath),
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

          // ── Danger zone (logged-in only, always at bottom) ────────────────
          if (isLoggedIn) ...[
            const SizedBox(height: 24),
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
              child: Text(
                l10n.settingsDangerZone,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colorScheme.error.withValues(alpha: 0.8),
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
              ),
            ),
            Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: ListTile(
                leading: Icon(Icons.delete_forever_rounded,
                    color: colorScheme.error),
                title: Text(
                  l10n.settingsDeleteAccount,
                  style: TextStyle(color: colorScheme.error),
                ),
                onTap: () => _confirmDeleteAccount(context, ref, l10n),
              ),
            ),
          ],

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
      ref.invalidate(_userInfoProvider);
      if (context.mounted) context.pop();
    }
  }

  Future<void> _confirmDeleteAccount(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) async {
    final colorScheme = Theme.of(context).colorScheme;
    final passwordController = TextEditingController();
    bool obscure = true;

    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(l10n.settingsDeleteAccountConfirmTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.settingsDeleteAccountConfirmBody,
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: passwordController,
                obscureText: obscure,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: l10n.settingsDeleteAccountPasswordHint,
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    icon: Icon(
                      obscure ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                    ),
                    onPressed: () => setDialogState(() => obscure = !obscure),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l10n.commonCancel),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: colorScheme.error),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l10n.settingsDeleteAccountConfirmYes),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || !context.mounted) {
      passwordController.dispose();
      return;
    }

    final password = passwordController.text.trim();
    passwordController.dispose();

    if (password.isEmpty) return;

    try {
      await ref.read(authRepositoryProvider).deleteAccount(password);
      ref.invalidate(authHasTokenProvider);
      ref.invalidate(_userInfoProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.settingsDeleteAccountSuccess)),
        );
        context.pop();
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceFirst('Exception: ', '')),
            backgroundColor: colorScheme.error,
          ),
        );
      }
    }
  }
}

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
