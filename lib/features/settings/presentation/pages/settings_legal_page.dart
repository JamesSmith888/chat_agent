import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../core/responsive/responsive_center.dart';

class SettingsLegalPage extends StatelessWidget {
  const SettingsLegalPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsLegal)),
      body: ResponsiveCenter(
        child: ListView(
        children: [
          const SizedBox(height: 8),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Column(
              children: [
                ListTile(
                  leading: Icon(
                    Icons.privacy_tip_outlined,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  title: Text(l10n.settingsPrivacyPolicy),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(AppConstants.privacyPolicyPath),
                ),
                const Divider(indent: 16, endIndent: 16, height: 1),
                ListTile(
                  leading: Icon(
                    Icons.gavel_rounded,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  title: Text(l10n.settingsTermsOfService),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push(AppConstants.termsOfServicePath),
                ),
              ],
            ),
          ),
        ],
      ),
      ),
    );
  }
}
