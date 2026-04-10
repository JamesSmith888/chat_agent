import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../l10n/app_localizations.dart';
import '../memory_notifier.dart';
import '../../domain/user_memory.dart';
import '../../../../core/responsive/responsive_center.dart';

class MemoryPage extends ConsumerStatefulWidget {
  const MemoryPage({super.key});

  @override
  ConsumerState<MemoryPage> createState() => _MemoryPageState();
}

class _MemoryPageState extends ConsumerState<MemoryPage> {
  String? _selectedType;

  static const _memoryTypes = [
    'profile',
    'note',
    'episodic',
    'procedural',
    'summary',
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final state = ref.watch(memoryProvider);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(l10n.memoryTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_sweep_rounded),
            tooltip: l10n.memoryClearAll,
            onPressed: () => _confirmClearAll(context),
          ),
        ],
      ),
      body: ResponsiveCenter(
        child: Column(
        children: [
          // ── Type filter chips ───────────────────────────────────────────
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                _FilterChip(
                  label: l10n.memoryTypeAll,
                  selected: _selectedType == null,
                  onSelected: (_) => _applyFilter(null),
                ),
                ..._memoryTypes.map(
                  (type) => Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: _FilterChip(
                      label: _typeLabel(type, l10n),
                      selected: _selectedType == type,
                      onSelected: (_) => _applyFilter(type),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          // ── Content ────────────────────────────────────────────────────
          Expanded(
            child: switch (state) {
              MemoryLoading() => const Center(
                child: CircularProgressIndicator(),
              ),
              MemoryError(:final message) => _ErrorView(
                message: message,
                onRetry: () => ref
                    .read(memoryProvider.notifier)
                    .load(memoryType: _selectedType),
              ),
              MemoryLoaded(:final memories) when memories.isEmpty =>
                _EmptyView(),
              MemoryLoaded(:final memories) => _MemoryList(
                memories: memories,
                onDelete: _deleteItem,
              ),
            },
          ),
        ],
      ),
      ),
    );
  }

  void _applyFilter(String? type) {
    setState(() => _selectedType = type);
    ref.read(memoryProvider.notifier).load(memoryType: type);
  }

  Future<void> _deleteItem(String id) async {
    final success = await ref.read(memoryProvider.notifier).delete(id);
    if (!success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.memoryDeleteError),
        ),
      );
    }
  }

  Future<void> _confirmClearAll(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.memoryClearAll),
        content: Text(l10n.memoryClearAllConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.memoryClearAll),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      final success = await ref.read(memoryProvider.notifier).clearAll();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              success ? l10n.memoryClearAllSuccess : l10n.memoryDeleteError,
            ),
          ),
        );
      }
    }
  }

  String _typeLabel(String type, AppLocalizations l10n) {
    return switch (type) {
      'profile' => l10n.memoryTypeProfile,
      'note' => l10n.memoryTypeNote,
      'episodic' => l10n.memoryTypeEpisodic,
      'procedural' => l10n.memoryTypeProcedural,
      'summary' => l10n.memoryTypeSummary,
      _ => type,
    };
  }
}

// ── Sub-widgets ──────────────────────────────────────────────────────────────

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool> onSelected;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: onSelected,
      visualDensity: VisualDensity.compact,
    );
  }
}

class _EmptyView extends StatelessWidget {
  const _EmptyView();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.memory_rounded,
            size: 56,
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
          const SizedBox(height: 12),
          Text(
            l10n.memoryEmptyTitle,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            l10n.memoryEmptySubtitle,
            style: Theme.of(context).textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message),
          const SizedBox(height: 8),
          FilledButton.tonal(
            onPressed: onRetry,
            child: Text(AppLocalizations.of(context)!.commonRetry),
          ),
        ],
      ),
    );
  }
}

class _MemoryList extends StatelessWidget {
  const _MemoryList({required this.memories, required this.onDelete});

  final List<UserMemory> memories;
  final void Function(String id) onDelete;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: memories.length,
      separatorBuilder: (_, __) => const SizedBox(height: 4),
      itemBuilder: (context, index) {
        final memory = memories[index];
        return _MemoryCard(memory: memory, onDelete: () => onDelete(memory.id));
      },
    );
  }
}

class _MemoryCard extends StatelessWidget {
  const _MemoryCard({required this.memory, required this.onDelete});

  final UserMemory memory;
  final VoidCallback onDelete;

  String _previewText() {
    final v = memory.value;
    return v['text']?.toString() ??
        v['content']?.toString() ??
        v.entries.map((e) => '${e.key}: ${e.value}').take(3).join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);

    return Card(
      elevation: 0,
      color: colorScheme.surfaceContainerLow,
      child: ListTile(
        dense: true,
        title: Text(
          _previewText(),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodyMedium,
        ),
        subtitle: Text(
          '${memory.memoryType} · ${memory.memKey}',
          style: theme.textTheme.labelSmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        trailing: IconButton(
          icon: Icon(
            Icons.delete_outline_rounded,
            size: 20,
            color: colorScheme.error,
          ),
          onPressed: onDelete,
        ),
      ),
    );
  }
}
