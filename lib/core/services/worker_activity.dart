/// Data model for tracking remote tool execution activity on the PC worker.
///
/// Each [WorkerActivityEvent] represents a single tool call received from a
/// remote mobile client via the desktop worker SSE channel.  Events progress
/// through [WorkerActivityStatus.executing] → [completed] / [failed].
class WorkerActivityEvent {
  WorkerActivityEvent({
    required this.id,
    required this.toolName,
    required this.argsSummary,
    required this.status,
    required this.startedAt,
    this.completedAt,
  });

  /// Unique identifier (typically the tool_call_id from the server).
  final String id;

  /// Full tool name, e.g. ``desktop__read_file`` or ``lm_abc123_search``.
  final String toolName;

  /// Truncated human-readable summary of tool arguments (max ~80 chars).
  final String argsSummary;

  /// Current execution status.
  WorkerActivityStatus status;

  /// When the tool request was received.
  final DateTime startedAt;

  /// When execution completed (success or failure).
  DateTime? completedAt;

  /// Wall-clock execution duration in milliseconds.
  /// Returns null while still executing.
  int? get durationMs {
    final end = completedAt;
    if (end == null) return null;
    return end.difference(startedAt).inMilliseconds;
  }

  /// Human-readable command name stripped of prefix.
  String get displayCommand {
    if (toolName.startsWith('desktop__')) {
      return toolName.replaceFirst('desktop__', '');
    }
    if (toolName.startsWith('lm_')) {
      final rest = toolName.substring(3);
      final idx = rest.indexOf('_');
      return idx >= 0 ? rest.substring(idx + 1) : rest;
    }
    return toolName;
  }
}

enum WorkerActivityStatus {
  executing,
  completed,
  failed,
}
