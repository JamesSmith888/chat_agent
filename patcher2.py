import re

with open('lib/features/settings/presentation/pages/settings_page.dart', 'r') as f:
    text = f.read()

# 1. Remove _AndroidAgentControlTile and _OverlayPermissionTile classes
text = re.sub(r'// ── Android Agent Control tile ──.*', '', text, flags=re.DOTALL)

# 2. Replace _buildCheckUpdateTile signature and UpdateIdle logic
old_build_check_update = '''  Widget _buildCheckUpdateTile(
    BuildContext context,
    UpdateState updateState,
    AppLocalizations l10n,
    ThemeData theme,
    ColorScheme colorScheme,
    WidgetRef ref,
  ) {'''

new_build_check_update = '''  Widget _buildCheckUpdateTile(
    BuildContext context,
    UpdateState updateState,
    AsyncValue<PackageInfo> currentVersionAsync,
    AppLocalizations l10n,
    ThemeData theme,
    ColorScheme colorScheme,
    WidgetRef ref,
  ) {'''

text = text.replace(old_build_check_update, new_build_check_update)

old_update_idle = '''      case UpdateIdle():
        trailing = const Icon(Icons.chevron_right_rounded);
        onTap = () => ref.read(updateProvider.notifier).checkForUpdate();'''

new_update_idle = '''      case UpdateIdle():
        subtitle = currentVersionAsync.when(
          data: (info) => 'v${info.version}',
          loading: () => null,
          error: (_, __) => null,
        );
        trailing = const Icon(Icons.chevron_right_rounded);
        onTap = () => ref.read(updateProvider.notifier).checkForUpdate();'''

text = text.replace(old_update_idle, new_update_idle)

# 3. Update the Android Agent Control section
old_android_sec = '''          // ── Android Agent Control section (Android-only) ──────────────────
          if (Platform.isAndroid) ...[
            const SizedBox(height: 8),
            _SectionHeader(
                label: l10n.androidAgentControlTitle,
                colorScheme: colorScheme,
                theme: theme),
            Card(
              margin:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: _AndroidAgentControlTile(colorScheme: colorScheme),
            ),
            Card(
              margin:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: _OverlayPermissionTile(colorScheme: colorScheme),
            ),
          ],

          const SizedBox(height: 8),'''

new_android_sec = '''          // Android Agent Control moved to AI Config card'''

text = text.replace(old_android_sec, new_android_sec)

# Put the Android tile inside the AI Config Card
old_ai_config_card = '''                SwitchListTile(
                  secondary: Icon(Icons.lightbulb_outline,
                      color: colorScheme.primary),
                  title: Text(l10n.aiSuggestionsEnabled),
                  value: ref.watch(chatProvider).aiSuggestionsEnabled,
                  onChanged: (v) => ref
                      .read(chatProvider.notifier)
                      .setAiSuggestionsEnabled(v),
                ),
              ],
            ),'''

new_ai_config_card = '''                SwitchListTile(
                  secondary: Icon(Icons.lightbulb_outline,
                      color: colorScheme.primary),
                  title: Text(l10n.aiSuggestionsEnabled),
                  value: ref.watch(chatProvider).aiSuggestionsEnabled,
                  onChanged: (v) => ref
                      .read(chatProvider.notifier)
                      .setAiSuggestionsEnabled(v),
                ),
                if (Platform.isAndroid) ...[
                  const Divider(indent: 16, endIndent: 16, height: 1),
                  ListTile(
                    leading: Icon(Icons.accessibility_new_rounded,
                        color: colorScheme.primary),
                    title: Text(l10n.androidAgentControlTitle),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push(AppConstants.androidAgentSettingsPath),
                  ),
                ],
              ],
            ),'''
text = text.replace(old_ai_config_card, new_ai_config_card)

# 4. Remove About section and Legal section. Add Check Update card directly after Appearance, and a textbutton for Legal
old_about_and_legal = '''          const SizedBox(height: 8),
          // ── Legal section ─────────────────────────────────────────────────────
          _SectionHeader(
              label: l10n.settingsLegal,
              colorScheme: colorScheme,
              theme: theme),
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

          const SizedBox(height: 8),
          // ── About section ──────────────────────────────────────────────────
          _SectionHeader(
              label: l10n.settingsAbout,
              colorScheme: colorScheme,
              theme: theme),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Column(
              children: [
                // Current version (read-only)
                ListTile(
                  leading: Icon(
                    Icons.info_outline_rounded,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  title: Text(l10n.settingsVersion),
                  trailing: Text(
                    currentVersionAsync.when(
                      data: (info) => 'v${info.version}',
                      loading: () => '',
                      error: (err, stack) => '',
                    ),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const Divider(indent: 16, endIndent: 16, height: 1),
                // Check for updates
                _buildCheckUpdateTile(
                    context, updateState, l10n, theme, colorScheme, ref),
              ],
            ),
          ),'''

new_about_and_legal = '''          const SizedBox(height: 8),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: _buildCheckUpdateTile(
                context, updateState, currentVersionAsync, l10n, theme, colorScheme, ref),
          ),'''

text = text.replace(old_about_and_legal, new_about_and_legal)

# 5. Add small link for Privacy & Legal at the very bottom
old_danger_zone = '''            Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: ListTile(
                leading: Icon(Icons.delete_forever_rounded,
                    color: colorScheme.error),
                title: Text(
                  l10n.settingsDeleteAccount,
                  style: TextStyle(color: colorScheme.error),
                ),
                onTap: () => _confirmDeleteAccount(context, ref, l10n),
              ),
            ),
          ],

          const SizedBox(height: 24),
        ],
      ),
    );
  }'''

new_danger_zone = '''            Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: ListTile(
                leading: Icon(Icons.delete_forever_rounded,
                    color: colorScheme.error),
                title: Text(
                  l10n.settingsDeleteAccount,
                  style: TextStyle(color: colorScheme.error),
                ),
                onTap: () => _confirmDeleteAccount(context, ref, l10n),
              ),
            ),
          ],

          const SizedBox(height: 24),
          Center(
            child: TextButton(
              onPressed: () => context.push(AppConstants.legalSettingsPath),
              child: Text(
                l10n.settingsLegal,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ),
          const SizedBox(height: 48),
        ],
      ),
    );
  }'''
text = text.replace(old_danger_zone, new_danger_zone)

old_fallback_legal = '''          const SizedBox(height: 24),
        ],
      ),
    );
  }'''

new_fallback_legal = '''          const SizedBox(height: 24),
          Center(
            child: TextButton(
              onPressed: () => context.push(AppConstants.legalSettingsPath),
              child: Text(
                l10n.settingsLegal,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ),
          const SizedBox(height: 48),
        ],
      ),
    );
  }'''

if new_danger_zone not in text:
    text = text.replace(old_fallback_legal, new_fallback_legal)

with open('lib/features/settings/presentation/pages/settings_page.dart', 'w') as f:
    f.write(text)
