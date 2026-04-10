import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/app_localizations.dart';
import '../../domain/user_subscription.dart';
import '../subscription_notifier.dart';
import '../../../../core/responsive/responsive_center.dart';

/// Subscription management page — CRUD for scheduled content push tasks.
class SubscriptionPage extends ConsumerStatefulWidget {
  const SubscriptionPage({super.key});

  @override
  ConsumerState<SubscriptionPage> createState() => _SubscriptionPageState();
}

class _SubscriptionPageState extends ConsumerState<SubscriptionPage> {
  @override
  void initState() {
    super.initState();
    // Refresh data each time the page is opened.
    Future.microtask(
      () => ref.read(subscriptionNotifierProvider.notifier).load(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(subscriptionNotifierProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.subscriptionsTitle)),
      body: ResponsiveCenter(
        child: switch (state) {
          SubscriptionLoading() => const Center(
            child: CircularProgressIndicator(),
          ),
          SubscriptionError(:final message) => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(message),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () =>
                      ref.read(subscriptionNotifierProvider.notifier).load(),
                  child: Text(l10n.retry),
                ),
              ],
            ),
          ),
          SubscriptionLoaded(:final subscriptions) =>
            subscriptions.isEmpty
                ? _EmptyView(l10n: l10n)
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: subscriptions.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) =>
                        _SubscriptionCard(sub: subscriptions[index]),
                  ),
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showCreateSheet(context, l10n),
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showCreateSheet(BuildContext context, AppLocalizations l10n) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => _CreateSubscriptionSheet(ref: ref, l10n: l10n),
    );
  }
}

class _EmptyView extends StatelessWidget {
  const _EmptyView({required this.l10n});
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.notifications_none_outlined,
            size: 64,
            color: Theme.of(context).colorScheme.outline,
          ),
          const SizedBox(height: 16),
          Text(
            l10n.subscriptionsEmpty,
            style: Theme.of(context).textTheme.bodyLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            l10n.subscriptionsEmptyHint,
            style: Theme.of(context).textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _SubscriptionCard extends ConsumerWidget {
  const _SubscriptionCard({required this.sub});
  final UserSubscription sub;

  String _frequencyLabel(AppLocalizations l10n) {
    if (sub.frequency == 'WEEKLY') {
      const days = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
      final dayStr = sub.dayOfWeek != null
          ? days[sub.dayOfWeek!.clamp(0, 6)]
          : '';
      return '每周$dayStr';
    }
    return '每天';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final notifier = ref.read(subscriptionNotifierProvider.notifier);

    return ListTile(
      onTap: () => _showEditSheet(context, ref, l10n),
      title: Text(sub.name),
      subtitle: Text(
        '${_frequencyLabel(l10n)} · ${sub.hourUtc.toString().padLeft(2, '0')}:${sub.minuteUtc.toString().padLeft(2, '0')} UTC',
        style: Theme.of(context).textTheme.bodySmall,
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Switch(
            value: sub.enabled,
            onChanged: (newVal) => notifier.toggle(sub.id, newVal),
          ),
          PopupMenuButton<String>(
            onSelected: (action) async {
              if (action == 'delete') {
                final confirmed = await _confirmDelete(context, l10n);
                if (confirmed == true) await notifier.delete(sub.id);
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'delete',
                child: Text(
                  l10n.delete,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showEditSheet(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _EditSubscriptionSheet(sub: sub, ref: ref, l10n: l10n),
    );
  }

  Future<bool?> _confirmDelete(BuildContext context, AppLocalizations l10n) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.deleteSubscriptionTitle),
        content: Text(l10n.deleteSubscriptionContent(sub.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              l10n.delete,
              style: TextStyle(color: Theme.of(ctx).colorScheme.error),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Create subscription bottom sheet ────────────────────────────────────────

class _CreateSubscriptionSheet extends StatefulWidget {
  const _CreateSubscriptionSheet({required this.ref, required this.l10n});
  final WidgetRef ref;
  final AppLocalizations l10n;

  @override
  State<_CreateSubscriptionSheet> createState() =>
      _CreateSubscriptionSheetState();
}

class _CreateSubscriptionSheetState extends State<_CreateSubscriptionSheet> {
  final _nameCtrl = TextEditingController();
  final _promptCtrl = TextEditingController();
  String _frequency = 'DAILY';
  int _hourLocal = 8;
  int _minuteLocal = 0;
  int? _dayOfWeek;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _promptCtrl.dispose();
    super.dispose();
  }

  int get _utcOffsetHours => DateTime.now().timeZoneOffset.inHours;

  int get _hourUtc => (_hourLocal - _utcOffsetHours) % 24;

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    final prompt = _promptCtrl.text.trim();
    if (name.isEmpty || prompt.isEmpty) {
      setState(() => _error = widget.l10n.requiredField);
      return;
    }
    if (_frequency == 'WEEKLY' && _dayOfWeek == null) {
      setState(() => _error = widget.l10n.selectDayOfWeek);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.ref
          .read(subscriptionNotifierProvider.notifier)
          .create(
            name: name,
            prompt: prompt,
            frequency: _frequency,
            hourUtc: _hourUtc,
            minuteUtc: _minuteLocal,
            dayOfWeek: _frequency == 'WEEKLY' ? _dayOfWeek : null,
            utcOffsetHours: _utcOffsetHours,
          );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      setState(() {
        _saving = false;
        _error = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    final theme = Theme.of(context);
    final offset = _utcOffsetHours;
    final sign = offset >= 0 ? '+' : '';

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.newSubscription, style: theme.textTheme.titleLarge),
            const SizedBox(height: 16),
            TextField(
              controller: _nameCtrl,
              decoration: InputDecoration(labelText: l10n.subscriptionName),
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _promptCtrl,
              decoration: InputDecoration(labelText: l10n.subscriptionPrompt),
              maxLines: 3,
              textInputAction: TextInputAction.done,
            ),
            const SizedBox(height: 16),
            // Frequency selector
            SegmentedButton<String>(
              segments: [
                ButtonSegment(value: 'DAILY', label: Text(l10n.daily)),
                ButtonSegment(value: 'WEEKLY', label: Text(l10n.weekly)),
              ],
              selected: {_frequency},
              onSelectionChanged: (v) => setState(() => _frequency = v.first),
            ),
            const SizedBox(height: 12),
            // Day of week (weekly only)
            if (_frequency == 'WEEKLY') ...[
              DropdownButtonFormField<int>(
                decoration: InputDecoration(labelText: l10n.dayOfWeek),
                value: _dayOfWeek,
                items: [
                  for (int i = 0; i < 7; i++)
                    DropdownMenuItem(
                      value: i,
                      child: Text(
                        ['周一', '周二', '周三', '周四', '周五', '周六', '周日'][i],
                      ),
                    ),
                ],
                onChanged: (v) => setState(() => _dayOfWeek = v),
              ),
              const SizedBox(height: 12),
            ],
            // Delivery time
            Text(
              '${l10n.deliveryTime} (UTC$sign$offset)',
              style: theme.textTheme.bodyMedium,
            ),
            Row(
              children: [
                Expanded(
                  child: Slider(
                    value: _hourLocal.toDouble(),
                    min: 0,
                    max: 23,
                    divisions: 23,
                    label: '${_hourLocal.toString().padLeft(2, "0")}:00',
                    onChanged: (v) => setState(() => _hourLocal = v.round()),
                  ),
                ),
                Text(
                  '${_hourLocal.toString().padLeft(2, "0")}:${_minuteLocal.toString().padLeft(2, "0")}',
                  style: theme.textTheme.bodyLarge,
                ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(l10n.save),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Edit subscription bottom sheet ──────────────────────────────────────────

class _EditSubscriptionSheet extends StatefulWidget {
  const _EditSubscriptionSheet({
    required this.sub,
    required this.ref,
    required this.l10n,
  });
  final UserSubscription sub;
  final WidgetRef ref;
  final AppLocalizations l10n;

  @override
  State<_EditSubscriptionSheet> createState() => _EditSubscriptionSheetState();
}

class _EditSubscriptionSheetState extends State<_EditSubscriptionSheet> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _promptCtrl;
  late String _frequency;
  late int _hourLocal;
  late int _minuteLocal;
  int? _dayOfWeek;
  bool _saving = false;
  String? _error;

  int get _utcOffsetHours => DateTime.now().timeZoneOffset.inHours;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.sub.name);
    _promptCtrl = TextEditingController(text: widget.sub.prompt);
    _frequency = widget.sub.frequency;
    _dayOfWeek = widget.sub.dayOfWeek;
    // Convert UTC hour back to local for display.
    _hourLocal = (widget.sub.hourUtc + _utcOffsetHours) % 24;
    _minuteLocal = widget.sub.minuteUtc;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _promptCtrl.dispose();
    super.dispose();
  }

  int get _hourUtc => (_hourLocal - _utcOffsetHours) % 24;

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    final prompt = _promptCtrl.text.trim();
    if (name.isEmpty || prompt.isEmpty) {
      setState(() => _error = widget.l10n.requiredField);
      return;
    }
    if (_frequency == 'WEEKLY' && _dayOfWeek == null) {
      setState(() => _error = widget.l10n.selectDayOfWeek);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.ref
          .read(subscriptionNotifierProvider.notifier)
          .update(
            id: widget.sub.id,
            name: name,
            prompt: prompt,
            frequency: _frequency,
            hourUtc: _hourUtc,
            minuteUtc: _minuteLocal,
            dayOfWeek: _frequency == 'WEEKLY' ? _dayOfWeek : null,
            utcOffsetHours: _utcOffsetHours,
          );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      setState(() {
        _saving = false;
        _error = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    final theme = Theme.of(context);
    final offset = _utcOffsetHours;
    final sign = offset >= 0 ? '+' : '';

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.editSubscription, style: theme.textTheme.titleLarge),
            const SizedBox(height: 16),
            TextField(
              controller: _nameCtrl,
              decoration: InputDecoration(labelText: l10n.subscriptionName),
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _promptCtrl,
              decoration: InputDecoration(labelText: l10n.subscriptionPrompt),
              maxLines: 3,
              textInputAction: TextInputAction.done,
            ),
            const SizedBox(height: 16),
            SegmentedButton<String>(
              segments: [
                ButtonSegment(value: 'DAILY', label: Text(l10n.daily)),
                ButtonSegment(value: 'WEEKLY', label: Text(l10n.weekly)),
              ],
              selected: {_frequency},
              onSelectionChanged: (v) => setState(() => _frequency = v.first),
            ),
            const SizedBox(height: 12),
            if (_frequency == 'WEEKLY') ...[
              DropdownButtonFormField<int>(
                decoration: InputDecoration(labelText: l10n.dayOfWeek),
                value: _dayOfWeek,
                items: [
                  for (int i = 0; i < 7; i++)
                    DropdownMenuItem(
                      value: i,
                      child: Text(
                        ['周一', '周二', '周三', '周四', '周五', '周六', '周日'][i],
                      ),
                    ),
                ],
                onChanged: (v) => setState(() => _dayOfWeek = v),
              ),
              const SizedBox(height: 12),
            ],
            Text(
              '${l10n.deliveryTime} (UTC$sign$offset)',
              style: theme.textTheme.bodyMedium,
            ),
            Row(
              children: [
                Expanded(
                  child: Slider(
                    value: _hourLocal.toDouble(),
                    min: 0,
                    max: 23,
                    divisions: 23,
                    label: '${_hourLocal.toString().padLeft(2, "0")}:00',
                    onChanged: (v) => setState(() => _hourLocal = v.round()),
                  ),
                ),
                Text(
                  '${_hourLocal.toString().padLeft(2, "0")}:${_minuteLocal.toString().padLeft(2, "0")}',
                  style: theme.textTheme.bodyLarge,
                ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(l10n.save),
            ),
          ],
        ),
      ),
    );
  }
}
