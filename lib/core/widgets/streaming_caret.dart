import 'package:flutter/material.dart';

/// A blinking block cursor used to signal that the AI model is still
/// generating output.
///
/// Place this widget **after** the streaming text block where a standalone
/// (non-inline) cursor is appropriate — for example, before any text has
/// arrived or as a fallback when the inline caret (appended to Markdown
/// data in [AppMarkdown]) cannot be used.
///
/// The animation is a simple opacity fade (530 ms half-cycle, ease-in-out)
/// matching the cadence of a typical terminal cursor blink.
class StreamingCaret extends StatefulWidget {
  const StreamingCaret({super.key, this.color, this.fontSize = 16});

  /// Cursor colour.  Defaults to [ColorScheme.primary].
  final Color? color;

  /// Font size of the block cursor character.
  final double fontSize;

  @override
  State<StreamingCaret> createState() => _StreamingCaretState();
}

class _StreamingCaretState extends State<StreamingCaret>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 530),
    )..repeat(reverse: true);
    _opacity = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? Theme.of(context).colorScheme.primary;
    return FadeTransition(
      opacity: _opacity,
      child: Text(
        '▍',
        style: TextStyle(
          color: color,
          fontSize: widget.fontSize,
          height: 1.5,
        ),
      ),
    );
  }
}
