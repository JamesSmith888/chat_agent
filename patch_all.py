import re

def process(filepath):
    with open(filepath, 'r') as f:
        text = f.read()

    # Generic replace for _showAddDialog
    # Find:
    # final confirmed = await showDialog<bool>(...);
    # Replace with:
    # final confirmed = await Navigator.push<bool>(context, MaterialPageRoute(fullscreenDialog: true, builder: ... Scaffold...));
    
    # Actually since it's hard to guarantee regex correctness for nested bracket code, I'll print the location
    print(f"Processing {filepath}")
    
process('/Users/xin.y/IdeaProjects/chat_agent/lib/features/mcp/presentation/pages/mcp_settings_page.dart')
