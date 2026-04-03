import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/di/dio_client.dart';
import '../domain/marketplace_item.dart';

class MarketplaceRepository {
  MarketplaceRepository(this._dio);

  final Dio _dio;

  Future<MarketplaceListResult> listItems({
    String? itemType,
    String? categoryId,
    String? keyword,
    MarketplaceSortBy sortBy = MarketplaceSortBy.popular,
    int page = 0,
    int size = 20,
  }) async {
    final response = await _dio.post(
      '${AppConstants.apiPrefix}/marketplace/list',
      data: {
        if (itemType != null) 'itemType': itemType,
        if (categoryId != null) 'categoryId': categoryId,
        if (keyword != null && keyword.isNotEmpty) 'keyword': keyword,
        'sortBy': sortBy.name,
        'page': page,
        'size': size,
      },
    );
    final data =
        (response.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
    return MarketplaceListResult.fromJson(data);
  }

  Future<List<MarketplaceItemSummary>> getFeatured({String? itemType}) async {
    final response = await _dio.post(
      '${AppConstants.apiPrefix}/marketplace/featured',
      data: {if (itemType != null) 'itemType': itemType},
    );
    final data =
        (response.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
    final items = data['items'] as List<dynamic>;
    return items
        .map((e) => MarketplaceItemSummary.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<MarketplaceCategory>> getCategories({String? itemType}) async {
    final response = await _dio.post(
      '${AppConstants.apiPrefix}/marketplace/categories',
      data: {if (itemType != null) 'itemType': itemType},
    );
    final data =
        (response.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
    final categories = data['categories'] as List<dynamic>;
    return categories
        .map((e) => MarketplaceCategory.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<MarketplaceItemDetail> getDetail(String itemId) async {
    final response = await _dio.post(
      '${AppConstants.apiPrefix}/marketplace/detail',
      data: {'id': itemId},
    );
    final data =
        (response.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
    return MarketplaceItemDetail.fromJson(data);
  }

  Future<void> install(String itemId) async {
    await _dio.post(
      '${AppConstants.apiPrefix}/marketplace/install',
      data: {'itemId': itemId},
    );
  }

  Future<void> uninstall(String itemId) async {
    await _dio.post(
      '${AppConstants.apiPrefix}/marketplace/uninstall',
      data: {'itemId': itemId},
    );
  }

  Future<void> rate(String itemId, int rating) async {
    await _dio.post(
      '${AppConstants.apiPrefix}/marketplace/rate',
      data: {'itemId': itemId, 'rating': rating},
    );
  }

  Future<List<MarketplaceRegistry>> getRegistries() async {
    final response = await _dio.post(
      '${AppConstants.apiPrefix}/marketplace/registries',
    );
    final data =
        (response.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
    final registries = data['registries'] as List<dynamic>;
    return registries
        .map((e) => MarketplaceRegistry.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Returns the set of item IDs the current user has installed.
  /// Requires a valid JWT; returns an empty set on failure (e.g. anonymous).
  Future<Set<String>> getMyInstalls() async {
    try {
      final response = await _dio.post(
        '${AppConstants.apiPrefix}/marketplace/my-installs',
      );
      final data =
          (response.data as Map<String, dynamic>)['data']
              as Map<String, dynamic>;
      final ids = data['itemIds'] as List<dynamic>;
      return ids.map((e) => e.toString()).toSet();
    } catch (_) {
      return {};
    }
  }
}

final marketplaceRepositoryProvider = Provider<MarketplaceRepository>((ref) {
  return MarketplaceRepository(ref.watch(dioProvider));
});
