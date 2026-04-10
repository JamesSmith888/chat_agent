import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../chat/data/conversation_repository.dart';
import '../../../../core/responsive/responsive_center.dart';

/// Provider that reads the current custom system prompt from SharedPreferences.
final systemPromptProvider = Provider<String>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return prefs.getString(AppConstants.customSystemPromptKey) ?? '';
});

/// Full-screen page for editing the user's custom system prompt.
class SystemPromptPage extends ConsumerStatefulWidget {
  const SystemPromptPage({super.key});

  @override
  ConsumerState<SystemPromptPage> createState() => _SystemPromptPageState();
}

class _SystemPromptPageState extends ConsumerState<SystemPromptPage> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    final current = ref.read(systemPromptProvider);
    _controller = TextEditingController(text: current);
    _controller.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save(AppLocalizations l10n) async {
    final text = _controller.text.trim();
    final prefs = ref.read(sharedPreferencesProvider);
    if (text.isEmpty) {
      await prefs.remove(AppConstants.customSystemPromptKey);
    } else {
      await prefs.setString(AppConstants.customSystemPromptKey, text);
    }
    // Invalidate the provider so other widgets see the updated value.
    ref.invalidate(systemPromptProvider);
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.systemPromptSaved)));
      context.pop();
    }
  }

  Future<void> _clear(AppLocalizations l10n) async {
    _controller.clear();
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.remove(AppConstants.customSystemPromptKey);
    ref.invalidate(systemPromptProvider);
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.systemPromptCleared)));
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final charCount = _controller.text.length;
    final maxLen = AppConstants.systemPromptMaxLength;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => context.pop(),
        ),
        title: Text(l10n.systemPromptPageTitle),
        actions: [
          TextButton(
            onPressed: charCount > maxLen ? null : () => _save(l10n),
            child: Text(
              l10n.systemPromptSave,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: charCount > maxLen
                    ? colorScheme.onSurface.withValues(alpha: 0.38)
                    : colorScheme.primary,
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ResponsiveCenter(
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Description banner
          Container(
            color: colorScheme.surfaceContainerLow,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Text(
              l10n.systemPromptHelpContent,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const Divider(height: 1),

          // Text input area
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                controller: _controller,
                maxLength: null,
                maxLines: null,
                expands: true,
                textAlignVertical: TextAlignVertical.top,
                decoration: InputDecoration(
                  hintText: l10n.systemPromptHint,
                  hintStyle: TextStyle(
                    color: colorScheme.onSurface.withValues(alpha: 0.38),
                  ),
                  border: InputBorder.none,
                  counterText: '',
                ),
                style: theme.textTheme.bodyMedium,
              ),
            ),
          ),

          // Footer: character count + clear button
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Row(
              children: [
                Text(
                  l10n.systemPromptCharCount(charCount, maxLen),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: charCount > maxLen
                        ? colorScheme.error
                        : colorScheme.onSurfaceVariant,
                  ),
                ),
                const Spacer(),
                if (_controller.text.isNotEmpty)
                  TextButton.icon(
                    onPressed: () => _clear(l10n),
                    icon: const Icon(Icons.delete_outline_rounded, size: 18),
                    label: Text(l10n.systemPromptClear),
                    style: TextButton.styleFrom(
                      foregroundColor: colorScheme.error,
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
