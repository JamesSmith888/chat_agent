import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/mcp_server_config.dart';
import '../mcp_notifier.dart';
import 'mcp_server_detail_page.dart';

class McpSettingsPage extends ConsumerStatefulWidget {
  const McpSettingsPage({super.key});

  @override
  ConsumerState<McpSettingsPage> createState() => _McpSettingsPageState();
}

class _McpSettingsPageState extends ConsumerState<McpSettingsPage> {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(mcpNotifierProvider);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(l10n.mcpSettingsTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.storefront_rounded),
            tooltip: l10n.marketplaceBrowseMarket,
            onPressed: () => context.push(
                AppConstants.marketplacePath,
                extra: 'MCP'),
          ),
          IconButton(
            icon: const Icon(Icons.upload_file_rounded),
            tooltip: l10n.mcpImportJson,
            onPressed: () => _showImportDialog(context),
          ),
          IconButton(
            icon: const Icon(Icons.add_rounded),
            tooltip: l10n.mcpAddServer,
            onPressed: () => _showAddDialog(context),
          ),
        ],
      ),
      body: switch (state) {
        McpLoading() => const Center(child: CircularProgressIndicator()),
        McpError(:final message) => _ErrorView(
            message: message,
            onRetry: () => ref.read(mcpNotifierProvider.notifier).load(),
          ),
        McpLoaded(:final servers) => servers.isEmpty
            ? _EmptyView(onAdd: () => _showAddDialog(context))
            : _ServerList(servers: servers),
      },
    );
  }

  Future<void> _showAddDialog(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final nameCtrl = TextEditingController();
    final urlCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool requiresAuth = false;

    try {
    final confirmed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setInnerState) => Scaffold(
          appBar: AppBar(
            title: Text(l10n.mcpAddServer),
            leading: IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.pop(ctx, false),
            ),
          ),
          body: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Form(
              key: formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextFormField(
                    controller: nameCtrl,
                    decoration: InputDecoration(
                      labelText: l10n.mcpServerName,
                      hintText: l10n.mcpServerNameHint,
                      border: const OutlineInputBorder(),
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? l10n.mcpServerNameRequired : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: urlCtrl,
                    decoration: InputDecoration(
                      labelText: l10n.mcpServerUrl,
                      hintText: 'https://your-mcp-server.com/mcp',
                      border: const OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.url,
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return l10n.mcpServerUrlRequired;
                      final uri = Uri.tryParse(v.trim());
                      if (uri == null || !uri.hasScheme) return l10n.mcpServerUrlInvalid;
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  SwitchListTile(
                    value: requiresAuth,
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.mcpRequiresAuth),
                    subtitle: Text(
                      l10n.mcpRequiresAuthHint,
                      style: TextStyle(
                        color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                    onChanged: (v) => setInnerState(() => requiresAuth = v),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () {
                        if (formKey.currentState!.validate()) {
                          Navigator.pop(ctx, true);
                        }
                      },
                      child: Text(l10n.commonConfirm),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        ),
      ),
    );

    if (confirmed == true && context.mounted) {
      final error = await ref.read(mcpNotifierProvider.notifier).create(
            name: nameCtrl.text.trim(),
            url: urlCtrl.text.trim(),
            requiresAuth: requiresAuth,
          );
      if (error != null && context.mounted) {
        _showSnackBar(context, error, isError: true);
      }
    }
    } finally {
      nameCtrl.dispose();
      urlCtrl.dispose();
    }
  }

  Future<void> _showImportDialog(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final textCtrl = TextEditingController();

    try {
    final confirmed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (ctx) => Scaffold(
          appBar: AppBar(
            title: Text(l10n.mcpImportJson),
            leading: IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.pop(ctx, false),
            ),
          ),
          body: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.mcpImportJsonHint,
                  style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                      ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: TextField(
                    controller: textCtrl,
                    maxLines: null,
                    expands: true,
                    textAlignVertical: TextAlignVertical.top,
                    decoration: InputDecoration(
                      hintText: '{\n  "mcpServers": {\n    ...\n  }\n}',
                      border: const OutlineInputBorder(),
                    ),
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                  ),
                ),
                const SizedBox(height: 16),
                TextButton.icon(
                  onPressed: () async {
                    final data = await Clipboard.getData('text/plain');
                    if (data?.text != null) {
                      textCtrl.text = data!.text!;
                    }
                  },
                  icon: const Icon(Icons.paste_rounded, size: 16),
                  label: Text(l10n.mcpImportPaste),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: SafeArea(
                    child: FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: Text(l10n.mcpImportConfirm),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (confirmed == true && context.mounted) {
      final json = textCtrl.text.trim();
      if (json.isEmpty) return;

      final result = await ref
          .read(mcpNotifierProvider.notifier)
          .importFromJsonString(json);

      if (!context.mounted) return;

      if (result == null) {
        _showSnackBar(context, l10n.mcpImportInvalidJson, isError: true);
        return;
      }

      final (:imported, :skipped, :skippedNames) = (
        imported: result.result.imported,
        skipped: result.result.skipped,
        skippedNames: result.result.skippedNames,
      );

      final commandNote = result.commandSkipped > 0
          ? ' (${l10n.mcpImportCommandSkipped(result.commandSkipped)})'
          : '';

      _showSnackBar(
        context,
        l10n.mcpImportSuccess(imported, skipped) + commandNote,
      );
    }
    } finally {
      textCtrl.dispose();
    }
  }

  void _showSnackBar(BuildContext context, String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Theme.of(context).colorScheme.error : null,
      ),
    );
  }
}

class _ServerList extends ConsumerWidget {
  const _ServerList({required this.servers});
  final List<McpServerConfig> servers;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: servers.length,
      itemBuilder: (context, index) {
        final server = servers[index];
        return _ServerCard(server: server);
      },
    );
  }
}

class _ServerCard extends ConsumerWidget {
  const _ServerCard({required this.server});
  final McpServerConfig server;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => McpServerDetailPage(server: server),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: server.enabled
                      ? colorScheme.primaryContainer
                      : colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.extension_rounded,
                  color: server.enabled
                      ? colorScheme.primary
                      : colorScheme.onSurfaceVariant,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            server.name,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: server.enabled
                                  ? colorScheme.onSurface
                                  : colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        if (server.requiresAuth) ...[
                          const SizedBox(width: 6),
                          Tooltip(
                            message: l10n.mcpRequiresAuthHint,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: colorScheme.tertiaryContainer,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.security_rounded,
                                      size: 10,
                                      color: colorScheme.onTertiaryContainer),
                                  const SizedBox(width: 3),
                                  Text(
                                    l10n.mcpRequiresAuth,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: colorScheme.onTertiaryContainer,
                                      fontSize: 10,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      server.url,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Switch(
                value: server.enabled,
                onChanged: (value) {
                  ref.read(mcpNotifierProvider.notifier).toggle(server.id, value);
                },
              ),
              IconButton(
                icon: Icon(Icons.delete_outline_rounded, color: colorScheme.error),
                tooltip: l10n.mcpDeleteServer,
                onPressed: () => _confirmDelete(context, ref, l10n),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.mcpDeleteConfirm),
        content: Text(l10n.mcpDeleteConfirmBody(server.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.commonCancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              l10n.mcpDeleteConfirmYes,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await ref.read(mcpNotifierProvider.notifier).delete(server.id);
    }
  }
}

class _EmptyView extends StatelessWidget {
  const _EmptyView({required this.onAdd});
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.extension_off_rounded, size: 64, color: colorScheme.outlineVariant),
            const SizedBox(height: 16),
            Text(
              l10n.mcpEmptyTitle,
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              l10n.mcpEmptySubtitle,
              style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add_rounded),
              label: Text(l10n.mcpAddServer),
            ),
          ],
        ),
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
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.error_outline_rounded, size: 48, color: colorScheme.error),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          OutlinedButton(onPressed: onRetry, child: Text(l10n.commonRetry)),
        ],
      ),
    );
  }
}
