import 'package:flutter/material.dart';

/// Material 3 canonical window size classes.
///
/// compact  < 600 dp  — phones in portrait / landscape
/// medium   600–1199  — tablets, foldables, large phones
/// expanded ≥ 1200    — desktops, large tablets
enum ScreenSize { compact, medium, expanded }

/// Returns the [ScreenSize] bucket for the current build context.
///
/// Uses [MediaQuery.sizeOf] which caches the value and only causes a rebuild
/// when the screen size actually changes — more efficient than
/// [MediaQuery.of(context).size.width].
ScreenSize screenSizeOf(BuildContext context) {
  final width = MediaQuery.sizeOf(context).width;
  if (width >= 1200) return ScreenSize.expanded;
  if (width >= 600) return ScreenSize.medium;
  return ScreenSize.compact;
}

/// Whether the layout should use a desktop/wide-screen shell.
bool isDesktop(BuildContext context) =>
    screenSizeOf(context) == ScreenSize.expanded;

/// Whether the layout is in the medium (tablet) range.
bool isTablet(BuildContext context) =>
    screenSizeOf(context) == ScreenSize.medium;

/// Whether the layout is phone-sized.
bool isMobile(BuildContext context) =>
    screenSizeOf(context) == ScreenSize.compact;
