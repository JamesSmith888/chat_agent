import re

file_path = '/Users/xin.y/IdeaProjects/chat_agent/lib/features/skills/presentation/pages/skill_settings_page.dart'
with open(file_path, 'r', encoding='utf-8') as f:
    text = f.read()

# Replace _showAddDialog
text = text.replace("""    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.skillsAddSkill),
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameCtrl,
                  decoration: InputDecoration(
                    labelText: l10n.skillsFormName,
                    hintText: 'e.g. math-expert',
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty) return l10n.skillsFormNameReq;
                    if (!RegExp(r'^[a-z][a-z0-9-]*$').hasMatch(v)) {
                      return l10n.skillsFormNamePattern;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: descCtrl,
                  decoration: InputDecoration(
                    labelText: l10n.skillsFormDesc,
                    hintText: l10n.skillsFormDescHint,
                  ),
                  validator: (v) =>
                      (v == null || v.isEmpty) ? l10n.skillsFormDescReq : null,
                  maxLines: 2,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: bodyCtrl,
                  decoration: InputDecoration(
                    labelText: l10n.skillsFormBody,
                    hintText: l10n.skillsFormBodyHint,
                  ),
                  validator: (v) =>
                      (v == null || v.isEmpty) ? l10n.skillsFormBodyReq : null,
                  maxLines: 8,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.skillsCancel),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState?.validate() == true) {
                Navigator.pop(ctx, true);
              }
            },
            child: Text(l10n.skillsSave),
          ),
        ],
      ),
    );""", """    final confirmed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (ctx) => Scaffold(
          appBar: AppBar(
            title: Text(l10n.skillsAddSkill),
            leading: IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.pop(ctx, false),
            ),
          ),
          body: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Form(
              key: formKey,
              child: ListView(
                children: [
                  TextFormField(
                    controller: nameCtrl,
                    decoration: InputDecoration(
                      labelText: l10n.skillsFormName,
                      hintText: 'e.g. math-expert',
                      border: const OutlineInputBorder(),
                    ),
                    validator: (v) {
                      if (v == null || v.isEmpty) return l10n.skillsFormNameReq;
                      if (!RegExp(r'^[a-z][a-z0-9-]*$').hasMatch(v)) {
                        return l10n.skillsFormNamePattern;
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: descCtrl,
                    decoration: InputDecoration(
                      labelText: l10n.skillsFormDesc,
                      hintText: l10n.skillsFormDescHint,
                      border: const OutlineInputBorder(),
                    ),
                    validator: (v) =>
                        (v == null || v.isEmpty) ? l10n.skillsFormDescReq : null,
                    maxLines: 2,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: bodyCtrl,
                    decoration: InputDecoration(
                      labelText: l10n.skillsFormBody,
                      hintText: l10n.skillsFormBodyHint,
                      border: const OutlineInputBorder(),
                      alignLabelWithHint: true,
                    ),
                    validator: (v) =>
                        (v == null || v.isEmpty) ? l10n.skillsFormBodyReq : null,
                    maxLines: 12,
                  ),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity,
                    child: SafeArea(
                      child: FilledButton(
                        onPressed: () {
                          if (formKey.currentState?.validate() == true) {
                            Navigator.pop(ctx, true);
                          }
                        },
                        child: Text(l10n.skillsSave),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );""")

# Replace _showImportDialog
text = text.replace("""    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.skillsImportSkillMd),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n.skillsImportDesc,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              Expanded(
                child: TextField(
                  controller: textCtrl,
                  maxLines: 15,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    hintText: '''---
name: my-skill
description: This is a description
---

# Your prompts here
''',
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.skillsCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.skillsImport),
          ),
        ],
      ),
    );""", """    final confirmed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (ctx) => Scaffold(
          appBar: AppBar(
            title: Text(l10n.skillsImportSkillMd),
            leading: IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.pop(ctx, false),
            ),
          ),
          body: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.skillsImportDesc,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: TextField(
                    controller: textCtrl,
                    maxLines: null,
                    expands: true,
                    textAlignVertical: TextAlignVertical.top,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      hintText: '''---
name: my-skill
description: This is a description
---

# Your prompts here
''',
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  child: SafeArea(
                    child: FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: Text(l10n.skillsImport),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );""")

# Replace _showEditDialog
text = text.replace("""    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.skillsEditSkill),
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  initialValue: skill.name,
                  decoration: InputDecoration(
                    labelText: l10n.skillsFormName,
                  ),
                  enabled: false,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: descCtrl,
                  decoration: InputDecoration(
                    labelText: l10n.skillsFormDesc,
                  ),
                  validator: (v) =>
                      (v == null || v.isEmpty) ? l10n.skillsFormDescReq : null,
                  maxLines: 2,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: bodyCtrl,
                  decoration: InputDecoration(
                    labelText: l10n.skillsFormBody,
                  ),
                  validator: (v) =>
                      (v == null || v.isEmpty) ? l10n.skillsFormBodyReq : null,
                  maxLines: 8,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.skillsCancel),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState?.validate() == true) {
                Navigator.pop(ctx, true);
              }
            },
            child: Text(l10n.skillsSave),
          ),
        ],
      ),
    );""", """    final confirmed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (ctx) => Scaffold(
          appBar: AppBar(
            title: Text(l10n.skillsEditSkill),
            leading: IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.pop(ctx, false),
            ),
          ),
          body: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Form(
              key: formKey,
              child: ListView(
                children: [
                  TextFormField(
                    initialValue: skill.name,
                    decoration: InputDecoration(
                      labelText: l10n.skillsFormName,
                      border: const OutlineInputBorder(),
                    ),
                    enabled: false,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: descCtrl,
                    decoration: InputDecoration(
                      labelText: l10n.skillsFormDesc,
                      border: const OutlineInputBorder(),
                    ),
                    validator: (v) =>
                        (v == null || v.isEmpty) ? l10n.skillsFormDescReq : null,
                    maxLines: 2,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: bodyCtrl,
                    decoration: InputDecoration(
                      labelText: l10n.skillsFormBody,
                      border: const OutlineInputBorder(),
                      alignLabelWithHint: true,
                    ),
                    validator: (v) =>
                        (v == null || v.isEmpty) ? l10n.skillsFormBodyReq : null,
                    maxLines: 12,
                  ),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity,
                    child: SafeArea(
                      child: FilledButton(
                        onPressed: () {
                          if (formKey.currentState?.validate() == true) {
                            Navigator.pop(ctx, true);
                          }
                        },
                        child: Text(l10n.skillsSave),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );""")

with open(file_path, 'w', encoding='utf-8') as f:
    f.write(text)
print("patch skill done")
