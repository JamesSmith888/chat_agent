with open('old_cites_exact.txt', 'r') as f:
    old_cites = f.read()

with open('new_cites.txt', 'r') as f:
    new_cites = f.read()

with open('old_plan_exact.txt', 'r') as f:
    old_plan = f.read()

with open('new_plan.txt', 'r') as f:
    new_plan = f.read()

with open('/Users/xin.y/IdeaProjects/chat_agent/lib/features/chat/presentation/pages/chat_page.dart', 'r') as f:
    text = f.read()

text = text.replace(old_cites, new_cites)
text = text.replace(old_plan, new_plan)

with open('/Users/xin.y/IdeaProjects/chat_agent/lib/features/chat/presentation/pages/chat_page.dart', 'w') as f:
    f.write(text)

print("Patch applied.")
