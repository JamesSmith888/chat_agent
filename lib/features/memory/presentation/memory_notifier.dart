import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/memory_repository.dart';
import '../domain/user_memory.dart';

/// Sealed state for the memory management page.
sealed class MemoryState {
  const MemoryState();
}

class MemoryLoading extends MemoryState {
  const MemoryLoading();
}

class MemoryLoaded extends MemoryState {
  const MemoryLoaded(this.memories);
  final List<UserMemory> memories;
}

class MemoryError extends MemoryState {
  const MemoryError(this.message);
  final String message;
}

class MemoryNotifier extends StateNotifier<MemoryState> {
  MemoryNotifier(this._repository) : super(const MemoryLoading()) {
    load();
  }

  final MemoryRepository _repository;

  Future<void> load({String? memoryType}) async {
    state = const MemoryLoading();
    try {
      final memories = await _repository.list(memoryType: memoryType);
      state = MemoryLoaded(memories);
    } catch (e) {
      state = MemoryError(e.toString());
    }
  }

  Future<bool> delete(String id) async {
    try {
      await _repository.delete(id);
      // Optimistic update: remove the entry from the current list
      final current = state;
      if (current is MemoryLoaded) {
        state = MemoryLoaded(
          current.memories.where((m) => m.id != id).toList(),
        );
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> clearAll() async {
    try {
      await _repository.clearAll();
      state = const MemoryLoaded([]);
      return true;
    } catch (_) {
      return false;
    }
  }
}

final memoryProvider =
    StateNotifierProvider.autoDispose<MemoryNotifier, MemoryState>((ref) {
      return MemoryNotifier(ref.watch(memoryRepositoryProvider));
    });
