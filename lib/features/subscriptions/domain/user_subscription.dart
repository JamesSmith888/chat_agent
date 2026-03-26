import 'package:freezed_annotation/freezed_annotation.dart';

part 'user_subscription.freezed.dart';
part 'user_subscription.g.dart';

@freezed
class UserSubscription with _$UserSubscription {
  const factory UserSubscription({
    required int id,
    required String name,
    required String prompt,
    required String frequency,
    required int hourUtc,
    required int minuteUtc,
    int? dayOfWeek,
    required bool enabled,
    DateTime? lastExecutedAt,
    required DateTime nextExecuteAt,
    required DateTime createdAt,
  }) = _UserSubscription;

  factory UserSubscription.fromJson(Map<String, dynamic> json) =>
      _$UserSubscriptionFromJson(json);
}
