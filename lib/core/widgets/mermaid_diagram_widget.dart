import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../l10n/app_localizations.dart';

bool _webViewSupported() {
  if (kIsWeb) return true;
  return Platform.isIOS || Platform.isAndroid || Platform.isMacOS;
}

/// Renders a Mermaid diagram block from Markdown.
class MermaidDiagramWidget extends StatefulWidget {
  const MermaidDiagramWidget({
    super.key,
    required this.source,
    required this.closed,
  });

  /// The raw Mermaid diagram definition without fenced block markers.
  final String source;

  /// `false` while the LLM is still streaming the diagram source.
  final bool closed;

  @override
  State<MermaidDiagramWidget> createState() => _MermaidDiagramWidgetState();
}

class _MermaidDiagramWidgetState extends State<MermaidDiagramWidget> {
  WebViewController? _controller;
  bool _loading = true;
  bool _error = false;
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
    final controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel('FlutterBridge', onMessageReceived: _onJsMessage)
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
    final data = message.message;
    if (data.startsWith('height:')) {
      final px = double.tryParse(data.substring(7));
      if (px != null && px > 0 && mounted) {
        setState(() => _diagramHeight = px + 32);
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

    if (!widget.closed || !_webViewSupported() || _error) {
      return _SourcePreview(source: widget.source, l10n: l10n, theme: theme);
    }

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
          _MermaidHeader(l10n: l10n, theme: theme, onCopy: _copySource),
          const Divider(height: 1),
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
                if (_loading) const Center(child: CircularProgressIndicator()),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _copySource() =>
      Clipboard.setData(ClipboardData(text: widget.source));

  static String _buildHtml(String source, {required bool isDark}) {
    final mermaidTheme = isDark ? 'dark' : 'default';
    final bg = isDark ? '#1e1e2e' : '#ffffff';
    final fg = isDark ? '#cdd6f4' : '#1e1e2e';
    final escaped = source
        .replaceAll('\\', '\\\\')
        .replaceAll('`', '\\`')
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
              _copied ? widget.l10n.codeBlockCopied : widget.l10n.codeBlockCopy,
            ),
          ),
        ],
      ),
    );
  }
}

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
