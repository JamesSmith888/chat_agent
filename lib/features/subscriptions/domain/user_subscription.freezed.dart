// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'user_subscription.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

UserSubscription _$UserSubscriptionFromJson(Map<String, dynamic> json) {
  return _UserSubscription.fromJson(json);
}

/// @nodoc
mixin _$UserSubscription {
  int get id => throw _privateConstructorUsedError;
  String get name => throw _privateConstructorUsedError;
  String get prompt => throw _privateConstructorUsedError;
  String get frequency => throw _privateConstructorUsedError;
  int get hourUtc => throw _privateConstructorUsedError;
  int get minuteUtc => throw _privateConstructorUsedError;
  int? get dayOfWeek => throw _privateConstructorUsedError;
  bool get enabled => throw _privateConstructorUsedError;
  DateTime? get lastExecutedAt => throw _privateConstructorUsedError;
  DateTime get nextExecuteAt => throw _privateConstructorUsedError;
  DateTime get createdAt => throw _privateConstructorUsedError;

  /// Serializes this UserSubscription to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of UserSubscription
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $UserSubscriptionCopyWith<UserSubscription> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $UserSubscriptionCopyWith<$Res> {
  factory $UserSubscriptionCopyWith(
    UserSubscription value,
    $Res Function(UserSubscription) then,
  ) = _$UserSubscriptionCopyWithImpl<$Res, UserSubscription>;
  @useResult
  $Res call({
    int id,
    String name,
    String prompt,
    String frequency,
    int hourUtc,
    int minuteUtc,
    int? dayOfWeek,
    bool enabled,
    DateTime? lastExecutedAt,
    DateTime nextExecuteAt,
    DateTime createdAt,
  });
}

/// @nodoc
class _$UserSubscriptionCopyWithImpl<$Res, $Val extends UserSubscription>
    implements $UserSubscriptionCopyWith<$Res> {
  _$UserSubscriptionCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of UserSubscription
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? prompt = null,
    Object? frequency = null,
    Object? hourUtc = null,
    Object? minuteUtc = null,
    Object? dayOfWeek = freezed,
    Object? enabled = null,
    Object? lastExecutedAt = freezed,
    Object? nextExecuteAt = null,
    Object? createdAt = null,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as int,
            name: null == name
                ? _value.name
                : name // ignore: cast_nullable_to_non_nullable
                      as String,
            prompt: null == prompt
                ? _value.prompt
                : prompt // ignore: cast_nullable_to_non_nullable
                      as String,
            frequency: null == frequency
                ? _value.frequency
                : frequency // ignore: cast_nullable_to_non_nullable
                      as String,
            hourUtc: null == hourUtc
                ? _value.hourUtc
                : hourUtc // ignore: cast_nullable_to_non_nullable
                      as int,
            minuteUtc: null == minuteUtc
                ? _value.minuteUtc
                : minuteUtc // ignore: cast_nullable_to_non_nullable
                      as int,
            dayOfWeek: freezed == dayOfWeek
                ? _value.dayOfWeek
                : dayOfWeek // ignore: cast_nullable_to_non_nullable
                      as int?,
            enabled: null == enabled
                ? _value.enabled
                : enabled // ignore: cast_nullable_to_non_nullable
                      as bool,
            lastExecutedAt: freezed == lastExecutedAt
                ? _value.lastExecutedAt
                : lastExecutedAt // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
            nextExecuteAt: null == nextExecuteAt
                ? _value.nextExecuteAt
                : nextExecuteAt // ignore: cast_nullable_to_non_nullable
                      as DateTime,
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
abstract class _$$UserSubscriptionImplCopyWith<$Res>
    implements $UserSubscriptionCopyWith<$Res> {
  factory _$$UserSubscriptionImplCopyWith(
    _$UserSubscriptionImpl value,
    $Res Function(_$UserSubscriptionImpl) then,
  ) = __$$UserSubscriptionImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    int id,
    String name,
    String prompt,
    String frequency,
    int hourUtc,
    int minuteUtc,
    int? dayOfWeek,
    bool enabled,
    DateTime? lastExecutedAt,
    DateTime nextExecuteAt,
    DateTime createdAt,
  });
}

/// @nodoc
class __$$UserSubscriptionImplCopyWithImpl<$Res>
    extends _$UserSubscriptionCopyWithImpl<$Res, _$UserSubscriptionImpl>
    implements _$$UserSubscriptionImplCopyWith<$Res> {
  __$$UserSubscriptionImplCopyWithImpl(
    _$UserSubscriptionImpl _value,
    $Res Function(_$UserSubscriptionImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of UserSubscription
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? prompt = null,
    Object? frequency = null,
    Object? hourUtc = null,
    Object? minuteUtc = null,
    Object? dayOfWeek = freezed,
    Object? enabled = null,
    Object? lastExecutedAt = freezed,
    Object? nextExecuteAt = null,
    Object? createdAt = null,
  }) {
    return _then(
      _$UserSubscriptionImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as int,
        name: null == name
            ? _value.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        prompt: null == prompt
            ? _value.prompt
            : prompt // ignore: cast_nullable_to_non_nullable
                  as String,
        frequency: null == frequency
            ? _value.frequency
            : frequency // ignore: cast_nullable_to_non_nullable
                  as String,
        hourUtc: null == hourUtc
            ? _value.hourUtc
            : hourUtc // ignore: cast_nullable_to_non_nullable
                  as int,
        minuteUtc: null == minuteUtc
            ? _value.minuteUtc
            : minuteUtc // ignore: cast_nullable_to_non_nullable
                  as int,
        dayOfWeek: freezed == dayOfWeek
            ? _value.dayOfWeek
            : dayOfWeek // ignore: cast_nullable_to_non_nullable
                  as int?,
        enabled: null == enabled
            ? _value.enabled
            : enabled // ignore: cast_nullable_to_non_nullable
                  as bool,
        lastExecutedAt: freezed == lastExecutedAt
            ? _value.lastExecutedAt
            : lastExecutedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        nextExecuteAt: null == nextExecuteAt
            ? _value.nextExecuteAt
            : nextExecuteAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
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
class _$UserSubscriptionImpl implements _UserSubscription {
  const _$UserSubscriptionImpl({
    required this.id,
    required this.name,
    required this.prompt,
    required this.frequency,
    required this.hourUtc,
    required this.minuteUtc,
    this.dayOfWeek,
    required this.enabled,
    this.lastExecutedAt,
    required this.nextExecuteAt,
    required this.createdAt,
  });

  factory _$UserSubscriptionImpl.fromJson(Map<String, dynamic> json) =>
      _$$UserSubscriptionImplFromJson(json);

  @override
  final int id;
  @override
  final String name;
  @override
  final String prompt;
  @override
  final String frequency;
  @override
  final int hourUtc;
  @override
  final int minuteUtc;
  @override
  final int? dayOfWeek;
  @override
  final bool enabled;
  @override
  final DateTime? lastExecutedAt;
  @override
  final DateTime nextExecuteAt;
  @override
  final DateTime createdAt;

  @override
  String toString() {
    return 'UserSubscription(id: $id, name: $name, prompt: $prompt, frequency: $frequency, hourUtc: $hourUtc, minuteUtc: $minuteUtc, dayOfWeek: $dayOfWeek, enabled: $enabled, lastExecutedAt: $lastExecutedAt, nextExecuteAt: $nextExecuteAt, createdAt: $createdAt)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$UserSubscriptionImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.prompt, prompt) || other.prompt == prompt) &&
            (identical(other.frequency, frequency) ||
                other.frequency == frequency) &&
            (identical(other.hourUtc, hourUtc) || other.hourUtc == hourUtc) &&
            (identical(other.minuteUtc, minuteUtc) ||
                other.minuteUtc == minuteUtc) &&
            (identical(other.dayOfWeek, dayOfWeek) ||
                other.dayOfWeek == dayOfWeek) &&
            (identical(other.enabled, enabled) || other.enabled == enabled) &&
            (identical(other.lastExecutedAt, lastExecutedAt) ||
                other.lastExecutedAt == lastExecutedAt) &&
            (identical(other.nextExecuteAt, nextExecuteAt) ||
                other.nextExecuteAt == nextExecuteAt) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    name,
    prompt,
    frequency,
    hourUtc,
    minuteUtc,
    dayOfWeek,
    enabled,
    lastExecutedAt,
    nextExecuteAt,
    createdAt,
  );

  /// Create a copy of UserSubscription
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$UserSubscriptionImplCopyWith<_$UserSubscriptionImpl> get copyWith =>
      __$$UserSubscriptionImplCopyWithImpl<_$UserSubscriptionImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$UserSubscriptionImplToJson(this);
  }
}

abstract class _UserSubscription implements UserSubscription {
  const factory _UserSubscription({
    required final int id,
    required final String name,
    required final String prompt,
    required final String frequency,
    required final int hourUtc,
    required final int minuteUtc,
    final int? dayOfWeek,
    required final bool enabled,
    final DateTime? lastExecutedAt,
    required final DateTime nextExecuteAt,
    required final DateTime createdAt,
  }) = _$UserSubscriptionImpl;

  factory _UserSubscription.fromJson(Map<String, dynamic> json) =
      _$UserSubscriptionImpl.fromJson;

  @override
  int get id;
  @override
  String get name;
  @override
  String get prompt;
  @override
  String get frequency;
  @override
  int get hourUtc;
  @override
  int get minuteUtc;
  @override
  int? get dayOfWeek;
  @override
  bool get enabled;
  @override
  DateTime? get lastExecutedAt;
  @override
  DateTime get nextExecuteAt;
  @override
  DateTime get createdAt;

  /// Create a copy of UserSubscription
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$UserSubscriptionImplCopyWith<_$UserSubscriptionImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
