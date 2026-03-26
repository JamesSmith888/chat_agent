// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'notification_content.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

CitationSource _$CitationSourceFromJson(Map<String, dynamic> json) {
  return _CitationSource.fromJson(json);
}

/// @nodoc
mixin _$CitationSource {
  String get title => throw _privateConstructorUsedError;
  String get url => throw _privateConstructorUsedError;
  String get snippet => throw _privateConstructorUsedError;

  /// Serializes this CitationSource to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of CitationSource
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $CitationSourceCopyWith<CitationSource> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $CitationSourceCopyWith<$Res> {
  factory $CitationSourceCopyWith(
    CitationSource value,
    $Res Function(CitationSource) then,
  ) = _$CitationSourceCopyWithImpl<$Res, CitationSource>;
  @useResult
  $Res call({String title, String url, String snippet});
}

/// @nodoc
class _$CitationSourceCopyWithImpl<$Res, $Val extends CitationSource>
    implements $CitationSourceCopyWith<$Res> {
  _$CitationSourceCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of CitationSource
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? title = null,
    Object? url = null,
    Object? snippet = null,
  }) {
    return _then(
      _value.copyWith(
            title: null == title
                ? _value.title
                : title // ignore: cast_nullable_to_non_nullable
                      as String,
            url: null == url
                ? _value.url
                : url // ignore: cast_nullable_to_non_nullable
                      as String,
            snippet: null == snippet
                ? _value.snippet
                : snippet // ignore: cast_nullable_to_non_nullable
                      as String,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$CitationSourceImplCopyWith<$Res>
    implements $CitationSourceCopyWith<$Res> {
  factory _$$CitationSourceImplCopyWith(
    _$CitationSourceImpl value,
    $Res Function(_$CitationSourceImpl) then,
  ) = __$$CitationSourceImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({String title, String url, String snippet});
}

/// @nodoc
class __$$CitationSourceImplCopyWithImpl<$Res>
    extends _$CitationSourceCopyWithImpl<$Res, _$CitationSourceImpl>
    implements _$$CitationSourceImplCopyWith<$Res> {
  __$$CitationSourceImplCopyWithImpl(
    _$CitationSourceImpl _value,
    $Res Function(_$CitationSourceImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of CitationSource
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? title = null,
    Object? url = null,
    Object? snippet = null,
  }) {
    return _then(
      _$CitationSourceImpl(
        title: null == title
            ? _value.title
            : title // ignore: cast_nullable_to_non_nullable
                  as String,
        url: null == url
            ? _value.url
            : url // ignore: cast_nullable_to_non_nullable
                  as String,
        snippet: null == snippet
            ? _value.snippet
            : snippet // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$CitationSourceImpl implements _CitationSource {
  const _$CitationSourceImpl({
    required this.title,
    required this.url,
    required this.snippet,
  });

  factory _$CitationSourceImpl.fromJson(Map<String, dynamic> json) =>
      _$$CitationSourceImplFromJson(json);

  @override
  final String title;
  @override
  final String url;
  @override
  final String snippet;

  @override
  String toString() {
    return 'CitationSource(title: $title, url: $url, snippet: $snippet)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$CitationSourceImpl &&
            (identical(other.title, title) || other.title == title) &&
            (identical(other.url, url) || other.url == url) &&
            (identical(other.snippet, snippet) || other.snippet == snippet));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(runtimeType, title, url, snippet);

  /// Create a copy of CitationSource
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$CitationSourceImplCopyWith<_$CitationSourceImpl> get copyWith =>
      __$$CitationSourceImplCopyWithImpl<_$CitationSourceImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$CitationSourceImplToJson(this);
  }
}

abstract class _CitationSource implements CitationSource {
  const factory _CitationSource({
    required final String title,
    required final String url,
    required final String snippet,
  }) = _$CitationSourceImpl;

  factory _CitationSource.fromJson(Map<String, dynamic> json) =
      _$CitationSourceImpl.fromJson;

  @override
  String get title;
  @override
  String get url;
  @override
  String get snippet;

  /// Create a copy of CitationSource
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$CitationSourceImplCopyWith<_$CitationSourceImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

NotificationContent _$NotificationContentFromJson(Map<String, dynamic> json) {
  return _NotificationContent.fromJson(json);
}

/// @nodoc
mixin _$NotificationContent {
  String get id => throw _privateConstructorUsedError;
  String? get subscriptionId => throw _privateConstructorUsedError;
  String? get subscriptionName => throw _privateConstructorUsedError;
  String get title => throw _privateConstructorUsedError;
  String get content => throw _privateConstructorUsedError;

  /// Short preview summary shown in the list card (first ~200 chars).
  String? get summary => throw _privateConstructorUsedError;
  List<CitationSource> get citations => throw _privateConstructorUsedError;
  bool get isRead => throw _privateConstructorUsedError;
  DateTime get createdAt => throw _privateConstructorUsedError;

  /// Serializes this NotificationContent to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of NotificationContent
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $NotificationContentCopyWith<NotificationContent> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $NotificationContentCopyWith<$Res> {
  factory $NotificationContentCopyWith(
    NotificationContent value,
    $Res Function(NotificationContent) then,
  ) = _$NotificationContentCopyWithImpl<$Res, NotificationContent>;
  @useResult
  $Res call({
    String id,
    String? subscriptionId,
    String? subscriptionName,
    String title,
    String content,
    String? summary,
    List<CitationSource> citations,
    bool isRead,
    DateTime createdAt,
  });
}

/// @nodoc
class _$NotificationContentCopyWithImpl<$Res, $Val extends NotificationContent>
    implements $NotificationContentCopyWith<$Res> {
  _$NotificationContentCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of NotificationContent
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? subscriptionId = freezed,
    Object? subscriptionName = freezed,
    Object? title = null,
    Object? content = null,
    Object? summary = freezed,
    Object? citations = null,
    Object? isRead = null,
    Object? createdAt = null,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            subscriptionId: freezed == subscriptionId
                ? _value.subscriptionId
                : subscriptionId // ignore: cast_nullable_to_non_nullable
                      as String?,
            subscriptionName: freezed == subscriptionName
                ? _value.subscriptionName
                : subscriptionName // ignore: cast_nullable_to_non_nullable
                      as String?,
            title: null == title
                ? _value.title
                : title // ignore: cast_nullable_to_non_nullable
                      as String,
            content: null == content
                ? _value.content
                : content // ignore: cast_nullable_to_non_nullable
                      as String,
            summary: freezed == summary
                ? _value.summary
                : summary // ignore: cast_nullable_to_non_nullable
                      as String?,
            citations: null == citations
                ? _value.citations
                : citations // ignore: cast_nullable_to_non_nullable
                      as List<CitationSource>,
            isRead: null == isRead
                ? _value.isRead
                : isRead // ignore: cast_nullable_to_non_nullable
                      as bool,
            createdAt: null == createdAt
                ? _value.createdAt
                : createdAt // ignore: cast_nullable_to_non_nullable
                      as DateTime,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$NotificationContentImplCopyWith<$Res>
    implements $NotificationContentCopyWith<$Res> {
  factory _$$NotificationContentImplCopyWith(
    _$NotificationContentImpl value,
    $Res Function(_$NotificationContentImpl) then,
  ) = __$$NotificationContentImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String? subscriptionId,
    String? subscriptionName,
    String title,
    String content,
    String? summary,
    List<CitationSource> citations,
    bool isRead,
    DateTime createdAt,
  });
}

/// @nodoc
class __$$NotificationContentImplCopyWithImpl<$Res>
    extends _$NotificationContentCopyWithImpl<$Res, _$NotificationContentImpl>
    implements _$$NotificationContentImplCopyWith<$Res> {
  __$$NotificationContentImplCopyWithImpl(
    _$NotificationContentImpl _value,
    $Res Function(_$NotificationContentImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of NotificationContent
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? subscriptionId = freezed,
    Object? subscriptionName = freezed,
    Object? title = null,
    Object? content = null,
    Object? summary = freezed,
    Object? citations = null,
    Object? isRead = null,
    Object? createdAt = null,
  }) {
    return _then(
      _$NotificationContentImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        subscriptionId: freezed == subscriptionId
            ? _value.subscriptionId
            : subscriptionId // ignore: cast_nullable_to_non_nullable
                  as String?,
        subscriptionName: freezed == subscriptionName
            ? _value.subscriptionName
            : subscriptionName // ignore: cast_nullable_to_non_nullable
                  as String?,
        title: null == title
            ? _value.title
            : title // ignore: cast_nullable_to_non_nullable
                  as String,
        content: null == content
            ? _value.content
            : content // ignore: cast_nullable_to_non_nullable
                  as String,
        summary: freezed == summary
            ? _value.summary
            : summary // ignore: cast_nullable_to_non_nullable
                  as String?,
        citations: null == citations
            ? _value._citations
            : citations // ignore: cast_nullable_to_non_nullable
                  as List<CitationSource>,
        isRead: null == isRead
            ? _value.isRead
            : isRead // ignore: cast_nullable_to_non_nullable
                  as bool,
        createdAt: null == createdAt
            ? _value.createdAt
            : createdAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$NotificationContentImpl implements _NotificationContent {
  const _$NotificationContentImpl({
    required this.id,
    this.subscriptionId,
    this.subscriptionName,
    required this.title,
    required this.content,
    this.summary,
    final List<CitationSource> citations = const [],
    required this.isRead,
    required this.createdAt,
  }) : _citations = citations;

  factory _$NotificationContentImpl.fromJson(Map<String, dynamic> json) =>
      _$$NotificationContentImplFromJson(json);

  @override
  final String id;
  @override
  final String? subscriptionId;
  @override
  final String? subscriptionName;
  @override
  final String title;
  @override
  final String content;

  /// Short preview summary shown in the list card (first ~200 chars).
  @override
  final String? summary;
  final List<CitationSource> _citations;
  @override
  @JsonKey()
  List<CitationSource> get citations {
    if (_citations is EqualUnmodifiableListView) return _citations;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_citations);
  }

  @override
  final bool isRead;
  @override
  final DateTime createdAt;

  @override
  String toString() {
    return 'NotificationContent(id: $id, subscriptionId: $subscriptionId, subscriptionName: $subscriptionName, title: $title, content: $content, summary: $summary, citations: $citations, isRead: $isRead, createdAt: $createdAt)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$NotificationContentImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.subscriptionId, subscriptionId) ||
                other.subscriptionId == subscriptionId) &&
            (identical(other.subscriptionName, subscriptionName) ||
                other.subscriptionName == subscriptionName) &&
            (identical(other.title, title) || other.title == title) &&
            (identical(other.content, content) || other.content == content) &&
            (identical(other.summary, summary) || other.summary == summary) &&
            const DeepCollectionEquality().equals(
              other._citations,
              _citations,
            ) &&
            (identical(other.isRead, isRead) || other.isRead == isRead) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    subscriptionId,
    subscriptionName,
    title,
    content,
    summary,
    const DeepCollectionEquality().hash(_citations),
    isRead,
    createdAt,
  );

  /// Create a copy of NotificationContent
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$NotificationContentImplCopyWith<_$NotificationContentImpl> get copyWith =>
      __$$NotificationContentImplCopyWithImpl<_$NotificationContentImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$NotificationContentImplToJson(this);
  }
}

abstract class _NotificationContent implements NotificationContent {
  const factory _NotificationContent({
    required final String id,
    final String? subscriptionId,
    final String? subscriptionName,
    required final String title,
    required final String content,
    final String? summary,
    final List<CitationSource> citations,
    required final bool isRead,
    required final DateTime createdAt,
  }) = _$NotificationContentImpl;

  factory _NotificationContent.fromJson(Map<String, dynamic> json) =
      _$NotificationContentImpl.fromJson;

  @override
  String get id;
  @override
  String? get subscriptionId;
  @override
  String? get subscriptionName;
  @override
  String get title;
  @override
  String get content;

  /// Short preview summary shown in the list card (first ~200 chars).
  @override
  String? get summary;
  @override
  List<CitationSource> get citations;
  @override
  bool get isRead;
  @override
  DateTime get createdAt;

  /// Create a copy of NotificationContent
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$NotificationContentImplCopyWith<_$NotificationContentImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

NotificationInboxResult _$NotificationInboxResultFromJson(
  Map<String, dynamic> json,
) {
  return _NotificationInboxResult.fromJson(json);
}

/// @nodoc
mixin _$NotificationInboxResult {
  List<NotificationContent> get items => throw _privateConstructorUsedError;
  int get unreadCount => throw _privateConstructorUsedError;
  int get totalCount => throw _privateConstructorUsedError;
  int get pageNumber => throw _privateConstructorUsedError;
  int get pageSize => throw _privateConstructorUsedError;
  int get totalPages => throw _privateConstructorUsedError;

  /// Serializes this NotificationInboxResult to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of NotificationInboxResult
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $NotificationInboxResultCopyWith<NotificationInboxResult> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $NotificationInboxResultCopyWith<$Res> {
  factory $NotificationInboxResultCopyWith(
    NotificationInboxResult value,
    $Res Function(NotificationInboxResult) then,
  ) = _$NotificationInboxResultCopyWithImpl<$Res, NotificationInboxResult>;
  @useResult
  $Res call({
    List<NotificationContent> items,
    int unreadCount,
    int totalCount,
    int pageNumber,
    int pageSize,
    int totalPages,
  });
}

/// @nodoc
class _$NotificationInboxResultCopyWithImpl<
  $Res,
  $Val extends NotificationInboxResult
>
    implements $NotificationInboxResultCopyWith<$Res> {
  _$NotificationInboxResultCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of NotificationInboxResult
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? items = null,
    Object? unreadCount = null,
    Object? totalCount = null,
    Object? pageNumber = null,
    Object? pageSize = null,
    Object? totalPages = null,
  }) {
    return _then(
      _value.copyWith(
            items: null == items
                ? _value.items
                : items // ignore: cast_nullable_to_non_nullable
                      as List<NotificationContent>,
            unreadCount: null == unreadCount
                ? _value.unreadCount
                : unreadCount // ignore: cast_nullable_to_non_nullable
                      as int,
            totalCount: null == totalCount
                ? _value.totalCount
                : totalCount // ignore: cast_nullable_to_non_nullable
                      as int,
            pageNumber: null == pageNumber
                ? _value.pageNumber
                : pageNumber // ignore: cast_nullable_to_non_nullable
                      as int,
            pageSize: null == pageSize
                ? _value.pageSize
                : pageSize // ignore: cast_nullable_to_non_nullable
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
abstract class _$$NotificationInboxResultImplCopyWith<$Res>
    implements $NotificationInboxResultCopyWith<$Res> {
  factory _$$NotificationInboxResultImplCopyWith(
    _$NotificationInboxResultImpl value,
    $Res Function(_$NotificationInboxResultImpl) then,
  ) = __$$NotificationInboxResultImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    List<NotificationContent> items,
    int unreadCount,
    int totalCount,
    int pageNumber,
    int pageSize,
    int totalPages,
  });
}

/// @nodoc
class __$$NotificationInboxResultImplCopyWithImpl<$Res>
    extends
        _$NotificationInboxResultCopyWithImpl<
          $Res,
          _$NotificationInboxResultImpl
        >
    implements _$$NotificationInboxResultImplCopyWith<$Res> {
  __$$NotificationInboxResultImplCopyWithImpl(
    _$NotificationInboxResultImpl _value,
    $Res Function(_$NotificationInboxResultImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of NotificationInboxResult
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? items = null,
    Object? unreadCount = null,
    Object? totalCount = null,
    Object? pageNumber = null,
    Object? pageSize = null,
    Object? totalPages = null,
  }) {
    return _then(
      _$NotificationInboxResultImpl(
        items: null == items
            ? _value._items
            : items // ignore: cast_nullable_to_non_nullable
                  as List<NotificationContent>,
        unreadCount: null == unreadCount
            ? _value.unreadCount
            : unreadCount // ignore: cast_nullable_to_non_nullable
                  as int,
        totalCount: null == totalCount
            ? _value.totalCount
            : totalCount // ignore: cast_nullable_to_non_nullable
                  as int,
        pageNumber: null == pageNumber
            ? _value.pageNumber
            : pageNumber // ignore: cast_nullable_to_non_nullable
                  as int,
        pageSize: null == pageSize
            ? _value.pageSize
            : pageSize // ignore: cast_nullable_to_non_nullable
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
class _$NotificationInboxResultImpl implements _NotificationInboxResult {
  const _$NotificationInboxResultImpl({
    required final List<NotificationContent> items,
    required this.unreadCount,
    required this.totalCount,
    required this.pageNumber,
    required this.pageSize,
    required this.totalPages,
  }) : _items = items;

  factory _$NotificationInboxResultImpl.fromJson(Map<String, dynamic> json) =>
      _$$NotificationInboxResultImplFromJson(json);

  final List<NotificationContent> _items;
  @override
  List<NotificationContent> get items {
    if (_items is EqualUnmodifiableListView) return _items;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_items);
  }

  @override
  final int unreadCount;
  @override
  final int totalCount;
  @override
  final int pageNumber;
  @override
  final int pageSize;
  @override
  final int totalPages;

  @override
  String toString() {
    return 'NotificationInboxResult(items: $items, unreadCount: $unreadCount, totalCount: $totalCount, pageNumber: $pageNumber, pageSize: $pageSize, totalPages: $totalPages)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$NotificationInboxResultImpl &&
            const DeepCollectionEquality().equals(other._items, _items) &&
            (identical(other.unreadCount, unreadCount) ||
                other.unreadCount == unreadCount) &&
            (identical(other.totalCount, totalCount) ||
                other.totalCount == totalCount) &&
            (identical(other.pageNumber, pageNumber) ||
                other.pageNumber == pageNumber) &&
            (identical(other.pageSize, pageSize) ||
                other.pageSize == pageSize) &&
            (identical(other.totalPages, totalPages) ||
                other.totalPages == totalPages));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    const DeepCollectionEquality().hash(_items),
    unreadCount,
    totalCount,
    pageNumber,
    pageSize,
    totalPages,
  );

  /// Create a copy of NotificationInboxResult
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$NotificationInboxResultImplCopyWith<_$NotificationInboxResultImpl>
  get copyWith =>
      __$$NotificationInboxResultImplCopyWithImpl<
        _$NotificationInboxResultImpl
      >(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$NotificationInboxResultImplToJson(this);
  }
}

abstract class _NotificationInboxResult implements NotificationInboxResult {
  const factory _NotificationInboxResult({
    required final List<NotificationContent> items,
    required final int unreadCount,
    required final int totalCount,
    required final int pageNumber,
    required final int pageSize,
    required final int totalPages,
  }) = _$NotificationInboxResultImpl;

  factory _NotificationInboxResult.fromJson(Map<String, dynamic> json) =
      _$NotificationInboxResultImpl.fromJson;

  @override
  List<NotificationContent> get items;
  @override
  int get unreadCount;
  @override
  int get totalCount;
  @override
  int get pageNumber;
  @override
  int get pageSize;
  @override
  int get totalPages;

  /// Create a copy of NotificationInboxResult
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$NotificationInboxResultImplCopyWith<_$NotificationInboxResultImpl>
  get copyWith => throw _privateConstructorUsedError;
}
