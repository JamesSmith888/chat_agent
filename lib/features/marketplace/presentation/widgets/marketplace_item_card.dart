import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/marketplace_item.dart';

/// Reusable card widget displayed in the marketplace grid/list.
class MarketplaceItemCard extends StatelessWidget {
  const MarketplaceItemCard({
    super.key,
    required this.item,
    required this.isInstalled,
    required this.onInstall,
  });

  final MarketplaceItemSummary item;
  final bool isInstalled;
  final VoidCallback? onInstall;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context)!;

    final isMcp = item.itemType == 'MCP';

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () =>
            context.push(AppConstants.marketplaceDetailPath, extra: item),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header row ──────────────────────────────────────────────
              Row(
                children: [
                  _ItemIcon(iconName: item.iconName, isMcp: isMcp),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (item.author.isNotEmpty)
                          Text(
                            item.author,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                  _TypeBadge(isMcp: isMcp, l10n: l10n),
                ],
              ),
              const SizedBox(height: 8),
              // ── Description ──────────────────────────────────────────────
              Text(
                item.shortDescription,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const Spacer(),
              const SizedBox(height: 8),
              // ── Stats + install button ────────────────────────────────────
              Row(
                children: [
                  Icon(
                    Icons.download_rounded,
                    size: 14,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 3),
                  Text(
                    _formatCount(item.installCount),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 10),
                  if (item.ratingCount > 0) ...[
                    Icon(
                      Icons.star_rounded,
                      size: 14,
                      color: Colors.amber.shade600,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      item.averageRating.toStringAsFixed(1),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: 3),
                    Text(
                      '(${item.ratingCount})',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant.withValues(
                          alpha: 0.7,
                        ),
                      ),
                    ),
                  ],
                  const Spacer(),
                  _InstallChip(
                    isInstalled: isInstalled,
                    isBuiltin: item.isBuiltin,
                    onInstall: onInstall,
                    l10n: l10n,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _formatCount(int count) {
    if (count >= 1000000) return '${(count / 1000000).toStringAsFixed(1)}M';
    if (count >= 1000) return '${(count / 1000).toStringAsFixed(1)}k';
    return '$count';
  }
}

class _ItemIcon extends StatelessWidget {
  const _ItemIcon({required this.iconName, required this.isMcp});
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
    // client-tool skills
    'navigation': Icons.navigation_rounded,
    'phone': Icons.phone_rounded,
    'sms': Icons.sms_rounded,
    'public': Icons.public_rounded,
    'apps': Icons.apps_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final icon = _iconMap[iconName] ?? Icons.extension_rounded;
    final color = isMcp ? colorScheme.primary : colorScheme.tertiary;

    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, size: 22, color: color),
    );
  }
}

class _TypeBadge extends StatelessWidget {
  const _TypeBadge({required this.isMcp, required this.l10n});
  final bool isMcp;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: isMcp
            ? colorScheme.primaryContainer
            : colorScheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        isMcp ? 'MCP' : l10n.marketplaceSkill,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: isMcp
              ? colorScheme.onPrimaryContainer
              : colorScheme.onTertiaryContainer,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _InstallChip extends StatelessWidget {
  const _InstallChip({
    required this.isInstalled,
    required this.isBuiltin,
    required this.onInstall,
    required this.l10n,
  });
  final bool isInstalled;
  final bool isBuiltin;
  final VoidCallback? onInstall;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    // Built-in skills are always active — no installation needed.
    if (isBuiltin) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: colorScheme.secondaryContainer,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.verified_rounded,
              size: 14,
              color: colorScheme.secondary,
            ),
            const SizedBox(width: 4),
            Text(
              l10n.marketplaceBuiltin,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: colorScheme.secondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }

    if (isInstalled) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: colorScheme.outlineVariant),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_rounded, size: 14, color: colorScheme.primary),
            const SizedBox(width: 4),
            Text(
              l10n.marketplaceInstalled,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }

    return FilledButton.tonal(
      onPressed: onInstall,
      style: FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      ),
      child: Text(l10n.marketplaceInstall),
    );
  }
}

/// Star rating display (read-only).
class RatingStars extends StatelessWidget {
  const RatingStars({
    super.key,
    required this.rating,
    this.size = 16,
    this.count,
  });

  final double rating;
  final double size;
  final int? count;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ...List.generate(5, (i) {
          final filled = (i + 1) <= rating;
          final half = !filled && (i + 0.5) <= rating;
          return Icon(
            filled
                ? Icons.star_rounded
                : half
                ? Icons.star_half_rounded
                : Icons.star_outline_rounded,
            size: size,
            color: Colors.amber.shade600,
          );
        }),
        if (count != null) ...[
          const SizedBox(width: 4),
          Text(
            '($count)',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}

/// Interactive star rating (1–5).
class InteractiveRatingStars extends StatefulWidget {
  const InteractiveRatingStars({
    super.key,
    required this.onRate,
    this.initialRating,
    this.size = 32,
  });

  final void Function(int rating) onRate;
  final int? initialRating;
  final double size;

  @override
  State<InteractiveRatingStars> createState() => _InteractiveRatingStarsState();
}

class _InteractiveRatingStarsState extends State<InteractiveRatingStars> {
  late int _hovered;
  late int _selected;

  @override
  void initState() {
    super.initState();
    _hovered = widget.initialRating ?? 0;
    _selected = widget.initialRating ?? 0;
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        final star = i + 1;
        return GestureDetector(
          onTap: () {
            setState(() => _selected = star);
            widget.onRate(star);
          },
          child: MouseRegion(
            onEnter: (_) => setState(() => _hovered = star),
            onExit: (_) => setState(() => _hovered = _selected),
            child: Icon(
              star <= (_hovered > 0 ? _hovered : _selected)
                  ? Icons.star_rounded
                  : Icons.star_outline_rounded,
              size: widget.size,
              color: Colors.amber.shade600,
            ),
          ),
        );
      }),
    );
  }
}
