import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../l10n/app_localizations.dart';
import '../marketplace_notifier.dart';
import '../../domain/marketplace_item.dart';
import '../widgets/marketplace_item_card.dart';

/// Returns the number of columns for the marketplace grid based on
/// the available viewport width.
int _gridCrossAxisCount(double width) {
  if (width >= 1200) return 4;
  if (width >= 800) return 3;
  return 2;
}

class MarketplacePage extends ConsumerStatefulWidget {
  const MarketplacePage({super.key, this.initialType});

  /// Optional pre-selected type ('MCP' or 'SKILL').
  final String? initialType;

  @override
  ConsumerState<MarketplacePage> createState() => _MarketplacePageState();
}

class _MarketplacePageState extends ConsumerState<MarketplacePage> {
  final _scrollController = ScrollController();
  final _searchController = TextEditingController();
  bool _showSearch = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initialLoad();
    });
  }

  void _initialLoad() {
    ref.read(marketplaceNotifierProvider.notifier).load().then((_) {
      // Apply initial type filter if provided.
      if (widget.initialType != null) {
        final type = widget.initialType == 'MCP'
            ? MarketplaceItemType.mcp
            : MarketplaceItemType.skill;
        ref.read(marketplaceNotifierProvider.notifier).filterByType(type);
      }
    });
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 300) {
      ref.read(marketplaceNotifierProvider.notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(marketplaceNotifierProvider);

    return Scaffold(
      appBar: AppBar(
        title: _showSearch
            ? _SearchField(
                controller: _searchController,
                onSearch: (q) =>
                    ref.read(marketplaceNotifierProvider.notifier).search(q),
                onClose: () {
                  setState(() => _showSearch = false);
                  _searchController.clear();
                  ref.read(marketplaceNotifierProvider.notifier).search('');
                },
              )
            : Text(l10n.marketplaceTitle),
        actions: [
          if (!_showSearch)
            IconButton(
              icon: const Icon(Icons.search_rounded),
              tooltip: l10n.marketplaceSearch,
              onPressed: () => setState(() => _showSearch = true),
            ),
          IconButton(
            icon: const Icon(Icons.link_rounded),
            tooltip: l10n.marketplaceRegistriesTitle,
            onPressed: () =>
                context.push(AppConstants.marketplaceRegistriesPath),
          ),
        ],
      ),
      body: switch (state) {
        MarketplaceLoading() => const Center(
          child: CircularProgressIndicator(),
        ),
        MarketplaceError(:final message) => _ErrorView(
          message: message,
          onRetry: () => ref.read(marketplaceNotifierProvider.notifier).load(),
        ),
        MarketplaceLoaded() => _LoadedBody(
          state: state,
          scrollController: _scrollController,
          onFilterType: (type) =>
              ref.read(marketplaceNotifierProvider.notifier).filterByType(type),
          onFilterCategory: (id) => ref
              .read(marketplaceNotifierProvider.notifier)
              .filterByCategory(id),
          onSortBy: (sort) =>
              ref.read(marketplaceNotifierProvider.notifier).changeSortBy(sort),
          onInstall: (itemId) async {
            final err = await ref
                .read(marketplaceNotifierProvider.notifier)
                .install(itemId);
            if (err != null && context.mounted) {
              _showError(context, err, l10n);
            } else if (context.mounted) {
              _showSuccess(context, l10n.marketplaceInstallSuccess);
            }
          },
        ),
      },
    );
  }

  static void _showError(
    BuildContext context,
    String message,
    AppLocalizations l10n,
  ) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Theme.of(context).colorScheme.error,
      ),
    );
  }

  static void _showSuccess(BuildContext context, String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

// ─────────────────────────── Sub-widgets ────────────────────────────────────

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.onSearch,
    required this.onClose,
  });

  final TextEditingController controller;
  final ValueChanged<String> onSearch;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      autofocus: true,
      textInputAction: TextInputAction.search,
      onSubmitted: onSearch,
      decoration: InputDecoration(
        hintText: AppLocalizations.of(context)!.marketplaceSearch,
        border: InputBorder.none,
        suffixIcon: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: onClose,
        ),
      ),
    );
  }
}

class _LoadedBody extends StatelessWidget {
  const _LoadedBody({
    required this.state,
    required this.scrollController,
    required this.onFilterType,
    required this.onFilterCategory,
    required this.onSortBy,
    required this.onInstall,
  });

  final MarketplaceLoaded state;
  final ScrollController scrollController;
  final ValueChanged<MarketplaceItemType?> onFilterType;
  final ValueChanged<String?> onFilterCategory;
  final ValueChanged<MarketplaceSortBy> onSortBy;
  final void Function(String itemId) onInstall;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final showFeatured = state.featured.isNotEmpty && state.keyword.isEmpty;

    return CustomScrollView(
      controller: scrollController,
      slivers: [
        // ── Type SegmentedButton ─────────────────────────────────────
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: _TypeFilter(
              selected: state.selectedType,
              onSelect: onFilterType,
              l10n: l10n,
            ),
          ),
        ),
        // ── Category chips ───────────────────────────────────────────
        if (state.categories.isNotEmpty)
          SliverToBoxAdapter(
            child: _CategoryChips(
              categories: state.categories,
              selected: state.selectedType,
              selectedCategoryId: state.selectedCategoryId,
              onSelect: onFilterCategory,
            ),
          ),
        // ── Sort row ─────────────────────────────────────────────────
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              children: [
                Text(
                  l10n.marketplaceTotal(state.totalCount),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const Spacer(),
                _SortDropdown(
                  value: state.sortBy,
                  onChanged: onSortBy,
                  l10n: l10n,
                ),
              ],
            ),
          ),
        ),
        // ── Featured section ─────────────────────────────────────────
        if (showFeatured) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Text(
                l10n.marketplaceFeatured,
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: _FeaturedScroll(
              items: state.featured,
              installedIds: state.installedItemIds,
              onInstall: onInstall,
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Text(
                l10n.marketplaceExplore,
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
        // ── Items grid ───────────────────────────────────────────────
        if (state.items.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Text(
                l10n.marketplaceNoItems,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.all(12),
            sliver: SliverGrid(
              delegate: SliverChildBuilderDelegate((context, index) {
                final item = state.items[index];
                return MarketplaceItemCard(
                  item: item,
                  isInstalled: state.installedItemIds.contains(item.id),
                  onInstall: () => onInstall(item.id),
                );
              }, childCount: state.items.length),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: _gridCrossAxisCount(
                  MediaQuery.sizeOf(context).width,
                ),
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 0.82,
              ),
            ),
          ),
        // ── Load more indicator ──────────────────────────────────────
        if (state.isLoadingMore)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            ),
          )
        else if (!state.hasMore && state.items.isNotEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Center(
                child: Text(
                  AppLocalizations.of(context)!.marketplaceEndOfList,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
                  ),
                ),
              ),
            ),
          ),
        const SliverPadding(padding: EdgeInsets.only(bottom: 24)),
      ],
    );
  }
}

// ---- Type filter ----

class _TypeFilter extends StatelessWidget {
  const _TypeFilter({
    required this.selected,
    required this.onSelect,
    required this.l10n,
  });

  final MarketplaceItemType? selected;
  final ValueChanged<MarketplaceItemType?> onSelect;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<MarketplaceItemType?>(
      showSelectedIcon: false,
      segments: [
        ButtonSegment(value: null, label: Text(l10n.marketplaceAll)),
        ButtonSegment(value: MarketplaceItemType.mcp, label: const Text('MCP')),
        ButtonSegment(
          value: MarketplaceItemType.skill,
          label: Text(l10n.marketplaceSkill),
        ),
      ],
      selected: {selected},
      onSelectionChanged: (s) => onSelect(s.first),
    );
  }
}

// ---- Category chips ----

class _CategoryChips extends StatelessWidget {
  const _CategoryChips({
    required this.categories,
    required this.selected,
    required this.selectedCategoryId,
    required this.onSelect,
  });

  final List<MarketplaceCategory> categories;
  final MarketplaceItemType? selected;
  final String? selectedCategoryId;
  final ValueChanged<String?> onSelect;

  @override
  Widget build(BuildContext context) {
    // Filter categories to match selected type
    final filtered = selected == null
        ? categories
        : categories
              .where(
                (c) =>
                    c.itemType ==
                    (selected == MarketplaceItemType.mcp ? 'MCP' : 'SKILL'),
              )
              .toList();

    if (filtered.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        itemCount: filtered.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final cat = filtered[index];
          final isSelected = cat.id == selectedCategoryId;
          return FilterChip(
            label: Text(cat.displayName),
            selected: isSelected,
            onSelected: (_) => onSelect(isSelected ? null : cat.id),
            showCheckmark: false,
          );
        },
      ),
    );
  }
}

// ---- Sort dropdown ----

class _SortDropdown extends StatelessWidget {
  const _SortDropdown({
    required this.value,
    required this.onChanged,
    required this.l10n,
  });

  final MarketplaceSortBy value;
  final ValueChanged<MarketplaceSortBy> onChanged;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return DropdownButton<MarketplaceSortBy>(
      value: value,
      underline: const SizedBox.shrink(),
      isDense: true,
      items: [
        DropdownMenuItem(
          value: MarketplaceSortBy.popular,
          child: Text(
            l10n.marketplaceSortPopular,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        DropdownMenuItem(
          value: MarketplaceSortBy.newest,
          child: Text(
            l10n.marketplaceSortNewest,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        DropdownMenuItem(
          value: MarketplaceSortBy.rating,
          child: Text(
            l10n.marketplaceSortRating,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
      onChanged: (v) {
        if (v != null) onChanged(v);
      },
    );
  }
}

// ---- Featured horizontal scroll ----

class _FeaturedScroll extends StatelessWidget {
  const _FeaturedScroll({
    required this.items,
    required this.installedIds,
    required this.onInstall,
  });

  final List<MarketplaceItemSummary> items;
  final Set<String> installedIds;
  final void Function(String itemId) onInstall;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 200,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final item = items[index];
          return SizedBox(
            width: 220,
            child: MarketplaceItemCard(
              item: item,
              isInstalled: installedIds.contains(item.id),
              onInstall: () => onInstall(item.id),
            ),
          );
        },
      ),
    );
  }
}

// ---- Error view ----

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off_rounded,
              size: 48,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 20),
            FilledButton.tonal(
              onPressed: onRetry,
              child: Text(l10n.retryButton),
            ),
          ],
        ),
      ),
    );
  }
}
