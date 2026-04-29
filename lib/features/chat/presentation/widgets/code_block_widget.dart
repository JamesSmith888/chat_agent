import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_highlight/flutter_highlight.dart';
import 'package:flutter_highlight/themes/atom-one-dark.dart';
import 'package:flutter_highlight/themes/atom-one-light.dart';
import '../../../../l10n/app_localizations.dart';

/// Syntax-highlighted code block with a language label and per-block copy
/// button.
///
/// Used as the `codeBuilder` callback in [GptMarkdown].  The [closed]
/// parameter indicates whether the LLM has finished streaming the block; when
/// `false` a subtle streaming indicator is shown on the bottom border.
class CodeBlockWidget extends StatefulWidget {
  const CodeBlockWidget({
    super.key,
    required this.language,
    required this.code,
    required this.closed,
  });

  /// Language identifier (e.g. "dart", "python", "json").  Empty string or
  /// "text" means plain text — no highlighting.
  final String language;

  /// The raw code string (without the fenced-code-block markers).
  final String code;

  /// `false` while the LLM is still streaming this block.
  final bool closed;

  @override
  State<CodeBlockWidget> createState() => _CodeBlockWidgetState();
}

class _CodeBlockWidgetState extends State<CodeBlockWidget> {
  bool _copied = false;

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.code));
    if (!mounted) return;
    setState(() => _copied = true);
    await Future<void>.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _copied = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final isDark = theme.brightness == Brightness.dark;

    // Normalise language identifier.
    final lang = widget.language.trim().toLowerCase();
    final displayLang = lang.isEmpty ? 'text' : lang;

    // Choose highlight theme matching app brightness.
    // atom-one-light / atom-one-dark are clean, widely recognised themes.
    final hlTheme = isDark ? atomOneDarkTheme : atomOneLightTheme;

    // Background colour is defined by the highlight theme's "root" entry.
    final bgColor =
        hlTheme['root']?.backgroundColor ?? cs.surfaceContainerHigh;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
        border: widget.closed
            ? null
            : Border(
                bottom: BorderSide(
                  color: cs.primary.withValues(alpha: 0.6),
                  width: 2,
                ),
              ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Header bar: language label + copy button ────────────────────
          _Header(
            language: displayLang,
            copied: _copied,
            onCopy: _copy,
            l10n: l10n,
            theme: theme,
            isDark: isDark,
          ),
          const Divider(height: 1, thickness: 1),
          // ── Code body ────────────────────────────────────────────────────
          // Opt out of the parent SelectionArea: the horizontal scroll view
          // does not support text selection, and HighlightView uses RichText
          // which would conflict with the registrar.  Users copy via the
          // header button instead.
          SelectionContainer.disabled(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.all(12),
              child: _buildCodeContent(lang, hlTheme, isDark),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCodeContent(
    String lang,
    Map<String, TextStyle> hlTheme,
    bool isDark,
  ) {
    // Plain-text uses a simple Text widget — selection is handled at the
    // message level via SelectionArea; the code block itself is opted out
    // (SelectionContainer.disabled) because horizontal ScrollView doesn't
    // support it.  Users copy code via the header copy button.
    final baseStyle = const TextStyle(
      fontFamily: 'monospace',
      fontSize: 13,
      height: 1.5,
    );

    if (lang.isEmpty || lang == 'text' || lang == 'plain') {
      return Text(widget.code, style: baseStyle);
    }

    return HighlightView(
      widget.code,
      language: lang,
      theme: hlTheme,
      textStyle: baseStyle,
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.language,
    required this.copied,
    required this.onCopy,
    required this.l10n,
    required this.theme,
    required this.isDark,
  });

  final String language;
  final bool copied;
  final VoidCallback onCopy;
  final AppLocalizations l10n;
  final ThemeData theme;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    // Subtle muted surface for the header bar.
    final headerBg = isDark
        ? Colors.white.withValues(alpha: 0.07)
        : Colors.black.withValues(alpha: 0.05);

    return Container(
      decoration: BoxDecoration(
        color: headerBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
      ),
      child: Row(
        children: [
          const SizedBox(width: 12),
          Text(
            language,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontFamily: 'monospace',
              fontWeight: FontWeight.w500,
            ),
          ),
          const Spacer(),
          _CopyButton(copied: copied, onCopy: onCopy, l10n: l10n),
        ],
      ),
    );
  }
}

class _CopyButton extends StatelessWidget {
  const _CopyButton({
    required this.copied,
    required this.onCopy,
    required this.l10n,
  });

  final bool copied;
  final VoidCallback onCopy;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return TextButton.icon(
      style: TextButton.styleFrom(
        foregroundColor: cs.onSurfaceVariant,
        textStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.normal,
        ),
        visualDensity: VisualDensity.compact,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      ),
      onPressed: copied ? null : onCopy,
      icon: Icon(
        copied ? Icons.check_rounded : Icons.content_copy_rounded,
        size: 14,
      ),
      label: Text(copied ? l10n.codeBlockCopied : l10n.codeBlockCopy),
    );
  }
}
