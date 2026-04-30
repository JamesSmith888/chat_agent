import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';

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
///
/// **Viewport-based** — answers "is the *window* wide enough to render a
/// desktop layout?". Use this for layout decisions like adaptive grid column
/// counts or sidebar visibility. Independent of the host operating system.
bool isDesktop(BuildContext context) =>
    screenSizeOf(context) == ScreenSize.expanded;

/// Whether the layout is in the medium (tablet) range.
bool isTablet(BuildContext context) =>
    screenSizeOf(context) == ScreenSize.medium;

/// Whether the layout is phone-sized.
bool isMobile(BuildContext context) =>
    screenSizeOf(context) == ScreenSize.compact;

/// Whether the **host platform** behaves like a desktop OS shell.
///
/// **Capability/affordance-based** — answers "does this platform have a
/// pointer + keyboard + window manager?". Use this for capability gates
/// (clipboard image paste, keyboard shortcuts, removing tap splash on
/// hover-target widgets) rather than viewport-based [isDesktop].
///
/// Web is treated as desktop-like because the predominant browser host is a
/// desktop browser; touch-first browsers (mobile Chrome) still get the same
/// behaviour, which matches today's call-sites.
///
/// Prefer this helper over inline `kIsWeb || Platform.isMacOS || ...` chains
/// — when we add Fuchsia / a touch-first PWA shell / etc. there is exactly
/// one place to update.
bool get isDesktopPlatform =>
    kIsWeb || Platform.isMacOS || Platform.isWindows || Platform.isLinux;

// ─────────────────────────────────────────────────────────────────────────────
// Layout constants — used by ShellRoute, content wrappers, marketplace grid.
// ─────────────────────────────────────────────────────────────────────────────

/// Width of the persistent navigation rail on the desktop shell.
const double kSidebarWidth = 280;

/// Maximum readable text-column width for **text-heavy** content surfaces
/// (settings, marketplace detail, API config). 900 dp is the Material 3
/// "centred body" recommendation — narrower than [kChatContentMaxWidth] so
/// long form copy stays comfortably scannable.
const double kContentMaxWidth = 900;

/// Maximum content-column width for the **chat surface**.
///
/// Chat is richer than text-only settings — it interleaves user/assistant
/// bubbles, tool-call cards, generated images, plan-step lists, draft
/// snapshots and markdown code blocks. On wide desktops the historical 900 dp
/// column wasted ~30 % of the available area (1920 viewport − 280 sidebar =
/// 1640 dp content room → 900 dp column ⇒ 370 dp empty per side).
///
/// 1100 dp keeps line-length within readable range for prose (Material 3
/// allows centred body up to 1040 dp; the extra 60 dp absorbs bubble padding
/// + scrollbar gutter) while letting wider artefacts (image grids, plan
/// cards, code blocks) breathe. On viewports < 1100 dp the LayoutBuilder in
/// `_MessageList` naturally clamps to the available width minus min side
/// padding, so this only takes effect on real desktop windows.
///
/// Any new chat-area surface (sticky plan bar, input pill, suggestion strip,
/// future inline tool cards) MUST use this token rather than re-introducing
/// magic numbers. See `AGENTS.md` core constraint #17.
const double kChatContentMaxWidth = 1100;

/// Per-image render cap for **chat-area imagery** (inline markdown images,
/// generated-image gallery, future tool-emitted thumbnails).
///
/// Chat bubbles are conversational surfaces, not lightboxes — letting a
/// single 4096×4096 model output fill the entire 1100 dp content column
/// makes the thread visually noisy and forces excessive scrolling.
/// Constraining both dimensions to 420 dp keeps the average image
/// roughly the size of a Material 3 hero card while preserving aspect
/// ratio (`BoxFit.contain`); the user can still tap to open the full
/// resolution in `_FullscreenImagePage`.
///
/// Width and height are **separately tokenised** so a future redesign
/// can adjust portrait vs. landscape behaviour without re-defining one
/// in terms of the other. Any new chat image surface MUST use these
/// tokens — see `AGENTS.md` core constraint #17 (E).
const double kChatImageMaxWidth = 420;
const double kChatImageMaxHeight = 420;

/// Returns adaptive horizontal page padding based on the current
/// [ScreenSize] bucket.
///
/// Compact   → 16 dp (matches Material list-tile leading inset)
/// Medium    → 24 dp
/// Expanded  → 32 dp (gives the centred 900 dp body room to breathe on
///             ultra-wide windows)
EdgeInsets pagePadding(BuildContext context) {
  switch (screenSizeOf(context)) {
    case ScreenSize.compact:
      return const EdgeInsets.symmetric(horizontal: AppSpacing.lg);
    case ScreenSize.medium:
      return const EdgeInsets.symmetric(horizontal: AppSpacing.xl);
    case ScreenSize.expanded:
      return const EdgeInsets.symmetric(horizontal: AppSpacing.xxl);
  }
}
