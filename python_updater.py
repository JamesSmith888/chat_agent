import re

def update_build():
    with open('lib/features/chat/presentation/pages/chat_page.dart', 'r') as f:
        content = f.read()

    # The exact existing string.
    old_build = """  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final iconColor = colorScheme.onSurfaceVariant;

    if (widget.isStreaming) return const SizedBox.shrink();

    return Row(
      children: [
        // Action buttons — left side for better accessibility and standard chat UI
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Quick copy button
            IconButton(
              icon: Icon(
                _copied ? Icons.check_rounded : Icons.copy_rounded,
                size: 15,
                color: _copied ? colorScheme.primary : iconColor,
              ),
              tooltip: l10n.chatMessageCopyPlainText,
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.all(4),
              constraints: const BoxConstraints(),
              onPressed: _quickCopy,
            ),
            const SizedBox(width: 2),
            // Regenerate button
            IconButton(
              icon: Icon(Icons.refresh_rounded, size: 15, color: iconColor),
              tooltip: l10n.chatMessageRegenerate,
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.all(4),
              constraints: const BoxConstraints(),
              onPressed: () =>
                  widget.onAssistantSelected(_AssistantMessageAction.regenerate),
            ),
            const SizedBox(width: 2),
            // More (copy markdown, etc.)
            PopupMenuButton<_AssistantMessageAction>(
              tooltip: l10n.chatMessageActions,
              color: colorScheme.surfaceContainerHigh,
              onSelected: widget.onAssistantSelected,
              itemBuilder: (context) => [
                PopupMenuItem<_AssistantMessageAction>(
                  value: _AssistantMessageAction.copyPlainText,
                  child: Text(l10n.chatMessageCopyPlainText),
                ),
                PopupMenuItem<_AssistantMessageAction>(
                  value: _AssistantMessageAction.copyMarkdown,
                  child: Text(l10n.chatMessageCopyMarkdown),
                ),
              ],
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                child: Icon(Icons.more_horiz_rounded, size: 15, color: iconColor),
              ),
            ),
          ],
        ),
        const Spacer(),
        // Token usage badge — right side
        if (widget.usage != null)
          _TokenUsageBadge(
            usage: widget.usage!,
            conversationUsages: widget.conversationUsages,
          ),
      ],
    );
  }"""

    new_build = """  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = theme.colorScheme;
    final iconColor = colorScheme.onSurfaceVariant;

    if (widget.isStreaming) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Action buttons — left side for better accessibility and standard chat UI
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Quick copy button
                IconButton(
                  icon: Icon(
                    _copied ? Icons.check_rounded : Icons.copy_rounded,
                    size: 15,
                    color: _copied ? colorScheme.primary : iconColor,
                  ),
                  tooltip: l10n.chatMessageCopyPlainText,
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.all(4),
                  constraints: const BoxConstraints(),
                  onPressed: _quickCopy,
                ),
                const SizedBox(width: 2),
                // Regenerate button
                IconButton(
                  icon: Icon(Icons.refresh_rounded, size: 15, color: iconColor),
                  tooltip: l10n.chatMessageRegenerate,
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.all(4),
                  constraints: const BoxConstraints(),
                  onPressed: () =>
                      widget.onAssistantSelected(_AssistantMessageAction.regenerate),
                ),
                const SizedBox(width: 2),
                // More (copy markdown, etc.)
                PopupMenuButton<_AssistantMessageAction>(
                  tooltip: l10n.chatMessageActions,
                  color: colorScheme.surfaceContainerHigh,
                  onSelected: widget.onAssistantSelected,
                  itemBuilder: (context) => [
                    PopupMenuItem<_AssistantMessageAction>(
                      value: _AssistantMessageAction.copyPlainText,
                      child: Text(l10n.chatMessageCopyPlainText),
                    ),
                    PopupMenuItem<_AssistantMessageAction>(
                      value: _AssistantMessageAction.copyMarkdown,
                      child: Text(l10n.chatMessageCopyMarkdown),
                    ),
                  ],
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                    child: Icon(Icons.more_horiz_rounded, size: 15, color: iconColor),
                  ),
                ),
              ],
            ),

            // Citations Toggle
            if (widget.citations.isNotEmpty) ...[
              const SizedBox(width: 8),
              InkWell(
                onTap: () => setState(() => _citationsExpanded = !_citationsExpanded),
                borderRadius: BorderRadius.circular(4),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.language_rounded,
                        size: 13,
                        color: colorScheme.primary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '参考来源 (${widget.citations.length})',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ), // Removed underline
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        _citationsExpanded
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        size: 14,
                        color: colorScheme.primary,
                      ),
                    ],
                  ),
                ),
              ),
            ],

            const Spacer(),
            // Token usage badge — right side
            if (widget.usage != null)
              _TokenUsageBadge(
                usage: widget.usage!,
                conversationUsages: widget.conversationUsages,
              ),
          ],
        ),

        // Expanded citations list below the actions
        if (widget.citations.isNotEmpty)
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            alignment: Alignment.topCenter,
            child: !_citationsExpanded
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.only(top: 6, bottom: 4),
                    child: Container(
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: colorScheme.outlineVariant.withOpacity(0.5),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: widget.citations.asMap().entries.map((entry) {
                          final index = entry.key;
                          final src = entry.value;
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (index > 0)
                                Divider(
                                  height: 1,
                                  indent: 12,
                                  endIndent: 12,
                                  color: colorScheme.outlineVariant.withOpacity(0.5),
                                ),
                              InkWell(
                                borderRadius: BorderRadius.circular(4),
                                onTap: () async {
                                  final uri = Uri.tryParse(src.url);
                                  if (uri != null) {
                                    await launchUrl(
                                      uri,
                                      mode: LaunchMode.inAppBrowserView,
                                    );
                                  }
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          top: 2,
                                          right: 8,
                                        ),
                                        child: Text(
                                          '${index + 1}',
                                          style: theme.textTheme.labelSmall?.copyWith(
                                            color: colorScheme.outline,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              src.title,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: theme.textTheme.bodySmall?.copyWith(
                                                color: colorScheme.primary,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                            if (src.snippet.isNotEmpty) ...[
                                              const SizedBox(height: 2),
                                              Text(
                                                src.snippet,
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: theme.textTheme.bodySmall?.copyWith(
                                                  color: colorScheme.onSurfaceVariant,
                                                  height: 1.3,
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                  ),
          ),
      ],
    );
  }"""
    
    if old_build in content:
        content = content.replace(old_build, new_build)
        with open('lib/features/chat/presentation/pages/chat_page.dart', 'w') as f:
            f.write(content)
        print("Updated _MessageActionButtonState.build successfully.")
    else:
        print("Error: Could not find old_build")

update_build()
