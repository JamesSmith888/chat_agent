import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/notifications/app_notifier.dart';
import '../../../../core/responsive/responsive_center.dart';
import '../../../../core/services/desktop_worker_service.dart';
import '../../../../core/services/execution_environment.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../l10n/app_localizations.dart';
import '../../data/device_auth_repository.dart';
import '../../domain/device_authorization.dart';
import '../widgets/pairing_code_dialog.dart';

/// Manages device authorization records — shows which devices are authorized
/// for remote control and allows revoking access.
class DeviceAuthPage extends ConsumerStatefulWidget {
  const DeviceAuthPage({super.key});

  @override
  ConsumerState<DeviceAuthPage> createState() => _DeviceAuthPageState();
}

class _DeviceAuthPageState extends ConsumerState<DeviceAuthPage> {
  List<DeviceAuthorization> _controlled = const [];
  List<DeviceAuthorization> _owned = const [];
  bool _loading = true;
  String? _error;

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
      final repo = ref.read(deviceAuthRepositoryProvider);
      final results = await Future.wait([
        repo.listControlled(),
        repo.listOwned(),
      ]);
      if (mounted) {
        setState(() {
          _controlled = results[0];
          _owned = results[1];
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      }
    }
  }

  Future<void> _revoke(DeviceAuthorization auth) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deviceAuthRevokeConfirmTitle),
        content: Text(l10n.deviceAuthRevokeConfirmBody(auth.deviceName)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.deviceAuthRevokeAction),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      final repo = ref.read(deviceAuthRepositoryProvider);
      await repo.revoke(auth.id);
      ref.notify.success(l10n.deviceAuthRevokeSuccess);
      await _load();
    } catch (e) {
      if (mounted) {
        ref.notify.error('${l10n.deviceAuthRevokeFailed}: $e');
      }
    }
  }

  Future<void> _generatePairingCode() async {
    final l10n = AppLocalizations.of(context)!;
    final deviceId = await DesktopWorkerService.localHostDeviceId();
    if (!mounted) return;
    if (deviceId == null || deviceId.isEmpty) {
      ref.notify.info(l10n.remoteDevicesNotConnected);
      return;
    }
    try {
      final repo = ref.read(deviceAuthRepositoryProvider);
      final rawName = currentMachineDisplayName();
      final deviceName = rawName.isNotEmpty ? rawName : deviceId;
      final result = await repo.createPairingCode(deviceId, deviceName);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (_) => PairingCodeDialog(result: result),
      );
    } catch (e) {
      if (mounted) {
        ref.notify.error('${l10n.deviceAuthPairingCodeError}: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.deviceAuthTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.qr_code_rounded),
            onPressed: _generatePairingCode,
            tooltip: l10n.deviceAuthPairingCodeGenerate,
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _load,
            tooltip: l10n.remoteDevicesRefresh,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? _ErrorView(error: _error!, onRetry: _load)
                : _buildContent(context, l10n),
      ),
    );
  }

  Widget _buildContent(BuildContext context, AppLocalizations l10n) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isEmpty = _controlled.isEmpty && _owned.isEmpty;

    if (isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.security_rounded,
                size: 64,
                color: colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                l10n.deviceAuthEmpty,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return ResponsiveCenter(
      child: ListView(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        children: [
          if (_controlled.isNotEmpty) ...[
            _SectionHeader(
              title: l10n.deviceAuthSectionControlled,
              count: _controlled.length,
            ),
            _AuthCard(
              authorizations: _controlled,
              onRevoke: _revoke,
              isOwned: false,
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (_owned.isNotEmpty) ...[
            _SectionHeader(
              title: l10n.deviceAuthSectionOwned,
              count: _owned.length,
            ),
            _AuthCard(
              authorizations: _owned,
              onRevoke: _revoke,
              isOwned: true,
            ),
          ],
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.count});

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: Text(
        '$title ($count)',
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _AuthCard extends StatelessWidget {
  const _AuthCard({
    required this.authorizations,
    required this.onRevoke,
    required this.isOwned,
  });

  final List<DeviceAuthorization> authorizations;
  final void Function(DeviceAuthorization) onRevoke;
  final bool isOwned;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Column(
        children: [
          for (var i = 0; i < authorizations.length; i++) ...[
            if (i > 0) const Divider(height: 1, indent: 16, endIndent: 16),
            _AuthTile(
              auth: authorizations[i],
              onRevoke: () => onRevoke(authorizations[i]),
              isOwned: isOwned,
            ),
          ],
        ],
      ),
    );
  }
}

class _AuthTile extends StatelessWidget {
  const _AuthTile({
    required this.auth,
    required this.onRevoke,
    required this.isOwned,
  });

  final DeviceAuthorization auth;
  final VoidCallback onRevoke;
  final bool isOwned;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);
    final subtitle = auth.createdAt != null
        ? _formatDateTime(auth.createdAt!.toLocal())
        : '';

    return ListTile(
      leading: Icon(
        isOwned ? Icons.phone_android_rounded : Icons.computer_rounded,
        color: colorScheme.primary,
      ),
      title: Text(
        auth.deviceName.isNotEmpty ? auth.deviceName : 'PC …${auth.shortDeviceId}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        '${auth.grantTypeLabel} · $subtitle',
        style: theme.textTheme.bodySmall?.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
      ),
      trailing: IconButton(
        icon: Icon(Icons.delete_outline_rounded, color: colorScheme.error),
        tooltip: l10n.deviceAuthRevokeAction,
        onPressed: onRevoke,
      ),
    );
  }

  String _formatDateTime(DateTime dt) {
    final y = dt.year.toString();
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$y-$m-$d $h:$min';
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.error, required this.onRetry});

  final String error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              error,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.error,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            FilledButton.tonal(
              onPressed: onRetry,
              child: Text(l10n.retry),
            ),
          ],
        ),
      ),
    );
  }
}
