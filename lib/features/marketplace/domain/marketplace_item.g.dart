// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'marketplace_item.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$MarketplaceItemSummaryImpl _$$MarketplaceItemSummaryImplFromJson(
  Map<String, dynamic> json,
) => _$MarketplaceItemSummaryImpl(
  id: json['id'] as String,
  itemType: json['itemType'] as String,
  name: json['name'] as String,
  displayName: json['displayName'] as String,
  shortDescription: json['shortDescription'] as String,
  author: json['author'] as String? ?? '',
  iconName: json['iconName'] as String? ?? 'extension',
  installCount: (json['installCount'] as num?)?.toInt() ?? 0,
  averageRating: (json['averageRating'] as num?)?.toDouble() ?? 0.0,
  ratingCount: (json['ratingCount'] as num?)?.toInt() ?? 0,
  featured: json['featured'] as bool? ?? false,
  tags:
      (json['tags'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const [],
  categoryDisplayName: json['categoryDisplayName'] as String?,
  createdAt: DateTime.parse(json['createdAt'] as String),
  isBuiltin: json['isBuiltin'] as bool? ?? false,
);

Map<String, dynamic> _$$MarketplaceItemSummaryImplToJson(
  _$MarketplaceItemSummaryImpl instance,
) => <String, dynamic>{
  'id': instance.id,
  'itemType': instance.itemType,
  'name': instance.name,
  'displayName': instance.displayName,
  'shortDescription': instance.shortDescription,
  'author': instance.author,
  'iconName': instance.iconName,
  'installCount': instance.installCount,
  'averageRating': instance.averageRating,
  'ratingCount': instance.ratingCount,
  'featured': instance.featured,
  'tags': instance.tags,
  'categoryDisplayName': instance.categoryDisplayName,
  'createdAt': instance.createdAt.toIso8601String(),
  'isBuiltin': instance.isBuiltin,
};

_$MarketplaceItemDetailImpl _$$MarketplaceItemDetailImplFromJson(
  Map<String, dynamic> json,
) => _$MarketplaceItemDetailImpl(
  id: json['id'] as String,
  itemType: json['itemType'] as String,
  name: json['name'] as String,
  displayName: json['displayName'] as String,
  shortDescription: json['shortDescription'] as String,
  description: json['description'] as String? ?? '',
  author: json['author'] as String? ?? '',
  iconName: json['iconName'] as String? ?? 'extension',
  serverUrl: json['serverUrl'] as String?,
  requiresAuth: json['requiresAuth'] as bool? ?? false,
  skillBody: json['skillBody'] as String?,
  installCount: (json['installCount'] as num?)?.toInt() ?? 0,
  averageRating: (json['averageRating'] as num?)?.toDouble() ?? 0.0,
  ratingCount: (json['ratingCount'] as num?)?.toInt() ?? 0,
  featured: json['featured'] as bool? ?? false,
  tags:
      (json['tags'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const [],
  categoryDisplayName: json['categoryDisplayName'] as String?,
  createdAt: DateTime.parse(json['createdAt'] as String),
  userRating: (json['userRating'] as num?)?.toInt(),
  installed: json['installed'] as bool? ?? false,
  isBuiltin: json['isBuiltin'] as bool? ?? false,
);

Map<String, dynamic> _$$MarketplaceItemDetailImplToJson(
  _$MarketplaceItemDetailImpl instance,
) => <String, dynamic>{
  'id': instance.id,
  'itemType': instance.itemType,
  'name': instance.name,
  'displayName': instance.displayName,
  'shortDescription': instance.shortDescription,
  'description': instance.description,
  'author': instance.author,
  'iconName': instance.iconName,
  'serverUrl': instance.serverUrl,
  'requiresAuth': instance.requiresAuth,
  'skillBody': instance.skillBody,
  'installCount': instance.installCount,
  'averageRating': instance.averageRating,
  'ratingCount': instance.ratingCount,
  'featured': instance.featured,
  'tags': instance.tags,
  'categoryDisplayName': instance.categoryDisplayName,
  'createdAt': instance.createdAt.toIso8601String(),
  'userRating': instance.userRating,
  'installed': instance.installed,
  'isBuiltin': instance.isBuiltin,
};

_$MarketplaceCategoryImpl _$$MarketplaceCategoryImplFromJson(
  Map<String, dynamic> json,
) => _$MarketplaceCategoryImpl(
  id: json['id'] as String,
  slug: json['slug'] as String,
  displayName: json['displayName'] as String,
  itemType: json['itemType'] as String? ?? 'MCP',
  description: json['description'] as String?,
  icon: json['icon'] as String? ?? 'extension',
);

Map<String, dynamic> _$$MarketplaceCategoryImplToJson(
  _$MarketplaceCategoryImpl instance,
) => <String, dynamic>{
  'id': instance.id,
  'slug': instance.slug,
  'displayName': instance.displayName,
  'itemType': instance.itemType,
  'description': instance.description,
  'icon': instance.icon,
};

_$MarketplaceListResultImpl _$$MarketplaceListResultImplFromJson(
  Map<String, dynamic> json,
) => _$MarketplaceListResultImpl(
  items: (json['items'] as List<dynamic>)
      .map((e) => MarketplaceItemSummary.fromJson(e as Map<String, dynamic>))
      .toList(),
  totalCount: (json['totalCount'] as num).toInt(),
  page: (json['page'] as num).toInt(),
  totalPages: (json['totalPages'] as num).toInt(),
);

Map<String, dynamic> _$$MarketplaceListResultImplToJson(
  _$MarketplaceListResultImpl instance,
) => <String, dynamic>{
  'items': instance.items,
  'totalCount': instance.totalCount,
  'page': instance.page,
  'totalPages': instance.totalPages,
};

_$MarketplaceRegistryImpl _$$MarketplaceRegistryImplFromJson(
  Map<String, dynamic> json,
) => _$MarketplaceRegistryImpl(
  id: json['id'] as String,
  name: json['name'] as String,
  description: json['description'] as String?,
  url: json['url'] as String,
  iconUrl: json['iconUrl'] as String?,
  registryType: json['registryType'] as String? ?? 'BOTH',
);

Map<String, dynamic> _$$MarketplaceRegistryImplToJson(
  _$MarketplaceRegistryImpl instance,
) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'description': instance.description,
  'url': instance.url,
  'iconUrl': instance.iconUrl,
  'registryType': instance.registryType,
};
