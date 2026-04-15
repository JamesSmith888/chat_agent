import re

with open('lib/features/apiconfig/presentation/pages/apiconfig_settings_page.dart', 'r') as f:
    content = f.read()

# 1. Remove the wrapping `if (_isEditing...)` and the `],` at 462
pattern_if = r'if \(_isEditing \|\| modelListState is! ModelListIdle\) \.\.\.\['
content = content.replace(pattern_if, '')

# 2. replace the IconButton snippet with FilledButton
icon_button_snippet = """                      if (modelListState is ModelListLoading)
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
                        ),"""

filled_button_snippet = """                      if (modelListState is ModelListLoading)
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
                                : Icons.download_rounded,
                            size: 16,
                          ),
                          label: Text(l10n.apiconfigValidateAndFetch),
                          style: FilledButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                          ),
                          onPressed:
                              (!_isEditing && _apiKeyCtrl.text.trim().isEmpty)
                              ? null
                              : _onFetchModels,
                        ),"""
content = content.replace(icon_button_snippet, filled_button_snippet)

with open('lib/features/apiconfig/presentation/pages/apiconfig_settings_page.dart', 'w') as f:
    f.write(content)
