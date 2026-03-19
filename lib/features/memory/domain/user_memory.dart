import 'package:freezed_annotation/freezed_annotation.dart';

part 'user_memory.freezed.dart';
part 'user_memory.g.dart';

/// Immutable representation of a single user memory entry returned by the
/// Java business service.
@freezed
class UserMemory with _$UserMemory {
  const factory UserMemory({
    required String id,
    required String memoryType,
    required String namespace,
    required String memKey,
    required Map<String, dynamic> value,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) = _UserMemory;

  factory UserMemory.fromJson(Map<String, dynamic> json) =>
      _$UserMemoryFromJson(json);
}
