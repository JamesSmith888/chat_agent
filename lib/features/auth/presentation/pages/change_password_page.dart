import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../l10n/app_localizations.dart';
import '../change_password_notifier.dart';

class ChangePasswordPage extends ConsumerStatefulWidget {
  const ChangePasswordPage({super.key});

  @override
  ConsumerState<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends ConsumerState<ChangePasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _currentCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  bool _currentObscure = true;
  bool _newObscure = true;
  bool _confirmObscure = true;

  @override
  void dispose() {
    _currentCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    await ref
        .read(changePasswordProvider.notifier)
        .changePassword(_currentCtrl.text, _newCtrl.text);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;

    ref.listen<ChangePasswordState>(changePasswordProvider, (_, state) {
      if (state is ChangePasswordSuccess) {
        ref.read(changePasswordProvider.notifier).reset();
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.changePasswordSuccess)));
        Navigator.of(context).pop();
      } else if (state is ChangePasswordError) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(state.message),
            backgroundColor: colorScheme.error,
          ),
        );
        ref.read(changePasswordProvider.notifier).reset();
      }
    });

    final state = ref.watch(changePasswordProvider);
    final isLoading = state is ChangePasswordLoading;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.changePasswordTitle)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ── Current password ────────────────────────────────────
                TextFormField(
                  controller: _currentCtrl,
                  obscureText: _currentObscure,
                  textInputAction: TextInputAction.next,
                  enabled: !isLoading,
                  decoration: InputDecoration(
                    labelText: l10n.changePasswordCurrentPassword,
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _currentObscure
                            ? Icons.visibility_off_rounded
                            : Icons.visibility_rounded,
                      ),
                      onPressed: () =>
                          setState(() => _currentObscure = !_currentObscure),
                    ),
                  ),
                  validator: (v) => (v == null || v.isEmpty)
                      ? l10n.changePasswordCurrentRequired
                      : null,
                ),
                const SizedBox(height: 16),

                // ── New password ─────────────────────────────────────────
                TextFormField(
                  controller: _newCtrl,
                  obscureText: _newObscure,
                  textInputAction: TextInputAction.next,
                  enabled: !isLoading,
                  decoration: InputDecoration(
                    labelText: l10n.changePasswordNewPassword,
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _newObscure
                            ? Icons.visibility_off_rounded
                            : Icons.visibility_rounded,
                      ),
                      onPressed: () =>
                          setState(() => _newObscure = !_newObscure),
                    ),
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty) {
                      return l10n.changePasswordNewRequired;
                    }
                    if (v.length < 8) return l10n.changePasswordNewTooShort;
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // ── Confirm new password ─────────────────────────────────
                TextFormField(
                  controller: _confirmCtrl,
                  obscureText: _confirmObscure,
                  textInputAction: TextInputAction.done,
                  enabled: !isLoading,
                  onFieldSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    labelText: l10n.changePasswordConfirmPassword,
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _confirmObscure
                            ? Icons.visibility_off_rounded
                            : Icons.visibility_rounded,
                      ),
                      onPressed: () =>
                          setState(() => _confirmObscure = !_confirmObscure),
                    ),
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty) {
                      return l10n.changePasswordConfirmRequired;
                    }
                    if (v != _newCtrl.text) return l10n.changePasswordMismatch;
                    return null;
                  },
                ),
                const SizedBox(height: 32),

                // ── Save button ──────────────────────────────────────────
                FilledButton(
                  onPressed: isLoading ? null : _submit,
                  child: isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(l10n.changePasswordSave),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
