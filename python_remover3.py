import re

def remove_inline_plan():
    with open('lib/features/chat/presentation/pages/chat_page.dart', 'r') as f:
        content = f.read()

    # Search for the _PlanProgressPanel inside the column/list.
    # It is likely inside `_MessageBubbleState` build or `_buildInterleavedContent`.
    
    # regex to remove the block:
    # if (widget.message.planSteps.isNotEmpty)
    #   _PlanProgressPanel(...)
    
    pattern = r'                  if \(message\.planSteps\.isNotEmpty\)[\s\S]*?_PlanProgressPanel\([\s\S]*?\),\n'
    new_content = re.sub(pattern, '', content)
    
    if new_content != content:
        with open('lib/features/chat/presentation/pages/chat_page.dart', 'w') as f:
            f.write(new_content)
        print("Removed _PlanProgressPanel from render list.")
    else:
        print("Could not find inline plan panel.")

remove_inline_plan()
