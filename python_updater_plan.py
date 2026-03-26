import re

def update_sticky_plan():
    with open('lib/features/chat/presentation/pages/chat_page.dart', 'r') as f:
        content = f.read()

    pattern = r'class _StickyPlanBarState extends State<_StickyPlanBar> \{[\s\S]*?(?=// ---------------------------------------------------------------------------\n// Plan progress panel)'
    
    new_implementation = """class _StickyPlanBarState extends State<_StickyPlanBar> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    if (widget.steps.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final doneCount = widget.steps
        .where((s) => s.status == PlanStepStatus.done)
        .length;
    final total = widget.steps.length;

    return Padding(
      padding: const EdgeInsets.only(left: 12, right: 12, bottom: 12),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              decoration: BoxDecoration(
                color: cs.surfaceContainerHigh.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: cs.outlineVariant.withValues(alpha: 0.4),
                  width: 0.5,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  InkWell(
                    onTap: () => setState(() => _expanded = !_expanded),
                    borderRadius: BorderRadius.circular(16),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.account_tree_rounded,
                            size: 14,
                            color: cs.primary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '执行计划 ($doneCount/$total)',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: cs.onSurface,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            _expanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                            size: 14,
                            color: cs.onSurfaceVariant,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (widget.showResumeAction && !_expanded) ...[
                    Container(
                      width: 1,
                      height: 12,
                      color: cs.outlineVariant.withValues(alpha: 0.5),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                    ),
                    InkWell(
                      onTap: widget.onResume,
                      borderRadius: BorderRadius.circular(16),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                        child: Text(
                          widget.l10n.chatResumePlan,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: cs.tertiary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                  Container(
                    width: 1,
                    height: 12,
                    color: cs.outlineVariant.withValues(alpha: 0.5),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                  ),
                  InkWell(
                    onTap: widget.onDismiss,
                    borderRadius: BorderRadius.circular(16),
                    child: Padding(
                      padding: const EdgeInsets.only(left: 6, right: 10, top: 6, bottom: 6),
                      child: Icon(
                        Icons.close_rounded,
                        size: 14,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
              alignment: Alignment.bottomLeft,
              child: _expanded
                  ? Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Container(
                        decoration: BoxDecoration(
                          color: cs.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: cs.outlineVariant.withValues(alpha: 0.5),
                          ),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (widget.showResumeAction) ...[
                              Row(
                                children: [
                                  const Spacer(),
                                  GestureDetector(
                                    onTap: widget.onResume,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: cs.tertiaryContainer,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        widget.l10n.chatResumePlan,
                                        style: theme.textTheme.labelSmall?.copyWith(
                                          color: cs.onTertiaryContainer,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                            ],
                            ...widget.steps.asMap().entries.map((e) {
                              return _PlanStepRow(
                                step: e.value,
                                index: e.key,
                                isLast: e.key == widget.steps.length - 1,
                                theme: theme,
                                colorScheme: cs,
                              );
                            }).toList(),
                          ],
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}\n\n"""

    new_content = re.sub(pattern, new_implementation, content)

    if content != new_content:
        with open('lib/features/chat/presentation/pages/chat_page.dart', 'w') as f:
            f.write(new_content)
        print("Patched StickyPlanBarState")
    else:
        print("Failed to patch StickyPlanBarState")

update_sticky_plan()
