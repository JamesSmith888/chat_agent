import re

def remove_old_citations_panel():
    with open('lib/features/chat/presentation/pages/chat_page.dart', 'r') as f:
        content = f.read()
    
    # We will find the index of 'class _CitationsPanel extends StatefulWidget {'
    # and the index of the class after it, which is '_TokenUsageBadge' or similar.
    # Actually wait! If I just look for the class definitions.

    pattern = r'/// Collapsible "参考来源" panel displayed below an assistant message that\n/// performed a web search\.  Each citation opens in an in-app browser\.\nclass _CitationsPanel extends StatefulWidget \{[\s\S]*?class _CitationsPanelState extends State<_CitationsPanel> \{[\s\S]*?\n  \}\n\}\n\n'
    
    new_content = re.sub(pattern, '', content)
    
    if new_content != content:
        with open('lib/features/chat/presentation/pages/chat_page.dart', 'w') as f:
            f.write(new_content)
        print("Removed old _CitationsPanel successfully.")
    else:
        print("Could not find _CitationsPanel.")

remove_old_citations_panel()
