import re

with open('lib/features/chat/presentation/pages/chat_page.dart', 'r') as f:
    content = f.read()

# Replace _CitationsPanel
citation_start = content.find("class _CitationsPanel extends StatelessWidget {")
citation_end = content.find("class _CitationsPanel", citation_start + 1)
if citation_end == -1:
    # try find next class
    citation_end = content.find("class _", citation_start + 10)

# We can also just use regex to replace classes.
