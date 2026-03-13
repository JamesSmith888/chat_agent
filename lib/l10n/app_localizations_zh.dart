// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appName => 'AI 助手';

  @override
  String get loginTitle => '登录';

  @override
  String get loginSubtitle => '欢迎回来';

  @override
  String get loginButton => '登录';

  @override
  String get loginNoAccount => '还没有账号？';

  @override
  String get loginCreateAccount => '立即注册';

  @override
  String get registerTitle => '创建账号';

  @override
  String get registerSubtitle => '加入 AI 助手';

  @override
  String get registerButton => '注册';

  @override
  String get registerHasAccount => '已有账号？';

  @override
  String get registerSignIn => '去登录';

  @override
  String get fieldUsername => '用户名';

  @override
  String get fieldUsernameHint => '至少 3 个字符';

  @override
  String get fieldEmail => '邮箱';

  @override
  String get fieldPassword => '密码';

  @override
  String get fieldPasswordHint => '至少 8 个字符';

  @override
  String get fieldConfirmPassword => '确认密码';

  @override
  String get validationUsernameRequired => '请输入用户名';

  @override
  String get validationUsernameTooShort => '用户名至少需要 3 个字符';

  @override
  String get validationUsernameTooLong => '用户名最多 50 个字符';

  @override
  String get validationEmailRequired => '请输入邮箱';

  @override
  String get validationEmailInvalid => '请输入有效的邮箱地址';

  @override
  String get validationPasswordRequired => '请输入密码';

  @override
  String get validationPasswordTooShort => '密码至少需要 8 个字符';

  @override
  String get validationConfirmPasswordRequired => '请再次输入密码';

  @override
  String get validationPasswordMismatch => '两次输入的密码不一致';

  @override
  String get chatTitle => 'AI 助手';

  @override
  String get chatInputHint => '输入消息...';

  @override
  String get chatWelcomeTitle => '你好，我是你的 AI Agent';

  @override
  String get chatWelcomeSubtitle =>
      '你可以随时让我使用配置好的技能 (Skills) 与工具 (MCP) 来完成任务，或者直接和我聊天。';

  @override
  String get chatErrorSend => '发送失败，请重试';

  @override
  String get chatLoginPrompt => '登录后可保存对话历史';

  @override
  String get chatLoginButton => '登录 / 注册';

  @override
  String get chatAnonymousLimitTitle => '免费次数已用完';

  @override
  String get chatAnonymousLimitBody => '登录后即可无限使用';

  @override
  String get chatAnonymousLimitAction => '立即登录';

  @override
  String chatAnonymousBannerRemaining(int count) {
    return '免费剩余 $count 次';
  }

  @override
  String get chatAnonymousBannerRegister => '注册免费账号';

  @override
  String get chatNewConversation => '新对话';

  @override
  String get chatHistory => '历史对话';

  @override
  String get chatHistoryEmpty => '暂无历史对话';

  @override
  String get chatDeleteConversation => '删除';

  @override
  String get chatDeleteConversationConfirm => '确认删除这条对话？';

  @override
  String get chatMessageActions => '消息操作';

  @override
  String get chatMessageCopy => '复制';

  @override
  String get chatMessageCopied => '已复制到剪贴板';

  @override
  String get chatMessageCopyPlainText => '复制纯文本';

  @override
  String get chatMessageCopyMarkdown => '复制 Markdown';

  @override
  String get chatMessageEdit => '编辑并重发';

  @override
  String get chatMessageEditing => '正在编辑消息';

  @override
  String get chatMessageEditCancel => '取消编辑';

  @override
  String get chatMessageRegenerate => '重新生成';

  @override
  String chatToolCallLabel(String toolName) {
    return '调用工具：$toolName';
  }

  @override
  String get chatToolCallArgs => '参数';

  @override
  String get chatToolCallResult => '结果';

  @override
  String get chatToolCallRunning => '执行中...';

  @override
  String get settingsTitle => '设置';

  @override
  String get settingsTheme => '主题';

  @override
  String get settingsThemeLight => '浅色';

  @override
  String get settingsThemeDark => '深色';

  @override
  String get settingsThemeSystem => '跟随系统';

  @override
  String get settingsLanguage => '语言';

  @override
  String get settingsAccount => '账号';

  @override
  String get settingsLogin => '登录 / 注册';

  @override
  String get settingsLogout => '退出登录';

  @override
  String get settingsLogoutConfirm => '确认退出？';

  @override
  String get settingsLogoutConfirmYes => '退出';

  @override
  String get settingsLogoutConfirmNo => '取消';

  @override
  String get settingsUsername => '用户名';

  @override
  String get settingsEmail => '邮箱';

  @override
  String get commonCancel => '取消';

  @override
  String get commonConfirm => '确认';

  @override
  String get commonBack => '返回';

  @override
  String get commonRetry => '重试';

  @override
  String get mcpSettingsTitle => 'MCP 工具管理';

  @override
  String get mcpAddServer => '添加服务器';

  @override
  String get mcpServerName => '名称';

  @override
  String get mcpServerNameHint => '如：my-tool';

  @override
  String get mcpServerNameRequired => '请输入服务器名称';

  @override
  String get mcpServerUrl => '服务器地址 (URL)';

  @override
  String get mcpServerUrlRequired => '请输入服务器地址';

  @override
  String get mcpServerUrlInvalid => '请输入有效的 URL';

  @override
  String get mcpDeleteServer => '删除';

  @override
  String get mcpDeleteConfirm => '删除服务器';

  @override
  String mcpDeleteConfirmBody(String name) {
    return '确认删除 \"$name\"？';
  }

  @override
  String get mcpDeleteConfirmYes => '删除';

  @override
  String get mcpImportJson => '导入 JSON';

  @override
  String get mcpImportJsonHint =>
      '粘贴标准 mcpServers JSON 格式，仅支持远程 HTTP 服务器（url 字段）';

  @override
  String get mcpImportPaste => '从剪贴板粘贴';

  @override
  String get mcpImportConfirm => '导入';

  @override
  String get mcpImportInvalidJson => 'JSON 格式不正确，请检查后重试';

  @override
  String mcpImportSuccess(int imported, int skipped) {
    return '成功导入 $imported 个，跳过 $skipped 个已存在';
  }

  @override
  String mcpImportCommandSkipped(int count) {
    return '另有 $count 个本地命令类型不支持移动端已跳过';
  }

  @override
  String get mcpEmptyTitle => '尚未添加 MCP 工具';

  @override
  String get mcpEmptySubtitle => '添加远程 MCP 服务器后，AI 助手即可使用其提供的工具';

  @override
  String get mcpManageTools => 'MCP';

  @override
  String mcpDetailTitle(String name) {
    return '$name 详情';
  }

  @override
  String get mcpDetailLoading => '正在连接服务器...';

  @override
  String get mcpDetailErrorRetry => '连接失败，请重试';

  @override
  String get mcpDetailTools => '工具 (Tools)';

  @override
  String get mcpDetailResources => '资源 (Resources)';

  @override
  String get mcpDetailPrompts => '提示词 (Prompts)';

  @override
  String get mcpDetailEmpty => '无';

  @override
  String mcpDetailToolsCount(int count) {
    return '$count 个工具';
  }

  @override
  String mcpDetailResourcesCount(int count) {
    return '$count 个资源';
  }

  @override
  String mcpDetailPromptsCount(int count) {
    return '$count 个提示词';
  }

  @override
  String get mcpDetailNoDescription => '暂无描述';

  @override
  String get mcpDetailViewDetails => '查看详情';

  @override
  String get settingsAbout => '关于';

  @override
  String get settingsVersion => '版本';

  @override
  String get settingsCheckUpdate => '检查更新';

  @override
  String settingsCheckUpdateNew(String version) {
    return '发现新版本 $version';
  }

  @override
  String get settingsUpdateAvailableTitle => '发现新版本';

  @override
  String settingsUpdateAvailableContent(String version) {
    return '新版本 $version 已发布。';
  }

  @override
  String get settingsUpdateViewRelease => '查看更新';

  @override
  String get settingsUpdateLater => '稍后';

  @override
  String get settingsCheckUpdateUpToDate => '已是最新版本';

  @override
  String get settingsCheckUpdateError => '检查失败，请重试';

  @override
  String get skillsSettingsTitle => 'Agent 技能管理';

  @override
  String get skillsManageSkills => 'Agent Skills/技能';

  @override
  String get skillsAddSkill => '添加技能';

  @override
  String get skillsSkillName => '名称';

  @override
  String get skillsSkillNameHint => '如：code-review';

  @override
  String get skillsSkillNameRequired => '请输入技能名称';

  @override
  String get skillsSkillNameInvalid => '只能包含小写字母、数字和连字符，且须以字母开头';

  @override
  String get skillsSkillDescription => '描述';

  @override
  String get skillsSkillDescriptionHint => '说明这个技能的用途和适用场景';

  @override
  String get skillsSkillDescriptionRequired => '请输入技能描述';

  @override
  String get skillsSkillBody => '技能指令（Markdown）';

  @override
  String get skillsSkillBodyHint => '使用 Markdown 格式描述技能的详细指令...';

  @override
  String get skillsDeleteSkill => '删除';

  @override
  String get skillsDeleteConfirm => '删除技能';

  @override
  String skillsDeleteConfirmBody(String name) {
    return '确认删除 \"$name\"？';
  }

  @override
  String get skillsDeleteConfirmYes => '删除';

  @override
  String get skillsEditSkill => '编辑技能';

  @override
  String get skillsSave => '保存';

  @override
  String get skillsEmptyTitle => '尚未添加自定义技能';

  @override
  String get skillsEmptySubtitle => '添加技能后，AI 助手可以按需加载专属指令，更精准地执行特定任务';

  @override
  String get skillsImportSkillMd => '导入 SKILL.md';

  @override
  String get skillsImportSkillMdHint => '粘贴 SKILL.md 文件内容，系统将自动解析名称和描述';

  @override
  String get skillsImportInvalidFormat =>
      '格式不正确，请确保包含有效的 YAML frontmatter（name 和 description 字段）';

  @override
  String get skillsScriptNotSupported => '技能指令可正常使用；scripts/ 脚本执行功能暂未实现';

  @override
  String get apiconfigTitle => 'AI 模型配置';

  @override
  String get apiconfigManage => '大模型服务商(API Key)';

  @override
  String get apiconfigAdd => '添加配置';

  @override
  String get apiconfigProvider => '供应商';

  @override
  String get apiconfigApiKey => 'API Key';

  @override
  String get apiconfigApiKeyHint => '输入你的 API Key';

  @override
  String get apiconfigApiKeyRequired => '请输入 API Key';

  @override
  String get apiconfigPasteFromClipboard => '从剪贴板粘贴';

  @override
  String get apiconfigBaseUrl => '自定义 API 地址 (Base URL)';

  @override
  String get apiconfigBaseUrlHint => '如：https://api.example.com/v1';

  @override
  String get apiconfigBaseUrlRequired => '自定义网关需要填写 API 地址';

  @override
  String get apiconfigValidateAndFetch => '验证密钥并获取模型列表';

  @override
  String get apiconfigModel => '模型';

  @override
  String get apiconfigModelHint => '选择模型';

  @override
  String get apiconfigModelRequired => '请选择模型';

  @override
  String get apiconfigSave => '保存并激活';

  @override
  String get apiconfigActive => '使用中';

  @override
  String get apiconfigActivate => '设为当前';

  @override
  String get apiconfigNeedsUpdate => 'API Key 已失效，请更新';

  @override
  String get apiconfigDelete => '删除';

  @override
  String get apiconfigDeleteConfirm => '删除配置';

  @override
  String apiconfigDeleteConfirmBody(String provider) {
    return '确认删除 \"$provider\" 的配置？';
  }

  @override
  String get apiconfigDeleteConfirmYes => '删除';

  @override
  String get apiconfigDeactivate => '切回官方';

  @override
  String get apiconfigDeactivateConfirm => '切回官方默认';

  @override
  String get apiconfigDeactivateConfirmBody =>
      '将停用自有 Key，后续对话使用官方默认模型。配置不会删除，随时可以重新激活。';

  @override
  String get apiconfigEdit => '编辑配置';

  @override
  String get apiconfigCurrentKey => '当前密钥';

  @override
  String get apiconfigKeepKeyHint => '新密钥（留空则保持原密钥不变）';

  @override
  String get apiconfigValidateWithNewKey => '验证并更新模型列表';

  @override
  String chatApiConfigOwn(String provider) {
    return '自有•$provider';
  }

  @override
  String get chatApiConfigDefault => '官方默认';

  @override
  String get apiconfigSelectProvider => '选择供应商';

  @override
  String get apiconfigSelectModel => '选择模型';

  @override
  String apiconfigShowMore(int count) {
    return '展开更多 $count 个';
  }

  @override
  String get apiconfigShowLess => '收起';

  @override
  String get apiconfigEmptyTitle => '尚未添加 API Key 配置';

  @override
  String get apiconfigEmptySubtitle => '添加你自己的 API Key，使用指定供应商和模型与 AI 对话';

  @override
  String get mcpHelpTitle => '什么是 MCP？';

  @override
  String get mcpHelpContent =>
      'MCP (Model Context Protocol) 是一种让 AI 能够使用外部工具的协议。比如你可以配置一个能够读取本地文件、搜索网页或者查询数据库的工具，AI 在需要的时候就会自动使用它们来帮助你完成任务。';

  @override
  String get skillsHelpTitle => '什么是 Agent Skills？';

  @override
  String get skillsHelpContent =>
      'Agent Skills 是给 AI 预先设定的特有技能或工作流程。通俗地说，你可以把一些你经常让 AI 做的复杂任务写成一个「剧本」，之后只需要一句话触发，AI 就会按照剧本自动思考并一步步执行。';
}
