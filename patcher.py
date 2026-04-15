import re
with open("lib/features/apiconfig/presentation/pages/apiconfig_settings_page.dart", "r") as f:
    text = f.read()

# 1. wrap body in constrained box
text = re.sub(
    r'body: SingleChildScrollView\(\n(\s*)padding:(.*?),',
    r'body: Align(\n          alignment: Alignment.topCenter,\n          child: ConstrainedBox(\n            constraints: const BoxConstraints(maxWidth: 600),\n            child: SingleChildScrollView(\n\1padding:\2,',
    text
)
# close constrained box
text = re.sub(
    r'(\s*)\),\n(\s*)floatingActionButton:',
    r'\1),\n\1  ),\n\1),\n\2floatingActionButton:',
    text
)

# 2. remove auto-fetch from text fields
text = re.sub(
    r'void _onApiKeyChanged\(\) \{\n.*?\}\n',
    r'void _onApiKeyChanged() {\n      if (!_isKeyEditable) return;\n      setState(() {});\n    }\n',
    text, flags=re.DOTALL
)

text = re.sub(
    r'void _onBaseUrlChanged\(\) \{\n.*?\}\n',
    r'void _onBaseUrlChanged() {\n      setState(() {});\n    }\n',
    text, flags=re.DOTALL
)

# 3. Model section logic
text = re.sub(
    r'if \(_isEditing \|\| modelListState is! ModelListIdle\) \.\.\.\[(.*?if \(modelListState case ModelListError\(.*?\])',
    lambda m: m.group(1),
    text, flags=re.DOTALL
)
# wait, if I remove `if (_isEditing || ...) ...[` then I must also remove `]`. Let's just do it manually.
with open("lib/features/apiconfig/presentation/pages/apiconfig_settings_page.dart", "w") as f:
    f.write(text)
