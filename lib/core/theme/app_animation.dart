import 'package:flutter/animation.dart';

/// Shared animation timing for UI transitions.
///
/// These values are for visual motion only. Network timeouts, auth cooldowns,
/// retry backoff, and other protocol/business timers should stay close to the
/// code that owns that behaviour.
class AppDuration {
  AppDuration._();

  static const instant = Duration(milliseconds: 120);
  static const fast = Duration(milliseconds: 200);
  static const normal = Duration(milliseconds: 220);
  static const medium = Duration(milliseconds: 300);
  static const slow = Duration(milliseconds: 600);
  static const pulse = Duration(milliseconds: 900);
  static const shimmer = Duration(milliseconds: 1200);
}

class AppCurves {
  AppCurves._();

  static const standard = Curves.easeOut;
  static const emphasized = Curves.easeInOut;
}
