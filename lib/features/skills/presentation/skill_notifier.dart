import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/skill_repository.dart';
import '../domain/user_skill.dart';

// ---------------------------------------------------------------------------
// State
// ---------------------------------------------------------------------------

sealed class SkillState {}

class SkillLoading extends SkillState {}

class SkillLoaded extends SkillState {
  SkillLoaded(this.skills);
  final List<UserSkill> skills;
}

class SkillError extends SkillState {
  SkillError(this.message);
  final String message;
}

// ---------------------------------------------------------------------------
// Notifier
// ---------------------------------------------------------------------------

class SkillNotifier extends StateNotifier<SkillState> {
  SkillNotifier(this._repo) : super(SkillLoading());

  final SkillRepository _repo;

  Future<void> load() async {
    state = SkillLoading();
    try {
      final skills = await _repo.list();
      state = SkillLoaded(skills);
    } catch (e) {
      state = SkillError(e.toString());
    }
  }

  Future<String?> create({
    required String name,
    required String description,
    required String body,
    String? license,
    String? compatibility,
    Map<String, dynamic>? metadata,
    String? allowedTools,
    List<Map<String, String>>? files,
  }) async {
    try {
      final created = await _repo.create(
        name: name,
        description: description,
        body: body,
        license: license,
        compatibility: compatibility,
        metadata: metadata,
        allowedTools: allowedTools,
        files: files,
      );
      final current = state;
      if (current is SkillLoaded) {
        state = SkillLoaded([...current.skills, created]);
      }
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> update({
    required String id,
    required String description,
    required String body,
    String? license,
    String? compatibility,
    Map<String, dynamic>? metadata,
    String? allowedTools,
    List<Map<String, String>>? files,
  }) async {
    try {
      final updated = await _repo.update(
        id: id,
        description: description,
        body: body,
        license: license,
        compatibility: compatibility,
        metadata: metadata,
        allowedTools: allowedTools,
        files: files,
      );
      final current = state;
      if (current is SkillLoaded) {
        state = SkillLoaded(
          current.skills.map((s) => s.id == id ? updated : s).toList(),
        );
      }
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> delete(String id) async {
    try {
      await _repo.delete(id);
      final current = state;
      if (current is SkillLoaded) {
        state = SkillLoaded(current.skills.where((s) => s.id != id).toList());
      }
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> toggle(String id, bool enabled) async {
    try {
      final updated = await _repo.toggle(id: id, enabled: enabled);
      final current = state;
      if (current is SkillLoaded) {
        state = SkillLoaded(
          current.skills.map((s) => s.id == id ? updated : s).toList(),
        );
      }
      return null;
    } catch (e) {
      return e.toString();
    }
  }
}

final skillNotifierProvider =
    StateNotifierProvider.autoDispose<SkillNotifier, SkillState>((ref) {
      final notifier = SkillNotifier(ref.read(skillRepositoryProvider));
      notifier.load();
      return notifier;
    });
