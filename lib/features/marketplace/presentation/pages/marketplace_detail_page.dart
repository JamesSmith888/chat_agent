import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_markdown_style.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../skills/presentation/skill_notifier.dart';
import '../marketplace_notifier.dart';
import '../../domain/marketplace_item.dart';
import '../widgets/marketplace_item_card.dart';
import '../../../../core/responsive/responsive_center.dart';

class MarketplaceDetailPage extends ConsumerStatefulWidget {
  const MarketplaceDetailPage({super.key, required this.summary});

  final MarketplaceItemSummary summary;

  @override
  ConsumerState<MarketplaceDetailPage> createState() =>
      _MarketplaceDetailPageState();
}

class _MarketplaceDetailPageState extends ConsumerState<MarketplaceDetailPage> {
  bool _isWorking = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final detailState = ref.watch(marketplaceDetailProvider(widget.summary.id));

    return Scaffold(
      appBar: AppBar(title: Text(widget.summary.displayName)),
      body: ResponsiveCenter(
        child: switch (detailState) {
        MarketplaceDetailLoading() => const Center(
          child: CircularProgressIndicator(),
        ),
        MarketplaceDetailError(:final message) => Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.cloud_off_rounded, size: 48),
                const SizedBox(height: 12),
                Text(message),
                const SizedBox(height: 16),
                FilledButton.tonal(
                  onPressed: () => ref
                      .read(
                        marketplaceDetailProvider(widget.summary.id).notifier,
                      )
                      .load(),
                  child: Text(l10n.retryButton),
                ),
              ],
            ),
          ),
        ),
        MarketplaceDetailLoaded(:final detail) => _DetailBody(
          detail: detail,
          isWorking: _isWorking,
          onInstall: () => _doInstall(context, detail, l10n),
          onUninstall: () => _doUninstall(context, detail, l10n),
          onRate: (r) => _doRate(context, r, l10n),
        ),
      },
      ),
    );
  }

  // ── Actions ──────────────────────────────────────────────────────────────

  Future<void> _doInstall(
    BuildContext context,
    MarketplaceItemDetail detail,
    AppLocalizations l10n,
  ) async {
    if (_isWorking) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _isWorking = true);
    final err = await ref
        .read(marketplaceDetailProvider(widget.summary.id).notifier)
        .install();
    if (!mounted) return;
    setState(() => _isWorking = false);

    // Sync install status back to list notifier (local state + cache bust only;
    // the API was already called by the detail notifier above — a second call
    // would fail with "already installed").
    if (err == null) {
      final listNotif = ref.read(marketplaceNotifierProvider.notifier);
      final current = ref.read(marketplaceNotifierProvider);
      if (current is MarketplaceLoaded) {
        listNotif.syncInstalled(detail.id);
      }
      // For SKILL installs, invalidate the skills provider so the skills
      // management page reflects the new skill immediately on next visit.
      if (detail.itemType == 'SKILL') {
        ref.invalidate(skillNotifierProvider);
      }
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.marketplaceInstallSuccess),
          action: detail.itemType == 'SKILL'
              ? SnackBarAction(
                  label: l10n.marketplaceManageSkills,
                  onPressed: () {
                    if (context.mounted) {
                      context.push(AppConstants.skillsSettingsPath);
                    }
                  },
                )
              : null,
        ),
      );
    } else {
      messenger.showSnackBar(SnackBar(content: Text(err)));
    }
  }

  Future<void> _doUninstall(
    BuildContext context,
    MarketplaceItemDetail detail,
    AppLocalizations l10n,
  ) async {
    if (_isWorking) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _isWorking = true);
    final err = await ref
        .read(marketplaceDetailProvider(widget.summary.id).notifier)
        .uninstall();
    if (!mounted) return;
    setState(() => _isWorking = false);

    if (err == null) {
      final listNotif = ref.read(marketplaceNotifierProvider.notifier);
      final current = ref.read(marketplaceNotifierProvider);
      if (current is MarketplaceLoaded) {
        listNotif.syncUninstalled(detail.id);
      }
      // For SKILL uninstalls, invalidate the skills provider so the skills
      // management page reflects the removal immediately on next visit.
      if (detail.itemType == 'SKILL') {
        ref.invalidate(skillNotifierProvider);
      }
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.marketplaceUninstallSuccess)),
      );
    } else {
      messenger.showSnackBar(SnackBar(content: Text(err)));
    }
  }

  Future<void> _doRate(
    BuildContext context,
    int rating,
    AppLocalizations l10n,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final err = await ref
        .read(marketplaceDetailProvider(widget.summary.id).notifier)
        .rate(rating);
    if (!mounted) return;
    if (err != null) {
      messenger.showSnackBar(SnackBar(content: Text(err)));
    }
  }
}

// ─────────────────────────── Detail body ────────────────────────────────────

class _DetailBody extends StatelessWidget {
  const _DetailBody({
    required this.detail,
    required this.isWorking,
    required this.onInstall,
    required this.onUninstall,
    required this.onRate,
  });

  final MarketplaceItemDetail detail;
  final bool isWorking;
  final VoidCallback onInstall;
  final VoidCallback onUninstall;
  final void Function(int) onRate;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isMcp = detail.itemType == 'MCP';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header card ──────────────────────────────────────────────
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _LargeIcon(iconName: detail.iconName, isMcp: isMcp),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                detail.displayName,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            _TypeBadgeLarge(isMcp: isMcp, l10n: l10n),
                          ],
                        ),
                        if (detail.author.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            detail.author,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                        const SizedBox(height: 8),
                        // Stats row
                        Wrap(
                          spacing: 12,
                          runSpacing: 4,
                          children: [
                            _Stat(
                              icon: Icons.download_rounded,
                              label: _formatCount(detail.installCount),
                            ),
                            if (detail.ratingCount > 0)
                              _Stat(
                                icon: Icons.star_rounded,
                                iconColor: Colors.amber.shade600,
                                label:
                                    '${detail.averageRating.toStringAsFixed(1)} (${detail.ratingCount})',
                              ),
                            if (detail.categoryDisplayName != null)
                              _Stat(
                                icon: Icons.category_rounded,
                                label: detail.categoryDisplayName!,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          // ── Install / uninstall button ────────────────────────────────
          SizedBox(
            width: double.infinity,
            child: detail.isBuiltin
                ? _BuiltinBadge(l10n: l10n)
                : detail.installed
                ? OutlinedButton.icon(
                    onPressed: isWorking ? null : onUninstall,
                    icon: isWorking
                        ? SizedBox.square(
                            dimension: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.delete_outline_rounded, size: 18),
                    label: Text(l10n.marketplaceUninstall),
                  )
                : FilledButton.icon(
                    onPressed: isWorking ? null : onInstall,
                    icon: isWorking
                        ? SizedBox.square(
                            dimension: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: colorScheme.onPrimary,
                            ),
                          )
                        : const Icon(Icons.download_rounded, size: 18),
                    label: Text(l10n.marketplaceInstall),
                  ),
          ),
          const SizedBox(height: 16),
          // ── Description ──────────────────────────────────────────────
          if (detail.description.isNotEmpty) ...[
            Text(
              l10n.marketplaceDescription,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: MarkdownBody(
                  data: detail.description,
                  softLineBreak: true,
                  styleSheet: buildAppMarkdownStyleSheet(context),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
          // ── MCP-specific ──────────────────────────────────────────────
          if (isMcp &&
              detail.serverUrl != null &&
              detail.serverUrl!.isNotEmpty) ...[
            Text(
              l10n.marketplaceServerUrl,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                detail.serverUrl!,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontFamily: 'monospace',
                  color: colorScheme.onSurface,
                ),
              ),
            ),
            if (detail.requiresAuth) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  Icon(Icons.lock_rounded, size: 14, color: colorScheme.error),
                  const SizedBox(width: 4),
                  Text(
                    l10n.marketplaceRequiresAuth,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.error,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 16),
          ],
          // ── Tags ──────────────────────────────────────────────────────
          if (detail.tags.isNotEmpty) ...[
            Text(
              l10n.marketplaceTags,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: detail.tags
                  .map(
                    (tag) => Chip(
                      label: Text(tag),
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 0,
                      ),
                      labelStyle: theme.textTheme.labelSmall,
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 16),
          ],
          // ── Rating section ───────────────────────────────────────────
          Text(
            l10n.marketplaceRating,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          if (detail.ratingCount > 0)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: RatingStars(
                rating: detail.averageRating,
                size: 20,
                count: detail.ratingCount,
              ),
            ),
          _RatingInput(
            currentRating: detail.userRating,
            onRate: onRate,
            l10n: l10n,
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  static String _formatCount(int count) {
    if (count >= 1000000) return '${(count / 1000000).toStringAsFixed(1)}M';
    if (count >= 1000) return '${(count / 1000).toStringAsFixed(1)}k';
    return '$count';
  }
}

// ─── Supporting widgets ──────────────────────────────────────────────────────

class _LargeIcon extends StatelessWidget {
  const _LargeIcon({required this.iconName, required this.isMcp});
  final String iconName;
  final bool isMcp;

  static const _iconMap = <String, IconData>{
    'search': Icons.search_rounded,
    'code': Icons.code_rounded,
    'storage': Icons.storage_rounded,
    'folder_open': Icons.folder_open_rounded,
    'event_available': Icons.event_available_rounded,
    'rate_review': Icons.rate_review_rounded,
    'analytics': Icons.analytics_rounded,
    'edit_note': Icons.edit_note_rounded,
    'trending_up': Icons.trending_up_rounded,
    'extension': Icons.extension_rounded,
    'psychology': Icons.psychology_rounded,
    'smart_toy': Icons.smart_toy_rounded,
    'hub': Icons.hub_rounded,
    'api': Icons.api_rounded,
    'build': Icons.build_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final icon = _iconMap[iconName] ?? Icons.extension_rounded;
    final color = isMcp ? colorScheme.primary : colorScheme.tertiary;

    return Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Icon(icon, size: 38, color: color),
    );
  }
}

class _TypeBadgeLarge extends StatelessWidget {
  const _TypeBadgeLarge({required this.isMcp, required this.l10n});
  final bool isMcp;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isMcp
            ? colorScheme.primaryContainer
            : colorScheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        isMcp ? 'MCP' : l10n.marketplaceSkill,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: isMcp
              ? colorScheme.onPrimaryContainer
              : colorScheme.onTertiaryContainer,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Full-width badge shown in place of the install button for built-in skills.
class _BuiltinBadge extends StatelessWidget {
  const _BuiltinBadge({required this.l10n});
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.verified_rounded, size: 18, color: colorScheme.secondary),
          const SizedBox(width: 8),
          Text(
            l10n.marketplaceBuiltin,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: colorScheme.secondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.label, this.iconColor});
  final IconData icon;
  final String label;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: iconColor ?? colorScheme.onSurfaceVariant),
        const SizedBox(width: 3),
        Text(
          label,
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _RatingInput extends StatelessWidget {
  const _RatingInput({
    required this.currentRating,
    required this.onRate,
    required this.l10n,
  });

  final int? currentRating;
  final void Function(int) onRate;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          currentRating != null
              ? l10n.marketplaceYourRating
              : l10n.marketplaceRateThis,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 4),
        InteractiveRatingStars(initialRating: currentRating, onRate: onRate),
      ],
    );
  }
}
