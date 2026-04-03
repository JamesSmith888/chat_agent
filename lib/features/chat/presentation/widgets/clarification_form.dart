import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/app_localizations.dart';
import '../chat_notifier.dart';

/// Sentinel option value used when the user selects "Other (specify)".
/// Replaced by the typed custom text during form submission.
const _kOtherValue = '__other__';

/// Dynamic clarification form rendered when the agent calls ``ask_user``.
///
/// The server provides a form descriptor with a title, description, and a
/// list of field definitions.  This widget renders each field according to its
/// ``type``:
///   - ``single_select``  -- Radio group; when ``allow_custom=true`` an
///                           "Other (specify)" option reveals a text field.
///   - ``multi_select``   -- Checkbox list; same "Other (specify)" mechanism.
///   - ``text``           -- Free-form TextField
///   - ``confirm``        -- Yes / No buttons
///
/// On submit the filled values are sent back via [ChatNotifier.respondToInterrupt].
class ClarificationForm extends ConsumerStatefulWidget {
  const ClarificationForm({required this.interrupt, super.key});

  final InterruptData interrupt;

  @override
  ConsumerState<ClarificationForm> createState() => _ClarificationFormState();
}

class _ClarificationFormState extends ConsumerState<ClarificationForm> {
  /// Maps ``field.id`` to current value.
  ///
  /// - single_select: String (selected option value) or null
  /// - multi_select:  List(String) (selected option values)
  /// - text:          String (typed text)
  /// - confirm:       bool (true = yes, false = no)
  final Map<String, dynamic> _values = {};
  final Map<String, TextEditingController> _customControllers = {};
  final _formKey = GlobalKey<FormState>();

  List<Map<String, dynamic>> get _fields {
    final form = widget.interrupt.form;
    if (form == null) return const [];
    final raw = form['fields'];
    if (raw is List) return raw.cast<Map<String, dynamic>>();
    return const [];
  }

  @override
  void initState() {
    super.initState();
    // Initialise defaults
    for (final field in _fields) {
      final id = field['id'] as String? ?? '';
      final type = field['type'] as String? ?? 'text';
      switch (type) {
        case 'multi_select':
          _values[id] = <String>[];
        case 'confirm':
          _values[id] = null; // unset
        default:
          _values[id] = '';
      }
    }
  }

  @override
  void dispose() {
    for (final c in _customControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final result = <String, dynamic>{};
    for (final field in _fields) {
      final id = field['id'] as String? ?? '';
      final type = field['type'] as String? ?? 'text';
      final allowCustom = field['allow_custom'] as bool? ?? false;
      if (allowCustom && _customControllers.containsKey(id)) {
        final custom = _customControllers[id]!.text.trim();
        if (type == 'multi_select') {
          // Replace the sentinel with the typed custom text if present
          final selected = List<String>.from(_values[id] as List? ?? []);
          final hadOther = selected.remove(_kOtherValue);
          if (hadOther && custom.isNotEmpty) selected.add(custom);
          result[id] = selected;
          continue;
        } else if (type == 'single_select' && _values[id] == _kOtherValue) {
          // "Other" was chosen — use the typed text as the answer
          result[id] = custom.isNotEmpty ? custom : null;
          continue;
        }
      }
      result[id] = _values[id];
    }
    ref.read(chatProvider.notifier).respondToInterrupt({'fields': result});
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final form = widget.interrupt.form;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      child: Material(
        color: colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(16),
        elevation: 0,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // ── Header ────────────────────────────────────────────────
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.help_outline_rounded,
                      size: 18,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            form?['title'] as String? ??
                                l10n.interruptClarificationTitle,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if ((form?['description'] as String?)?.isNotEmpty ??
                              false) ...[
                            const SizedBox(height: 4),
                            Text(
                              form!['description'] as String,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),

                if (_fields.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Divider(height: 1),
                  const SizedBox(height: 4),
                  ..._fields.map(
                    (field) => _buildField(field, l10n, theme, colorScheme),
                  ),
                ],

                const SizedBox(height: 16),

                // ── Submit / Cancel ───────────────────────────────────────
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () =>
                          ref.read(chatProvider.notifier).cancelInterrupt(),
                      child: Text(l10n.interruptCancel),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: _submit,
                      child: Text(l10n.interruptSubmit),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildField(
    Map<String, dynamic> field,
    AppLocalizations l10n,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    final id = field['id'] as String? ?? '';
    final type = field['type'] as String? ?? 'text';
    final label = field['label'] as String? ?? id;
    final required = field['required'] as bool? ?? false;
    final options = _parseOptions(field['options']);
    final allowCustom = field['allow_custom'] as bool? ?? false;

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              if (required)
                Text(
                  '*',
                  style: TextStyle(color: colorScheme.error, fontSize: 14),
                ),
            ],
          ),
          const SizedBox(height: 6),
          switch (type) {
            'single_select' => _SingleSelectField(
              id: id,
              options: options,
              value: _values[id] as String?,
              allowCustom: allowCustom,
              required: required,
              l10n: l10n,
              controller: _customControllerFor(id),
              onChanged: (v) => setState(() => _values[id] = v),
            ),
            'multi_select' => _MultiSelectField(
              id: id,
              options: options,
              selected: (_values[id] as List?)?.cast<String>() ?? [],
              allowCustom: allowCustom,
              l10n: l10n,
              controller: _customControllerFor(id),
              onChanged: (v) => setState(() => _values[id] = v),
            ),
            'confirm' => _ConfirmField(
              id: id,
              value: _values[id] as bool?,
              required: required,
              l10n: l10n,
              onChanged: (v) => setState(() => _values[id] = v),
            ),
            _ => _TextField(
              id: id,
              value: _values[id] as String? ?? '',
              required: required,
              onChanged: (v) => setState(() => _values[id] = v),
            ),
          },
        ],
      ),
    );
  }

  TextEditingController _customControllerFor(String id) =>
      _customControllers.putIfAbsent(id, TextEditingController.new);

  List<_Option> _parseOptions(dynamic raw) {
    if (raw is! List) return const [];
    return raw.map((e) {
      if (e is Map<String, dynamic>) {
        return _Option(
          value: e['value'] as String? ?? '',
          label: e['label'] as String? ?? e['value'] as String? ?? '',
        );
      }
      return _Option(value: e.toString(), label: e.toString());
    }).toList();
  }
}

// ---------------------------------------------------------------------------
// Field sub-widgets
// ---------------------------------------------------------------------------

class _Option {
  const _Option({required this.value, required this.label});
  final String value;
  final String label;
}

class _SingleSelectField extends StatelessWidget {
  const _SingleSelectField({
    required this.id,
    required this.options,
    required this.value,
    required this.allowCustom,
    required this.required,
    required this.l10n,
    required this.controller,
    required this.onChanged,
  });

  final String id;
  final List<_Option> options;
  final String? value;
  final bool allowCustom;
  final bool required;
  final AppLocalizations l10n;
  final TextEditingController controller;
  final ValueSetter<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return RadioGroup<String>(
      groupValue: value,
      onChanged: onChanged,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ...options.map(
            (opt) => RadioListTile<String>(
              value: opt.value,
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(opt.label, style: theme.textTheme.bodyMedium),
            ),
          ),
          if (allowCustom) ...[
            RadioListTile<String>(
              value: _kOtherValue,
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(
                l10n.interruptOtherOption,
                style: theme.textTheme.bodyMedium,
              ),
            ),
            if (value == _kOtherValue) ...[
              const SizedBox(height: 4),
              TextFormField(
                controller: controller,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: l10n.interruptCustomOptionHint,
                  isDense: true,
                  border: const OutlineInputBorder(),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                ),
                validator: required
                    ? (v) => (v == null || v.trim().isEmpty)
                          ? l10n.interruptCustomOptionHint
                          : null
                    : null,
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _MultiSelectField extends StatelessWidget {
  const _MultiSelectField({
    required this.id,
    required this.options,
    required this.selected,
    required this.allowCustom,
    required this.l10n,
    required this.controller,
    required this.onChanged,
  });

  final String id;
  final List<_Option> options;
  final List<String> selected;
  final bool allowCustom;
  final AppLocalizations l10n;
  final TextEditingController controller;
  final ValueSetter<List<String>> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final otherChecked = selected.contains(_kOtherValue);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ...options.map(
          (opt) => CheckboxListTile(
            value: selected.contains(opt.value),
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: Text(opt.label, style: theme.textTheme.bodyMedium),
            onChanged: (checked) {
              final next = List<String>.from(selected);
              if (checked == true) {
                next.add(opt.value);
              } else {
                next.remove(opt.value);
              }
              onChanged(next);
            },
          ),
        ),
        if (allowCustom) ...[
          CheckboxListTile(
            value: otherChecked,
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: Text(
              l10n.interruptOtherOption,
              style: theme.textTheme.bodyMedium,
            ),
            onChanged: (checked) {
              final next = List<String>.from(selected);
              if (checked == true) {
                next.add(_kOtherValue);
              } else {
                next.remove(_kOtherValue);
              }
              onChanged(next);
            },
          ),
          if (otherChecked) ...[
            const SizedBox(height: 4),
            TextField(
              controller: controller,
              autofocus: true,
              decoration: InputDecoration(
                hintText: l10n.interruptCustomOptionHint,
                isDense: true,
                border: const OutlineInputBorder(),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
              ),
            ),
          ],
        ],
      ],
    );
  }
}

class _ConfirmField extends StatelessWidget {
  const _ConfirmField({
    required this.id,
    required this.value,
    required this.required,
    required this.l10n,
    required this.onChanged,
  });

  final String id;
  final bool? value;
  final bool required;
  final AppLocalizations l10n;
  final ValueSetter<bool?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              backgroundColor: value == true
                  ? Theme.of(context).colorScheme.primaryContainer
                  : null,
              visualDensity: VisualDensity.compact,
            ),
            onPressed: () => onChanged(true),
            child: Text(l10n.interruptConfirmYes),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              backgroundColor: value == false
                  ? Theme.of(context).colorScheme.errorContainer
                  : null,
              visualDensity: VisualDensity.compact,
            ),
            onPressed: () => onChanged(false),
            child: Text(l10n.interruptConfirmNo),
          ),
        ),
      ],
    );
  }
}

class _TextField extends StatelessWidget {
  const _TextField({
    required this.id,
    required this.value,
    required this.required,
    required this.onChanged,
  });

  final String id;
  final String value;
  final bool required;
  final ValueSetter<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      initialValue: value,
      decoration: const InputDecoration(
        isDense: true,
        border: OutlineInputBorder(),
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
      validator: required
          ? (v) => (v == null || v.trim().isEmpty) ? '此项为必填项' : null
          : null,
      onChanged: onChanged,
    );
  }
}
