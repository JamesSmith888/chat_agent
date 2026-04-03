import 'package:freezed_annotation/freezed_annotation.dart';

part 'notification_content.freezed.dart';
part 'notification_content.g.dart';

@freezed
class CitationSource with _$CitationSource {
  const factory CitationSource({
    required String title,
    required String url,
    required String snippet,
  }) = _CitationSource;

  factory CitationSource.fromJson(Map<String, dynamic> json) =>
      _$CitationSourceFromJson(json);
}

@freezed
class NotificationContent with _$NotificationContent {
  const factory NotificationContent({
    required String id,
    String? subscriptionId,
    String? subscriptionName,
    required String title,
    required String content,

    /// Short preview summary shown in the list card (first ~200 chars).
    String? summary,
    @Default([]) List<CitationSource> citations,
    required bool isRead,
    required DateTime createdAt,
  }) = _NotificationContent;

  factory NotificationContent.fromJson(Map<String, dynamic> json) =>
      _$NotificationContentFromJson(json);
}

@freezed
class NotificationInboxResult with _$NotificationInboxResult {
  const factory NotificationInboxResult({
    required List<NotificationContent> items,
    required int unreadCount,
    required int totalCount,
    required int pageNumber,
    required int pageSize,
    required int totalPages,
  }) = _NotificationInboxResult;

  factory NotificationInboxResult.fromJson(Map<String, dynamic> json) =>
      _$NotificationInboxResultFromJson(json);
}
