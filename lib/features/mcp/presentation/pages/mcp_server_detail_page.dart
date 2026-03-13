import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/mcp_server_config.dart';
import '../../domain/mcp_server_detail.dart';
import '../mcp_notifier.dart';

class McpServerDetailPage extends ConsumerStatefulWidget {
  const McpServerDetailPage({super.key, required this.server});

  final McpServerConfig server;

  @override
  ConsumerState<McpServerDetailPage> createState() =>
      _McpServerDetailPageState();
}

class _McpServerDetailPageState extends ConsumerState<McpServerDetailPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(mcpInspectProvider(widget.server.id).notifier)
          .inspect(widget.server.id);
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final inspectState = ref.watch(mcpInspectProvider(widget.server.id));
    final colorScheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.server.name,
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w600)),
            Text(
              widget.server.url,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: colorScheme.onSurfaceVariant),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        bottom: switch (inspectState) {
          McpInspectLoaded(:final detail) => TabBar(
              controller: _tabController,
              tabs: [
                Tab(
                  text: l10n.mcpDetailToolsCount(detail.tools.length),
                ),
                Tab(
                  text: l10n.mcpDetailResourcesCount(detail.resources.length),
                ),
                Tab(
                  text: l10n.mcpDetailPromptsCount(detail.prompts.length),
                ),
              ],
            ),
          _ => null,
        },
      ),
      body: switch (inspectState) {
        McpInspectIdle() || McpInspectLoading() => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: 16),
                Text(l10n.mcpDetailLoading,
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: colorScheme.onSurfaceVariant)),
              ],
            ),
          ),
        McpInspectError(:final message) => _ErrorView(
            message: message,
            onRetry: () => ref
                .read(mcpInspectProvider(widget.server.id).notifier)
                .inspect(widget.server.id),
          ),
        McpInspectLoaded(:final detail) => TabBarView(
            controller: _tabController,
            children: [
              _ToolsTab(tools: detail.tools),
              _ResourcesTab(resources: detail.resources),
              _PromptsTab(prompts: detail.prompts),
            ],
          ),
      },
    );
  }
}

class _ToolsTab extends StatelessWidget {
  const _ToolsTab({required this.tools});
  final List<McpToolInfo> tools;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    if (tools.isEmpty) {
      return _EmptySectionView(label: l10n.mcpDetailEmpty);
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: tools.length,
      itemBuilder: (context, index) {
        final tool = tools[index];
        return _InfoCard(
          icon: Icons.build_rounded,
          iconColor: Theme.of(context).colorScheme.primary,
          title: tool.name,
          description: tool.description,
          trailing: tool.inputSchema != null
              ? _SchemaChip(schema: tool.inputSchema!)
              : null,
        );
      },
    );
  }
}

class _ResourcesTab extends StatelessWidget {
  const _ResourcesTab({required this.resources});
  final List<McpResourceInfo> resources;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    if (resources.isEmpty) {
      return _EmptySectionView(label: l10n.mcpDetailEmpty);
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: resources.length,
      itemBuilder: (context, index) {
        final res = resources[index];
        return _InfoCard(
          icon: Icons.folder_rounded,
          iconColor: Theme.of(context).colorScheme.tertiary,
          title: res.name ?? res.uri,
          subtitle: res.uri,
          description: res.description,
          trailing: res.mimeType != null
              ? _TagChip(label: res.mimeType!)
              : null,
        );
      },
    );
  }
}

class _PromptsTab extends StatelessWidget {
  const _PromptsTab({required this.prompts});
  final List<McpPromptInfo> prompts;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    if (prompts.isEmpty) {
      return _EmptySectionView(label: l10n.mcpDetailEmpty);
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: prompts.length,
      itemBuilder: (context, index) {
        final prompt = prompts[index];
        return _InfoCard(
          icon: Icons.auto_awesome_rounded,
          iconColor: Theme.of(context).colorScheme.secondary,
          title: prompt.name,
          description: prompt.description,
        );
      },
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    this.subtitle,
    this.description,
    this.trailing,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String? subtitle;
  final String? description;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        fontFamily: 'monospace',
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    description ?? l10n.mcpDetailNoDescription,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: description != null
                          ? colorScheme.onSurface
                          : colorScheme.onSurfaceVariant,
                      fontStyle: description == null
                          ? FontStyle.italic
                          : FontStyle.normal,
                    ),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (trailing != null) ...[
                    const SizedBox(height: 8),
                    trailing!,
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SchemaChip extends StatelessWidget {
  const _SchemaChip({required this.schema});
  final Map<String, dynamic> schema;

  @override
  Widget build(BuildContext context) {
    final props = schema['properties'] as Map<String, dynamic>?;
    if (props == null || props.isEmpty) return const SizedBox.shrink();
    final params = props.keys.take(5).join(', ');
    final overflow = props.length > 5 ? ' ...' : '';
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: [
        _TagChip(label: 'params: $params$overflow'),
      ],
    );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
              fontFamily: 'monospace',
            ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

class _EmptySectionView extends StatelessWidget {
  const _EmptySectionView({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.inbox_rounded, size: 48, color: colorScheme.outlineVariant),
          const SizedBox(height: 12),
          Text(
            label,
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: colorScheme.onSurfaceVariant),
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
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline_rounded, size: 48, color: colorScheme.error),
            const SizedBox(height: 12),
            Text(
              l10n.mcpDetailErrorRetry,
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: onRetry,
              child: Text(l10n.commonRetry),
            ),
          ],
        ),
      ),
    );
  }
}
