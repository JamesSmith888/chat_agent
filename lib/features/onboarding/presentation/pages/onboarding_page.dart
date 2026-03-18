import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../features/chat/data/conversation_repository.dart';
import '../../../../l10n/app_localizations.dart';

class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({super.key});

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  bool _ageConfirmed = false;
  bool _termsAccepted = false;

  bool get _canProceed => _ageConfirmed && _termsAccepted;

  Future<void> _accept() async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setBool(AppConstants.onboardingSeenKey, true);
    if (mounted) context.go(AppConstants.homePath);
  }

  void _openLegalPage(String path) => context.push(path);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 48),

              // App icon
              Center(
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Icon(
                    Icons.smart_toy_outlined,
                    size: 44,
                    color: colorScheme.primary,
                  ),
                ),
              ),
              const SizedBox(height: 20),

              Text(
                l10n.onboardingWelcomeTitle,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),

              // AI disclosure card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.info_outline_rounded,
                              color: colorScheme.primary),
                          const SizedBox(width: 8),
                          Text(
                            l10n.onboardingAiDisclosureTitle,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        l10n.onboardingAiDisclosureBody,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Age gate checkbox
              _CheckboxTile(
                value: _ageConfirmed,
                onChanged: (v) => setState(() => _ageConfirmed = v ?? false),
                label: l10n.onboardingAgeConfirm,
                colorScheme: colorScheme,
                theme: theme,
              ),
              const SizedBox(height: 8),

              // Privacy Policy + ToS checkbox
              _CheckboxTile(
                value: _termsAccepted,
                onChanged: (v) => setState(() => _termsAccepted = v ?? false),
                labelWidget: RichText(
                  text: TextSpan(
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: colorScheme.onSurface),
                    children: [
                      TextSpan(text: l10n.onboardingTermsPrefix),
                      TextSpan(
                        text: l10n.onboardingPrivacyPolicy,
                        style: TextStyle(
                          color: colorScheme.primary,
                          decoration: TextDecoration.underline,
                        ),
                        recognizer: TapGestureRecognizer()
                          ..onTap = () =>
                              _openLegalPage(AppConstants.privacyPolicyPath),
                      ),
                      TextSpan(text: l10n.onboardingTermsAnd),
                      TextSpan(
                        text: l10n.onboardingTermsOfService,
                        style: TextStyle(
                          color: colorScheme.primary,
                          decoration: TextDecoration.underline,
                        ),
                        recognizer: TapGestureRecognizer()
                          ..onTap = () =>
                              _openLegalPage(AppConstants.termsOfServicePath),
                      ),
                    ],
                  ),
                ),
                colorScheme: colorScheme,
                theme: theme,
              ),

              const Spacer(),

              // Get Started button
              FilledButton(
                onPressed: _canProceed ? _accept : null,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  l10n.onboardingGetStarted,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}

class _CheckboxTile extends StatelessWidget {
  const _CheckboxTile({
    required this.value,
    required this.onChanged,
    this.label,
    this.labelWidget,
    required this.colorScheme,
    required this.theme,
  });

  final bool value;
  final ValueChanged<bool?> onChanged;
  final String? label;
  final Widget? labelWidget;
  final ColorScheme colorScheme;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!value),
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Checkbox(
              value: value,
              onChanged: onChanged,
              activeColor: colorScheme.primary,
            ),
            const SizedBox(width: 4),
            Expanded(
              child: labelWidget ??
                  Text(
                    label ?? '',
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: colorScheme.onSurface),
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
