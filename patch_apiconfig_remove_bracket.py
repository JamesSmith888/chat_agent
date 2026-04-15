import re

with open('lib/features/apiconfig/presentation/pages/apiconfig_settings_page.dart', 'r') as f:
    lines = f.readlines()

new_lines = []
found = False
for i, line in enumerate(lines):
    if not found and i > 450 and "]," in line and "]" == line.strip():
        # wait, line 462 is `                ],`
        if line.strip() == "],":
            found = True
            continue
    new_lines.append(line)

with open('lib/features/apiconfig/presentation/pages/apiconfig_settings_page.dart', 'w') as f:
    f.writelines(new_lines)
