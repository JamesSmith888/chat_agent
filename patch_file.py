import re

with open('lib/features/chat/presentation/pages/chat_page.dart', 'r') as f:
    content = f.read()

# 1. Update _MessageBubble
old_bubble = """                  if (widget.message.citations.isNotEmpty)
                    _CitationsPanel(citations: widget.message.citations),
                  if (widget.message.activatedSkills.isNotEmpty)
                    _ActivatedSkillsRow(skills: widget.message.activatedSkills),
                  const SizedBox(height: 4),
                  _MessageActionButton(
                    isStreaming: widget.message.isStreaming,
                    onAssistantSelected: (action) =>
                        widget.onAssistantAction(widget.message, action),
                    usage: widget.usage,
                    conversationUsages: widget.conversationUsages,
                  ),
                ],
              ),"""

new_bubble = """                  if (widget.message.activatedSkills.isNotEmpty)
                    _ActivatedSkillsRow(skills: widget.message.activatedSkills),
                  const SizedBox(height: 4),
                  _MessageActionButton(
                    isStreaming: widget.message.isStreaming,
                    onAssistantSelected: (action) =>
                        widget.onAssistantAction(widget.message, action),
                    usage: widget.usage,
                    conversationUsages: widget.conversationUsages,
                    citations: widget.message.citations,
                  ),
                ],
              ),"""

content = content.replace(old_bubble, new_bubble)

# 2. Update _MessageActionButton signature
old_action_sig = """class _MessageActionButton extends StatefulWidget {
  const _MessageActionButton({
    required this.isStreaming,
    required this.onAssistantSelected,
    this.usage,
    this.conversationUsages,
  });

  final bool isStreaming;
  final ValueChanged<_AssistantMessageAction> onAssistantSelected;
  final UsageInfo? usage;
  final List<UsageInfo>? conversationUsages;

  @override
  State<_MessageActionButton> createState() => _MessageActionButtonState();
}

class _MessageActionButtonState extends State<_MessageActionButton> {
  bool _copied = false;"""

new_action_sig = """class _MessageActionButton extends StatefulWidget {
  const _MessageActionButton({
    required this.isStreaming,
    required this.onAssistantSelected,
    this.usage,
    this.conversationUsages,
    this.citations = const [],
  });

  final bool isStreaming;
  final ValueChanged<_AssistantMessageAction> onAssistantSelected;
  final UsageInfo? usage;
  final List<UsageInfo>? conversationUsages;
  final List<CitationItem> citations;

  @override
  State<_MessageActionButton> createState() => _MessageActionButtonState();
}

class _MessageActionButtonState extends State<_MessageActionButton> {
  bool _copied = false;
  bool _citationsExpanded = false;"""

content = content.replace(old_action_sig, new_action_sig)

with open('lib/features/chat/presentation/pages/chat_page.dart', 'w') as f:
    f.write(content)
print("Updated basic signatures.")
