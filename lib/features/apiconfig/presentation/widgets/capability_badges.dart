import 'package:flutter/material.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/model_info.dart';

/// Compact capability badges for a [ModelInfo] displayed as tiny icons.
///
/// Used in both the settings-page model grid and the chat-page model picker
/// to show at a glance what a model can do (vision, audio, reasoning, etc.).
///
/// Performance note: this widget is intentionally lightweight — no state, no
/// animations, minimal allocations — because it's instantiated once per model
/// in lists that can contain hundreds of entries (e.g. OpenRouter).
class CapabilityBadges extends StatelessWidget {
  const CapabilityBadges({super.key, required this.model, this.iconSize = 12});

  final ModelInfo model;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final badges = _buildBadges(context);
    if (badges.isEmpty) return const SizedBox.shrink();
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        for (int i = 0; i < badges.length; i++) ...[
          if (i > 0) const SizedBox(width: 2),
          badges[i],
        ],
      ],
    );
  }

  List<Widget> _buildBadges(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.7);
    final l10n = AppLocalizations.of(context)!;
    final badges = <Widget>[];

    if (model.supportsVision) {
      badges.add(_badge(Icons.visibility_rounded, l10n.capabilityVision, color));
    }
    if (model.supportsAudio) {
      badges.add(_badge(Icons.audiotrack_rounded, l10n.capabilityAudio, color));
    }
    if (model.supportsVideo) {
      badges.add(_badge(Icons.videocam_rounded, l10n.capabilityVideo, color));
    }
    if (model.supportsImageGeneration) {
      badges.add(_badge(Icons.palette_rounded, l10n.capabilityImageGen, color));
    }
    if (model.supportsReasoning) {
      badges.add(_badge(Icons.psychology_rounded, l10n.capabilityReasoning, color));
    }
    // Context window badge
    final cw = model.contextWindow;
    if (cw != null && cw > 0) {
      badges.add(_textBadge(_formatContextWindow(cw), color));
    }

    return badges;
  }

  Widget _badge(IconData icon, String tooltip, Color color) {
    return Tooltip(
      message: tooltip,
      child: Icon(icon, size: iconSize, color: color),
    );
  }

  Widget _textBadge(String text, Color color) {
    return Text(
      text,
      style: TextStyle(
        fontSize: iconSize - 2,
        color: color,
        fontWeight: FontWeight.w500,
        height: 1.0,
        leadingDistribution: TextLeadingDistribution.even,
      ),
    );
  }

  static String _formatContextWindow(int tokens) {
    if (tokens >= 1000000) {
      final m = tokens / 1000000;
      return m == m.roundToDouble() ? '${m.round()}M' : '${m.toStringAsFixed(1)}M';
    }
    if (tokens >= 1000) {
      final k = tokens / 1000;
      return k == k.roundToDouble() ? '${k.round()}K' : '${k.toStringAsFixed(1)}K';
    }
    return tokens.toString();
  }
}
