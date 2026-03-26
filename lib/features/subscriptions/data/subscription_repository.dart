import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/di/dio_client.dart';
import '../domain/notification_content.dart';
import '../domain/user_subscription.dart';

class SubscriptionRepository {
  SubscriptionRepository(this._dio);

  final Dio _dio;

  // ── Subscription CRUD ────────────────────────────────────────────────────

  Future<UserSubscription> create({
    required String name,
    required String prompt,
    required String frequency,
    required int hourUtc,
    required int minuteUtc,
    int? dayOfWeek,
    int utcOffsetHours = 0,
  }) async {
    final response = await _dio.post(
      '${AppConstants.apiPrefix}/subscriptions/create',
      data: {
        'name': name,
        'prompt': prompt,
        'frequency': frequency,
        'hourUtc': hourUtc,
        'minuteUtc': minuteUtc,
        if (dayOfWeek != null) 'dayOfWeek': dayOfWeek,
        'utcOffsetHours': utcOffsetHours,
      },
    );
    final data = (response.data as Map<String, dynamic>)['data']
        as Map<String, dynamic>;
    return UserSubscription.fromJson(data);
  }

  Future<List<UserSubscription>> list() async {
    final response = await _dio.post(
      '${AppConstants.apiPrefix}/subscriptions/list',
    );
    final data = (response.data as Map<String, dynamic>)['data']
        as Map<String, dynamic>;
    final subs = data['subscriptions'] as List<dynamic>;
    return subs
        .map((s) => UserSubscription.fromJson(s as Map<String, dynamic>))
        .toList();
  }

  Future<UserSubscription> update({
    required int id,
    String? name,
    String? prompt,
    String? frequency,
    int? hourUtc,
    int? minuteUtc,
    int? dayOfWeek,
    int? utcOffsetHours,
  }) async {
    final response = await _dio.post(
      '${AppConstants.apiPrefix}/subscriptions/update',
      data: {
        'id': id,
        if (name != null) 'name': name,
        if (prompt != null) 'prompt': prompt,
        if (frequency != null) 'frequency': frequency,
        if (hourUtc != null) 'hourUtc': hourUtc,
        if (minuteUtc != null) 'minuteUtc': minuteUtc,
        if (dayOfWeek != null) 'dayOfWeek': dayOfWeek,
        if (utcOffsetHours != null) 'utcOffsetHours': utcOffsetHours,
      },
    );
    final data = (response.data as Map<String, dynamic>)['data']
        as Map<String, dynamic>;
    return UserSubscription.fromJson(data);
  }

  Future<void> delete(int id) async {
    await _dio.post(
      '${AppConstants.apiPrefix}/subscriptions/delete',
      data: {'id': id},
    );
  }

  Future<UserSubscription> toggle(int id, bool enabled) async {
    final response = await _dio.post(
      '${AppConstants.apiPrefix}/subscriptions/toggle',
      data: {'id': id, 'enabled': enabled},
    );
    final data = (response.data as Map<String, dynamic>)['data']
        as Map<String, dynamic>;
    return UserSubscription.fromJson(data);
  }

  // ── Notification inbox ───────────────────────────────────────────────────

  Future<NotificationInboxResult> listInbox({int page = 0}) async {
    final response = await _dio.post(
      '${AppConstants.apiPrefix}/notification/inbox/list',
      data: {'page': page},
    );
    final data = (response.data as Map<String, dynamic>)['data']
        as Map<String, dynamic>;
    return NotificationInboxResult.fromJson(data);
  }

  Future<NotificationContent> getDetail(String id) async {
    final response = await _dio.post(
      '${AppConstants.apiPrefix}/notification/inbox/detail',
      data: {'id': id},
    );
    final data = (response.data as Map<String, dynamic>)['data']
        as Map<String, dynamic>;
    return NotificationContent.fromJson(data);
  }

  Future<void> markRead(String id) async {
    await _dio.post(
      '${AppConstants.apiPrefix}/notification/inbox/read',
      data: {'id': id},
    );
  }

  Future<void> markAllRead() async {
    await _dio.post(
      '${AppConstants.apiPrefix}/notification/inbox/read-all',
    );
  }
}

final subscriptionRepositoryProvider = Provider<SubscriptionRepository>((ref) {
  return SubscriptionRepository(ref.watch(dioProvider));
});
