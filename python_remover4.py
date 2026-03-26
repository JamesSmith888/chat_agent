import re

def remove_inline_plan():
    with open('lib/features/chat/presentation/pages/chat_page.dart', 'r') as f:
        content = f.read()

    pattern = r'                  // Inline plan panel shown only for completed messages\.[\s\S]*?if \(message\.planSteps\.isNotEmpty && !message\.isStreaming\)\n                    _PlanProgressPanel\([\s\S]*?isStreaming: false,\n                    \),\n'
    new_content = re.sub(pattern, '', content)
    
    if new_content != content:
        with open('lib/features/chat/presentation/pages/chat_page.dart', 'w') as f:
            f.write(new_content)
        print("Removed _PlanProgressPanel from render list.")
    else:
        print("Could not find inline plan panel.")

remove_inline_plan()
