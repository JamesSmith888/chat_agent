import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'worker_activity.dart';

/// Maximum number of activity events to retain in memory.
const _kMaxActivityEvents = 50;

/// Manages the in-memory list of [WorkerActivityEvent]s on the PC worker.
///
/// UI components (e.g. [_WorkerActivityBadge]) watch this provider to show
/// real-time feedback when the remote mobile client triggers desktop tool
/// execution on this PC.
class WorkerActivityNotifier extends StateNotifier<List<WorkerActivityEvent>> {
  WorkerActivityNotifier() : super(const []);

  /// Records a new tool execution starting.  Returns the event for later
  /// status updates via [completeActivity].
  void addActivity(WorkerActivityEvent event) {
    state = [event, ...state].take(_kMaxActivityEvents).toList();
  }

  /// Marks the activity with [id] as completed or failed.
  void completeActivity(String id, {required bool success}) {
    final idx = state.indexWhere((e) => e.id == id);
    if (idx == -1) return;

    final updated = List<WorkerActivityEvent>.of(state);
    updated[idx]
      ..status = success
          ? WorkerActivityStatus.completed
          : WorkerActivityStatus.failed
      ..completedAt = DateTime.now();
    state = updated;
  }

  /// Removes all recorded activity events.
  void clearAll() => state = const [];

  /// Number of currently executing (in-flight) tool calls.
  int get activeCount =>
      state.where((e) => e.status == WorkerActivityStatus.executing).length;
}

/// Global provider for the PC worker activity notifier.
///
/// Only meaningful on desktop platforms — mobile platforms never receive
/// remote tool requests, so the list stays empty.
final workerActivityNotifierProvider =
    StateNotifierProvider<WorkerActivityNotifier, List<WorkerActivityEvent>>(
  (ref) => WorkerActivityNotifier(),
);
