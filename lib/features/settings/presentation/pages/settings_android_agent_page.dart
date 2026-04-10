import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import '../../../../core/services/android_accessibility_service.dart';
import '../../../../core/services/floating_overlay_service.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../core/responsive/responsive_center.dart';

class SettingsAndroidAgentPage extends StatelessWidget {
  const SettingsAndroidAgentPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.androidAgentControlTitle)),
      body: ResponsiveCenter(
        child: ListView(
        children: [
          const SizedBox(height: 8),
          if (Platform.isAndroid) ...[
            Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: _AndroidAgentControlTile(colorScheme: colorScheme),
            ),
            Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: _OverlayPermissionTile(colorScheme: colorScheme),
            ),
          ] else
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(
                'This feature is only available on Android.',
                style: TextStyle(color: colorScheme.onSurfaceVariant),
              ),
            ),
        ],
      ),
      ),
    );
  }
}

// ── Android Agent Control tile ────────────────────────────────────────────────
//
// Shown only on Android.  Reads the live accessibility-service status and
// offers a link to the system settings to enable it.

class _AndroidAgentControlTile extends StatefulWidget {
  const _AndroidAgentControlTile({required this.colorScheme});

  final ColorScheme colorScheme;

  @override
  State<_AndroidAgentControlTile> createState() =>
      _AndroidAgentControlTileState();
}

class _AndroidAgentControlTileState extends State<_AndroidAgentControlTile>
    with WidgetsBindingObserver {
  bool _enabled = false;
  StreamSubscription<String>? _stateSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
    // Subscribe to real-time service state changes so the tile updates
    // immediately when the accessibility service connects / disconnects
    // (e.g. after the OS kills the service due to battery optimisation).
    _stateSub = AndroidAccessibilityService.onStateChanged.listen((event) {
      if (mounted) {
        setState(() => _enabled = event == 'connected');
      }
    });
  }

  @override
  void dispose() {
    _stateSub?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Re-check status when the user returns from the system settings screen.
    if (state == AppLifecycleState.resumed) {
      _refresh();
    }
  }

  Future<void> _refresh() async {
    final isEnabled = await AndroidAccessibilityService.isEnabled();
    if (mounted) {
      setState(() => _enabled = isEnabled);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return ListTile(
      leading: Icon(
        Icons.accessibility_new_rounded,
        color: _enabled
            ? widget.colorScheme.primary
            : widget.colorScheme.onSurfaceVariant,
      ),
      title: Text(l10n.androidAgentControlTitle),
      subtitle: Text(
        _enabled
            ? l10n.androidAgentControlEnabled
            : l10n.androidAgentControlDisabled,
        style: TextStyle(
          color: _enabled
              ? widget.colorScheme.primary
              : widget.colorScheme.onSurfaceVariant,
        ),
      ),
      trailing: _enabled
          ? Icon(
              Icons.check_circle_rounded,
              color: widget.colorScheme.primary,
              size: 20,
            )
          : Icon(
              Icons.chevron_right_rounded,
              color: widget.colorScheme.onSurfaceVariant,
            ),
      onTap: _enabled ? null : () => AndroidAccessibilityService.openSettings(),
    );
  }
}

// ── Floating overlay permission tile ─────────────────────────────────────────

class _OverlayPermissionTile extends StatefulWidget {
  const _OverlayPermissionTile({required this.colorScheme});

  final ColorScheme colorScheme;

  @override
  State<_OverlayPermissionTile> createState() => _OverlayPermissionTileState();
}

class _OverlayPermissionTileState extends State<_OverlayPermissionTile>
    with WidgetsBindingObserver {
  bool _granted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    if (!Platform.isAndroid) return;
    final granted = await FloatingOverlayService.isOverlaySupported();
    if (mounted) setState(() => _granted = granted);
  }

  @override
  Widget build(BuildContext context) {
    if (!Platform.isAndroid) return const SizedBox.shrink();
    final primary = widget.colorScheme.primary;
    final muted = widget.colorScheme.onSurfaceVariant;
    return ListTile(
      leading: Icon(
        Icons.picture_in_picture_alt_rounded,
        color: _granted ? primary : muted,
      ),
      title: const Text('悬浮窗权限'),
      subtitle: Text(
        _granted ? 'Agent 执行时可显示悬浮状态窗口' : '未授权 — 点击前往系统设置开启',
        style: TextStyle(color: _granted ? primary : muted),
      ),
      trailing: _granted
          ? Icon(Icons.check_circle_rounded, color: primary, size: 20)
          : Icon(Icons.chevron_right_rounded, color: muted),
      onTap: _granted
          ? null
          : () => FloatingOverlayService.openOverlayPermissionSettings(),
    );
  }
}
