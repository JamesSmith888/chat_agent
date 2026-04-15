import re
with open('lib/features/marketplace/presentation/pages/marketplace_page.dart', 'r') as f:
    text = f.read()

text = re.sub(r'/// Returns the number of columns.*?int _gridCrossAxisCount\(double width\) \{\n.*?\n.*?\n.*?\n\}\n', '', text, flags=re.DOTALL)

with open('lib/features/marketplace/presentation/pages/marketplace_page.dart', 'w') as f:
    f.write(text)
