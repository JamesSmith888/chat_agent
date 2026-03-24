// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'marketplace_item.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

MarketplaceItemSummary _$MarketplaceItemSummaryFromJson(
  Map<String, dynamic> json,
) {
  return _MarketplaceItemSummary.fromJson(json);
}

/// @nodoc
mixin _$MarketplaceItemSummary {
  String get id => throw _privateConstructorUsedError;
  String get itemType => throw _privateConstructorUsedError;
  String get name => throw _privateConstructorUsedError;
  String get displayName => throw _privateConstructorUsedError;
  String get shortDescription => throw _privateConstructorUsedError;
  String get author => throw _privateConstructorUsedError;
  String get iconName => throw _privateConstructorUsedError;
  int get installCount => throw _privateConstructorUsedError;
  double get averageRating => throw _privateConstructorUsedError;
  int get ratingCount => throw _privateConstructorUsedError;
  bool get featured => throw _privateConstructorUsedError;
  List<String> get tags => throw _privateConstructorUsedError;
  String? get categoryDisplayName => throw _privateConstructorUsedError;
  DateTime get createdAt => throw _privateConstructorUsedError;
  bool get isBuiltin => throw _privateConstructorUsedError;

  /// Serializes this MarketplaceItemSummary to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of MarketplaceItemSummary
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $MarketplaceItemSummaryCopyWith<MarketplaceItemSummary> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $MarketplaceItemSummaryCopyWith<$Res> {
  factory $MarketplaceItemSummaryCopyWith(
    MarketplaceItemSummary value,
    $Res Function(MarketplaceItemSummary) then,
  ) = _$MarketplaceItemSummaryCopyWithImpl<$Res, MarketplaceItemSummary>;
  @useResult
  $Res call({
    String id,
    String itemType,
    String name,
    String displayName,
    String shortDescription,
    String author,
    String iconName,
    int installCount,
    double averageRating,
    int ratingCount,
    bool featured,
    List<String> tags,
    String? categoryDisplayName,
    DateTime createdAt,
    bool isBuiltin,
  });
}

/// @nodoc
class _$MarketplaceItemSummaryCopyWithImpl<
  $Res,
  $Val extends MarketplaceItemSummary
>
    implements $MarketplaceItemSummaryCopyWith<$Res> {
  _$MarketplaceItemSummaryCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of MarketplaceItemSummary
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? itemType = null,
    Object? name = null,
    Object? displayName = null,
    Object? shortDescription = null,
    Object? author = null,
    Object? iconName = null,
    Object? installCount = null,
    Object? averageRating = null,
    Object? ratingCount = null,
    Object? featured = null,
    Object? tags = null,
    Object? categoryDisplayName = freezed,
    Object? createdAt = null,
    Object? isBuiltin = null,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            itemType: null == itemType
                ? _value.itemType
                : itemType // ignore: cast_nullable_to_non_nullable
                      as String,
            name: null == name
                ? _value.name
                : name // ignore: cast_nullable_to_non_nullable
                      as String,
            displayName: null == displayName
                ? _value.displayName
                : displayName // ignore: cast_nullable_to_non_nullable
                      as String,
            shortDescription: null == shortDescription
                ? _value.shortDescription
                : shortDescription // ignore: cast_nullable_to_non_nullable
                      as String,
            author: null == author
                ? _value.author
                : author // ignore: cast_nullable_to_non_nullable
                      as String,
            iconName: null == iconName
                ? _value.iconName
                : iconName // ignore: cast_nullable_to_non_nullable
                      as String,
            installCount: null == installCount
                ? _value.installCount
                : installCount // ignore: cast_nullable_to_non_nullable
                      as int,
            averageRating: null == averageRating
                ? _value.averageRating
                : averageRating // ignore: cast_nullable_to_non_nullable
                      as double,
            ratingCount: null == ratingCount
                ? _value.ratingCount
                : ratingCount // ignore: cast_nullable_to_non_nullable
                      as int,
            featured: null == featured
                ? _value.featured
                : featured // ignore: cast_nullable_to_non_nullable
                      as bool,
            tags: null == tags
                ? _value.tags
                : tags // ignore: cast_nullable_to_non_nullable
                      as List<String>,
            categoryDisplayName: freezed == categoryDisplayName
                ? _value.categoryDisplayName
                : categoryDisplayName // ignore: cast_nullable_to_non_nullable
                      as String?,
            createdAt: null == createdAt
                ? _value.createdAt
                : createdAt // ignore: cast_nullable_to_non_nullable
                      as DateTime,
            isBuiltin: null == isBuiltin
                ? _value.isBuiltin
                : isBuiltin // ignore: cast_nullable_to_non_nullable
                      as bool,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$MarketplaceItemSummaryImplCopyWith<$Res>
    implements $MarketplaceItemSummaryCopyWith<$Res> {
  factory _$$MarketplaceItemSummaryImplCopyWith(
    _$MarketplaceItemSummaryImpl value,
    $Res Function(_$MarketplaceItemSummaryImpl) then,
  ) = __$$MarketplaceItemSummaryImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String itemType,
    String name,
    String displayName,
    String shortDescription,
    String author,
    String iconName,
    int installCount,
    double averageRating,
    int ratingCount,
    bool featured,
    List<String> tags,
    String? categoryDisplayName,
    DateTime createdAt,
    bool isBuiltin,
  });
}

/// @nodoc
class __$$MarketplaceItemSummaryImplCopyWithImpl<$Res>
    extends
        _$MarketplaceItemSummaryCopyWithImpl<$Res, _$MarketplaceItemSummaryImpl>
    implements _$$MarketplaceItemSummaryImplCopyWith<$Res> {
  __$$MarketplaceItemSummaryImplCopyWithImpl(
    _$MarketplaceItemSummaryImpl _value,
    $Res Function(_$MarketplaceItemSummaryImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of MarketplaceItemSummary
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? itemType = null,
    Object? name = null,
    Object? displayName = null,
    Object? shortDescription = null,
    Object? author = null,
    Object? iconName = null,
    Object? installCount = null,
    Object? averageRating = null,
    Object? ratingCount = null,
    Object? featured = null,
    Object? tags = null,
    Object? categoryDisplayName = freezed,
    Object? createdAt = null,
    Object? isBuiltin = null,
  }) {
    return _then(
      _$MarketplaceItemSummaryImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        itemType: null == itemType
            ? _value.itemType
            : itemType // ignore: cast_nullable_to_non_nullable
                  as String,
        name: null == name
            ? _value.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        displayName: null == displayName
            ? _value.displayName
            : displayName // ignore: cast_nullable_to_non_nullable
                  as String,
        shortDescription: null == shortDescription
            ? _value.shortDescription
            : shortDescription // ignore: cast_nullable_to_non_nullable
                  as String,
        author: null == author
            ? _value.author
            : author // ignore: cast_nullable_to_non_nullable
                  as String,
        iconName: null == iconName
            ? _value.iconName
            : iconName // ignore: cast_nullable_to_non_nullable
                  as String,
        installCount: null == installCount
            ? _value.installCount
            : installCount // ignore: cast_nullable_to_non_nullable
                  as int,
        averageRating: null == averageRating
            ? _value.averageRating
            : averageRating // ignore: cast_nullable_to_non_nullable
                  as double,
        ratingCount: null == ratingCount
            ? _value.ratingCount
            : ratingCount // ignore: cast_nullable_to_non_nullable
                  as int,
        featured: null == featured
            ? _value.featured
            : featured // ignore: cast_nullable_to_non_nullable
                  as bool,
        tags: null == tags
            ? _value._tags
            : tags // ignore: cast_nullable_to_non_nullable
                  as List<String>,
        categoryDisplayName: freezed == categoryDisplayName
            ? _value.categoryDisplayName
            : categoryDisplayName // ignore: cast_nullable_to_non_nullable
                  as String?,
        createdAt: null == createdAt
            ? _value.createdAt
            : createdAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        isBuiltin: null == isBuiltin
            ? _value.isBuiltin
            : isBuiltin // ignore: cast_nullable_to_non_nullable
                  as bool,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$MarketplaceItemSummaryImpl implements _MarketplaceItemSummary {
  const _$MarketplaceItemSummaryImpl({
    required this.id,
    required this.itemType,
    required this.name,
    required this.displayName,
    required this.shortDescription,
    this.author = '',
    this.iconName = 'extension',
    this.installCount = 0,
    this.averageRating = 0.0,
    this.ratingCount = 0,
    this.featured = false,
    final List<String> tags = const [],
    this.categoryDisplayName,
    required this.createdAt,
    this.isBuiltin = false,
  }) : _tags = tags;

  factory _$MarketplaceItemSummaryImpl.fromJson(Map<String, dynamic> json) =>
      _$$MarketplaceItemSummaryImplFromJson(json);

  @override
  final String id;
  @override
  final String itemType;
  @override
  final String name;
  @override
  final String displayName;
  @override
  final String shortDescription;
  @override
  @JsonKey()
  final String author;
  @override
  @JsonKey()
  final String iconName;
  @override
  @JsonKey()
  final int installCount;
  @override
  @JsonKey()
  final double averageRating;
  @override
  @JsonKey()
  final int ratingCount;
  @override
  @JsonKey()
  final bool featured;
  final List<String> _tags;
  @override
  @JsonKey()
  List<String> get tags {
    if (_tags is EqualUnmodifiableListView) return _tags;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_tags);
  }

  @override
  final String? categoryDisplayName;
  @override
  final DateTime createdAt;
  @override
  @JsonKey()
  final bool isBuiltin;

  @override
  String toString() {
    return 'MarketplaceItemSummary(id: $id, itemType: $itemType, name: $name, displayName: $displayName, shortDescription: $shortDescription, author: $author, iconName: $iconName, installCount: $installCount, averageRating: $averageRating, ratingCount: $ratingCount, featured: $featured, tags: $tags, categoryDisplayName: $categoryDisplayName, createdAt: $createdAt, isBuiltin: $isBuiltin)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$MarketplaceItemSummaryImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.itemType, itemType) ||
                other.itemType == itemType) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.displayName, displayName) ||
                other.displayName == displayName) &&
            (identical(other.shortDescription, shortDescription) ||
                other.shortDescription == shortDescription) &&
            (identical(other.author, author) || other.author == author) &&
            (identical(other.iconName, iconName) ||
                other.iconName == iconName) &&
            (identical(other.installCount, installCount) ||
                other.installCount == installCount) &&
            (identical(other.averageRating, averageRating) ||
                other.averageRating == averageRating) &&
            (identical(other.ratingCount, ratingCount) ||
                other.ratingCount == ratingCount) &&
            (identical(other.featured, featured) ||
                other.featured == featured) &&
            const DeepCollectionEquality().equals(other._tags, _tags) &&
            (identical(other.categoryDisplayName, categoryDisplayName) ||
                other.categoryDisplayName == categoryDisplayName) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
            (identical(other.isBuiltin, isBuiltin) ||
                other.isBuiltin == isBuiltin));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    itemType,
    name,
    displayName,
    shortDescription,
    author,
    iconName,
    installCount,
    averageRating,
    ratingCount,
    featured,
    const DeepCollectionEquality().hash(_tags),
    categoryDisplayName,
    createdAt,
    isBuiltin,
  );

  /// Create a copy of MarketplaceItemSummary
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$MarketplaceItemSummaryImplCopyWith<_$MarketplaceItemSummaryImpl>
  get copyWith =>
      __$$MarketplaceItemSummaryImplCopyWithImpl<_$MarketplaceItemSummaryImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$MarketplaceItemSummaryImplToJson(this);
  }
}

abstract class _MarketplaceItemSummary implements MarketplaceItemSummary {
  const factory _MarketplaceItemSummary({
    required final String id,
    required final String itemType,
    required final String name,
    required final String displayName,
    required final String shortDescription,
    final String author,
    final String iconName,
    final int installCount,
    final double averageRating,
    final int ratingCount,
    final bool featured,
    final List<String> tags,
    final String? categoryDisplayName,
    required final DateTime createdAt,
    final bool isBuiltin,
  }) = _$MarketplaceItemSummaryImpl;

  factory _MarketplaceItemSummary.fromJson(Map<String, dynamic> json) =
      _$MarketplaceItemSummaryImpl.fromJson;

  @override
  String get id;
  @override
  String get itemType;
  @override
  String get name;
  @override
  String get displayName;
  @override
  String get shortDescription;
  @override
  String get author;
  @override
  String get iconName;
  @override
  int get installCount;
  @override
  double get averageRating;
  @override
  int get ratingCount;
  @override
  bool get featured;
  @override
  List<String> get tags;
  @override
  String? get categoryDisplayName;
  @override
  DateTime get createdAt;
  @override
  bool get isBuiltin;

  /// Create a copy of MarketplaceItemSummary
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$MarketplaceItemSummaryImplCopyWith<_$MarketplaceItemSummaryImpl>
  get copyWith => throw _privateConstructorUsedError;
}

MarketplaceItemDetail _$MarketplaceItemDetailFromJson(
  Map<String, dynamic> json,
) {
  return _MarketplaceItemDetail.fromJson(json);
}

/// @nodoc
mixin _$MarketplaceItemDetail {
  String get id => throw _privateConstructorUsedError;
  String get itemType => throw _privateConstructorUsedError;
  String get name => throw _privateConstructorUsedError;
  String get displayName => throw _privateConstructorUsedError;
  String get shortDescription => throw _privateConstructorUsedError;
  String get description => throw _privateConstructorUsedError;
  String get author => throw _privateConstructorUsedError;
  String get iconName => throw _privateConstructorUsedError; // MCP-only
  String? get serverUrl => throw _privateConstructorUsedError;
  bool get requiresAuth => throw _privateConstructorUsedError; // Skill-only
  String? get skillBody => throw _privateConstructorUsedError;
  int get installCount => throw _privateConstructorUsedError;
  double get averageRating => throw _privateConstructorUsedError;
  int get ratingCount => throw _privateConstructorUsedError;
  bool get featured => throw _privateConstructorUsedError;
  List<String> get tags => throw _privateConstructorUsedError;
  String? get categoryDisplayName => throw _privateConstructorUsedError;
  DateTime get createdAt =>
      throw _privateConstructorUsedError; // User-specific state; null when caller is anonymous
  int? get userRating => throw _privateConstructorUsedError;
  bool get installed => throw _privateConstructorUsedError;
  bool get isBuiltin => throw _privateConstructorUsedError;

  /// Serializes this MarketplaceItemDetail to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of MarketplaceItemDetail
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $MarketplaceItemDetailCopyWith<MarketplaceItemDetail> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $MarketplaceItemDetailCopyWith<$Res> {
  factory $MarketplaceItemDetailCopyWith(
    MarketplaceItemDetail value,
    $Res Function(MarketplaceItemDetail) then,
  ) = _$MarketplaceItemDetailCopyWithImpl<$Res, MarketplaceItemDetail>;
  @useResult
  $Res call({
    String id,
    String itemType,
    String name,
    String displayName,
    String shortDescription,
    String description,
    String author,
    String iconName,
    String? serverUrl,
    bool requiresAuth,
    String? skillBody,
    int installCount,
    double averageRating,
    int ratingCount,
    bool featured,
    List<String> tags,
    String? categoryDisplayName,
    DateTime createdAt,
    int? userRating,
    bool installed,
    bool isBuiltin,
  });
}

/// @nodoc
class _$MarketplaceItemDetailCopyWithImpl<
  $Res,
  $Val extends MarketplaceItemDetail
>
    implements $MarketplaceItemDetailCopyWith<$Res> {
  _$MarketplaceItemDetailCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of MarketplaceItemDetail
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? itemType = null,
    Object? name = null,
    Object? displayName = null,
    Object? shortDescription = null,
    Object? description = null,
    Object? author = null,
    Object? iconName = null,
    Object? serverUrl = freezed,
    Object? requiresAuth = null,
    Object? skillBody = freezed,
    Object? installCount = null,
    Object? averageRating = null,
    Object? ratingCount = null,
    Object? featured = null,
    Object? tags = null,
    Object? categoryDisplayName = freezed,
    Object? createdAt = null,
    Object? userRating = freezed,
    Object? installed = null,
    Object? isBuiltin = null,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            itemType: null == itemType
                ? _value.itemType
                : itemType // ignore: cast_nullable_to_non_nullable
                      as String,
            name: null == name
                ? _value.name
                : name // ignore: cast_nullable_to_non_nullable
                      as String,
            displayName: null == displayName
                ? _value.displayName
                : displayName // ignore: cast_nullable_to_non_nullable
                      as String,
            shortDescription: null == shortDescription
                ? _value.shortDescription
                : shortDescription // ignore: cast_nullable_to_non_nullable
                      as String,
            description: null == description
                ? _value.description
                : description // ignore: cast_nullable_to_non_nullable
                      as String,
            author: null == author
                ? _value.author
                : author // ignore: cast_nullable_to_non_nullable
                      as String,
            iconName: null == iconName
                ? _value.iconName
                : iconName // ignore: cast_nullable_to_non_nullable
                      as String,
            serverUrl: freezed == serverUrl
                ? _value.serverUrl
                : serverUrl // ignore: cast_nullable_to_non_nullable
                      as String?,
            requiresAuth: null == requiresAuth
                ? _value.requiresAuth
                : requiresAuth // ignore: cast_nullable_to_non_nullable
                      as bool,
            skillBody: freezed == skillBody
                ? _value.skillBody
                : skillBody // ignore: cast_nullable_to_non_nullable
                      as String?,
            installCount: null == installCount
                ? _value.installCount
                : installCount // ignore: cast_nullable_to_non_nullable
                      as int,
            averageRating: null == averageRating
                ? _value.averageRating
                : averageRating // ignore: cast_nullable_to_non_nullable
                      as double,
            ratingCount: null == ratingCount
                ? _value.ratingCount
                : ratingCount // ignore: cast_nullable_to_non_nullable
                      as int,
            featured: null == featured
                ? _value.featured
                : featured // ignore: cast_nullable_to_non_nullable
                      as bool,
            tags: null == tags
                ? _value.tags
                : tags // ignore: cast_nullable_to_non_nullable
                      as List<String>,
            categoryDisplayName: freezed == categoryDisplayName
                ? _value.categoryDisplayName
                : categoryDisplayName // ignore: cast_nullable_to_non_nullable
                      as String?,
            createdAt: null == createdAt
                ? _value.createdAt
                : createdAt // ignore: cast_nullable_to_non_nullable
                      as DateTime,
            userRating: freezed == userRating
                ? _value.userRating
                : userRating // ignore: cast_nullable_to_non_nullable
                      as int?,
            installed: null == installed
                ? _value.installed
                : installed // ignore: cast_nullable_to_non_nullable
                      as bool,
            isBuiltin: null == isBuiltin
                ? _value.isBuiltin
                : isBuiltin // ignore: cast_nullable_to_non_nullable
                      as bool,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$MarketplaceItemDetailImplCopyWith<$Res>
    implements $MarketplaceItemDetailCopyWith<$Res> {
  factory _$$MarketplaceItemDetailImplCopyWith(
    _$MarketplaceItemDetailImpl value,
    $Res Function(_$MarketplaceItemDetailImpl) then,
  ) = __$$MarketplaceItemDetailImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String itemType,
    String name,
    String displayName,
    String shortDescription,
    String description,
    String author,
    String iconName,
    String? serverUrl,
    bool requiresAuth,
    String? skillBody,
    int installCount,
    double averageRating,
    int ratingCount,
    bool featured,
    List<String> tags,
    String? categoryDisplayName,
    DateTime createdAt,
    int? userRating,
    bool installed,
    bool isBuiltin,
  });
}

/// @nodoc
class __$$MarketplaceItemDetailImplCopyWithImpl<$Res>
    extends
        _$MarketplaceItemDetailCopyWithImpl<$Res, _$MarketplaceItemDetailImpl>
    implements _$$MarketplaceItemDetailImplCopyWith<$Res> {
  __$$MarketplaceItemDetailImplCopyWithImpl(
    _$MarketplaceItemDetailImpl _value,
    $Res Function(_$MarketplaceItemDetailImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of MarketplaceItemDetail
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? itemType = null,
    Object? name = null,
    Object? displayName = null,
    Object? shortDescription = null,
    Object? description = null,
    Object? author = null,
    Object? iconName = null,
    Object? serverUrl = freezed,
    Object? requiresAuth = null,
    Object? skillBody = freezed,
    Object? installCount = null,
    Object? averageRating = null,
    Object? ratingCount = null,
    Object? featured = null,
    Object? tags = null,
    Object? categoryDisplayName = freezed,
    Object? createdAt = null,
    Object? userRating = freezed,
    Object? installed = null,
    Object? isBuiltin = null,
  }) {
    return _then(
      _$MarketplaceItemDetailImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        itemType: null == itemType
            ? _value.itemType
            : itemType // ignore: cast_nullable_to_non_nullable
                  as String,
        name: null == name
            ? _value.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        displayName: null == displayName
            ? _value.displayName
            : displayName // ignore: cast_nullable_to_non_nullable
                  as String,
        shortDescription: null == shortDescription
            ? _value.shortDescription
            : shortDescription // ignore: cast_nullable_to_non_nullable
                  as String,
        description: null == description
            ? _value.description
            : description // ignore: cast_nullable_to_non_nullable
                  as String,
        author: null == author
            ? _value.author
            : author // ignore: cast_nullable_to_non_nullable
                  as String,
        iconName: null == iconName
            ? _value.iconName
            : iconName // ignore: cast_nullable_to_non_nullable
                  as String,
        serverUrl: freezed == serverUrl
            ? _value.serverUrl
            : serverUrl // ignore: cast_nullable_to_non_nullable
                  as String?,
        requiresAuth: null == requiresAuth
            ? _value.requiresAuth
            : requiresAuth // ignore: cast_nullable_to_non_nullable
                  as bool,
        skillBody: freezed == skillBody
            ? _value.skillBody
            : skillBody // ignore: cast_nullable_to_non_nullable
                  as String?,
        installCount: null == installCount
            ? _value.installCount
            : installCount // ignore: cast_nullable_to_non_nullable
                  as int,
        averageRating: null == averageRating
            ? _value.averageRating
            : averageRating // ignore: cast_nullable_to_non_nullable
                  as double,
        ratingCount: null == ratingCount
            ? _value.ratingCount
            : ratingCount // ignore: cast_nullable_to_non_nullable
                  as int,
        featured: null == featured
            ? _value.featured
            : featured // ignore: cast_nullable_to_non_nullable
                  as bool,
        tags: null == tags
            ? _value._tags
            : tags // ignore: cast_nullable_to_non_nullable
                  as List<String>,
        categoryDisplayName: freezed == categoryDisplayName
            ? _value.categoryDisplayName
            : categoryDisplayName // ignore: cast_nullable_to_non_nullable
                  as String?,
        createdAt: null == createdAt
            ? _value.createdAt
            : createdAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        userRating: freezed == userRating
            ? _value.userRating
            : userRating // ignore: cast_nullable_to_non_nullable
                  as int?,
        installed: null == installed
            ? _value.installed
            : installed // ignore: cast_nullable_to_non_nullable
                  as bool,
        isBuiltin: null == isBuiltin
            ? _value.isBuiltin
            : isBuiltin // ignore: cast_nullable_to_non_nullable
                  as bool,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$MarketplaceItemDetailImpl implements _MarketplaceItemDetail {
  const _$MarketplaceItemDetailImpl({
    required this.id,
    required this.itemType,
    required this.name,
    required this.displayName,
    required this.shortDescription,
    this.description = '',
    this.author = '',
    this.iconName = 'extension',
    this.serverUrl,
    this.requiresAuth = false,
    this.skillBody,
    this.installCount = 0,
    this.averageRating = 0.0,
    this.ratingCount = 0,
    this.featured = false,
    final List<String> tags = const [],
    this.categoryDisplayName,
    required this.createdAt,
    this.userRating,
    this.installed = false,
    this.isBuiltin = false,
  }) : _tags = tags;

  factory _$MarketplaceItemDetailImpl.fromJson(Map<String, dynamic> json) =>
      _$$MarketplaceItemDetailImplFromJson(json);

  @override
  final String id;
  @override
  final String itemType;
  @override
  final String name;
  @override
  final String displayName;
  @override
  final String shortDescription;
  @override
  @JsonKey()
  final String description;
  @override
  @JsonKey()
  final String author;
  @override
  @JsonKey()
  final String iconName;
  // MCP-only
  @override
  final String? serverUrl;
  @override
  @JsonKey()
  final bool requiresAuth;
  // Skill-only
  @override
  final String? skillBody;
  @override
  @JsonKey()
  final int installCount;
  @override
  @JsonKey()
  final double averageRating;
  @override
  @JsonKey()
  final int ratingCount;
  @override
  @JsonKey()
  final bool featured;
  final List<String> _tags;
  @override
  @JsonKey()
  List<String> get tags {
    if (_tags is EqualUnmodifiableListView) return _tags;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_tags);
  }

  @override
  final String? categoryDisplayName;
  @override
  final DateTime createdAt;
  // User-specific state; null when caller is anonymous
  @override
  final int? userRating;
  @override
  @JsonKey()
  final bool installed;
  @override
  @JsonKey()
  final bool isBuiltin;

  @override
  String toString() {
    return 'MarketplaceItemDetail(id: $id, itemType: $itemType, name: $name, displayName: $displayName, shortDescription: $shortDescription, description: $description, author: $author, iconName: $iconName, serverUrl: $serverUrl, requiresAuth: $requiresAuth, skillBody: $skillBody, installCount: $installCount, averageRating: $averageRating, ratingCount: $ratingCount, featured: $featured, tags: $tags, categoryDisplayName: $categoryDisplayName, createdAt: $createdAt, userRating: $userRating, installed: $installed, isBuiltin: $isBuiltin)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$MarketplaceItemDetailImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.itemType, itemType) ||
                other.itemType == itemType) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.displayName, displayName) ||
                other.displayName == displayName) &&
            (identical(other.shortDescription, shortDescription) ||
                other.shortDescription == shortDescription) &&
            (identical(other.description, description) ||
                other.description == description) &&
            (identical(other.author, author) || other.author == author) &&
            (identical(other.iconName, iconName) ||
                other.iconName == iconName) &&
            (identical(other.serverUrl, serverUrl) ||
                other.serverUrl == serverUrl) &&
            (identical(other.requiresAuth, requiresAuth) ||
                other.requiresAuth == requiresAuth) &&
            (identical(other.skillBody, skillBody) ||
                other.skillBody == skillBody) &&
            (identical(other.installCount, installCount) ||
                other.installCount == installCount) &&
            (identical(other.averageRating, averageRating) ||
                other.averageRating == averageRating) &&
            (identical(other.ratingCount, ratingCount) ||
                other.ratingCount == ratingCount) &&
            (identical(other.featured, featured) ||
                other.featured == featured) &&
            const DeepCollectionEquality().equals(other._tags, _tags) &&
            (identical(other.categoryDisplayName, categoryDisplayName) ||
                other.categoryDisplayName == categoryDisplayName) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
            (identical(other.userRating, userRating) ||
                other.userRating == userRating) &&
            (identical(other.installed, installed) ||
                other.installed == installed) &&
            (identical(other.isBuiltin, isBuiltin) ||
                other.isBuiltin == isBuiltin));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hashAll([
    runtimeType,
    id,
    itemType,
    name,
    displayName,
    shortDescription,
    description,
    author,
    iconName,
    serverUrl,
    requiresAuth,
    skillBody,
    installCount,
    averageRating,
    ratingCount,
    featured,
    const DeepCollectionEquality().hash(_tags),
    categoryDisplayName,
    createdAt,
    userRating,
    installed,
    isBuiltin,
  ]);

  /// Create a copy of MarketplaceItemDetail
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$MarketplaceItemDetailImplCopyWith<_$MarketplaceItemDetailImpl>
  get copyWith =>
      __$$MarketplaceItemDetailImplCopyWithImpl<_$MarketplaceItemDetailImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$MarketplaceItemDetailImplToJson(this);
  }
}

abstract class _MarketplaceItemDetail implements MarketplaceItemDetail {
  const factory _MarketplaceItemDetail({
    required final String id,
    required final String itemType,
    required final String name,
    required final String displayName,
    required final String shortDescription,
    final String description,
    final String author,
    final String iconName,
    final String? serverUrl,
    final bool requiresAuth,
    final String? skillBody,
    final int installCount,
    final double averageRating,
    final int ratingCount,
    final bool featured,
    final List<String> tags,
    final String? categoryDisplayName,
    required final DateTime createdAt,
    final int? userRating,
    final bool installed,
    final bool isBuiltin,
  }) = _$MarketplaceItemDetailImpl;

  factory _MarketplaceItemDetail.fromJson(Map<String, dynamic> json) =
      _$MarketplaceItemDetailImpl.fromJson;

  @override
  String get id;
  @override
  String get itemType;
  @override
  String get name;
  @override
  String get displayName;
  @override
  String get shortDescription;
  @override
  String get description;
  @override
  String get author;
  @override
  String get iconName; // MCP-only
  @override
  String? get serverUrl;
  @override
  bool get requiresAuth; // Skill-only
  @override
  String? get skillBody;
  @override
  int get installCount;
  @override
  double get averageRating;
  @override
  int get ratingCount;
  @override
  bool get featured;
  @override
  List<String> get tags;
  @override
  String? get categoryDisplayName;
  @override
  DateTime get createdAt; // User-specific state; null when caller is anonymous
  @override
  int? get userRating;
  @override
  bool get installed;
  @override
  bool get isBuiltin;

  /// Create a copy of MarketplaceItemDetail
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$MarketplaceItemDetailImplCopyWith<_$MarketplaceItemDetailImpl>
  get copyWith => throw _privateConstructorUsedError;
}

MarketplaceCategory _$MarketplaceCategoryFromJson(Map<String, dynamic> json) {
  return _MarketplaceCategory.fromJson(json);
}

/// @nodoc
mixin _$MarketplaceCategory {
  String get id => throw _privateConstructorUsedError;

  /// URL-safe slug, e.g. "search-web".
  String get slug => throw _privateConstructorUsedError;
  String get displayName => throw _privateConstructorUsedError;

  /// "MCP" or "SKILL"
  String get itemType => throw _privateConstructorUsedError;
  String? get description => throw _privateConstructorUsedError;
  String get icon => throw _privateConstructorUsedError;

  /// Serializes this MarketplaceCategory to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of MarketplaceCategory
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $MarketplaceCategoryCopyWith<MarketplaceCategory> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $MarketplaceCategoryCopyWith<$Res> {
  factory $MarketplaceCategoryCopyWith(
    MarketplaceCategory value,
    $Res Function(MarketplaceCategory) then,
  ) = _$MarketplaceCategoryCopyWithImpl<$Res, MarketplaceCategory>;
  @useResult
  $Res call({
    String id,
    String slug,
    String displayName,
    String itemType,
    String? description,
    String icon,
  });
}

/// @nodoc
class _$MarketplaceCategoryCopyWithImpl<$Res, $Val extends MarketplaceCategory>
    implements $MarketplaceCategoryCopyWith<$Res> {
  _$MarketplaceCategoryCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of MarketplaceCategory
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? slug = null,
    Object? displayName = null,
    Object? itemType = null,
    Object? description = freezed,
    Object? icon = null,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            slug: null == slug
                ? _value.slug
                : slug // ignore: cast_nullable_to_non_nullable
                      as String,
            displayName: null == displayName
                ? _value.displayName
                : displayName // ignore: cast_nullable_to_non_nullable
                      as String,
            itemType: null == itemType
                ? _value.itemType
                : itemType // ignore: cast_nullable_to_non_nullable
                      as String,
            description: freezed == description
                ? _value.description
                : description // ignore: cast_nullable_to_non_nullable
                      as String?,
            icon: null == icon
                ? _value.icon
                : icon // ignore: cast_nullable_to_non_nullable
                      as String,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$MarketplaceCategoryImplCopyWith<$Res>
    implements $MarketplaceCategoryCopyWith<$Res> {
  factory _$$MarketplaceCategoryImplCopyWith(
    _$MarketplaceCategoryImpl value,
    $Res Function(_$MarketplaceCategoryImpl) then,
  ) = __$$MarketplaceCategoryImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String slug,
    String displayName,
    String itemType,
    String? description,
    String icon,
  });
}

/// @nodoc
class __$$MarketplaceCategoryImplCopyWithImpl<$Res>
    extends _$MarketplaceCategoryCopyWithImpl<$Res, _$MarketplaceCategoryImpl>
    implements _$$MarketplaceCategoryImplCopyWith<$Res> {
  __$$MarketplaceCategoryImplCopyWithImpl(
    _$MarketplaceCategoryImpl _value,
    $Res Function(_$MarketplaceCategoryImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of MarketplaceCategory
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? slug = null,
    Object? displayName = null,
    Object? itemType = null,
    Object? description = freezed,
    Object? icon = null,
  }) {
    return _then(
      _$MarketplaceCategoryImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        slug: null == slug
            ? _value.slug
            : slug // ignore: cast_nullable_to_non_nullable
                  as String,
        displayName: null == displayName
            ? _value.displayName
            : displayName // ignore: cast_nullable_to_non_nullable
                  as String,
        itemType: null == itemType
            ? _value.itemType
            : itemType // ignore: cast_nullable_to_non_nullable
                  as String,
        description: freezed == description
            ? _value.description
            : description // ignore: cast_nullable_to_non_nullable
                  as String?,
        icon: null == icon
            ? _value.icon
            : icon // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$MarketplaceCategoryImpl implements _MarketplaceCategory {
  const _$MarketplaceCategoryImpl({
    required this.id,
    required this.slug,
    required this.displayName,
    this.itemType = 'MCP',
    this.description,
    this.icon = 'extension',
  });

  factory _$MarketplaceCategoryImpl.fromJson(Map<String, dynamic> json) =>
      _$$MarketplaceCategoryImplFromJson(json);

  @override
  final String id;

  /// URL-safe slug, e.g. "search-web".
  @override
  final String slug;
  @override
  final String displayName;

  /// "MCP" or "SKILL"
  @override
  @JsonKey()
  final String itemType;
  @override
  final String? description;
  @override
  @JsonKey()
  final String icon;

  @override
  String toString() {
    return 'MarketplaceCategory(id: $id, slug: $slug, displayName: $displayName, itemType: $itemType, description: $description, icon: $icon)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$MarketplaceCategoryImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.slug, slug) || other.slug == slug) &&
            (identical(other.displayName, displayName) ||
                other.displayName == displayName) &&
            (identical(other.itemType, itemType) ||
                other.itemType == itemType) &&
            (identical(other.description, description) ||
                other.description == description) &&
            (identical(other.icon, icon) || other.icon == icon));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    slug,
    displayName,
    itemType,
    description,
    icon,
  );

  /// Create a copy of MarketplaceCategory
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$MarketplaceCategoryImplCopyWith<_$MarketplaceCategoryImpl> get copyWith =>
      __$$MarketplaceCategoryImplCopyWithImpl<_$MarketplaceCategoryImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$MarketplaceCategoryImplToJson(this);
  }
}

abstract class _MarketplaceCategory implements MarketplaceCategory {
  const factory _MarketplaceCategory({
    required final String id,
    required final String slug,
    required final String displayName,
    final String itemType,
    final String? description,
    final String icon,
  }) = _$MarketplaceCategoryImpl;

  factory _MarketplaceCategory.fromJson(Map<String, dynamic> json) =
      _$MarketplaceCategoryImpl.fromJson;

  @override
  String get id;

  /// URL-safe slug, e.g. "search-web".
  @override
  String get slug;
  @override
  String get displayName;

  /// "MCP" or "SKILL"
  @override
  String get itemType;
  @override
  String? get description;
  @override
  String get icon;

  /// Create a copy of MarketplaceCategory
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$MarketplaceCategoryImplCopyWith<_$MarketplaceCategoryImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

MarketplaceListResult _$MarketplaceListResultFromJson(
  Map<String, dynamic> json,
) {
  return _MarketplaceListResult.fromJson(json);
}

/// @nodoc
mixin _$MarketplaceListResult {
  List<MarketplaceItemSummary> get items => throw _privateConstructorUsedError;
  int get totalCount => throw _privateConstructorUsedError;
  int get page => throw _privateConstructorUsedError;
  int get totalPages => throw _privateConstructorUsedError;

  /// Serializes this MarketplaceListResult to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of MarketplaceListResult
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $MarketplaceListResultCopyWith<MarketplaceListResult> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $MarketplaceListResultCopyWith<$Res> {
  factory $MarketplaceListResultCopyWith(
    MarketplaceListResult value,
    $Res Function(MarketplaceListResult) then,
  ) = _$MarketplaceListResultCopyWithImpl<$Res, MarketplaceListResult>;
  @useResult
  $Res call({
    List<MarketplaceItemSummary> items,
    int totalCount,
    int page,
    int totalPages,
  });
}

/// @nodoc
class _$MarketplaceListResultCopyWithImpl<
  $Res,
  $Val extends MarketplaceListResult
>
    implements $MarketplaceListResultCopyWith<$Res> {
  _$MarketplaceListResultCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of MarketplaceListResult
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? items = null,
    Object? totalCount = null,
    Object? page = null,
    Object? totalPages = null,
  }) {
    return _then(
      _value.copyWith(
            items: null == items
                ? _value.items
                : items // ignore: cast_nullable_to_non_nullable
                      as List<MarketplaceItemSummary>,
            totalCount: null == totalCount
                ? _value.totalCount
                : totalCount // ignore: cast_nullable_to_non_nullable
                      as int,
            page: null == page
                ? _value.page
                : page // ignore: cast_nullable_to_non_nullable
                      as int,
            totalPages: null == totalPages
                ? _value.totalPages
                : totalPages // ignore: cast_nullable_to_non_nullable
                      as int,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$MarketplaceListResultImplCopyWith<$Res>
    implements $MarketplaceListResultCopyWith<$Res> {
  factory _$$MarketplaceListResultImplCopyWith(
    _$MarketplaceListResultImpl value,
    $Res Function(_$MarketplaceListResultImpl) then,
  ) = __$$MarketplaceListResultImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    List<MarketplaceItemSummary> items,
    int totalCount,
    int page,
    int totalPages,
  });
}

/// @nodoc
class __$$MarketplaceListResultImplCopyWithImpl<$Res>
    extends
        _$MarketplaceListResultCopyWithImpl<$Res, _$MarketplaceListResultImpl>
    implements _$$MarketplaceListResultImplCopyWith<$Res> {
  __$$MarketplaceListResultImplCopyWithImpl(
    _$MarketplaceListResultImpl _value,
    $Res Function(_$MarketplaceListResultImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of MarketplaceListResult
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? items = null,
    Object? totalCount = null,
    Object? page = null,
    Object? totalPages = null,
  }) {
    return _then(
      _$MarketplaceListResultImpl(
        items: null == items
            ? _value._items
            : items // ignore: cast_nullable_to_non_nullable
                  as List<MarketplaceItemSummary>,
        totalCount: null == totalCount
            ? _value.totalCount
            : totalCount // ignore: cast_nullable_to_non_nullable
                  as int,
        page: null == page
            ? _value.page
            : page // ignore: cast_nullable_to_non_nullable
                  as int,
        totalPages: null == totalPages
            ? _value.totalPages
            : totalPages // ignore: cast_nullable_to_non_nullable
                  as int,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$MarketplaceListResultImpl implements _MarketplaceListResult {
  const _$MarketplaceListResultImpl({
    required final List<MarketplaceItemSummary> items,
    required this.totalCount,
    required this.page,
    required this.totalPages,
  }) : _items = items;

  factory _$MarketplaceListResultImpl.fromJson(Map<String, dynamic> json) =>
      _$$MarketplaceListResultImplFromJson(json);

  final List<MarketplaceItemSummary> _items;
  @override
  List<MarketplaceItemSummary> get items {
    if (_items is EqualUnmodifiableListView) return _items;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_items);
  }

  @override
  final int totalCount;
  @override
  final int page;
  @override
  final int totalPages;

  @override
  String toString() {
    return 'MarketplaceListResult(items: $items, totalCount: $totalCount, page: $page, totalPages: $totalPages)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$MarketplaceListResultImpl &&
            const DeepCollectionEquality().equals(other._items, _items) &&
            (identical(other.totalCount, totalCount) ||
                other.totalCount == totalCount) &&
            (identical(other.page, page) || other.page == page) &&
            (identical(other.totalPages, totalPages) ||
                other.totalPages == totalPages));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    const DeepCollectionEquality().hash(_items),
    totalCount,
    page,
    totalPages,
  );

  /// Create a copy of MarketplaceListResult
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$MarketplaceListResultImplCopyWith<_$MarketplaceListResultImpl>
  get copyWith =>
      __$$MarketplaceListResultImplCopyWithImpl<_$MarketplaceListResultImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$MarketplaceListResultImplToJson(this);
  }
}

abstract class _MarketplaceListResult implements MarketplaceListResult {
  const factory _MarketplaceListResult({
    required final List<MarketplaceItemSummary> items,
    required final int totalCount,
    required final int page,
    required final int totalPages,
  }) = _$MarketplaceListResultImpl;

  factory _MarketplaceListResult.fromJson(Map<String, dynamic> json) =
      _$MarketplaceListResultImpl.fromJson;

  @override
  List<MarketplaceItemSummary> get items;
  @override
  int get totalCount;
  @override
  int get page;
  @override
  int get totalPages;

  /// Create a copy of MarketplaceListResult
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$MarketplaceListResultImplCopyWith<_$MarketplaceListResultImpl>
  get copyWith => throw _privateConstructorUsedError;
}

MarketplaceRegistry _$MarketplaceRegistryFromJson(Map<String, dynamic> json) {
  return _MarketplaceRegistry.fromJson(json);
}

/// @nodoc
mixin _$MarketplaceRegistry {
  String get id => throw _privateConstructorUsedError;
  String get name => throw _privateConstructorUsedError;
  String? get description => throw _privateConstructorUsedError;
  String get url => throw _privateConstructorUsedError;
  String? get iconUrl => throw _privateConstructorUsedError;

  /// "MCP", "SKILL", or "BOTH".
  String get registryType => throw _privateConstructorUsedError;

  /// Serializes this MarketplaceRegistry to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of MarketplaceRegistry
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $MarketplaceRegistryCopyWith<MarketplaceRegistry> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $MarketplaceRegistryCopyWith<$Res> {
  factory $MarketplaceRegistryCopyWith(
    MarketplaceRegistry value,
    $Res Function(MarketplaceRegistry) then,
  ) = _$MarketplaceRegistryCopyWithImpl<$Res, MarketplaceRegistry>;
  @useResult
  $Res call({
    String id,
    String name,
    String? description,
    String url,
    String? iconUrl,
    String registryType,
  });
}

/// @nodoc
class _$MarketplaceRegistryCopyWithImpl<$Res, $Val extends MarketplaceRegistry>
    implements $MarketplaceRegistryCopyWith<$Res> {
  _$MarketplaceRegistryCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of MarketplaceRegistry
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? description = freezed,
    Object? url = null,
    Object? iconUrl = freezed,
    Object? registryType = null,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            name: null == name
                ? _value.name
                : name // ignore: cast_nullable_to_non_nullable
                      as String,
            description: freezed == description
                ? _value.description
                : description // ignore: cast_nullable_to_non_nullable
                      as String?,
            url: null == url
                ? _value.url
                : url // ignore: cast_nullable_to_non_nullable
                      as String,
            iconUrl: freezed == iconUrl
                ? _value.iconUrl
                : iconUrl // ignore: cast_nullable_to_non_nullable
                      as String?,
            registryType: null == registryType
                ? _value.registryType
                : registryType // ignore: cast_nullable_to_non_nullable
                      as String,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$MarketplaceRegistryImplCopyWith<$Res>
    implements $MarketplaceRegistryCopyWith<$Res> {
  factory _$$MarketplaceRegistryImplCopyWith(
    _$MarketplaceRegistryImpl value,
    $Res Function(_$MarketplaceRegistryImpl) then,
  ) = __$$MarketplaceRegistryImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String name,
    String? description,
    String url,
    String? iconUrl,
    String registryType,
  });
}

/// @nodoc
class __$$MarketplaceRegistryImplCopyWithImpl<$Res>
    extends _$MarketplaceRegistryCopyWithImpl<$Res, _$MarketplaceRegistryImpl>
    implements _$$MarketplaceRegistryImplCopyWith<$Res> {
  __$$MarketplaceRegistryImplCopyWithImpl(
    _$MarketplaceRegistryImpl _value,
    $Res Function(_$MarketplaceRegistryImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of MarketplaceRegistry
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? description = freezed,
    Object? url = null,
    Object? iconUrl = freezed,
    Object? registryType = null,
  }) {
    return _then(
      _$MarketplaceRegistryImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        name: null == name
            ? _value.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        description: freezed == description
            ? _value.description
            : description // ignore: cast_nullable_to_non_nullable
                  as String?,
        url: null == url
            ? _value.url
            : url // ignore: cast_nullable_to_non_nullable
                  as String,
        iconUrl: freezed == iconUrl
            ? _value.iconUrl
            : iconUrl // ignore: cast_nullable_to_non_nullable
                  as String?,
        registryType: null == registryType
            ? _value.registryType
            : registryType // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$MarketplaceRegistryImpl implements _MarketplaceRegistry {
  const _$MarketplaceRegistryImpl({
    required this.id,
    required this.name,
    this.description,
    required this.url,
    this.iconUrl,
    this.registryType = 'BOTH',
  });

  factory _$MarketplaceRegistryImpl.fromJson(Map<String, dynamic> json) =>
      _$$MarketplaceRegistryImplFromJson(json);

  @override
  final String id;
  @override
  final String name;
  @override
  final String? description;
  @override
  final String url;
  @override
  final String? iconUrl;

  /// "MCP", "SKILL", or "BOTH".
  @override
  @JsonKey()
  final String registryType;

  @override
  String toString() {
    return 'MarketplaceRegistry(id: $id, name: $name, description: $description, url: $url, iconUrl: $iconUrl, registryType: $registryType)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$MarketplaceRegistryImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.description, description) ||
                other.description == description) &&
            (identical(other.url, url) || other.url == url) &&
            (identical(other.iconUrl, iconUrl) || other.iconUrl == iconUrl) &&
            (identical(other.registryType, registryType) ||
                other.registryType == registryType));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    name,
    description,
    url,
    iconUrl,
    registryType,
  );

  /// Create a copy of MarketplaceRegistry
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$MarketplaceRegistryImplCopyWith<_$MarketplaceRegistryImpl> get copyWith =>
      __$$MarketplaceRegistryImplCopyWithImpl<_$MarketplaceRegistryImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$MarketplaceRegistryImplToJson(this);
  }
}

abstract class _MarketplaceRegistry implements MarketplaceRegistry {
  const factory _MarketplaceRegistry({
    required final String id,
    required final String name,
    final String? description,
    required final String url,
    final String? iconUrl,
    final String registryType,
  }) = _$MarketplaceRegistryImpl;

  factory _MarketplaceRegistry.fromJson(Map<String, dynamic> json) =
      _$MarketplaceRegistryImpl.fromJson;

  @override
  String get id;
  @override
  String get name;
  @override
  String? get description;
  @override
  String get url;
  @override
  String? get iconUrl;

  /// "MCP", "SKILL", or "BOTH".
  @override
  String get registryType;

  /// Create a copy of MarketplaceRegistry
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$MarketplaceRegistryImplCopyWith<_$MarketplaceRegistryImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
