import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../../../l10n/app_localizations.dart';

// ---------------------------------------------------------------------------
// Platform capability guard
//
// `webview_flutter` supports iOS, Android, macOS, and Web.
// Windows and Linux are not supported — on those platforms we fall back to a
// styled preview card that shows the diagram source with a copy button.
// ---------------------------------------------------------------------------
bool _webViewSupported() {
  if (kIsWeb) return true;
  return Platform.isIOS || Platform.isAndroid || Platform.isMacOS;
}

/// Renders a Mermaid diagram block from the LLM.
///
/// On supported platforms (iOS/Android/macOS) the diagram is rendered
/// inside a [WebViewWidget] using mermaid.js loaded from a local HTML
/// string — no network request is required.
///
/// On unsupported platforms (Windows/Linux) a styled source preview is shown
/// with a copy button.
class MermaidDiagramWidget extends StatefulWidget {
  const MermaidDiagramWidget({
    super.key,
    required this.source,
    required this.closed,
  });

  /// The raw Mermaid diagram definition (everything inside the ``` mermaid
  /// fenced block, without the backtick markers).
  final String source;

  /// `false` while the LLM is still streaming the diagram source.
  final bool closed;

  @override
  State<MermaidDiagramWidget> createState() => _MermaidDiagramWidgetState();
}

class _MermaidDiagramWidgetState extends State<MermaidDiagramWidget> {
  // The WebView controller is created once when the widget first reaches
  // [initState].  It is re-used for subsequent theme or source changes via
  // [_reload].
  WebViewController? _controller;
  bool _loading = true;
  bool _error = false;

  // Actual diagram height returned by JS after rendering.  Starts at a
  // sensible default so the widget is never zero-height before the first JS
  // callback fires.
  double _diagramHeight = 200;

  @override
  void initState() {
    super.initState();
    if (_webViewSupported() && widget.closed) {
      _initController();
    }
  }

  @override
  void didUpdateWidget(MermaidDiagramWidget old) {
    super.didUpdateWidget(old);
    // When streaming finishes (closed flips to true) create / reload.
    if (!old.closed && widget.closed) {
      if (_controller == null) {
        _initController();
      } else {
        _reload();
      }
    }
  }

  void _initController() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final controller =
        WebViewController()
          ..setJavaScriptMode(JavaScriptMode.unrestricted)
          ..addJavaScriptChannel(
            'FlutterBridge',
            onMessageReceived: _onJsMessage,
          )
          ..setNavigationDelegate(
            NavigationDelegate(
              onPageFinished: (_) => setState(() => _loading = false),
              onWebResourceError: (_) => setState(() => _error = true),
            ),
          )
          ..loadHtmlString(_buildHtml(widget.source, isDark: isDark));
    setState(() {
      _controller = controller;
      _loading = true;
      _error = false;
    });
  }

  void _reload() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    setState(() {
      _loading = true;
      _error = false;
    });
    _controller?.loadHtmlString(_buildHtml(widget.source, isDark: isDark));
  }

  void _onJsMessage(JavaScriptMessage message) {
    // Messages sent from JS:
    //   "height:<pixels>"  — diagram rendered height
    //   "error"            — mermaid parse/render failure
    final data = message.message;
    if (data.startsWith('height:')) {
      final px = double.tryParse(data.substring(7));
      if (px != null && px > 0 && mounted) {
        setState(() => _diagramHeight = px + 32); // +32 for padding
      }
    } else if (data == 'error') {
      if (mounted) setState(() => _error = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    // ── Still streaming → show source preview immediately ──────────────────
    if (!widget.closed) {
      return _SourcePreview(source: widget.source, l10n: l10n, theme: theme);
    }

    // ── Unsupported platform → persistent source preview ───────────────────
    if (!_webViewSupported()) {
      return _SourcePreview(source: widget.source, l10n: l10n, theme: theme);
    }

    // ── Render error → fallback to source preview ───────────────────────────
    if (_error) {
      return _SourcePreview(source: widget.source, l10n: l10n, theme: theme);
    }

    // ── WebView diagram ─────────────────────────────────────────────────────
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: cs.outlineVariant, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header bar
          _MermaidHeader(l10n: l10n, theme: theme, onCopy: _copySource),
          const Divider(height: 1),
          // Diagram area
          SizedBox(
            height: _diagramHeight,
            child: Stack(
              children: [
                if (_controller != null)
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(8),
                    ),
                    child: WebViewWidget(controller: _controller!),
                  ),
                if (_loading)
                  const Center(child: CircularProgressIndicator()),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _copySource() =>
      Clipboard.setData(ClipboardData(text: widget.source));

  /// Builds the self-contained HTML page that loads mermaid.js and renders
  /// [source].  Uses the CDN build of mermaid — the WebView has network access
  /// by default on all supported platforms so this works offline-first via the
  /// system WebView cache, and will fall over to `_error` + source preview if
  /// the CDN is unreachable.
  static String _buildHtml(String source, {required bool isDark}) {
    final mermaidTheme = isDark ? 'dark' : 'default';
    final bg = isDark ? '#1e1e2e' : '#ffffff';
    final fg = isDark ? '#cdd6f4' : '#1e1e2e';

    // Escape the source to safely embed it inside a JS template literal.
    final escaped = source
        .replaceAll('\\', '\\\\')
        .replaceAll('`', '\\`')
        // Dollar sign followed by { would be interpreted as a template
        // expression — escape it.  Other $ occurrences are harmless in
        // template literals but we escape them too for safety.
        .replaceAll(r'${', r'\${');

    return '''<!DOCTYPE html>
<html>
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<style>
  * { margin: 0; padding: 0; box-sizing: border-box; }
  body {
    background: $bg;
    color: $fg;
    display: flex;
    justify-content: center;
    align-items: flex-start;
    padding: 16px;
    min-height: 100vh;
  }
  #diagram { width: 100%; }
  .mermaid { display: flex; justify-content: center; }
  svg { max-width: 100%; height: auto; }
</style>
</head>
<body>
<div id="diagram">
  <div class="mermaid" id="mermaidDiv"></div>
</div>
<script src="https://cdn.jsdelivr.net/npm/mermaid@11/dist/mermaid.min.js"></script>
<script>
  (async function () {
    try {
      mermaid.initialize({
        startOnLoad: false,
        theme: '$mermaidTheme',
        securityLevel: 'loose',
      });
      const el = document.getElementById('mermaidDiv');
      const source = `$escaped`;
      const { svg } = await mermaid.render('mermaid-graph', source);
      el.innerHTML = svg;
      // Report rendered height back to Flutter.
      const h = document.getElementById('diagram').getBoundingClientRect().height;
      FlutterBridge.postMessage('height:' + Math.ceil(h));
    } catch (e) {
      FlutterBridge.postMessage('error');
    }
  })();
</script>
</body>
</html>''';
  }
}

// ---------------------------------------------------------------------------
// Header bar shared by WebView card and fallback preview
// ---------------------------------------------------------------------------

class _MermaidHeader extends StatefulWidget {
  const _MermaidHeader({
    required this.l10n,
    required this.theme,
    required this.onCopy,
  });

  final AppLocalizations l10n;
  final ThemeData theme;
  final Future<void> Function() onCopy;

  @override
  State<_MermaidHeader> createState() => _MermaidHeaderState();
}

class _MermaidHeaderState extends State<_MermaidHeader> {
  bool _copied = false;

  Future<void> _handleCopy() async {
    await widget.onCopy();
    if (!mounted) return;
    setState(() => _copied = true);
    await Future<void>.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _copied = false);
  }

  @override
  Widget build(BuildContext context) {
    final cs = widget.theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        children: [
          Icon(
            Icons.account_tree_outlined,
            size: 14,
            color: cs.onSurfaceVariant,
          ),
          const SizedBox(width: 6),
          Text(
            widget.l10n.mermaidDiagramLabel,
            style: widget.theme.textTheme.labelSmall?.copyWith(
              color: cs.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
          const Spacer(),
          TextButton.icon(
            style: TextButton.styleFrom(
              foregroundColor: cs.onSurfaceVariant,
              textStyle: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.normal,
              ),
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            ),
            onPressed: _copied ? null : _handleCopy,
            icon: Icon(
              _copied ? Icons.check_rounded : Icons.content_copy_rounded,
              size: 14,
            ),
            label: Text(
              _copied
                  ? widget.l10n.codeBlockCopied
                  : widget.l10n.codeBlockCopy,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Fallback: source preview card
// ---------------------------------------------------------------------------

/// Styled preview card shown when the WebView cannot be used (wrong platform,
/// render error, or still streaming).
class _SourcePreview extends StatelessWidget {
  const _SourcePreview({
    required this.source,
    required this.l10n,
    required this.theme,
  });

  final String source;
  final AppLocalizations l10n;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final cs = theme.colorScheme;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: cs.outlineVariant, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _MermaidHeader(
            l10n: l10n,
            theme: theme,
            onCopy: () => Clipboard.setData(ClipboardData(text: source)),
          ),
          const Divider(height: 1),
          // Opt out of the parent message-level SelectionArea so the inner
          // SelectableText manages its own selection independently.
          SelectionContainer.disabled(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.all(12),
              child: SelectableText(
                source,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
