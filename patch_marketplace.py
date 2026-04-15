import re

with open('lib/features/marketplace/presentation/pages/marketplace_page.dart', 'r') as f:
    text = f.read()

old_delegate = """                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: _gridCrossAxisCount(
                    MediaQuery.sizeOf(context).width,
                  ),
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                  childAspectRatio: 0.82,
                ),"""

new_delegate = """                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 300,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  mainAxisExtent: 220,
                ),"""

text = text.replace(old_delegate, new_delegate)

with open('lib/features/marketplace/presentation/pages/marketplace_page.dart', 'w') as f:
    f.write(text)
