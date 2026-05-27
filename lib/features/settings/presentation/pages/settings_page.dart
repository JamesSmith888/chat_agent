import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/locale/locale_provider.dart';
import '../../../../core/notifications/app_notifier.dart';
import '../../../../core/services/task_notification_service.dart';
import '../../../../core/theme/theme_provider.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../auth/data/auth_repository.dart';
import '../../../chat/presentation/chat_notifier.dart';
import '../../../apiconfig/presentation/apiconfig_notifier.dart';
import '../../../skills/presentation/skill_notifier.dart';
import '../../../marketplace/presentation/marketplace_notifier.dart';
import '../../../mcp/presentation/mcp_notifier.dart';
import '../../../subscriptions/presentation/subscription_notifier.dart';
import '../../../memory/presentation/memory_notifier.dart';
import '../../data/update_repository.dart';
import '../../data/preference_repository.dart';
import '../../domain/app_release.dart';
import '../update_notifier.dart';
import 'system_prompt_page.dart';
import '../../../../core/responsive/responsive_center.dart';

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
          ),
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
    final isLoggedIn = hasToken;
    final userInfo = ref.watch(_userInfoProvider);

    // Show update dialog when a new version is detected.
    ref.listen<UpdateState>(updateProvider, (previous, next) {
      if (next is UpdateAvailable && context.mounted) {
        // Only show the dialog on the initial transition to Available
        // (not e.g. when returning from a cancelled download).
        if (previous is! UpdateAvailable &&
            previous is! UpdateDownloading &&
            previous is! UpdateReadyToInstall) {
          _showUpdateDialog(context, ref, next.release, l10n, colorScheme);
        }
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
      body: ResponsiveCenter(
        child: ListView(
          children: [
            const SizedBox(height: AppSpacing.sm),

            // ── Account ────────────────────────────────────────────────────
            _SectionHeader(
              label: l10n.settingsAccount,
              colorScheme: colorScheme,
              theme: theme,
            ),
            AppCard(
              child: isLoggedIn
                  ? Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.lg,
                            AppSpacing.lg,
                            AppSpacing.lg,
                            AppSpacing.md,
                          ),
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
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      userInfo.valueOrNull?.$1 ?? '',
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(
                                              fontWeight: FontWeight.w600),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      userInfo.valueOrNull?.$2 ?? '',
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Divider(indent: 16, endIndent: 16, height: 1),
                        ListTile(
                          leading: Icon(
                            Icons.lock_outline_rounded,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          title: Text(l10n.settingsChangePassword),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () =>
                              context.push(AppConstants.changePasswordPath),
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

            // ── AI Capabilities ───────────────────────────────────────────
            _SectionHeader(
              label: l10n.settingsGroupCapabilities,
              hint: l10n.settingsGroupCapabilitiesHint,
              colorScheme: colorScheme,
              theme: theme,
            ),
            AppCard(
              child: Column(
                children: [
                  ListTile(
                    leading: Icon(Icons.storefront_rounded,
                        color: colorScheme.primary),
                    title: Text(l10n.marketplaceTitle),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push(AppConstants.marketplacePath),
                  ),
                  const Divider(indent: 16, endIndent: 16, height: 1),
                  Consumer(
                    builder: (context, ref, _) {
                      final currentPrompt = ref.watch(systemPromptProvider);
                      return ListTile(
                        enabled: isLoggedIn,
                        leading: Icon(Icons.tune_rounded,
                            color: colorScheme.primary),
                        title: _TitleWithHelp(
                          label: l10n.systemPromptManage,
                          helpTitle: l10n.systemPromptHelpTitle,
                          helpContent: l10n.systemPromptHelpContent,
                          colorScheme: colorScheme,
                          onShowHelp: _showHelpDialog,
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
                        onTap: isLoggedIn
                            ? () => context.push(
                                AppConstants.systemPromptSettingsPath)
                            : null,
                      );
                    },
                  ),
                  const Divider(indent: 16, endIndent: 16, height: 1),
                  ListTile(
                    enabled: isLoggedIn,
                    leading: Icon(Icons.psychology_rounded,
                        color: colorScheme.primary),
                    title: _TitleWithHelp(
                      label: l10n.skillsManageSkills,
                      helpTitle: l10n.skillsHelpTitle,
                      helpContent: l10n.skillsHelpContent,
                      colorScheme: colorScheme,
                      onShowHelp: _showHelpDialog,
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: isLoggedIn
                        ? () => context.push(AppConstants.skillsSettingsPath)
                        : null,
                  ),
                  const Divider(indent: 16, endIndent: 16, height: 1),
                  ListTile(
                    leading: Icon(Icons.folder_special_rounded,
                        color: colorScheme.primary),
                    title: Text(l10n.workspaceTitle),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () =>
                        context.push(AppConstants.workspaceSettingsPath),
                  ),
                  const Divider(indent: 16, endIndent: 16, height: 1),
                  ListTile(
                    enabled: isLoggedIn,
                    leading: Icon(Icons.extension_rounded,
                        color: colorScheme.primary),
                    title: _TitleWithHelp(
                      label: l10n.mcpManageTools,
                      helpTitle: l10n.mcpHelpTitle,
                      helpContent: l10n.mcpHelpContent,
                      colorScheme: colorScheme,
                      onShowHelp: _showHelpDialog,
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: isLoggedIn
                        ? () => context.push(AppConstants.mcpSettingsPath)
                        : null,
                  ),
                  const Divider(indent: 16, endIndent: 16, height: 1),
                  ListTile(
                    enabled: isLoggedIn,
                    leading: Icon(Icons.language_rounded,
                        color: colorScheme.primary),
                    title: Text(l10n.websearchTitle),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: isLoggedIn
                        ? () => context.push(AppConstants.websearchSettingsPath)
                        : null,
                  ),
                  const Divider(indent: 16, endIndent: 16, height: 1),
                  SwitchListTile(
                    secondary: Icon(Icons.lightbulb_outline,
                        color: colorScheme.primary),
                    title: Text(l10n.aiSuggestionsEnabled),
                    value: ref.watch(chatProvider).aiSuggestionsEnabled,
                    onChanged: (v) => ref
                        .read(chatProvider.notifier)
                        .setAiSuggestionsEnabled(v),
                  ),
                  const Divider(indent: 16, endIndent: 16, height: 1),
                  SwitchListTile(
                    secondary: Icon(Icons.notifications_active_outlined,
                        color: colorScheme.primary),
                    title: Text(l10n.settingsTaskNotification),
                    subtitle: Text(l10n.settingsTaskNotificationSubtitle),
                    value: ref.watch(taskNotificationServiceProvider).isEnabled,
                    onChanged: (v) async {
                      final service =
                          ref.read(taskNotificationServiceProvider);
                      if (v) {
                        final granted = await service.requestPermission();
                        if (!granted) return;
                      }
                      await service.setEnabled(v);
                      // Force rebuild to reflect the new value.
                      // ignore: unused_result
                      ref.refresh(taskNotificationServiceProvider);
                    },
                  ),
                ],
              ),
            ),

            // ── Data & Privacy ────────────────────────────────────────────
            _SectionHeader(
              label: l10n.settingsGroupData,
              hint: l10n.settingsGroupDataHint,
              colorScheme: colorScheme,
              theme: theme,
            ),
            AppCard(
              child: Column(
                children: [
                  ListTile(
                    enabled: isLoggedIn,
                    leading:
                        Icon(Icons.key_rounded, color: colorScheme.primary),
                    title: Text(l10n.apiconfigManage),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: isLoggedIn
                        ? () =>
                            context.push(AppConstants.apiconfigSettingsPath)
                        : null,
                  ),
                  const Divider(indent: 16, endIndent: 16, height: 1),
                  ListTile(
                    enabled: isLoggedIn,
                    leading: Icon(Icons.memory_rounded,
                        color: colorScheme.primary),
                    title: Text(l10n.memoryManage),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: isLoggedIn
                        ? () => context.push(AppConstants.memorySettingsPath)
                        : null,
                  ),
                  const Divider(indent: 16, endIndent: 16, height: 1),
                  ListTile(
                    enabled: isLoggedIn,
                    leading: Icon(Icons.notifications_outlined,
                        color: colorScheme.primary),
                    title: Text(l10n.subscriptionsTitle),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: isLoggedIn
                        ? () => context.push(AppConstants.subscriptionsPath)
                        : null,
                  ),
                ],
              ),
            ),

            // ── Advanced ──────────────────────────────────────────────────
            _SectionHeader(
              label: l10n.settingsGroupAdvanced,
              hint: l10n.settingsGroupAdvancedHint,
              colorScheme: colorScheme,
              theme: theme,
            ),
            AppCard(
              child: Column(
                children: [
                  ListTile(
                    enabled: isLoggedIn,
                    leading: Icon(Icons.computer_rounded,
                        color: colorScheme.primary),
                    title: Text(l10n.remoteDevicesTitle),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: isLoggedIn
                        ? () => context.push(AppConstants.remoteDevicesPath)
                        : null,
                  ),
                  const Divider(indent: 16, endIndent: 16, height: 1),
                  ListTile(
                    enabled: isLoggedIn,
                    leading: Icon(Icons.security_rounded,
                        color: colorScheme.primary),
                    title: Text(l10n.deviceAuthTitle),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: isLoggedIn
                        ? () => context.push(AppConstants.deviceAuthPath)
                        : null,
                  ),
                  const Divider(indent: 16, endIndent: 16, height: 1),
                  ListTile(
                    enabled: isLoggedIn,
                    leading: Icon(Icons.verified_user_outlined,
                        color: colorScheme.primary),
                    title: Text(l10n.approvalSettingsTitle),
                    subtitle: Text(l10n.approvalSettingsSubtitle),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: isLoggedIn
                        ? () =>
                            context.push(AppConstants.approvalSettingsPath)
                        : null,
                  ),
                  const Divider(indent: 16, endIndent: 16, height: 1),
                  _OutputCompressionTile(
                    isLoggedIn: isLoggedIn,
                    colorScheme: colorScheme,
                  ),
                  if (Platform.isAndroid) ...[
                    const Divider(indent: 16, endIndent: 16, height: 1),
                    ListTile(
                      leading: Icon(Icons.accessibility_new_rounded,
                          color: colorScheme.primary),
                      title: Text(l10n.androidAgentControlTitle),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => context
                          .push(AppConstants.androidAgentSettingsPath),
                    ),
                  ],
                ],
              ),
            ),

            // ── Admin (role-gated) ────────────────────────────────────────
            if (isLoggedIn &&
                (userInfo.valueOrNull?.$3 == 'ADMIN' ||
                    userInfo.valueOrNull?.$3 == 'ROLE_ADMIN')) ...[
              _SectionHeader(
                label: l10n.adminSettingsSection,
                colorScheme: colorScheme,
                theme: theme,
              ),
              AppCard(
                child: ListTile(
                  leading: Icon(Icons.admin_panel_settings_rounded,
                      color: colorScheme.primary),
                  title: Text(l10n.adminSettingsTitle),
                  subtitle: Text(l10n.adminSettingsSubtitle),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(AppConstants.adminSettingsPath),
                ),
              ),
            ],

            // ── Appearance (theme + language) ─────────────────────────────
            _SectionHeader(
              label: l10n.settingsAppearance,
              colorScheme: colorScheme,
              theme: theme,
            ),
            AppCard(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.md,
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.palette_outlined,
                            color: colorScheme.onSurfaceVariant),
                        const SizedBox(width: AppSpacing.md),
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
                              icon: Icon(Icons.light_mode_rounded, size: 18),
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
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.md,
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.language_rounded,
                            color: colorScheme.onSurfaceVariant),
                        const SizedBox(width: AppSpacing.md),
                        Text(l10n.settingsLanguage,
                            style: theme.textTheme.bodyMedium),
                        const Spacer(),
                        SegmentedButton<String>(
                          showSelectedIcon: false,
                          style: const ButtonStyle(
                            visualDensity: VisualDensity.compact,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          segments: [
                            ButtonSegment(
                              value: 'zh',
                              label: Text(l10n.languageZh),
                            ),
                            ButtonSegment(
                              value: 'en',
                              label: Text(l10n.languageEn),
                            ),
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

            const SizedBox(height: AppSpacing.sm),
            AppCard(
              child: _buildCheckUpdateTile(
                context,
                updateState,
                currentVersionAsync,
                l10n,
                theme,
                colorScheme,
                ref,
              ),
            ),

            // ── Danger Zone (logged-in only, always at bottom) ────────────
            if (isLoggedIn) ...[
              const SizedBox(height: AppSpacing.xl),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xl,
                  vertical: AppSpacing.xs,
                ),
                child: Text(
                  l10n.settingsDangerZone,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.error.withValues(alpha: 0.8),
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              AppCard(
                child: Column(
                  children: [
                    ListTile(
                      leading: Icon(Icons.logout_rounded,
                          color: colorScheme.error),
                      title: Text(l10n.settingsLogout,
                          style: TextStyle(color: colorScheme.error)),
                      onTap: () => _confirmLogout(context, ref, l10n),
                    ),
                    const Divider(indent: 16, endIndent: 16, height: 1),
                    ListTile(
                      leading: Icon(Icons.delete_forever_rounded,
                          color: colorScheme.error),
                      title: Text(l10n.settingsDeleteAccount,
                          style: TextStyle(color: colorScheme.error)),
                      onTap: () => _confirmDeleteAccount(context, ref, l10n),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: AppSpacing.xl),
            Center(
              child: TextButton(
                onPressed: () => context.push(AppConstants.legalSettingsPath),
                child: Text(
                  l10n.settingsLegal,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 48),
          ],
        ),
      ),
    );
  }

  Widget _buildCheckUpdateTile(
    BuildContext context,
    UpdateState updateState,
    AsyncValue<PackageInfo> currentVersionAsync,
    AppLocalizations l10n,
    ThemeData theme,
    ColorScheme colorScheme,
    WidgetRef ref,
  ) {
    String? subtitle;
    Widget? trailing;
    Color? accentColor;
    VoidCallback? onTap;

    switch (updateState) {
      case UpdateChecking():
        trailing = SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: colorScheme.primary,
          ),
        );
      case UpdateUpToDate():
        subtitle = l10n.settingsCheckUpdateUpToDate;
        trailing = Icon(
          Icons.check_circle_outline_rounded,
          color: Colors.green[600],
        );
        onTap = () => ref.read(updateProvider.notifier).checkForUpdate();
      case UpdateAvailable(release: final rel):
        subtitle = l10n.settingsCheckUpdateNew(rel.tagName);
        trailing = Icon(Icons.new_releases_rounded, color: colorScheme.primary);
        accentColor = colorScheme.primary;
        onTap = () => _showUpdateDialog(context, ref, rel, l10n, colorScheme);
      case UpdateDownloading(progress: final pct):
        subtitle = l10n.settingsUpdateDownloading(pct < 0 ? 0 : pct);
        trailing = SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: colorScheme.primary,
            value: pct >= 0 ? pct / 100.0 : null,
          ),
        );
        accentColor = colorScheme.primary;
      case UpdateReadyToInstall():
        subtitle = l10n.settingsUpdateReadyToInstall;
        trailing = Icon(
          Platform.isMacOS
              ? Icons.open_in_new_rounded
              : Icons.install_mobile_rounded,
          color: colorScheme.primary,
        );
        accentColor = colorScheme.primary;
        onTap = () => ref.read(updateProvider.notifier).installApk();
      case UpdateError():
        subtitle = l10n.settingsCheckUpdateError;
        trailing = Icon(Icons.error_outline_rounded, color: colorScheme.error);
        onTap = () => ref.read(updateProvider.notifier).checkForUpdate();
      case UpdateIdle():
        subtitle = currentVersionAsync.when(
          data: (info) => 'v${info.version}',
          loading: () => null,
          error: (_, __) => null,
        );
        trailing = const Icon(Icons.chevron_right_rounded);
        onTap = () => ref.read(updateProvider.notifier).checkForUpdate();
    }

    return ListTile(
      leading: Icon(Icons.system_update_alt_rounded, color: accentColor),
      title: Text(
        l10n.settingsCheckUpdate,
        style: accentColor != null ? TextStyle(color: accentColor) : null,
      ),
      subtitle: subtitle != null ? Text(subtitle) : null,
      trailing: trailing,
      onTap: onTap,
    );
  }

  void _showUpdateDialog(
    BuildContext context,
    WidgetRef ref,
    AppRelease release,
    AppLocalizations l10n,
    ColorScheme colorScheme,
  ) {
    // In-app download is available when the release has a platform-specific
    // package: APK on Android or DMG on macOS.
    final canDownload =
        (Platform.isAndroid && release.apkDownloadUrl != null) ||
        (Platform.isMacOS && release.dmgDownloadUrl != null);

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _UpdateDialog(
        release: release,
        l10n: l10n,
        colorScheme: colorScheme,
        canDownload: canDownload,
        ref: ref,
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
      // Invalidate all user-scoped providers so stale data from the logged-out
      // user is not visible when a different user logs in (AGENTS.md constraint #7).
      ref.invalidate(chatProvider);
      ref.invalidate(apiConfigNotifierProvider);
      ref.invalidate(skillNotifierProvider);
      ref.invalidate(marketplaceNotifierProvider);
      ref.invalidate(mcpNotifierProvider);
      ref.invalidate(subscriptionNotifierProvider);
      ref.invalidate(inboxNotifierProvider);
      ref.invalidate(memoryProvider);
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
                      obscure
                          ? Icons.visibility_off_rounded
                          : Icons.visibility_rounded,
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
      ref.invalidate(chatProvider);
      ref.invalidate(apiConfigNotifierProvider);
      ref.invalidate(skillNotifierProvider);
      ref.invalidate(marketplaceNotifierProvider);
      ref.invalidate(mcpNotifierProvider);
      ref.invalidate(subscriptionNotifierProvider);
      ref.invalidate(inboxNotifierProvider);
      ref.invalidate(memoryProvider);
      if (context.mounted) {
        ref.notify.success(l10n.settingsDeleteAccountSuccess);
        context.pop();
      }
    } catch (e) {
      if (context.mounted) {
        ref.notify.error(
          e.toString().replaceFirst('Exception: ', ''),
        );
      }
    }
  }
}

/// Returns (username, email) tuple from secure storage.
final _userInfoProvider =
    FutureProvider<(String, String, String)>((ref) async {
  final repo = ref.watch(authRepositoryProvider);
  final username = await repo.getUsername() ?? '';
  final email = await repo.getEmail() ?? '';
  final role = await repo.getRole() ?? '';
  return (username, email, role);
});

/// Inline row that pairs a tile title with a tappable help icon.
///
/// Centralises the historical "Row [Text(label), help icon]" pattern that
/// appeared 3 times in the AI Capabilities card. Keeping the icon's
/// `_showHelpDialog` callback injected (rather than imported) avoids
/// coupling this widget to the page-private static method directly.
class _TitleWithHelp extends StatelessWidget {
  const _TitleWithHelp({
    required this.label,
    required this.helpTitle,
    required this.helpContent,
    required this.colorScheme,
    required this.onShowHelp,
  });

  final String label;
  final String helpTitle;
  final String helpContent;
  final ColorScheme colorScheme;
  final void Function(BuildContext context, String title, String content)
      onShowHelp;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
        const SizedBox(width: AppSpacing.sm),
        InkWell(
          onTap: () => onShowHelp(context, helpTitle, helpContent),
          child: Icon(
            Icons.help_outline_rounded,
            size: 18,
            color: colorScheme.outline,
          ),
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.label,
    required this.colorScheme,
    required this.theme,
    this.hint,
  });

  final String label;
  final ColorScheme colorScheme;
  final ThemeData theme;

  /// Optional one-line subtitle shown beneath the section label.
  /// Use it to tell newcomers, in plain language, what the group covers.
  final String? hint;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.xs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurface,
            ),
          ),
          if (hint != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              hint!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// A self-contained update dialog that watches [updateProvider] and rebuilds as
/// the download progresses — so there is no need for StatefulBuilder.
class _UpdateDialog extends ConsumerWidget {
  const _UpdateDialog({
    required this.release,
    required this.l10n,
    required this.colorScheme,
    required this.canDownload,
    required this.ref,
  });

  final AppRelease release;
  final AppLocalizations l10n;
  final ColorScheme colorScheme;
  final bool canDownload;
  // We pass WidgetRef from the parent so the dialog can drive the notifier even
  // after the parent rebuilds.  The dialog also watches the provider itself.
  final WidgetRef ref;

  @override
  Widget build(BuildContext dialogContext, WidgetRef dialogRef) {
    final state = dialogRef.watch(updateProvider);
    final notifier = dialogRef.read(updateProvider.notifier);

    // Close the dialog automatically only when we transition away from
    // download-related states (e.g. user tapped Install and app is restarting).
    final isActive =
        state is UpdateAvailable ||
        state is UpdateDownloading ||
        state is UpdateReadyToInstall ||
        state is UpdateError;
    if (!isActive) {
      // Pop asynchronously to avoid calling Navigator during build.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (Navigator.of(dialogContext).canPop()) {
          Navigator.of(dialogContext).pop();
        }
      });
    }

    return switch (state) {
      UpdateDownloading(:final release, :final progress) => _buildDownloading(
        dialogContext,
        release,
        progress,
        notifier,
      ),
      UpdateReadyToInstall(:final release) => _buildReadyToInstall(
        dialogContext,
        release,
        notifier,
      ),
      _ => _buildAvailable(dialogContext, notifier),
    };
  }

  // ── Available state ───────────────────────────────────────────────────────

  Widget _buildAvailable(BuildContext ctx, UpdateNotifier notifier) {
    return AlertDialog(
      title: Text(l10n.settingsUpdateAvailableTitle),
      content: _releaseNotesContent(ctx),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: Text(l10n.settingsUpdateLater),
        ),
        if (canDownload)
          FilledButton(
            onPressed: () {
              // Don't pop — let the dialog stay open and transition to
              // the Downloading state.
              notifier.startDownload();
            },
            child: Text(l10n.settingsUpdateNow),
          )
        else
          FilledButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              final uri = Uri.parse(release.releaseUrl);
              try {
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              } catch (_) {}
            },
            child: Text(l10n.settingsUpdateViewRelease),
          ),
      ],
    );
  }

  // ── Downloading state ─────────────────────────────────────────────────────

  Widget _buildDownloading(
    BuildContext ctx,
    AppRelease rel,
    int progress,
    UpdateNotifier notifier,
  ) {
    return AlertDialog(
      title: Text(l10n.settingsUpdateAvailableTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.settingsUpdateDownloading(progress < 0 ? 0 : progress)),
          const SizedBox(height: 16),
          LinearProgressIndicator(
            value: progress >= 0 ? progress / 100.0 : null,
            minHeight: 6,
            borderRadius: BorderRadius.circular(3),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: notifier.cancelDownload,
          child: Text(l10n.settingsUpdateCancelDownload),
        ),
      ],
    );
  }

  // ── Ready to install state ────────────────────────────────────────────────

  Widget _buildReadyToInstall(
    BuildContext ctx,
    AppRelease rel,
    UpdateNotifier notifier,
  ) {
    final isMacOS = Platform.isMacOS;
    return AlertDialog(
      title: Text(l10n.settingsUpdateReadyToInstall),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.settingsUpdateAvailableContent(rel.tagName)),
          if (isMacOS) ...[
            const SizedBox(height: 10),
            Text(
              l10n.settingsUpdateMacOsReadyHint,
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(ctx).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: Text(
            isMacOS
                ? l10n.settingsUpdateOpenDmgLater
                : l10n.settingsUpdateInstallLater,
          ),
        ),
        FilledButton(
          onPressed: () async {
            Navigator.of(ctx).pop();
            await notifier.installApk();
          },
          child: Text(
            isMacOS
                ? l10n.settingsUpdateOpenDmg
                : l10n.settingsUpdateInstallNow,
          ),
        ),
      ],
    );
  }

  // ── Shared ────────────────────────────────────────────────────────────────

  Widget _releaseNotesContent(BuildContext ctx) {
    return Column(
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
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// Output Compression Toggle
// ═══════════════════════════════════════════════════════════════════════════════

/// Async provider that loads the persisted ``output_compression`` preference.
final _outputCompressionProvider = FutureProvider.autoDispose<bool>((ref) async {
  final repo = ref.watch(preferenceRepositoryProvider);
  final value = await repo.get(AppConstants.prefKeyOutputCompression);
  // Default to true (enabled) when not set.
  return value?.toLowerCase() != 'false';
});

class _OutputCompressionTile extends ConsumerWidget {
  const _OutputCompressionTile({
    required this.isLoggedIn,
    required this.colorScheme,
  });

  final bool isLoggedIn;
  final ColorScheme colorScheme;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final asyncEnabled = ref.watch(_outputCompressionProvider);
    final enabled = asyncEnabled.valueOrNull ?? true;

    return SwitchListTile.adaptive(
      secondary: Icon(Icons.compress_rounded, color: colorScheme.primary),
      title: Text(l10n.outputCompressionTitle),
      subtitle: Text(l10n.outputCompressionSubtitle),
      value: isLoggedIn && enabled,
      onChanged: isLoggedIn
          ? (value) async {
              try {
                await ref
                    .read(preferenceRepositoryProvider)
                    .set(AppConstants.prefKeyOutputCompression,
                        value ? 'true' : 'false');
                ref.invalidate(_outputCompressionProvider);
              } catch (_) {
                if (context.mounted) {
                  ref.notify.error(l10n.genericError);
                }
              }
            }
          : null,
    );
  }
}
