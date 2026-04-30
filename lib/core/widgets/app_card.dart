import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';

/// Thin, opinionated wrapper around [Card] that standardises the margin /
/// padding / radius used across the app.
///
/// Why: prior to this widget, every settings list, marketplace section, and
/// modal sheet hand-rolled `Card(margin: EdgeInsets.symmetric(horizontal:
/// 16, vertical: 4), ...)` — making spacing tweaks a 50-file find-and-
/// replace. Use [AppCard] (or [AppCard.flat] for inline groups) and let the
/// design tokens own the numbers.
///
/// The visual contract:
///
/// * 16 dp horizontal margin, 4 dp vertical margin (`AppSpacing.lg` /
///   `AppSpacing.xs`) — matches the prior settings-page convention so this
///   refactor is a no-op visually.
/// * 16 dp corner radius (`AppRadius.md`) — Material 3 default for cards.
/// * Inherits colour & elevation from the surrounding [CardTheme]; do **not**
///   override these here, theming stays a single source of truth.
///
/// For tightly-grouped vertical lists of [ListTile]s (the most common
/// settings-page idiom), pass them inside a [Column] child:
///
/// ```dart
/// AppCard(
///   child: Column(children: [
///     ListTile(...),
///     const Divider(indent: 16, endIndent: 16, height: 1),
///     ListTile(...),
///   ]),
/// )
/// ```
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.margin,
    this.padding,
  });

  /// Variant with no outer margin — useful when nesting inside a [SliverList]
  /// or another container that already controls horizontal insets.
  const AppCard.flat({
    super.key,
    required this.child,
    this.padding,
  }) : margin = EdgeInsets.zero;

  final Widget child;

  /// Override the default `EdgeInsets.symmetric(horizontal: 16, vertical: 4)`.
  /// Pass [EdgeInsets.zero] if the parent already provides spacing.
  final EdgeInsetsGeometry? margin;

  /// Optional inner padding. Cards containing [ListTile]s should leave this
  /// `null` — `ListTile` provides its own padding via [ListTileThemeData].
  final EdgeInsetsGeometry? padding;

  static const EdgeInsets _defaultMargin = EdgeInsets.symmetric(
    horizontal: AppSpacing.lg,
    vertical: AppSpacing.xs,
  );

  @override
  Widget build(BuildContext context) {
    Widget content = child;
    if (padding != null) {
      content = Padding(padding: padding!, child: content);
    }
    return Card(
      margin: margin ?? _defaultMargin,
      child: content,
    );
  }
}
