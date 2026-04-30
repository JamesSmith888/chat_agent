import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../l10n/app_localizations.dart';
import '../../chat/presentation/chat_notifier.dart';
import 'workspace_notifier.dart';

/// Bottom sheet that lets the user pick (or clear) the active workspace
/// for the current conversation.
///
/// The caller is responsible for invoking this from a context that already
/// has a [Scaffold] ancestor.  The sheet itself is read-only — actual binding
/// is forwarded to [ChatNotifier.bindWorkspaceToConversation], which handles
/// persistence and DesktopToolExecutor root-path propagation.
Future<void> showWorkspacePicker(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => const _WorkspacePickerSheet(),
  );
}

class _WorkspacePickerSheet extends ConsumerWidget {
  const _WorkspacePickerSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final wsState = ref.watch(workspaceNotifierProvider);
    final activeId = ref.watch(
      chatProvider.select((s) => s.activeWorkspaceId),
    );

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.workspacePickerTitle,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  TextButton.icon(
                    icon: const Icon(Icons.add_rounded),
                    label: Text(l10n.workspaceCreate),
                    onPressed: () {
                      Navigator.of(context).pop();
                      context.push(AppConstants.workspaceFormPath);
                    },
                  ),
                ],
              ),
            ),
            if (activeId != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text(
                  l10n.workspacePickerSwitchWarning,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.5,
              ),
              child: ListView(
                shrinkWrap: true,
                children: [
                  RadioListTile<String?>(
                    value: null,
                    groupValue: activeId,
                    title: Text(l10n.workspacePickerNone),
                    onChanged: (_) async {
                      Navigator.of(context).pop();
                      await ref
                          .read(chatProvider.notifier)
                          .bindWorkspaceToConversation(null);
                    },
                  ),
                  ...wsState.workspaces.map(
                    (w) => RadioListTile<String?>(
                      value: w.id,
                      groupValue: activeId,
                      title: Text(w.name),
                      subtitle: w.description.isEmpty
                          ? null
                          : Text(
                              w.description,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                      onChanged: (_) async {
                        Navigator.of(context).pop();
                        await ref
                            .read(chatProvider.notifier)
                            .bindWorkspaceToConversation(w.id);
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
