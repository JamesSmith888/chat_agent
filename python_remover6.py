import re

def remove_class():
    with open('lib/features/chat/presentation/pages/chat_page.dart', 'r') as f:
        content = f.read()

    pattern = r'class _PlanProgressPanel extends StatelessWidget \{[\s\S]*?Widget build\(BuildContext context\) \{[\s\S]*?\n  \}\n\}\n\n'
    
    new_content = re.sub(pattern, '', content)
    
    if new_content != content:
        with open('lib/features/chat/presentation/pages/chat_page.dart', 'w') as f:
            f.write(new_content)
        print("Removed _PlanProgressPanel class.")
    else:
        print("Could not find class.")

remove_class()
