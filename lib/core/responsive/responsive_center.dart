import 'package:flutter/material.dart';

/// Centers and horizontally constrains its [child] on wide screens.
///
/// On a 360 dp phone the [maxWidth] cap is irrelevant (child expands to fill).
/// On a 1440 dp desktop the child is centered with at most [maxWidth] dp.
///
/// Usage:
/// ```dart
/// Scaffold(
///   appBar: AppBar(title: Text('Settings')),
///   body: ResponsiveCenter(
///     child: ListView(children: [...]),
///   ),
/// )
/// ```
class ResponsiveCenter extends StatelessWidget {
  const ResponsiveCenter({
    super.key,
    required this.child,
    this.maxWidth = 720,
  });

  final Widget child;

  /// The maximum width of the child widget. Defaults to 720 dp, which is
  /// appropriate for most settings / form pages. Use 480 for narrow auth forms.
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
