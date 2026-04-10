import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/app_localizations.dart';
import '../../domain/user_search_config.dart';
import '../websearch_notifier.dart';
import '../../../../core/responsive/responsive_center.dart';

class WebSearchSettingsPage extends ConsumerWidget {
  const WebSearchSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(webSearchProvider);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(l10n.websearchTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded),
            tooltip: l10n.websearchAddKey,
            onPressed: () => _openSavePage(context, ref),
          ),
        ],
      ),
      body: ResponsiveCenter(
        child: switch (state) {
        WebSearchLoading() => const Center(child: CircularProgressIndicator()),
        WebSearchError(:final message) => _ErrorView(
          message: message,
          onRetry: () => ref.read(webSearchProvider.notifier).load(),
        ),
        WebSearchLoaded(:final configs) => _buildBody(
          context,
          ref,
          l10n,
          configs,
        ),
      },
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    List<UserSearchConfig> configs,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // ── Info card ────────────────────────────────────────────────────
        Card(
          color: colorScheme.surfaceContainerLow,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 18,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      l10n.websearchInfoTitle,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: colorScheme.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.websearchInfoBody,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // ── Active status ─────────────────────────────────────────────────
        if (configs.isEmpty)
          _EmptyView(onAdd: () => _openSavePage(context, ref))
        else
          _ConfigList(
            configs: configs,
            l10n: l10n,
            onEdit: (cfg) => _openSavePage(context, ref, editing: cfg),
            onActivate: (cfg) =>
                ref.read(webSearchProvider.notifier).activate(cfg.id),
            onDeactivate: () =>
                ref.read(webSearchProvider.notifier).deactivateAll(),
            onDelete: (cfg) => _confirmDelete(context, ref, l10n, cfg),
          ),
      ],
    );
  }

  Future<void> _openSavePage(
    BuildContext context,
    WidgetRef ref, {
    UserSearchConfig? editing,
  }) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (ctx) => _SavePage(editingConfig: editing),
      ),
    );
    // Reload after returning
    if (context.mounted) {
      ref.read(webSearchProvider.notifier).load();
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    UserSearchConfig cfg,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.websearchDeleteTitle),
        content: Text(l10n.websearchDeleteBody(cfg.provider)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.actionCancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.actionDelete),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await ref.read(webSearchProvider.notifier).delete(cfg.id);
    }
  }
}

// ── Config list ──────────────────────────────────────────────────────────────

class _ConfigList extends StatelessWidget {
  const _ConfigList({
    required this.configs,
    required this.l10n,
    required this.onEdit,
    required this.onActivate,
    required this.onDeactivate,
    required this.onDelete,
  });

  final List<UserSearchConfig> configs;
  final AppLocalizations l10n;
  final void Function(UserSearchConfig) onEdit;
  final void Function(UserSearchConfig) onActivate;
  final VoidCallback onDeactivate;
  final void Function(UserSearchConfig) onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      child: Column(
        children: configs.asMap().entries.map((entry) {
          final i = entry.key;
          final cfg = entry.value;
          return Column(
            children: [
              if (i > 0) const Divider(height: 1, indent: 16, endIndent: 16),
              ListTile(
                leading: _ProviderIcon(provider: cfg.provider),
                title: Text(
                  _providerLabel(cfg.provider),
                  style: theme.textTheme.bodyMedium,
                ),
                subtitle: Text(
                  cfg.maskedApiKey,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.outline,
                  ),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (cfg.active)
                      Chip(
                        label: Text(
                          l10n.websearchActive,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colorScheme.onPrimaryContainer,
                          ),
                        ),
                        backgroundColor: colorScheme.primaryContainer,
                        padding: EdgeInsets.zero,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      )
                    else
                      TextButton(
                        onPressed: () => onActivate(cfg),
                        child: Text(l10n.websearchActivate),
                      ),
                    PopupMenuButton<_Action>(
                      itemBuilder: (ctx) => [
                        PopupMenuItem(
                          value: _Action.edit,
                          child: Text(l10n.actionEdit),
                        ),
                        if (cfg.active)
                          PopupMenuItem(
                            value: _Action.deactivate,
                            child: Text(l10n.websearchDeactivate),
                          ),
                        PopupMenuItem(
                          value: _Action.delete,
                          child: Text(
                            l10n.actionDelete,
                            style: TextStyle(color: colorScheme.error),
                          ),
                        ),
                      ],
                      onSelected: (action) {
                        switch (action) {
                          case _Action.edit:
                            onEdit(cfg);
                          case _Action.deactivate:
                            onDeactivate();
                          case _Action.delete:
                            onDelete(cfg);
                        }
                      },
                    ),
                  ],
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }

  String _providerLabel(String provider) {
    return switch (provider) {
      'tavily' => 'Tavily',
      'brave' => 'Brave Search',
      'serper' => 'Serper',
      _ => provider,
    };
  }
}

enum _Action { edit, deactivate, delete }

// ── Provider icon ────────────────────────────────────────────────────────────

class _ProviderIcon extends StatelessWidget {
  const _ProviderIcon({required this.provider});

  final String provider;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return CircleAvatar(
      radius: 18,
      backgroundColor: colorScheme.primaryContainer,
      child: Icon(
        Icons.search_rounded,
        size: 18,
        color: colorScheme.onPrimaryContainer,
      ),
    );
  }
}

// ── Save / edit page ─────────────────────────────────────────────────────────

class _SavePage extends ConsumerStatefulWidget {
  const _SavePage({this.editingConfig});

  final UserSearchConfig? editingConfig;

  @override
  ConsumerState<_SavePage> createState() => _SavePageState();
}

class _SavePageState extends ConsumerState<_SavePage> {
  final _formKey = GlobalKey<FormState>();
  final _apiKeyController = TextEditingController();
  bool _obscureKey = true;
  bool _isSaving = false;
  String _selectedProvider = 'tavily';

  static const _providers = ['tavily', 'brave', 'serper'];

  @override
  void initState() {
    super.initState();
    if (widget.editingConfig != null) {
      _selectedProvider = widget.editingConfig!.provider;
    }
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    final success = await ref
        .read(webSearchProvider.notifier)
        .save(
          provider: _selectedProvider,
          apiKey: _apiKeyController.text.trim(),
        );
    if (mounted) {
      setState(() => _isSaving = false);
      if (success) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.websearchSaveSuccess),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context)!.genericError)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isEditing = widget.editingConfig != null;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(isEditing ? l10n.websearchEditKey : l10n.websearchAddKey),
        actions: [
          TextButton(
            onPressed: _isSaving ? null : _save,
            child: _isSaving
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(l10n.actionSave),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Provider selector
            if (!isEditing) ...[
              Text(
                l10n.websearchProviderLabel,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: _providers.map((p) {
                  return ChoiceChip(
                    label: Text(_providerLabel(p)),
                    selected: _selectedProvider == p,
                    onSelected: (_) => setState(() => _selectedProvider = p),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
            ] else ...[
              Text(
                l10n.websearchProviderLabel,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _providerLabel(_selectedProvider),
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
            ],

            // API Key field
            TextFormField(
              controller: _apiKeyController,
              obscureText: _obscureKey,
              decoration: InputDecoration(
                labelText: l10n.websearchApiKeyLabel,
                hintText: l10n.websearchApiKeyHint,
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscureKey
                        ? Icons.visibility_rounded
                        : Icons.visibility_off_rounded,
                  ),
                  onPressed: () => setState(() => _obscureKey = !_obscureKey),
                ),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return l10n.websearchApiKeyRequired;
                }
                return null;
              },
            ),

            const SizedBox(height: 12),
            Text(
              _providerHint(_selectedProvider),
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _providerLabel(String provider) {
    return switch (provider) {
      'tavily' => 'Tavily',
      'brave' => 'Brave Search',
      'serper' => 'Serper',
      _ => provider,
    };
  }

  String _providerHint(String provider) {
    return switch (provider) {
      'tavily' => 'Tavily API Key 可在 tavily.com 免费注册获取（每月 1000 次免费）',
      'brave' => 'Brave Search API Key 可在 api.search.brave.com 获取',
      'serper' => 'Serper API Key 可在 serper.dev 获取（每月 2500 次免费）',
      _ => '',
    };
  }
}

// ── Empty state ───────────────────────────────────────────────────────────────

class _EmptyView extends StatelessWidget {
  const _EmptyView({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context)!;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.search_off_rounded,
            size: 64,
            color: colorScheme.outlineVariant,
          ),
          const SizedBox(height: 16),
          Text(
            l10n.websearchEmpty,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.tonal(
            onPressed: onAdd,
            child: Text(l10n.websearchAddKey),
          ),
        ],
      ),
    );
  }
}

// ── Error state ───────────────────────────────────────────────────────────────

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message),
          const SizedBox(height: 12),
          FilledButton(onPressed: onRetry, child: Text(l10n.actionRetry)),
        ],
      ),
    );
  }
}
