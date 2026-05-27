import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/notifications/app_notifier.dart';
import '../../../../core/responsive/responsive_center.dart';
import '../../../../core/services/desktop_worker_service.dart';
import '../../../../core/services/execution_environment.dart';
import '../../../../l10n/app_localizations.dart';
import '../../data/device_auth_repository.dart';
import '../../data/remote_device_repository.dart';
import '../../domain/remote_device.dart';
import '../widgets/pairing_code_dialog.dart';

/// Manages connected desktop devices for the remote PC-control feature.
///
/// Shows all desktop PCs currently connected to the Python server under the
/// user's account.  The user can force-disconnect any device from here.
class RemoteDevicesPage extends ConsumerStatefulWidget {
  const RemoteDevicesPage({super.key});

  @override
  ConsumerState<RemoteDevicesPage> createState() => _RemoteDevicesPageState();
}

class _RemoteDevicesPageState extends ConsumerState<RemoteDevicesPage> {
  List<RemoteDevice>? _devices;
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
      final repo = ref.read(remoteDeviceRepositoryProvider);
      final devices = await repo.fetchConnectedDevices();
      if (mounted) {
        setState(() {
          _devices = devices;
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

  Future<void> _disconnect(RemoteDevice device) async {
    final l10n = AppLocalizations.of(context)!;
    try {
      final repo = ref.read(remoteDeviceRepositoryProvider);
      await repo.disconnectDevice(device.deviceId);
      await _load();
    } catch (e) {
      if (mounted) {
        ref.notify.error('${l10n.remoteDevicesDisconnectFailed}: $e');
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
      final deviceName = currentMachineDisplayName().isNotEmpty
          ? currentMachineDisplayName()
          : deviceId;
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
    final colorScheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.remoteDevicesTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _load,
            tooltip: l10n.remoteDevicesRefresh,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _generatePairingCode,
        icon: const Icon(Icons.qr_code_rounded),
        label: Text(l10n.deviceAuthPairingCodeGenerate),
      ),
      body: ResponsiveCenter(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? _ErrorView(error: _error!, onRetry: _load)
                : _DeviceList(
                    devices: _devices ?? const [],
                    colorScheme: colorScheme,
                    theme: theme,
                    l10n: l10n,
                    onDisconnect: _disconnect,
                  ),
      ),
    );
  }
}

class _DeviceList extends StatelessWidget {
  const _DeviceList({
    required this.devices,
    required this.colorScheme,
    required this.theme,
    required this.l10n,
    required this.onDisconnect,
  });

  final List<RemoteDevice> devices;
  final ColorScheme colorScheme;
  final ThemeData theme;
  final AppLocalizations l10n;
  final void Function(RemoteDevice) onDisconnect;

  @override
  Widget build(BuildContext context) {
    if (devices.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.computer_outlined,
                size: 64,
                color: colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
              ),
              const SizedBox(height: 16),
              Text(
                l10n.remoteDevicesEmpty,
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

    return ListView(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Text(
            l10n.remoteDevicesOnline(devices.length),
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Column(
            children: [
              for (var i = 0; i < devices.length; i++) ...[
                if (i > 0) const Divider(height: 1, indent: 16, endIndent: 16),
                _DeviceTile(
                  device: devices[i],
                  colorScheme: colorScheme,
                  onDisconnect: () => onDisconnect(devices[i]),
                ),
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Text(
            l10n.remoteDevicesHint,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}

class _DeviceTile extends StatelessWidget {
  const _DeviceTile({
    required this.device,
    required this.colorScheme,
    required this.onDisconnect,
  });

  final RemoteDevice device;
  final ColorScheme colorScheme;
  final VoidCallback onDisconnect;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final connectedTime = _formatDateTime(device.connectedAt.toLocal());
    return ListTile(
      leading: Icon(Icons.computer_rounded, color: colorScheme.primary),
      title: Text('PC \u2026${device.shortId}'),
      subtitle: Text(connectedTime),
      trailing: IconButton(
        icon: Icon(Icons.link_off_rounded, color: colorScheme.error),
        tooltip: l10n.remoteDevicesDisconnect,
        onPressed: onDisconnect,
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
            const SizedBox(height: 16),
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
