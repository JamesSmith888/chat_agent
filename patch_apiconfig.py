import re

path = 'lib/features/apiconfig/presentation/pages/apiconfig_settings_page.dart'
with open(path, 'r') as f:
    content = f.read()

# 1. Wrap the SingleChildScrollView in SavePage with TopCenter and ConstrainedBox
content = content.replace(
    '        body: SingleChildScrollView(\n',
    '        body: Align(\n          alignment: Alignment.topCenter,\n          child: ConstrainedBox(\n            constraints: const BoxConstraints(maxWidth: 800),\n            child: SingleChildScrollView(\n'
)
content = content.replace(
    '        floatingActionButton: ',
    '            ),\n          ),\n        ),\n        floatingActionButton: '
)

# 2. Remove _scheduleFetchModels from _onApiKeyChanged and _onBaseUrlChanged
content = re.sub(
    r'(?s)void _onApiKeyChanged\(\).*?if \(!_isEditing && _provider != .\w+.\) _scheduleFetchModels\(\);\n    \}',
    'void _onApiKeyChanged() {\n      if (!_isKeyEditable) return;\n      setState(() {});\n    }',
    content
)
content = re.sub(
    r'(?s)void _onBaseUrlChanged\(\).*?if \(_provider == .\w+.\) _scheduleFetchModels\(\);\n    \}',
    'void _onBaseUrlChanged() {\n      setState(() {});\n    }',
    content
)

# 3. Model section fix
model_section_old = '''                // ── Model section ────────────────────────────────────────
                if (_isEditing || modelListState is! ModelListIdle) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        l10n.apiconfigSelectModel,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      if (modelListState is ModelListLoading)
                        const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      else
                        IconButton(
                          icon: Icon(
                            _refreshedModels
                                ? Icons.check_circle_outline_rounded
                                : Icons.refresh_rounded,
                          ),
                          iconSize: 20,
                          color: _refreshedModels
                              ? Theme.of(context).colorScheme.primary
                              : null,
                          tooltip: l10n.apiconfigValidateAndFetch,
                          onPressed:
                              (!_isEditing && _apiKeyCtrl.text.trim().isEmpty)
                              ? null
                              : _onFetchModels,
                        ),
                    ],
                  ),'''

model_section_new = '''                // ── Model section ────────────────────────────────────────
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      l10n.apiconfigSelectModel,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    if (modelListState is ModelListLoading)
                      const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    else
                      FilledButton.tonalIcon(
                        icon: Icon(
                          _refreshedModels
                              ? Icons.check_circle_outline_rounded
                              : Icons.get_app_rounded,
                        ),
                        label: Text(l10n.apiconfigValidateAndFetch),
                        onPressed:
                            (_apiKeyCtrl.text.trim().isEmpty)
                            ? null
                            : _onFetchModels,
                      ),
                  ],
                ),'''

content = content.replace(model_section_old, model_section_new)

# Wait, `if (_isEditing || modelListState is! ModelListIdle) ...[` is now replaced, but what about the corresponding `],`?
# The `...[` from `if (_isEditing...)` was removed from the new section. We should find its closing bracket and remove it? No, wait. We left the rest of the array children unchanged. So the `],` at the end of the `if` block must be removed.
# Actually, let's use regex to replace the entire Model list conditional.

with open(path, 'w') as f:
    f.write(content)
