import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/device_authorization_handler.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../l10n/app_localizations.dart';

/// A widget that listens for pending device-authorization requests and shows a
/// system-level dialog on the PC when a mobile client requests remote control.
///
/// Place this widget near the top of the widget tree (e.g. as a child of the
/// app shell) so that it's always mounted when the desktop worker is active.
class DeviceAuthorizationDialog extends ConsumerStatefulWidget {
  const DeviceAuthorizationDialog({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<DeviceAuthorizationDialog> createState() =>
      _DeviceAuthorizationDialogState();
}

class _DeviceAuthorizationDialogState
    extends ConsumerState<DeviceAuthorizationDialog> {
  bool _dialogVisible = false;
  Timer? _timeoutTimer;

  /// Auto-deny timeout (matches Python server's 60s).
  static const _timeout = Duration(seconds: 55);

  @override
  void dispose() {
    _timeoutTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<DeviceAuthorizationRequest?>(
      deviceAuthorizationProvider,
      (prev, next) {
        if (next != null && !_dialogVisible) {
          _showAuthDialog(context, next);
        } else if (next == null && _dialogVisible) {
          // Request was dismissed externally (timeout on server side).
          Navigator.of(context, rootNavigator: true).pop();
          _dialogVisible = false;
          _timeoutTimer?.cancel();
        }
      },
    );

    return widget.child;
  }

  Future<void> _showAuthDialog(
    BuildContext ctx,
    DeviceAuthorizationRequest request,
  ) async {
    _dialogVisible = true;

    // Start client-side timeout (slightly shorter than server's 60s).
    _timeoutTimer?.cancel();
    _timeoutTimer = Timer(_timeout, () {
      if (_dialogVisible && mounted) {
        ref.read(deviceAuthorizationProvider.notifier).respond(approved: false);
        _dialogVisible = false;
        Navigator.of(ctx, rootNavigator: true).pop();
      }
    });

    await showDialog<void>(
      context: ctx,
      barrierDismissible: false,
      builder: (dialogCtx) {
        final l10n = AppLocalizations.of(dialogCtx)!;
        final theme = Theme.of(dialogCtx);
        return AlertDialog(
          icon: Icon(
            Icons.phonelink_ring,
            size: 48,
            color: theme.colorScheme.primary,
          ),
          title: Text(l10n.deviceAuthRequestTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.deviceAuthRequestBody,
                style: theme.textTheme.bodyLarge,
              ),
              if (request.deviceName.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  request.deviceName,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                _timeoutTimer?.cancel();
                _dialogVisible = false;
                ref
                    .read(deviceAuthorizationProvider.notifier)
                    .respond(approved: false);
                Navigator.of(dialogCtx).pop();
              },
              child: Text(l10n.deviceAuthRequestDeny),
            ),
            FilledButton(
              onPressed: () {
                _timeoutTimer?.cancel();
                _dialogVisible = false;
                ref
                    .read(deviceAuthorizationProvider.notifier)
                    .respond(approved: true);
                Navigator.of(dialogCtx).pop();
              },
              child: Text(l10n.deviceAuthRequestAllow),
            ),
          ],
        );
      },
    );

    // If dialog was dismissed by system (e.g. back button), treat as deny.
    if (_dialogVisible) {
      _dialogVisible = false;
      _timeoutTimer?.cancel();
      ref.read(deviceAuthorizationProvider.notifier).respond(approved: false);
    }
  }
}
