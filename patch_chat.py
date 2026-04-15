import re

with open('lib/features/chat/presentation/pages/chat_page.dart', 'r') as f:
    text = f.read()

# Add isDesktop
is_desktop_def = "final _isDesktop = kIsWeb || Platform.isMacOS || Platform.isWindows || Platform.isLinux;\n"

# For _ThinkingBubbleState
thinking_match = re.search(r'class _ThinkingBubbleState extends State<_ThinkingBubble> \{', text)
if thinking_match:
    idx = thinking_match.end()
    text = text[:idx] + "\n  " + is_desktop_def + text[idx:]

text = text.replace(
    """          InkWell(
            borderRadius: _expanded""",
    """          InkWell(
            splashFactory: _isDesktop ? NoSplash.splashFactory : null,
            highlightColor: _isDesktop ? Colors.transparent : null,
            borderRadius: _expanded"""
)

text = text.replace(
    """                  InkWell(
                    onTap: () => setState(() => _expanded = !_expanded),
                    borderRadius: BorderRadius.circular(16),""",
    """                  InkWell(
                    splashFactory: _isDesktop ? NoSplash.splashFactory : null,
                    highlightColor: _isDesktop ? Colors.transparent : null,
                    onTap: () => setState(() => _expanded = !_expanded),
                    borderRadius: BorderRadius.circular(16),"""
)

# For _ToolCallCardState
tool_match = re.search(r'class _ToolCallCardState extends State<_ToolCallCard> \{', text)
if tool_match:
    idx = tool_match.end()
    text = text[:idx] + "\n  " + is_desktop_def + text[idx:]

text = text.replace(
    """        child: InkWell(
          onTap: () => setState(() => _expanded = !_expanded),
          borderRadius: BorderRadius.circular(12),""",
    """        child: InkWell(
          splashFactory: _isDesktop ? NoSplash.splashFactory : null,
          highlightColor: _isDesktop ? Colors.transparent : null,
          onTap: () => setState(() => _expanded = !_expanded),
          borderRadius: BorderRadius.circular(12),"""
)

with open('lib/features/chat/presentation/pages/chat_page.dart', 'w') as f:
    f.write(text)
