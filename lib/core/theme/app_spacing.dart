import 'package:flutter/widgets.dart';

/// Centralised spacing scale.
///
/// All page padding, gap [SizedBox]es, and inter-element margins should pull
/// from this scale rather than hard-coding numeric literals. The scale
/// follows a 4 dp baseline grid, the de-facto Material 3 standard.
///
/// ```dart
/// const SizedBox(height: AppSpacing.md);
/// Padding(padding: const EdgeInsets.all(AppSpacing.lg), child: ...)
/// ```
///
/// Adding a new step? Keep gaps multiplicative (×1.5 to ×2). Avoid one-off
/// magic numbers — that pattern is what this class exists to eliminate.
class AppSpacing {
  AppSpacing._();

  /// 4 dp — hairline gaps inside a single component (e.g. icon-to-label).
  static const double xs = 4;

  /// 8 dp — between tightly-related controls in a row/column.
  static const double sm = 8;

  /// 12 dp — between adjacent list items / chips.
  static const double md = 12;

  /// 16 dp — page-level padding & default section spacing.
  static const double lg = 16;

  /// 24 dp — between major sections on the same page.
  static const double xl = 24;

  /// 32 dp — top-level "breathing room" between unrelated regions.
  static const double xxl = 32;
}

/// Centralised corner-radius scale.
///
/// Matches the radius vocabulary already baked into [AppTheme]: the input
/// pill (28) → cards (16) → chips/inline controls (12) → small badges (8).
class AppRadius {
  AppRadius._();

  /// 8 dp — small badges / token chips.
  static const double xs = 8;

  /// 12 dp — chips, segmented buttons, inline controls.
  static const double sm = 12;

  /// 16 dp — Material 3 cards, sheets, large containers.
  static const double md = 16;

  /// 28 dp — the chat input pill and primary CTA buttons.
  static const double pill = 28;

  /// Convenience [BorderRadius.all] helpers — handy when you don't need a
  /// single-side radius.
  static const BorderRadius circularXs = BorderRadius.all(Radius.circular(xs));
  static const BorderRadius circularSm = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius circularMd = BorderRadius.all(Radius.circular(md));
  static const BorderRadius circularPill =
      BorderRadius.all(Radius.circular(pill));
}
