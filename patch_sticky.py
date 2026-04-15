import re

with open('lib/features/chat/presentation/pages/chat_page.dart', 'r') as f:
    text = f.read()

# For _StickyPlanBarState
sticky_match = re.search(r'class _StickyPlanBarState extends State<_StickyPlanBar> \{', text)
if sticky_match:
    idx = sticky_match.end()
    is_desktop_def = "\n  final _isDesktop = kIsWeb || Platform.isMacOS || Platform.isWindows || Platform.isLinux;\n"
    text = text[:idx] + is_desktop_def + text[idx:]

with open('lib/features/chat/presentation/pages/chat_page.dart', 'w') as f:
    f.write(text)
