import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/subscription_repository.dart';
import '../domain/notification_content.dart';
import '../domain/user_subscription.dart';

// ── Subscription state ───────────────────────────────────────────────────────

sealed class SubscriptionState {}

class SubscriptionLoading extends SubscriptionState {}

class SubscriptionLoaded extends SubscriptionState {
  SubscriptionLoaded({required this.subscriptions});
  final List<UserSubscription> subscriptions;
}

class SubscriptionError extends SubscriptionState {
  SubscriptionError(this.message);
  final String message;
}

// ── Notifier ─────────────────────────────────────────────────────────────────

class SubscriptionNotifier extends StateNotifier<SubscriptionState> {
  SubscriptionNotifier(this._repo) : super(SubscriptionLoading()) {
    load();
  }

  final SubscriptionRepository _repo;

  Future<void> load() async {
    state = SubscriptionLoading();
    try {
      final subs = await _repo.list();
      state = SubscriptionLoaded(subscriptions: subs);
    } catch (e) {
      state = SubscriptionError(e.toString());
    }
  }

  Future<void> create({
    required String name,
    required String prompt,
    required String frequency,
    required int hourUtc,
    required int minuteUtc,
    int? dayOfWeek,
    required int utcOffsetHours,
  }) async {
    await _repo.create(
      name: name,
      prompt: prompt,
      frequency: frequency,
      hourUtc: hourUtc,
      minuteUtc: minuteUtc,
      dayOfWeek: dayOfWeek,
      utcOffsetHours: utcOffsetHours,
    );
    await load();
  }

  Future<void> delete(int id) async {
    await _repo.delete(id);
    await load();
  }

  Future<void> toggle(int id, bool enabled) async {
    final updated = await _repo.toggle(id, enabled);
    final current = state;
    if (current is SubscriptionLoaded) {
      state = SubscriptionLoaded(
        subscriptions: current.subscriptions
            .map((s) => s.id == id ? updated : s)
            .toList(),
      );
    }
  }

  Future<void> update({
    required int id,
    String? name,
    String? prompt,
    String? frequency,
    int? hourUtc,
    int? minuteUtc,
    int? dayOfWeek,
    int? utcOffsetHours,
  }) async {
    final updated = await _repo.update(
      id: id,
      name: name,
      prompt: prompt,
      frequency: frequency,
      hourUtc: hourUtc,
      minuteUtc: minuteUtc,
      dayOfWeek: dayOfWeek,
      utcOffsetHours: utcOffsetHours,
    );
    final current = state;
    if (current is SubscriptionLoaded) {
      state = SubscriptionLoaded(
        subscriptions: current.subscriptions
            .map((s) => s.id == id ? updated : s)
            .toList(),
      );
    }
  }
}

final subscriptionNotifierProvider =
    StateNotifierProvider<SubscriptionNotifier, SubscriptionState>((ref) {
  return SubscriptionNotifier(ref.watch(subscriptionRepositoryProvider));
});

// ── Inbox state ──────────────────────────────────────────────────────────────

sealed class InboxState {}

class InboxLoading extends InboxState {}

class InboxLoaded extends InboxState {
  InboxLoaded({
    required this.result,
    this.isLoadingMore = false,
  });
  final NotificationInboxResult result;
  final bool isLoadingMore;
}

class InboxError extends InboxState {
  InboxError(this.message);
  final String message;
}

// ── Inbox notifier ───────────────────────────────────────────────────────────

class InboxNotifier extends StateNotifier<InboxState> {
  InboxNotifier(this._repo) : super(InboxLoading()) {
    load();
  }

  final SubscriptionRepository _repo;

  Future<void> load() async {
    state = InboxLoading();
    try {
      final result = await _repo.listInbox(page: 0);
      state = InboxLoaded(result: result);
    } catch (e) {
      state = InboxError(e.toString());
    }
  }

  Future<void> loadMore() async {
    final current = state;
    if (current is! InboxLoaded) return;
    final nextPage = current.result.pageNumber + 1;
    if (nextPage >= current.result.totalPages) return;
    state = InboxLoaded(result: current.result, isLoadingMore: true);
    try {
      final more = await _repo.listInbox(page: nextPage);
      state = InboxLoaded(
        result: NotificationInboxResult(
          items: [...current.result.items, ...more.items],
          unreadCount: more.unreadCount,
          totalCount: more.totalCount,
          pageNumber: more.pageNumber,
          pageSize: more.pageSize,
          totalPages: more.totalPages,
        ),
      );
    } catch (_) {
      state = InboxLoaded(result: current.result);
    }
  }

  Future<void> markRead(String id) async {
    await _repo.markRead(id);
    final current = state;
    if (current is InboxLoaded) {
      final updated = current.result.items.map((item) {
        return item.id == id ? item.copyWith(isRead: true) : item;
      }).toList();
      final newUnread = updated.where((i) => !i.isRead).length;
      state = InboxLoaded(
        result: current.result.copyWith(
          items: updated,
          unreadCount: newUnread,
        ),
      );
    }
  }

  Future<void> markAllRead() async {
    await _repo.markAllRead();
    final current = state;
    if (current is InboxLoaded) {
      final updated = current.result.items.map((i) => i.copyWith(isRead: true)).toList();
      state = InboxLoaded(
        result: current.result.copyWith(items: updated, unreadCount: 0),
      );
    }
  }

  int get unreadCount {
    final current = state;
    if (current is InboxLoaded) return current.result.unreadCount;
    return 0;
  }
}

final inboxNotifierProvider =
    StateNotifierProvider<InboxNotifier, InboxState>((ref) {
  return InboxNotifier(ref.watch(subscriptionRepositoryProvider));
});

/// Convenience provider for unread count badge.
final inboxUnreadCountProvider = Provider<int>((ref) {
  final state = ref.watch(inboxNotifierProvider);
  if (state is InboxLoaded) return state.result.unreadCount;
  return 0;
});
