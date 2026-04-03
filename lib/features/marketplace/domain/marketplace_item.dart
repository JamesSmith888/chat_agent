import 'package:freezed_annotation/freezed_annotation.dart';

part 'marketplace_item.freezed.dart';
part 'marketplace_item.g.dart';

// ── Item types ────────────────────────────────────────────────────────────

/// "MCP" or "SKILL" — mirrors the Java itemType field.
enum MarketplaceItemType {
  mcp,
  skill;

  static MarketplaceItemType fromString(String value) =>
      value.toUpperCase() == 'MCP' ? mcp : skill;

  String get apiValue => name.toUpperCase();
}

enum MarketplaceSortBy { popular, newest, rating }

// ── Domain models ─────────────────────────────────────────────────────────

/// Compact representation used in list/card views.
@freezed
class MarketplaceItemSummary with _$MarketplaceItemSummary {
  const factory MarketplaceItemSummary({
    required String id,
    required String itemType,
    required String name,
    required String displayName,
    required String shortDescription,
    @Default('') String author,
    @Default('extension') String iconName,
    @Default(0) int installCount,
    @Default(0.0) double averageRating,
    @Default(0) int ratingCount,
    @Default(false) bool featured,
    @Default([]) List<String> tags,
    String? categoryDisplayName,
    required DateTime createdAt,
    @Default(false) bool isBuiltin,
  }) = _MarketplaceItemSummary;

  factory MarketplaceItemSummary.fromJson(Map<String, dynamic> json) =>
      _$MarketplaceItemSummaryFromJson(json);
}

/// Full item detail for the detail page.
@freezed
class MarketplaceItemDetail with _$MarketplaceItemDetail {
  const factory MarketplaceItemDetail({
    required String id,
    required String itemType,
    required String name,
    required String displayName,
    required String shortDescription,
    @Default('') String description,
    @Default('') String author,
    @Default('extension') String iconName,
    // MCP-only
    String? serverUrl,
    @Default(false) bool requiresAuth,
    // Skill-only
    String? skillBody,
    @Default(0) int installCount,
    @Default(0.0) double averageRating,
    @Default(0) int ratingCount,
    @Default(false) bool featured,
    @Default([]) List<String> tags,
    String? categoryDisplayName,
    required DateTime createdAt,
    // User-specific state; null when caller is anonymous
    int? userRating,
    @Default(false) bool installed,
    @Default(false) bool isBuiltin,
  }) = _MarketplaceItemDetail;

  factory MarketplaceItemDetail.fromJson(Map<String, dynamic> json) =>
      _$MarketplaceItemDetailFromJson(json);
}

@freezed
class MarketplaceCategory with _$MarketplaceCategory {
  const factory MarketplaceCategory({
    required String id,

    /// URL-safe slug, e.g. "search-web".
    required String slug,
    required String displayName,

    /// "MCP" or "SKILL"
    @Default('MCP') String itemType,
    String? description,
    @Default('extension') String icon,
  }) = _MarketplaceCategory;

  factory MarketplaceCategory.fromJson(Map<String, dynamic> json) =>
      _$MarketplaceCategoryFromJson(json);
}

@freezed
class MarketplaceListResult with _$MarketplaceListResult {
  const factory MarketplaceListResult({
    required List<MarketplaceItemSummary> items,
    required int totalCount,
    required int page,
    required int totalPages,
  }) = _MarketplaceListResult;

  factory MarketplaceListResult.fromJson(Map<String, dynamic> json) =>
      _$MarketplaceListResultFromJson(json);
}

@freezed
class MarketplaceRegistry with _$MarketplaceRegistry {
  const factory MarketplaceRegistry({
    required String id,
    required String name,
    String? description,
    required String url,
    String? iconUrl,

    /// "MCP", "SKILL", or "BOTH".
    @Default('BOTH') String registryType,
  }) = _MarketplaceRegistry;

  factory MarketplaceRegistry.fromJson(Map<String, dynamic> json) =>
      _$MarketplaceRegistryFromJson(json);
}
