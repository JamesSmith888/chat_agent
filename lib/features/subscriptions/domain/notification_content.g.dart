// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'notification_content.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$CitationSourceImpl _$$CitationSourceImplFromJson(Map<String, dynamic> json) =>
    _$CitationSourceImpl(
      title: json['title'] as String,
      url: json['url'] as String,
      snippet: json['snippet'] as String,
    );

Map<String, dynamic> _$$CitationSourceImplToJson(
  _$CitationSourceImpl instance,
) => <String, dynamic>{
  'title': instance.title,
  'url': instance.url,
  'snippet': instance.snippet,
};

_$NotificationContentImpl _$$NotificationContentImplFromJson(
  Map<String, dynamic> json,
) => _$NotificationContentImpl(
  id: json['id'] as String,
  subscriptionId: json['subscriptionId'] as String?,
  subscriptionName: json['subscriptionName'] as String?,
  title: json['title'] as String,
  content: json['content'] as String,
  summary: json['summary'] as String?,
  citations:
      (json['citations'] as List<dynamic>?)
          ?.map((e) => CitationSource.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
  isRead: json['isRead'] as bool,
  createdAt: DateTime.parse(json['createdAt'] as String),
);

Map<String, dynamic> _$$NotificationContentImplToJson(
  _$NotificationContentImpl instance,
) => <String, dynamic>{
  'id': instance.id,
  'subscriptionId': instance.subscriptionId,
  'subscriptionName': instance.subscriptionName,
  'title': instance.title,
  'content': instance.content,
  'summary': instance.summary,
  'citations': instance.citations,
  'isRead': instance.isRead,
  'createdAt': instance.createdAt.toIso8601String(),
};

_$NotificationInboxResultImpl _$$NotificationInboxResultImplFromJson(
  Map<String, dynamic> json,
) => _$NotificationInboxResultImpl(
  items: (json['items'] as List<dynamic>)
      .map((e) => NotificationContent.fromJson(e as Map<String, dynamic>))
      .toList(),
  unreadCount: (json['unreadCount'] as num).toInt(),
  totalCount: (json['totalCount'] as num).toInt(),
  pageNumber: (json['pageNumber'] as num).toInt(),
  pageSize: (json['pageSize'] as num).toInt(),
  totalPages: (json['totalPages'] as num).toInt(),
);

Map<String, dynamic> _$$NotificationInboxResultImplToJson(
  _$NotificationInboxResultImpl instance,
) => <String, dynamic>{
  'items': instance.items,
  'unreadCount': instance.unreadCount,
  'totalCount': instance.totalCount,
  'pageNumber': instance.pageNumber,
  'pageSize': instance.pageSize,
  'totalPages': instance.totalPages,
};
