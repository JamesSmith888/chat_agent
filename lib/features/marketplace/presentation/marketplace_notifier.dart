import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/marketplace_repository.dart';
import '../domain/marketplace_item.dart';
import '../../skills/data/skill_repository.dart';

// ── State ─────────────────────────────────────────────────────────────────

sealed class MarketplaceState {}

class MarketplaceLoading extends MarketplaceState {}

class MarketplaceLoaded extends MarketplaceState {
  MarketplaceLoaded({
    required this.items,
    required this.categories,
    required this.featured,
    required this.totalCount,
    required this.totalPages,
    required this.currentPage,
    required this.selectedType,
    required this.sortBy,
    this.selectedCategoryId,
    this.keyword = '',
    this.isLoadingMore = false,
    this.installedItemIds = const {},
  });

  final List<MarketplaceItemSummary> items;
  final List<MarketplaceCategory> categories;
  final List<MarketplaceItemSummary> featured;
  final int totalCount;
  final int totalPages;
  final int currentPage;

  /// null = show all types
  final MarketplaceItemType? selectedType;
  final MarketplaceSortBy sortBy;
  final String? selectedCategoryId;
  final String keyword;
  final bool isLoadingMore;

  /// Item IDs that the current user has installed (for optimistic UI).
  final Set<String> installedItemIds;

  bool get hasMore => currentPage < totalPages - 1;

  MarketplaceLoaded copyWith({
    List<MarketplaceItemSummary>? items,
    List<MarketplaceCategory>? categories,
    List<MarketplaceItemSummary>? featured,
    int? totalCount,
    int? totalPages,
    int? currentPage,
    Object? selectedType = _sentinel,
    MarketplaceSortBy? sortBy,
    Object? selectedCategoryId = _sentinel,
    String? keyword,
    bool? isLoadingMore,
    Set<String>? installedItemIds,
  }) {
    return MarketplaceLoaded(
      items: items ?? this.items,
      categories: categories ?? this.categories,
      featured: featured ?? this.featured,
      totalCount: totalCount ?? this.totalCount,
      totalPages: totalPages ?? this.totalPages,
      currentPage: currentPage ?? this.currentPage,
      selectedType: selectedType == _sentinel
          ? this.selectedType
          : selectedType as MarketplaceItemType?,
      sortBy: sortBy ?? this.sortBy,
      selectedCategoryId: selectedCategoryId == _sentinel
          ? this.selectedCategoryId
          : selectedCategoryId as String?,
      keyword: keyword ?? this.keyword,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      installedItemIds: installedItemIds ?? this.installedItemIds,
    );
  }

  static const Object _sentinel = Object();
}

class MarketplaceError extends MarketplaceState {
  MarketplaceError(this.message);
  final String message;
}

// ── Notifier ──────────────────────────────────────────────────────────────

class MarketplaceNotifier extends StateNotifier<MarketplaceState> {
  MarketplaceNotifier(this._repo, this._skillRepo) : super(MarketplaceLoading());

  final MarketplaceRepository _repo;
  final SkillRepository _skillRepo;

  static const int _pageSize = 20;

  /// Initial load: categories + featured + first page of all items + user installs.
  Future<void> load() async {
    state = MarketplaceLoading();
    try {
      final results = await Future.wait([
        _repo.getCategories(),
        _repo.getFeatured(),
        _repo.listItems(page: 0, size: _pageSize),
        _repo.getMyInstalls(),
      ]);

      final categories = results[0] as List<MarketplaceCategory>;
      final featured = results[1] as List<MarketplaceItemSummary>;
      final listResult = results[2] as MarketplaceListResult;
      final installedIds = results[3] as Set<String>;

      state = MarketplaceLoaded(
        items: listResult.items,
        categories: categories,
        featured: featured,
        totalCount: listResult.totalCount,
        totalPages: listResult.totalPages,
        currentPage: 0,
        selectedType: null, // null = all types
        sortBy: MarketplaceSortBy.popular,
        installedItemIds: installedIds,
      );
    } catch (e) {
      state = MarketplaceError(e.toString());
    }
  }

  Future<void> filterByType(MarketplaceItemType? type) async {
    final current = state;
    if (current is! MarketplaceLoaded) return;
    // Reload list with new type (categories stay the same)
    state = current.copyWith(
      selectedType: type,
      selectedCategoryId: null,
      keyword: '',
      currentPage: 0,
    );
    await _reloadList();
  }

  Future<void> filterByCategory(String? categoryId) async {
    final current = state;
    if (current is! MarketplaceLoaded) return;
    state = current.copyWith(selectedCategoryId: categoryId, currentPage: 0);
    await _reloadList();
  }

  Future<void> changeSortBy(MarketplaceSortBy sort) async {
    final current = state;
    if (current is! MarketplaceLoaded) return;
    state = current.copyWith(sortBy: sort, currentPage: 0);
    await _reloadList();
  }

  Future<void> search(String keyword) async {
    final current = state;
    if (current is! MarketplaceLoaded) return;
    state = current.copyWith(
      keyword: keyword,
      selectedCategoryId: null,
      currentPage: 0,
    );
    await _reloadList();
  }

  Future<void> loadMore() async {
    final current = state;
    if (current is! MarketplaceLoaded ||
        !current.hasMore ||
        current.isLoadingMore)
      return;

    state = current.copyWith(isLoadingMore: true);
    try {
      final result = await _repo.listItems(
        itemType: _itemTypeParam(current.selectedType),
        categoryId: current.selectedCategoryId,
        keyword: current.keyword.isEmpty ? null : current.keyword,
        sortBy: current.sortBy,
        page: current.currentPage + 1,
        size: _pageSize,
      );
      final loaded = state as MarketplaceLoaded;
      state = loaded.copyWith(
        items: [...loaded.items, ...result.items],
        totalCount: result.totalCount,
        totalPages: result.totalPages,
        currentPage: result.page,
        isLoadingMore: false,
      );
    } catch (_) {
      final loaded = state;
      if (loaded is MarketplaceLoaded) {
        state = loaded.copyWith(isLoadingMore: false);
      }
    }
  }

  /// Install an item; returns an error message on failure, null on success.
  Future<String?> install(String itemId) async {
    try {
      await _repo.install(itemId);
      final current = state;
      if (current is MarketplaceLoaded) {
        state = current.copyWith(
          installedItemIds: {...current.installedItemIds, itemId},
        );
      }
      // Notify the Python agent to evict the user's skill cache so the
      // newly installed skill appears in the next chat turn immediately.
      _skillRepo.invalidateAgentCache();
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  /// Uninstall an item; returns an error message on failure, null on success.
  Future<String?> uninstall(String itemId) async {
    try {
      await _repo.uninstall(itemId);
      final current = state;
      if (current is MarketplaceLoaded) {
        state = current.copyWith(
          installedItemIds: current.installedItemIds
              .where((id) => id != itemId)
              .toSet(),
        );
      }
      // Notify the Python agent to evict the user's skill cache so the
      // uninstalled skill is removed from the next chat turn immediately.
      _skillRepo.invalidateAgentCache();
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  /// Sync local installed state after an install performed by the detail page.
  ///
  /// The detail page calls its own `install()` against the API; calling
  /// [install] here would make a duplicate API request that would fail with
  /// "already installed".  Use this method to update [installedItemIds] and
  /// bust the Python agent skills cache without touching the server.
  void syncInstalled(String itemId) {
    final current = state;
    if (current is MarketplaceLoaded) {
      state = current.copyWith(
        installedItemIds: {...current.installedItemIds, itemId},
      );
    }
    _skillRepo.invalidateAgentCache();
  }

  /// Sync local uninstalled state after an uninstall performed by the detail page.
  ///
  /// Counterpart of [syncInstalled] — updates [installedItemIds] and busts
  /// the Python agent skills cache without a duplicate API call.
  void syncUninstalled(String itemId) {
    final current = state;
    if (current is MarketplaceLoaded) {
      state = current.copyWith(
        installedItemIds: current.installedItemIds
            .where((id) => id != itemId)
            .toSet(),
      );
    }
    _skillRepo.invalidateAgentCache();
  }

  Future<String?> rate(String itemId, int rating) async {
    try {
      await _repo.rate(itemId, rating);
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  // ── Private ───────────────────────────────────────────────────────────

  Future<void> _reloadList() async {
    final current = state;
    if (current is! MarketplaceLoaded) return;
    try {
      final result = await _repo.listItems(
        itemType: _itemTypeParam(current.selectedType),
        categoryId: current.selectedCategoryId,
        keyword: current.keyword.isEmpty ? null : current.keyword,
        sortBy: current.sortBy,
        page: 0,
        size: _pageSize,
      );
      // Check state again after await (user may have navigated away)
      final latest = state;
      if (latest is! MarketplaceLoaded) return;
      state = latest.copyWith(
        items: result.items,
        totalCount: result.totalCount,
        totalPages: result.totalPages,
        currentPage: 0,
      );
    } catch (e) {
      state = MarketplaceError(e.toString());
    }
  }

  static String? _itemTypeParam(MarketplaceItemType? type) {
    if (type == null) return null;
    return switch (type) {
      MarketplaceItemType.mcp => 'MCP',
      MarketplaceItemType.skill => 'SKILL',
    };
  }
}

// ── Detail state ──────────────────────────────────────────────────────────

sealed class MarketplaceDetailState {}

class MarketplaceDetailLoading extends MarketplaceDetailState {}

class MarketplaceDetailLoaded extends MarketplaceDetailState {
  MarketplaceDetailLoaded(this.detail);
  final MarketplaceItemDetail detail;
}

class MarketplaceDetailError extends MarketplaceDetailState {
  MarketplaceDetailError(this.message);
  final String message;
}

class MarketplaceDetailNotifier extends StateNotifier<MarketplaceDetailState> {
  MarketplaceDetailNotifier(this._repo, this._itemId)
    : super(MarketplaceDetailLoading()) {
    load();
  }

  final MarketplaceRepository _repo;
  final String _itemId;

  Future<void> load() async {
    state = MarketplaceDetailLoading();
    try {
      final detail = await _repo.getDetail(_itemId);
      state = MarketplaceDetailLoaded(detail);
    } catch (e) {
      state = MarketplaceDetailError(e.toString());
    }
  }

  Future<String?> install() async {
    try {
      await _repo.install(_itemId);
      final current = state;
      if (current is MarketplaceDetailLoaded) {
        state = MarketplaceDetailLoaded(
          current.detail.copyWith(installed: true),
        );
      }
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> uninstall() async {
    try {
      await _repo.uninstall(_itemId);
      final current = state;
      if (current is MarketplaceDetailLoaded) {
        state = MarketplaceDetailLoaded(
          current.detail.copyWith(installed: false),
        );
      }
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> rate(int rating) async {
    try {
      await _repo.rate(_itemId, rating);
      final current = state;
      if (current is MarketplaceDetailLoaded) {
        state = MarketplaceDetailLoaded(
          current.detail.copyWith(userRating: rating),
        );
      }
      return null;
    } catch (e) {
      return e.toString();
    }
  }
}

// ── Providers ─────────────────────────────────────────────────────────────

final marketplaceNotifierProvider =
    StateNotifierProvider<MarketplaceNotifier, MarketplaceState>((ref) {
      return MarketplaceNotifier(
        ref.watch(marketplaceRepositoryProvider),
        ref.watch(skillRepositoryProvider),
      );
    });

final marketplaceDetailProvider =
    StateNotifierProvider.family<
      MarketplaceDetailNotifier,
      MarketplaceDetailState,
      String
    >((ref, itemId) {
      return MarketplaceDetailNotifier(
        ref.watch(marketplaceRepositoryProvider),
        itemId,
      );
    });
