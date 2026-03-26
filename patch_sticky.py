import re

with open('lib/features/chat/presentation/pages/chat_page.dart', 'r') as f:
    content = f.read()

# 3. Update StickyPlanBar
old_sticky = """                          Text(
                            '执行计划 ($doneCount/$total)',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: cs.onSurface,
                              fontWeight: FontWeight.w600,
                              decoration: TextDecoration.underline,
                              decorationColor: cs.onSurface.withValues(alpha: 0.4),
                            ),
                          ),"""

new_sticky = """                          Text(
                            '执行计划 ($doneCount/$total)',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: cs.onSurface,
                              fontWeight: FontWeight.w600,
                            ),
                          ),"""

content = content.replace(old_sticky, new_sticky)

# Remove the old _CitationsPanel completely
old_citations_panel_regex = r'// ---------------------------------------------------------------------------\n// Citations (Web Search Results)\n// ---------------------------------------------------------------------------\n\n/// Collapsible "参考来源" panel displayed below an assistant message that\n/// performed a web search\.  Each citation opens in an in-app browser\.\nclass _CitationsPanel extends StatefulWidget \{[^\}]+\}\n\nclass _CitationsPanelState extends State<_CitationsPanel> \{.*?(?=\n// ---------------------------------------------------------------------------\n// Message Action Button)'

content = re.sub(r'/// Collapsible "参考来源" panel displayed below an assistant message that.*?class _CitationsPanel extends StatefulWidget \{.*?class _CitationsPanelState extends State<_CitationsPanel> \{.*?Widget build\(BuildContext context\) \{.*?          \),\n      \],\n    \);\n  \}\n\}\n\n', '', content, flags=re.DOTALL)

with open('lib/features/chat/presentation/pages/chat_page.dart', 'w') as f:
    f.write(content)
print("Updated sticky plan bar.")
