import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/di/dio_client.dart';
import '../domain/user_memory.dart';

class MemoryRepository {
  MemoryRepository(this._dio);

  final Dio _dio;

  /// List memories, optionally filtered by [memoryType].
  Future<List<UserMemory>> list({String? memoryType}) async {
    final response = await _dio.post(
      AppConstants.memoryListPath,
      data: {if (memoryType != null) 'memoryType': memoryType},
    );
    final data =
        (response.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
    final items = data['memories'] as List<dynamic>;
    return items
        .map((m) => UserMemory.fromJson(m as Map<String, dynamic>))
        .toList();
  }

  /// Delete a single memory entry by its UUID.
  Future<void> delete(String id) async {
    await _dio.post(
      AppConstants.memoryDeletePath,
      data: {'id': id},
    );
  }

  /// Clear ALL memories for the current user.
  Future<void> clearAll() async {
    await _dio.post(AppConstants.memoryClearPath);
  }
}

final memoryRepositoryProvider = Provider<MemoryRepository>((ref) {
  return MemoryRepository(ref.watch(dioProvider));
});
