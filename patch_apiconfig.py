import re

file_path = '/Users/xin.y/IdeaProjects/chat_agent/lib/features/apiconfig/presentation/pages/apiconfig_settings_page.dart'
with open(file_path, 'r', encoding='utf-8') as f:
    text = f.read()

# Replace _showSaveDialog
old_show_dialog = """  Future<void> _showSaveDialog(BuildContext context) async {
    final notifier = ref.read(apiConfigNotifierProvider.notifier);
    notifier.resetModelList();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 24,
          right: 24,
          top: 24,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: const _SaveDialogContent(),
      ),
    );
  }"""

new_show_dialog = """  Future<void> _showSaveDialog(BuildContext context) async {
    final notifier = ref.read(apiConfigNotifierProvider.notifier);
    notifier.resetModelList();

    await Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (ctx) => const _SaveDialogContent(),
      ),
    );
  }"""

text = text.replace(old_show_dialog, new_show_dialog)


# Update _SaveDialogContentState
# 1. Add timer for debounce automatically
# 2. Return Scaffold instead of direct SingleChildScrollView

old_class_start = """class _SaveDialogContentState extends ConsumerState<_SaveDialogContent> {
  final _formKey = GlobalKey<FormState>();
  final _apiKeyCtrl = TextEditingController();
  final _baseUrlCtrl = TextEditingController();
  String _provider = 'deepseek';
  String? _selectedModel;
  bool _saving = false;

  @override
  void dispose() {
    _apiKeyCtrl.dispose();
    _baseUrlCtrl.dispose();
    super.dispose();
  }"""

new_class_start = """import 'dart:async';
// --- imported dart timer inside the file if needed, but it's easier to avoid import and use Timer from dart:async

class _SaveDialogContentState extends ConsumerState<_SaveDialogContent> {
  final _formKey = GlobalKey<FormState>();
  final _apiKeyCtrl = TextEditingController();
  final _baseUrlCtrl = TextEditingController();
  String _provider = 'deepseek';
  String? _selectedModel;
  bool _saving = false;
  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    _apiKeyCtrl.addListener(_onApiKeyChanged);
    _baseUrlCtrl.addListener(_onBaseUrlChanged);
  }

  void _onApiKeyChanged() {
    if (_provider != 'custom') _scheduleFetchModels();
  }

  void _onBaseUrlChanged() {
    if (_provider == 'custom') _scheduleFetchModels();
  }

  void _scheduleFetchModels() {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(seconds: 1), () {
      if (_apiKeyCtrl.text.trim().isNotEmpty) {
        _onFetchModels();
      }
    });
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _apiKeyCtrl.dispose();
    _baseUrlCtrl.dispose();
    super.dispose();
  }"""

# ensure timer is imported
if "import 'dart:async';" not in text:
    text = text.replace("import 'package:flutter/material.dart';", "import 'package:flutter/material.dart';\nimport 'dart:async';")

text = text.replace(old_class_start, new_class_start)


# Change build method
old_build_start = """  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final notifier = ref.read(apiConfigNotifierProvider.notifier);
    final modelListState = notifier.modelListState;

    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.apiconfigAdd,
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 16),"""

new_build_start = """  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final notifier = ref.read(apiConfigNotifierProvider.notifier);
    final modelListState = notifier.modelListState;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.apiconfigAdd),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: ["""

text = text.replace(old_build_start, new_build_start)

# close Scaffold
old_build_end = """              width: double.infinity,
              child: FilledButton(
                onPressed: (_selectedModel != null && !_saving)
                    ? _onSave
                    : null,
                child: _saving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(l10n.apiconfigSave),
              ),
            ),
        ],
      ),
    );
  }"""

new_build_end = """              width: double.infinity,
              child: FilledButton(
                onPressed: (_selectedModel != null && !_saving)
                    ? _onSave
                    : null,
                child: _saving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(l10n.apiconfigSave),
              ),
            ),
        ],
      ),
    ));
  }"""

text = text.replace(old_build_end, new_build_end)


with open(file_path, 'w', encoding='utf-8') as f:
    f.write(text)
print("done")
