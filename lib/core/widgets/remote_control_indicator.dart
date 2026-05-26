import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../services/device_authorization_handler.dart';

/// A persistent indicator shown at the top of the app when this PC is
/// being remotely controlled — similar to the iOS "camera active" green dot.
///
/// Renders as a compact strip with a pulsing green dot and label text.
/// Wraps [child] and positions the indicator above it.
class RemoteControlIndicator extends ConsumerWidget {
  const RemoteControlIndicator({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isActive = ref.watch(remoteControlActiveProvider);

    if (!isActive) return child;

    final l10n = AppLocalizations.of(context)!;

    return Column(
      children: [
        Material(
          color: Colors.green.shade700,
          child: SafeArea(
            bottom: false,
            child: SizedBox(
              width: double.infinity,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const _PulsingDot(),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Tooltip(
                        message: l10n.deviceAuthActiveIndicatorTooltip,
                        child: Text(
                          l10n.deviceAuthActiveIndicator,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        Expanded(child: child),
      ],
    );
  }
}

/// A small pulsing green dot to indicate active state.
class _PulsingDot extends StatefulWidget {
  const _PulsingDot();

  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _animation = Tween<double>(begin: 0.4, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.greenAccent.withValues(alpha: _animation.value),
            boxShadow: [
              BoxShadow(
                color: Colors.greenAccent.withValues(
                  alpha: _animation.value * 0.5,
                ),
                blurRadius: 4,
                spreadRadius: 1,
              ),
            ],
          ),
        );
      },
    );
  }
}
