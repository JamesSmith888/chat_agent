import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/notifications/app_notifier.dart';
import '../../../../l10n/app_localizations.dart';
import '../../data/preference_repository.dart';

/// Loads the user's persisted ``approval_mode`` from
/// ``ai-chat-service``.  ``null`` (or any unrecognised value) means
/// "fall back to the env-level default" — UI maps this to ``manual``.
final approvalModeProvider = FutureProvider<String>((ref) async {
  final repo = ref.watch(preferenceRepositoryProvider);
  final value = await repo.get(AppConstants.prefKeyApprovalMode);
  if (value == 'manual' || value == 'conservative' || value == 'permissive') {
    return value!;
  }
  return 'manual';
});

class ApprovalSettingsPage extends ConsumerStatefulWidget {
  const ApprovalSettingsPage({super.key});

  @override
  ConsumerState<ApprovalSettingsPage> createState() =>
      _ApprovalSettingsPageState();
}

class _ApprovalSettingsPageState extends ConsumerState<ApprovalSettingsPage> {
  bool _saving = false;

  Future<void> _select(String mode) async {
    if (_saving) return;
    setState(() => _saving = true);
    final l10n = AppLocalizations.of(context)!;
    try {
      final repo = ref.read(preferenceRepositoryProvider);
      await repo.set(AppConstants.prefKeyApprovalMode, mode);
      ref.invalidate(approvalModeProvider);
      if (!mounted) return;

      // Invalidate Python agent's in-memory preference cache so the new
      // approval mode takes effect on the very next chat turn.
      final agentRefreshed = await repo.invalidateAgentPreferenceCache();
      if (!mounted) return;
      if (agentRefreshed) {
        ref.notify.success(l10n.approvalModeUpdated);
      } else {
        ref.notify.warning(l10n.approvalModeUpdatedAgentCacheFailed);
      }
    } catch (e) {
      if (!mounted) return;
      ref.notify.error(l10n.approvalModeSaveFailed(e.toString()));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showHelp(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.approvalSettingsHelpTitle),
        content: Text(l10n.approvalSettingsHelpContent),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(MaterialLocalizations.of(context).okButtonLabel),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final modeAsync = ref.watch(approvalModeProvider);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
        title: Text(l10n.approvalSettingsTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.help_outline_rounded),
            onPressed: () => _showHelp(context),
          ),
        ],
      ),
      body: modeAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('$e', style: TextStyle(color: colorScheme.error)),
          ),
        ),
        data: (current) => ListView(
          children: [
            const SizedBox(height: 8),
            _ModeTile(
              groupValue: current,
              value: 'manual',
              icon: Icons.front_hand_outlined,
              title: l10n.approvalModeManualTitle,
              subtitle: l10n.approvalModeManualSubtitle,
              onChanged: _saving ? null : _select,
            ),
            _ModeTile(
              groupValue: current,
              value: 'conservative',
              icon: Icons.shield_outlined,
              title: l10n.approvalModeConservativeTitle,
              subtitle: l10n.approvalModeConservativeSubtitle,
              onChanged: _saving ? null : _select,
            ),
            _ModeTile(
              groupValue: current,
              value: 'permissive',
              icon: Icons.bolt_outlined,
              title: l10n.approvalModePermissiveTitle,
              subtitle: l10n.approvalModePermissiveSubtitle,
              onChanged: _saving ? null : _select,
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeTile extends StatelessWidget {
  const _ModeTile({
    required this.groupValue,
    required this.value,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onChanged,
  });

  final String groupValue;
  final String value;
  final IconData icon;
  final String title;
  final String subtitle;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final selected = groupValue == value;
    return RadioListTile<String>(
      value: value,
      groupValue: groupValue,
      onChanged: onChanged == null ? null : (v) => onChanged!(v!),
      secondary: Icon(
        icon,
        color: selected ? colorScheme.primary : null,
      ),
      title: Text(title),
      subtitle: Text(subtitle),
    );
  }
}
