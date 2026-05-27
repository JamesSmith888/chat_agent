import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/notifications/app_notifier.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../l10n/app_localizations.dart';
import '../../data/device_auth_repository.dart';

/// Dialog that displays a [PairingCodeResult] with a live countdown ring and
/// a copy button.  Uses [ConsumerStatefulWidget] so it can post notifications
/// via [ref.notify] without a SnackBar.
class PairingCodeDialog extends ConsumerStatefulWidget {
  const PairingCodeDialog({super.key, required this.result});

  final PairingCodeResult result;

  @override
  ConsumerState<PairingCodeDialog> createState() => _PairingCodeDialogState();
}

class _PairingCodeDialogState extends ConsumerState<PairingCodeDialog> {
  late Timer _timer;
  late Duration _remaining;
  bool _expired = false;

  /// Assumed total TTL of a pairing code (5 minutes = 300 s).
  static const _ttlSeconds = 300.0;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now().toUtc();
    _remaining = widget.result.expiresAt.difference(now);
    if (_remaining.isNegative) {
      _remaining = Duration.zero;
      _expired = true;
    }
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _tick() {
    if (!mounted) return;
    final remaining = widget.result.expiresAt.difference(DateTime.now().toUtc());
    if (remaining.inSeconds <= 0) {
      setState(() {
        _remaining = Duration.zero;
        _expired = true;
      });
      _timer.cancel();
    } else {
      setState(() => _remaining = remaining);
    }
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  double get _progressValue =>
      _expired ? 0.0 : (_remaining.inSeconds / _ttlSeconds).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);
    final code = widget.result.code;

    // Insert a space in the middle for readability: "123 456"
    final displayCode = code.length == 6
        ? '${code.substring(0, 3)} ${code.substring(3)}'
        : code;

    final minutes = _remaining.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = _remaining.inSeconds.remainder(60).toString().padLeft(2, '0');
    final countdownLabel =
        _expired ? '' : l10n.deviceAuthPairingCodeExpiry(minutes, seconds);

    return AlertDialog(
      title: Text(l10n.deviceAuthPairingCodeTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            l10n.deviceAuthPairingCodeInstructions,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.lg),
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 120,
                height: 120,
                child: CircularProgressIndicator(
                  value: _progressValue,
                  strokeWidth: 6,
                  backgroundColor: colorScheme.surfaceContainerHighest,
                  color: _expired ? colorScheme.error : colorScheme.primary,
                ),
              ),
              _expired
                  ? Text(
                      l10n.deviceAuthPairingCodeExpired,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.error,
                      ),
                      textAlign: TextAlign.center,
                    )
                  : Text(
                      displayCode,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        letterSpacing: 4,
                        color: colorScheme.onSurface,
                      ),
                    ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (countdownLabel.isNotEmpty)
            Text(
              countdownLabel,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
      actions: [
        if (!_expired)
          TextButton.icon(
            icon: const Icon(Icons.copy_rounded, size: 16),
            label: Text(l10n.deviceAuthPairingCodeCopy),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: code));
              if (!context.mounted) return;
              ref.notify.success(
                AppLocalizations.of(context)!.deviceAuthPairingCodeCopied,
              );
            },
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.close),
        ),
      ],
    );
  }
}
