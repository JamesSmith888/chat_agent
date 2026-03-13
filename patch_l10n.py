import json

def update_json(filepath, updates):
    with open(filepath, 'r', encoding='utf-8') as f:
        data = json.load(f)
    for k, v in updates.items():
        data[k] = v
    with open(filepath, 'w', encoding='utf-8') as f:
        json.dump(data, f, ensure_ascii=False, indent=2)

update_json('/Users/xin.y/IdeaProjects/chat_agent/lib/l10n/app_zh.arb', {
    'chatWelcomeTitle': '你好，我是你的 AI Agent',
    'chatWelcomeSubtitle': '你可以随时让我使用配置好的技能 (Skills) 与工具 (MCP) 来完成任务，或者直接和我聊天。',
    'mcpManageTools': 'MCP',
    'skillsManageSkills': 'Agent Skills/技能',
    'apiconfigManage': '大模型服务商(API Key)',
    'mcpHelpTitle': '什么是 MCP？',
    'mcpHelpContent': 'MCP (Model Context Protocol) 是一种让 AI 能够使用外部工具的协议。比如你可以配置一个能够读取本地文件、搜索网页或者查询数据库的工具，AI 在需要的时候就会自动使用它们来帮助你完成任务。',
    'skillsHelpTitle': '什么是 Agent Skills？',
    'skillsHelpContent': 'Agent Skills 是给 AI 预先设定的特有技能或工作流程。通俗地说，你可以把一些你经常让 AI 做的复杂任务写成一个「剧本」，之后只需要一句话触发，AI 就会按照剧本自动思考并一步步执行。'
})

update_json('/Users/xin.y/IdeaProjects/chat_agent/lib/l10n/app_en.arb', {
    'chatWelcomeTitle': "Hi, I'm your AI Agent",
    'chatWelcomeSubtitle': 'You can ask me to use your configured Skills and tools (MCP) to complete tasks, or just chat with me.',
    'mcpManageTools': 'MCP',
    'skillsManageSkills': 'Agent Skills',
    'apiconfigManage': 'AI Provider (API Key)',
    'mcpHelpTitle': 'What is MCP?',
    'mcpHelpContent': 'MCP (Model Context Protocol) allows the AI to use external tools. For example, you can configure tools to read local files, search the web, or query databases, and the AI will automatically use them when needed to help you.',
    'skillsHelpTitle': 'What are Agent Skills?',
    'skillsHelpContent': 'Agent Skills are predefined workflows or specific abilities for the AI. Think of them as scripts for complex tasks you often ask the AI to do. Once configured, you can trigger a skill with a single sentence, and the AI will automatically follow the script step by step.'
})
