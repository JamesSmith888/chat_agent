import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../l10n/app_localizations.dart';
import '../../data/marketplace_repository.dart';
import '../../domain/marketplace_item.dart';

class ThirdPartyRegistriesPage extends ConsumerStatefulWidget {
  const ThirdPartyRegistriesPage({super.key});

  @override
  ConsumerState<ThirdPartyRegistriesPage> createState() =>
      _ThirdPartyRegistriesPageState();
}

class _ThirdPartyRegistriesPageState
    extends ConsumerState<ThirdPartyRegistriesPage> {
  List<MarketplaceRegistry>? _registries;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final repos = ref.read(marketplaceRepositoryProvider);
      final list = await repos.getRegistries();
      if (mounted)
        setState(() {
          _registries = list;
          _loading = false;
        });
    } catch (e) {
      if (mounted)
        setState(() {
          _error = e.toString();
          _loading = false;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.marketplaceRegistriesTitle)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? _ErrorView(message: _error!, onRetry: _load)
          : _RegistriesList(registries: _registries ?? const [], l10n: l10n),
    );
  }
}

// ─────────────────────────── Sub-widgets ────────────────────────────────────

class _RegistriesList extends StatelessWidget {
  const _RegistriesList({required this.registries, required this.l10n});

  final List<MarketplaceRegistry> registries;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    if (registries.isEmpty) {
      return Center(child: Text(l10n.marketplaceNoItems));
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          l10n.marketplaceRegistriesSubtitle,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 16),
        ...registries.map(
          (r) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _RegistryCard(registry: r, l10n: l10n),
          ),
        ),
      ],
    );
  }
}

class _RegistryCard extends StatelessWidget {
  const _RegistryCard({required this.registry, required this.l10n});

  final MarketplaceRegistry registry;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final typeLabel = _typeLabel(registry.registryType, l10n);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Name + type badge row ─────────────────────────────────
            Row(
              children: [
                Expanded(
                  child: Text(
                    registry.name,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    typeLabel,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSecondaryContainer,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            // ── Description ───────────────────────────────────────────
            if (registry.description != null &&
                registry.description!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                registry.description!,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            // ── URL + open button ─────────────────────────────────────
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    registry.url,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontFamily: 'monospace',
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.tonal(
                  onPressed: () => _openUrl(context, registry.url, l10n),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(l10n.marketplaceOpenInBrowser),
                      const SizedBox(width: 4),
                      const Icon(Icons.open_in_new_rounded, size: 14),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _typeLabel(String type, AppLocalizations l10n) {
    return switch (type.toUpperCase()) {
      'MCP' => 'MCP',
      'SKILL' => l10n.marketplaceSkill,
      _ => l10n.marketplaceRegistryTypeBoth,
    };
  }

  Future<void> _openUrl(
    BuildContext context,
    String url,
    AppLocalizations l10n,
  ) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.marketplaceOpenFailed),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off_rounded,
              size: 48,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.tonal(
              onPressed: onRetry,
              child: Text(l10n.retryButton),
            ),
          ],
        ),
      ),
    );
  }
}
