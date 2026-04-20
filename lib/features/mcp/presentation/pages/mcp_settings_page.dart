import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/mcp_server_config.dart';
import '../../domain/local_mcp_server_config.dart';
import '../mcp_notifier.dart';
import '../local_mcp_notifier.dart';
import '../../../../core/services/local_mcp_manager.dart' show LocalMcpServerStatus;
import 'mcp_server_detail_page.dart';
import '../../../../core/responsive/responsive_center.dart';

class McpSettingsPage extends ConsumerStatefulWidget {
  const McpSettingsPage({super.key});

  @override
  ConsumerState<McpSettingsPage> createState() => _McpSettingsPageState();
}

/// Whether the current platform is a desktop (macOS/Windows/Linux).
bool get _isDesktop =>
    defaultTargetPlatform == TargetPlatform.macOS ||
    defaultTargetPlatform == TargetPlatform.windows ||
    defaultTargetPlatform == TargetPlatform.linux;

class _McpSettingsPageState extends ConsumerState<McpSettingsPage>
    with SingleTickerProviderStateMixin {
  TabController? _tabController;

  @override
  void initState() {
    super.initState();
    if (_isDesktop) {
      _tabController = TabController(length: 2, vsync: this);
    }
  }

  @override
  void dispose() {
    _tabController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(mcpNotifierProvider);

    final appBar = AppBar(
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_rounded),
        onPressed: () => Navigator.of(context).pop(),
      ),
      title: Text(l10n.mcpSettingsTitle),
      actions: [
        IconButton(
          icon: const Icon(Icons.storefront_rounded),
          tooltip: l10n.marketplaceBrowseMarket,
          onPressed: () =>
              context.push(AppConstants.marketplacePath, extra: 'MCP'),
        ),
        IconButton(
          icon: const Icon(Icons.upload_file_rounded),
          tooltip: l10n.mcpImportJson,
          onPressed: () => _showImportDialog(context),
        ),
        // Show "Add" only for the remote tab (index 0) or mobile.
        if (!_isDesktop || (_tabController?.index ?? 0) == 0)
          IconButton(
            icon: const Icon(Icons.add_rounded),
            tooltip: l10n.mcpAddServer,
            onPressed: () => _showAddDialog(context),
          ),
        if (_isDesktop && (_tabController?.index ?? 0) == 1)
          IconButton(
            icon: const Icon(Icons.add_rounded),
            tooltip: l10n.mcpLocalAddServer,
            onPressed: () => _showAddLocalDialog(context),
          ),
      ],
      bottom: _isDesktop
          ? TabBar(
              controller: _tabController,
              tabs: [
                Tab(text: l10n.mcpRemoteServersTab),
                Tab(text: l10n.mcpLocalServersTab),
              ],
            )
          : null,
    );

    if (!_isDesktop) {
      return Scaffold(
        appBar: appBar,
        body: ResponsiveCenter(
          child: _buildRemoteContent(context, state),
        ),
      );
    }

    return Scaffold(
      appBar: appBar,
      body: TabBarView(
        controller: _tabController,
        children: [
          ResponsiveCenter(child: _buildRemoteContent(context, state)),
          const ResponsiveCenter(child: _LocalServerList()),
        ],
      ),
    );
  }

  Widget _buildRemoteContent(BuildContext context, McpState state) {
    return switch (state) {
      McpLoading() => const Center(child: CircularProgressIndicator()),
      McpError(:final message) => _ErrorView(
        message: message,
        onRetry: () => ref.read(mcpNotifierProvider.notifier).load(),
      ),
      McpLoaded(:final servers) =>
        servers.isEmpty
            ? _EmptyView(onAdd: () => _showAddDialog(context))
            : _ServerList(servers: servers),
    };
  }

  Future<void> _showAddDialog(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final nameCtrl = TextEditingController();
    final urlCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool requiresAuth = false;
    final headers = <String, String>{};

    try {
      final confirmed = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (ctx) => _McpServerFormPage(
            title: l10n.mcpAddServer,
            confirmLabel: l10n.commonConfirm,
            nameCtrl: nameCtrl,
            urlCtrl: urlCtrl,
            formKey: formKey,
            nameEnabled: true,
            urlEnabled: true,
            getRequiresAuth: () => requiresAuth,
            setRequiresAuth: (v) => requiresAuth = v,
            headers: headers,
          ),
        ),
      );

      if (confirmed == true && context.mounted) {
        final error = await ref
            .read(mcpNotifierProvider.notifier)
            .create(
              name: nameCtrl.text.trim(),
              url: urlCtrl.text.trim(),
              requiresAuth: requiresAuth,
              headers: headers.isEmpty ? null : headers,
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
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                      ),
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

        // On desktop: import stdio entries to local MCP storage.
        int stdioImported = 0;
        if (_isDesktop && result.stdioEntries.isNotEmpty) {
          for (final entry in result.stdioEntries) {
            final config = LocalMcpServerConfig(
              id: const Uuid().v4(),
              name: entry.name,
              command: entry.command,
              args: entry.args,
              createdAt: DateTime.now(),
            );
            await ref.read(localMcpNotifierProvider.notifier).add(config);
            stdioImported++;
          }
        }

        final commandNote = result.commandSkipped > 0
            ? ' (${l10n.mcpImportCommandSkipped(result.commandSkipped)})'
            : '';
        final stdioNote = stdioImported > 0
            ? ' + $stdioImported ${l10n.mcpLocalServersTab}'
            : '';

        _showSnackBar(
          context,
          l10n.mcpImportSuccess(imported, skipped) + commandNote + stdioNote,
        );
      }
    } finally {
      textCtrl.dispose();
    }
  }

  Future<void> _showAddLocalDialog(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final nameCtrl = TextEditingController();
    final commandCtrl = TextEditingController();
    final argsCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    try {
      final confirmed = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (ctx) => _LocalServerFormPage(
            title: l10n.mcpLocalAddServer,
            confirmLabel: l10n.commonConfirm,
            nameCtrl: nameCtrl,
            commandCtrl: commandCtrl,
            argsCtrl: argsCtrl,
            formKey: formKey,
          ),
        ),
      );

      if (confirmed == true && context.mounted) {
        final config = LocalMcpServerConfig(
          id: const Uuid().v4(),
          name: nameCtrl.text.trim(),
          command: commandCtrl.text.trim(),
          args: argsCtrl.text
              .trim()
              .split(RegExp(r'\s+'))
              .where((s) => s.isNotEmpty)
              .toList(),
          createdAt: DateTime.now(),
        );
        await ref
            .read(localMcpNotifierProvider.notifier)
            .add(config);
      }
    } finally {
      nameCtrl.dispose();
      commandCtrl.dispose();
      argsCtrl.dispose();
    }
  }

  void _showSnackBar(
    BuildContext context,
    String message, {
    bool isError = false,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Theme.of(context).colorScheme.error : null,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// MCP Server form page (shared by add and edit)
// ---------------------------------------------------------------------------

class _McpServerFormPage extends StatefulWidget {
  const _McpServerFormPage({
    required this.title,
    required this.confirmLabel,
    required this.nameCtrl,
    required this.urlCtrl,
    required this.formKey,
    required this.nameEnabled,
    required this.urlEnabled,
    required this.getRequiresAuth,
    required this.setRequiresAuth,
    required this.headers,
  });

  final String title;
  final String confirmLabel;
  final TextEditingController nameCtrl;
  final TextEditingController urlCtrl;
  final GlobalKey<FormState> formKey;
  final bool nameEnabled;
  final bool urlEnabled;
  final bool Function() getRequiresAuth;
  final void Function(bool) setRequiresAuth;
  final Map<String, String> headers;

  @override
  State<_McpServerFormPage> createState() => _McpServerFormPageState();
}

class _McpServerFormPageState extends State<_McpServerFormPage> {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context, false),
        ),
      ),
      body: Form(
        key: widget.formKey,
        child: ListView(
          padding: const EdgeInsets.all(24.0),
          children: [
            TextFormField(
              controller: widget.nameCtrl,
              enabled: widget.nameEnabled,
              decoration: InputDecoration(
                labelText: l10n.mcpServerName,
                hintText: l10n.mcpServerNameHint,
                border: const OutlineInputBorder(),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? l10n.mcpServerNameRequired
                  : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: widget.urlCtrl,
              enabled: widget.urlEnabled,
              decoration: InputDecoration(
                labelText: l10n.mcpServerUrl,
                hintText: 'https://your-mcp-server.com/mcp',
                border: const OutlineInputBorder(),
              ),
              keyboardType: TextInputType.url,
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return l10n.mcpServerUrlRequired;
                }
                final uri = Uri.tryParse(v.trim());
                if (uri == null || !uri.hasScheme) {
                  return l10n.mcpServerUrlInvalid;
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              value: widget.getRequiresAuth(),
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.mcpRequiresAuth),
              subtitle: Text(
                l10n.mcpRequiresAuthHint,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 12,
                ),
              ),
              onChanged: (v) => setState(() => widget.setRequiresAuth(v)),
            ),
            const SizedBox(height: 8),

            // ── Headers section ──
            _HeadersSection(
              headers: widget.headers,
              onChanged: () => setState(() {}),
            ),
            const SizedBox(height: 32),

            SizedBox(
              width: double.infinity,
              child: SafeArea(
                child: FilledButton(
                  onPressed: () {
                    if (widget.formKey.currentState!.validate()) {
                      Navigator.pop(context, true);
                    }
                  },
                  child: Text(widget.confirmLabel),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Headers section
// ---------------------------------------------------------------------------

class _HeadersSection extends StatefulWidget {
  const _HeadersSection({required this.headers, required this.onChanged});

  final Map<String, String> headers;
  final VoidCallback onChanged;

  @override
  State<_HeadersSection> createState() => _HeadersSectionState();
}

class _HeadersSectionState extends State<_HeadersSection> {
  // Common header presets
  static const _presets = [
    ('Authorization', 'Bearer '),
    ('X-API-Key', ''),
    ('X-Auth-Token', ''),
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.mcpHeaders, style: theme.textTheme.labelMedium),
                  const SizedBox(height: 2),
                  Text(
                    l10n.mcpHeadersHint,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            TextButton.icon(
              onPressed: () => _showHeaderEditorDialog(context),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(l10n.mcpAddHeader),
            ),
          ],
        ),
        if (widget.headers.isNotEmpty) ...[
          const SizedBox(height: 4),
          ...widget.headers.entries.map(
            (entry) => ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                Icons.http_rounded,
                size: 18,
                color: colorScheme.primary,
              ),
              title: Text(
                entry.key,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
              ),
              subtitle: Text(
                _maskValue(entry.value),
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    onPressed: () => _showHeaderEditorDialog(
                      context,
                      initialKey: entry.key,
                      initialValue: entry.value,
                      keyEditable: false,
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      size: 18,
                      color: colorScheme.error,
                    ),
                    onPressed: () => setState(() {
                      widget.headers.remove(entry.key);
                      widget.onChanged();
                    }),
                  ),
                ],
              ),
            ),
          ),
        ],
        if (widget.headers.isEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: _presets
                .where((p) => !widget.headers.containsKey(p.$1))
                .map(
                  (p) => ActionChip(
                    label: Text(p.$1, style: const TextStyle(fontSize: 12)),
                    avatar: const Icon(Icons.add_rounded, size: 14),
                    onPressed: () => _showHeaderEditorDialog(
                      context,
                      initialKey: p.$1,
                      initialValue: p.$2,
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ],
    );
  }

  String _maskValue(String v) {
    if (v.length <= 6) return '****';
    return '${v.substring(0, 3)}***${v.substring(v.length - 2)}';
  }

  Future<void> _showHeaderEditorDialog(
    BuildContext context, {
    String? initialKey,
    String? initialValue,
    bool keyEditable = true,
  }) async {
    final l10n = AppLocalizations.of(context)!;
    final keyCtrl = TextEditingController(text: initialKey ?? '');
    final valueCtrl = TextEditingController(text: initialValue ?? '');
    bool obscureValue = true;
    final formKey = GlobalKey<FormState>();

    try {
      final confirmed = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (ctx) => StatefulBuilder(
            builder: (ctx, setDialogState) => Scaffold(
              appBar: AppBar(
                title: Text(
                  keyEditable ? l10n.mcpAddHeader : l10n.mcpEditHeader,
                ),
                leading: IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(ctx, false),
                ),
              ),
              body: Form(
                key: formKey,
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextFormField(
                        controller: keyCtrl,
                        enabled: keyEditable,
                        decoration: InputDecoration(
                          labelText: l10n.mcpHeaderKey,
                          hintText: l10n.mcpHeaderKeyHint,
                          border: const OutlineInputBorder(),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? l10n.mcpHeaderKeyRequired
                            : null,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: valueCtrl,
                        obscureText: obscureValue,
                        decoration: InputDecoration(
                          labelText: l10n.mcpHeaderValue,
                          hintText: l10n.mcpHeaderValueHint,
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                            icon: Icon(
                              obscureValue
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                            onPressed: () => setDialogState(
                              () => obscureValue = !obscureValue,
                            ),
                          ),
                        ),
                        validator: (v) => (v == null || v.isEmpty)
                            ? l10n.mcpHeaderValueRequired
                            : null,
                      ),
                      const SizedBox(height: 32),
                      SizedBox(
                        width: double.infinity,
                        child: SafeArea(
                          child: FilledButton(
                            onPressed: () {
                              if (formKey.currentState!.validate()) {
                                Navigator.pop(ctx, true);
                              }
                            },
                            child: Text(l10n.commonConfirm),
                          ),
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
        setState(() {
          widget.headers[keyCtrl.text.trim()] = valueCtrl.text;
          widget.onChanged();
        });
      }
    } finally {
      keyCtrl.dispose();
      valueCtrl.dispose();
    }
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
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: colorScheme.tertiaryContainer,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.security_rounded,
                                    size: 10,
                                    color: colorScheme.onTertiaryContainer,
                                  ),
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
                        if (server.headersMasked.isNotEmpty) ...[
                          const SizedBox(width: 6),
                          Tooltip(
                            message: l10n.mcpHeadersCount(
                              server.headersMasked.length,
                            ),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: colorScheme.secondaryContainer,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.lock_outline_rounded,
                                    size: 10,
                                    color: colorScheme.onSecondaryContainer,
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    '${server.headersMasked.length}',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: colorScheme.onSecondaryContainer,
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
              IconButton(
                icon: const Icon(Icons.edit_outlined, size: 20),
                tooltip: l10n.mcpEdit,
                onPressed: () => _showEditPage(context, ref),
              ),
              Switch(
                value: server.enabled,
                onChanged: (value) {
                  ref
                      .read(mcpNotifierProvider.notifier)
                      .toggle(server.id, value);
                },
              ),
              IconButton(
                icon: Icon(
                  Icons.delete_outline_rounded,
                  color: colorScheme.error,
                ),
                tooltip: l10n.mcpDeleteServer,
                onPressed: () => _confirmDelete(context, ref, l10n),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showEditPage(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final nameCtrl = TextEditingController(text: server.name);
    final urlCtrl = TextEditingController(text: server.url);
    final formKey = GlobalKey<FormState>();
    bool requiresAuth = server.requiresAuth;
    // Pre-populate with masked values so user can see keys but not actual values.
    // When submitting, null headers means "do not change existing"; pass {} to clear.
    final headers = <String, String>{};

    try {
      final confirmed = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (ctx) => _McpServerFormPage(
            title: l10n.mcpEdit,
            confirmLabel: l10n.commonConfirm,
            nameCtrl: nameCtrl,
            urlCtrl: urlCtrl,
            formKey: formKey,
            nameEnabled: true,
            urlEnabled: true,
            getRequiresAuth: () => requiresAuth,
            setRequiresAuth: (v) => requiresAuth = v,
            headers: headers,
          ),
        ),
      );

      if (confirmed == true && context.mounted) {
        final error = await ref
            .read(mcpNotifierProvider.notifier)
            .update(
              id: server.id,
              name: nameCtrl.text.trim() != server.name
                  ? nameCtrl.text.trim()
                  : null,
              url: urlCtrl.text.trim() != server.url
                  ? urlCtrl.text.trim()
                  : null,
              requiresAuth: requiresAuth != server.requiresAuth
                  ? requiresAuth
                  : null,
              headers: headers.isNotEmpty ? headers : null,
            );
        if (error != null && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(error),
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
          );
        }
      }
    } finally {
      nameCtrl.dispose();
      urlCtrl.dispose();
    }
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
            Icon(
              Icons.extension_off_rounded,
              size: 64,
              color: colorScheme.outlineVariant,
            ),
            const SizedBox(height: 16),
            Text(
              l10n.mcpEmptyTitle,
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              l10n.mcpEmptySubtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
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

// =============================================================================
// Local MCP Servers tab (desktop-only)
// =============================================================================

class _LocalServerList extends ConsumerWidget {
  const _LocalServerList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(localMcpNotifierProvider);

    if (state.servers.isEmpty) {
      return _LocalEmptyView(
        onAdd: () => _showAddDialog(context, ref),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: state.servers.length,
      itemBuilder: (context, i) {
        final cfg = state.servers[i];
        final status = state.statuses[cfg.id] ?? LocalMcpServerStatus.stopped;
        return _LocalServerCard(config: cfg, status: status);
      },
    );
  }

  Future<void> _showAddDialog(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final nameCtrl = TextEditingController();
    final commandCtrl = TextEditingController();
    final argsCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    try {
      final confirmed = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) => _LocalServerFormPage(
            title: l10n.mcpLocalAddServer,
            confirmLabel: l10n.commonConfirm,
            nameCtrl: nameCtrl,
            commandCtrl: commandCtrl,
            argsCtrl: argsCtrl,
            formKey: formKey,
          ),
        ),
      );
      if (confirmed == true && context.mounted) {
        final config = LocalMcpServerConfig(
          id: const Uuid().v4(),
          name: nameCtrl.text.trim(),
          command: commandCtrl.text.trim(),
          args: argsCtrl.text
              .trim()
              .split(RegExp(r'\s+'))
              .where((s) => s.isNotEmpty)
              .toList(),
          createdAt: DateTime.now(),
        );
        await ref.read(localMcpNotifierProvider.notifier).add(config);
      }
    } finally {
      nameCtrl.dispose();
      commandCtrl.dispose();
      argsCtrl.dispose();
    }
  }
}

class _LocalEmptyView extends StatelessWidget {
  const _LocalEmptyView({required this.onAdd});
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
            Icon(
              Icons.terminal_rounded,
              size: 64,
              color: colorScheme.outlineVariant,
            ),
            const SizedBox(height: 16),
            Text(
              l10n.mcpLocalEmptyTitle,
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              l10n.mcpLocalEmptySubtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add_rounded),
              label: Text(l10n.mcpLocalAddServer),
            ),
          ],
        ),
      ),
    );
  }
}

class _LocalServerCard extends ConsumerWidget {
  const _LocalServerCard({required this.config, required this.status});
  final LocalMcpServerConfig config;
  final LocalMcpServerStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);

    final (statusLabel, statusColor) = switch (status) {
      LocalMcpServerStatus.running => (l10n.mcpLocalServerRunning, Colors.green),
      LocalMcpServerStatus.starting => (l10n.mcpLocalServerStarting, colorScheme.primary),
      LocalMcpServerStatus.error => (l10n.mcpLocalServerError, colorScheme.error),
      LocalMcpServerStatus.stopped => (l10n.mcpLocalServerStopped, colorScheme.onSurfaceVariant),
    };

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: status == LocalMcpServerStatus.running
                    ? colorScheme.primaryContainer
                    : colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.terminal_rounded,
                color: status == LocalMcpServerStatus.running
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
                  Text(
                    config.name,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${config.command} ${config.args.join(' ')}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontFamily: 'monospace',
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: statusColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        statusLabel,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: statusColor,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Start / Stop button
            if (status == LocalMcpServerStatus.stopped || status == LocalMcpServerStatus.error)
              IconButton(
                icon: const Icon(Icons.play_arrow_rounded, size: 20),
                tooltip: l10n.mcpLocalServerStart,
                onPressed: () => ref.read(localMcpNotifierProvider.notifier).start(config.id),
              ),
            if (status == LocalMcpServerStatus.running)
              IconButton(
                icon: const Icon(Icons.stop_rounded, size: 20),
                tooltip: l10n.mcpLocalServerStop,
                onPressed: () => ref.read(localMcpNotifierProvider.notifier).stop(config.id),
              ),
            Switch(
              value: config.enabled,
              onChanged: (v) => ref
                  .read(localMcpNotifierProvider.notifier)
                  .setEnabled(config.id, enabled: v),
            ),
            IconButton(
              icon: Icon(
                Icons.delete_outline_rounded,
                color: colorScheme.error,
              ),
              tooltip: l10n.mcpLocalDeleteServer,
              onPressed: () => _confirmDelete(context, ref, l10n),
            ),
          ],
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
        title: Text(l10n.mcpLocalDeleteConfirm),
        content: Text(l10n.mcpLocalDeleteConfirmBody(config.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.commonCancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              l10n.mcpLocalDeleteConfirmYes,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await ref.read(localMcpNotifierProvider.notifier).delete(config.id);
    }
  }
}

// ---------------------------------------------------------------------------
// Local server form page (add/edit)
// ---------------------------------------------------------------------------

class _LocalServerFormPage extends StatefulWidget {
  const _LocalServerFormPage({
    required this.title,
    required this.confirmLabel,
    required this.nameCtrl,
    required this.commandCtrl,
    required this.argsCtrl,
    required this.formKey,
  });

  final String title;
  final String confirmLabel;
  final TextEditingController nameCtrl;
  final TextEditingController commandCtrl;
  final TextEditingController argsCtrl;
  final GlobalKey<FormState> formKey;

  @override
  State<_LocalServerFormPage> createState() => _LocalServerFormPageState();
}

class _LocalServerFormPageState extends State<_LocalServerFormPage> {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context, false),
        ),
      ),
      body: Form(
        key: widget.formKey,
        child: ListView(
          padding: const EdgeInsets.all(24.0),
          children: [
            TextFormField(
              controller: widget.nameCtrl,
              decoration: InputDecoration(
                labelText: l10n.mcpServerName,
                hintText: l10n.mcpServerNameHint,
                border: const OutlineInputBorder(),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? l10n.mcpServerNameRequired
                  : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: widget.commandCtrl,
              decoration: InputDecoration(
                labelText: l10n.mcpLocalServerCommand,
                hintText: l10n.mcpLocalServerCommandHint,
                border: const OutlineInputBorder(),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? l10n.mcpLocalServerCommandRequired
                  : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: widget.argsCtrl,
              decoration: InputDecoration(
                labelText: l10n.mcpLocalServerArgs,
                hintText: l10n.mcpLocalServerArgsHint,
                border: const OutlineInputBorder(),
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: SafeArea(
                child: FilledButton(
                  onPressed: () {
                    if (widget.formKey.currentState!.validate()) {
                      Navigator.pop(context, true);
                    }
                  },
                  child: Text(widget.confirmLabel),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
