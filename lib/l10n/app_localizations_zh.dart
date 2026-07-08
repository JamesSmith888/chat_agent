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
  String get composerHintSupplement => '继续补充给 Agent…';

  @override
  String get supplementSendTooltip => '发送补充（长按选择模式）';

  @override
  String get supplementMenuSteer => '立即注入到当前回合';

  @override
  String get supplementMenuEnqueue => '排队，结束后自动续发';

  @override
  String get supplementAckedSteered => '已注入当前回合';

  @override
  String get supplementAckedEnqueued => '已排队，结束后自动发送';

  @override
  String get supplementBubbleBadge => '↩ 补充';

  @override
  String get supplementBubbleAcknowledged => '✓ 已采纳';

  @override
  String get supplementBubbleAutoSent => '↩ 自动续发';

  @override
  String get supplementRejectedQueueFull => '补充队列已满，请稍后再试';

  @override
  String get supplementRejectedRateLimited => '补充请求过于频繁，请稍后再试';

  @override
  String get supplementRejectedTextTooLong => '补充内容过长';

  @override
  String get agentLearnedUndo => '撤销';

  @override
  String get agentLearnedUndoSuccess => '已撤销';

  @override
  String get agentLearnedUndoFailed => '撤销失败';

  @override
  String get chatWelcomeTitle => '你好，我是你的 AI Agent';

  @override
  String get chatWelcomeSubtitle =>
      '我可以帮你规划任务、检索资料、生成图文、运行代码、操控你的电脑或手机，并把经验沉淀为长期记忆。\n直接说出你的目标，我会自己挑选合适的技能与工具。';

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
  String get chatTimeJustNow => '刚刚';

  @override
  String chatTimeMinutesAgo(int count) {
    return '$count 分钟前';
  }

  @override
  String chatTimeHoursAgo(int count) {
    return '$count 小时前';
  }

  @override
  String chatTimeDaysAgo(int count) {
    return '$count 天前';
  }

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
  String get chatResumePlan => '继续执行';

  @override
  String get chatScrollToBottom => '回到底部';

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
  String get chatToolCallTerminated => '已终止';

  @override
  String get chatSubagentProgressTitle => '子 Agent 进度';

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
  String get commonError => '操作失败，请重试';

  @override
  String get notificationViewDetails => '查看详情';

  @override
  String get notificationCollapseDetails => '收起详情';

  @override
  String get notificationDismiss => '关闭';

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
      '粘贴标准 mcpServers JSON 格式。远程服务器（url 字段）导入到此处；桌面端本地 stdio 服务器（command 字段）导入到「本地」标签页。';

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
  String get settingsUpdateNow => '立即更新';

  @override
  String settingsUpdateDownloading(int progress) {
    return '正在下载... $progress%';
  }

  @override
  String get settingsUpdateReadyToInstall => '下载完成，可以安装';

  @override
  String get settingsUpdateInstallNow => '立即安装';

  @override
  String get settingsUpdateInstallLater => '稍后安装';

  @override
  String get settingsUpdateCancelDownload => '取消下载';

  @override
  String get settingsUpdateOpenDmg => '打开安装包';

  @override
  String get settingsUpdateOpenDmgLater => '稍后安装';

  @override
  String get settingsUpdateMacOsReadyHint =>
      '点击「打开安装包」后，将应用拖入 Applications 文件夹即可完成安装。';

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
  String get skillsSkillBodySourceMode => '原文';

  @override
  String get skillsSkillBodyPreviewMode => '预览';

  @override
  String get skillsSkillBodyPreviewEmpty => '暂无技能指令可预览';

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
  String get skillsFiles => '附属文件（Tier 3）';

  @override
  String get skillsFilesHint => '按需加载的参考文档、脚本等，Agent 可通过 read_skill_file 工具读取';

  @override
  String get skillsAddFile => '添加文件';

  @override
  String get skillsEditFile => '编辑文件';

  @override
  String get skillsFileName => '文件路径';

  @override
  String get skillsFileNameHint => '如：references/api.md 或 scripts/extract.py';

  @override
  String get skillsFileNameRequired => '请输入文件路径';

  @override
  String get skillsFileNameInvalid => '路径不能包含 .. 或以 / 开头';

  @override
  String get skillsFileContent => '文件内容';

  @override
  String get skillsFileContentHint => '输入文件内容（支持任意文本格式）';

  @override
  String get skillsFileContentRequired => '请输入文件内容';

  @override
  String get skillsFileDeleteConfirm => '确认删除该文件？';

  @override
  String get skillsFileSaved => '文件已保存';

  @override
  String get skillsOptionalFields => '可选字段（遵循 Agent Skills 规范）';

  @override
  String get skillsLicense => '许可证';

  @override
  String get skillsLicenseHint => '如：MIT、Apache-2.0';

  @override
  String get skillsCompatibility => '环境要求';

  @override
  String get skillsCompatibilityHint => '如：需要 Python 3.14+、macOS only';

  @override
  String get skillsAllowedTools => '允许的工具';

  @override
  String get skillsAllowedToolsHint => '逗号分隔的工具名，如：web_search, fetch_url';

  @override
  String get skillsMetadata => '运行时配置';

  @override
  String get skillsMetadataEmpty => '无运行时配置';

  @override
  String get skillsAllowedToolsBadge => '限工具';

  @override
  String get skillsMetadataBadge => '配置';

  @override
  String get skillsFileSaving => '正在保存文件…';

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
  String get apiconfigSave => '保存';

  @override
  String get apiconfigAdvancedOptions => '高级选项';

  @override
  String get apiconfigLabel => '备注名称';

  @override
  String get apiconfigLabelHint => '可选，便于区分该配置';

  @override
  String get apiconfigSwitchKey => '切换 Key';

  @override
  String get apiconfigActive => '使用中';

  @override
  String get apiconfigActivate => '使用此配置';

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
  String get apiconfigDeactivate => '停用';

  @override
  String get apiconfigDeactivateConfirm => '停用此配置';

  @override
  String get apiconfigDeactivateConfirmBody =>
      '将停用自有 Key，后续对话恢复使用平台默认模型。配置会保留，可随时重新启用。';

  @override
  String get apiconfigSavedAndActivated => '配置已保存并启用';

  @override
  String get apiconfigSavedOfferUse => '配置已保存。';

  @override
  String get apiconfigUseNow => '立即使用';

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
  String get chatApiConfigDefault => '默认';

  @override
  String get apiconfigSelectProvider => '选择供应商';

  @override
  String get apiconfigSelectModel => '选择模型';

  @override
  String apiconfigShowMore(int count) {
    return '展开更多 $count 个';
  }

  @override
  String get apiconfigSearchModel => '搜索模型...';

  @override
  String get apiconfigNoMatchingModels => '无匹配模型';

  @override
  String get apiconfigShowLess => '收起';

  @override
  String get apiconfigCustomModelHint => '输入模型名称，如 gpt-4o';

  @override
  String get apiconfigCustomModelEmpty => '该服务未提供模型列表，请手动输入模型名称';

  @override
  String get apiconfigVisionModel => '视觉模型';

  @override
  String get apiconfigVisionModelHint => '用于图片内容分析的专用模型，未设置则使用对话模型';

  @override
  String get apiconfigVisionModelUseCurrent => '一键使用当前模型';

  @override
  String get apiconfigVisionModelNotSet => '未设置';

  @override
  String get apiconfigContextWindow => '上下文窗口';

  @override
  String get apiconfigContextWindowHint =>
      '模型最大输入 token 数。留空则由系统根据厂商接口返回或内置识别表自动推断。';

  @override
  String get apiconfigContextWindowEditHint => 'Token 数（例如 200000）';

  @override
  String get apiconfigContextWindowReset => '恢复为自动';

  @override
  String get apiconfigContextWindowSourceApi => '来自厂商';

  @override
  String get apiconfigContextWindowSourceInferred => '推断值';

  @override
  String get apiconfigContextWindowSourceManual => '手动设置';

  @override
  String get apiconfigContextWindowSourceUnknown => '未知';

  @override
  String get apiconfigContextWindowInvalid => '请输入正整数（最大 2,000,000）';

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

  @override
  String get attachmentPickerTitle => '添加附件';

  @override
  String get attachmentPickerImage => '图片';

  @override
  String get attachmentPickerCamera => '拍照';

  @override
  String get attachmentPickerDocument => '文档';

  @override
  String get attachmentPickerAudio => '音频';

  @override
  String get attachmentSizeExceeded => '文件过大，已跳过（最大 7 MB）';

  @override
  String get attachmentCountExceeded => '附件数量已达上限（最多 10 个）';

  @override
  String get clipboardPasteUnsupportedFile =>
      '剪贴板中的文件暂不支持，请选择 docx、xlsx、xls、txt、md 或 csv 文档。';

  @override
  String get clipboardPastePartialUnsupported => '部分剪贴板文件因格式或大小限制未添加。';

  @override
  String get settingsAiConfig => 'AI 配置';

  @override
  String get settingsAppearance => '外观';

  @override
  String get settingsDangerZone => '危险区域';

  @override
  String get settingsPersonalization => '个性化';

  @override
  String get settingsGroupCapabilities => 'AI 能力';

  @override
  String get settingsGroupCapabilitiesHint => '扩展模型能用的工具与提示词';

  @override
  String get settingsGroupData => '数据与隐私';

  @override
  String get settingsGroupDataHint => '管理你的密钥、记忆与通知';

  @override
  String get settingsGroupAdvanced => '高级';

  @override
  String get settingsGroupAdvancedHint => '远程设备、工具授权与平台特性';

  @override
  String get languageZh => '中文';

  @override
  String get languageEn => 'EN';

  @override
  String get systemPromptTitle => '自定义提示词';

  @override
  String get systemPromptManage => '自定义提示词';

  @override
  String get systemPromptHelpTitle => '什么是自定义提示词？';

  @override
  String get systemPromptHelpContent =>
      '自定义提示词会在每次对话开始前自动注入，用于调整 AI 的回复风格、语气或设定特定角色。例如：请始终用简洁的中文回答，或你是一个专业的法律顾问。留空则使用默认行为。';

  @override
  String get systemPromptPageTitle => '自定义提示词';

  @override
  String get systemPromptHint => '例如：请始终用简洁的中文回答，回复时使用 Markdown 格式...';

  @override
  String get systemPromptPlaceholder => '未设置，使用默认行为';

  @override
  String get systemPromptSave => '保存';

  @override
  String get systemPromptClear => '清除';

  @override
  String get systemPromptSaved => '已保存';

  @override
  String get systemPromptCleared => '已清除';

  @override
  String systemPromptCharCount(int count, int max) {
    return '$count / $max 字符';
  }

  @override
  String get onboardingWelcomeTitle => '欢迎使用 AI 助手';

  @override
  String get onboardingAiDisclosureTitle => 'AI 内容说明';

  @override
  String get onboardingAiDisclosureBody =>
      '本应用通过第三方 AI 服务（如 DeepSeek、OpenAI 等）生成回复。AI 生成的内容可能不准确，请勿将其用于专业医疗、法律或金融决策。内容不代表开发者立场。';

  @override
  String get onboardingAgeConfirm => '我确认我已年满 18 周岁';

  @override
  String get onboardingTermsPrefix => '我已阅读并同意';

  @override
  String get onboardingPrivacyPolicy => '隐私政策';

  @override
  String get onboardingTermsAnd => '和';

  @override
  String get onboardingTermsOfService => '服务条款';

  @override
  String get onboardingGetStarted => '开始使用';

  @override
  String get settingsLegal => '隐私与法律';

  @override
  String get settingsPrivacyPolicy => '隐私政策';

  @override
  String get settingsTermsOfService => '服务条款';

  @override
  String get settingsDeleteAccount => '删除账号';

  @override
  String get settingsDeleteAccountConfirmTitle => '确认删除账号';

  @override
  String get settingsDeleteAccountConfirmBody =>
      '此操作将永久删除你的账号及所有相关数据，且无法撤销。请输入密码以确认：';

  @override
  String get settingsDeleteAccountPasswordHint => '输入密码';

  @override
  String get settingsDeleteAccountConfirmYes => '永久删除';

  @override
  String get settingsDeleteAccountSuccess => '账号已删除';

  @override
  String get interruptToolAuthTitle => '操作授权申请';

  @override
  String get interruptApprove => '授权';

  @override
  String get interruptDeny => '拒绝';

  @override
  String get interruptRiskHigh => '高风险';

  @override
  String get interruptRiskMedium => '中风险';

  @override
  String get interruptRiskLow => '低风险';

  @override
  String get interruptClarificationTitle => '需要更多信息';

  @override
  String get interruptSubmit => '提交';

  @override
  String get interruptCancel => '取消';

  @override
  String get interruptResuming => '正在继续...';

  @override
  String get interruptCustomOptionHint => '请填写自定义内容';

  @override
  String get interruptOtherOption => '其他（请说明）';

  @override
  String get interruptConfirmYes => '是';

  @override
  String get interruptConfirmNo => '否';

  @override
  String get mcpRequiresAuth => '需要授权';

  @override
  String get mcpRequiresAuthHint => '启用后，AI 调用此服务器的工具前会先请求用户授权';

  @override
  String get mcpHeaders => '自定义请求头';

  @override
  String get mcpHeadersHint => '用于身份认证的 HTTP 头，如 Authorization、X-API-Key 等';

  @override
  String get mcpAddHeader => '添加请求头';

  @override
  String get mcpEditHeader => '编辑请求头';

  @override
  String get mcpHeaderKey => 'Header 名称';

  @override
  String get mcpHeaderKeyHint => '如：Authorization、X-API-Key';

  @override
  String get mcpHeaderValue => 'Header 值';

  @override
  String get mcpHeaderValueHint => '如：Bearer your-token-here';

  @override
  String get mcpHeaderKeyRequired => '请输入 Header 名称';

  @override
  String get mcpHeaderValueRequired => '请输入 Header 值';

  @override
  String mcpHeadersCount(int count) {
    return '$count 个自定义请求头';
  }

  @override
  String get mcpEdit => '编辑服务器';

  @override
  String get mcpCommonHeaderBearerToken => 'Authorization: Bearer Token';

  @override
  String get mcpCommonHeaderApiKey => 'X-API-Key';

  @override
  String get mcpRemoteServersTab => '远程';

  @override
  String get mcpLocalServersTab => '本地';

  @override
  String get mcpLocalAddServer => '添加本地服务器';

  @override
  String get mcpLocalEmptyTitle => '暂无本地 MCP 服务器';

  @override
  String get mcpLocalEmptySubtitle =>
      '添加本地 stdio MCP 服务器（如 npx @modelcontextprotocol/server-filesystem），让 AI 在您的 PC 上使用工具';

  @override
  String get mcpLocalServerCommand => '命令';

  @override
  String get mcpLocalServerCommandHint => '如 npx、uvx、python 或绝对路径';

  @override
  String get mcpLocalServerCommandRequired => '请输入命令';

  @override
  String get mcpLocalServerArgs => '参数';

  @override
  String get mcpLocalServerArgsHint =>
      '如 -y @modelcontextprotocol/server-filesystem ~/Desktop';

  @override
  String get mcpLocalServerRunning => '运行中';

  @override
  String get mcpLocalServerStopped => '已停止';

  @override
  String get mcpLocalServerStarting => '启动中';

  @override
  String get mcpLocalServerError => '错误';

  @override
  String get mcpLocalServerStart => '启动';

  @override
  String get mcpLocalServerStop => '停止';

  @override
  String get mcpLocalDeleteServer => '删除';

  @override
  String get mcpLocalDeleteConfirm => '删除服务器';

  @override
  String mcpLocalDeleteConfirmBody(String name) {
    return '删除 \"$name\"？';
  }

  @override
  String get mcpLocalDeleteConfirmYes => '删除';

  @override
  String mcpLocalToolsCount(int count) {
    return '已就绪 $count 个工具';
  }

  @override
  String get mcpImportJsonHintWithLocal =>
      '粘贴标准 mcpServers JSON。支持远程服务器（url 字段）和本地 stdio 服务器（command 字段）。';

  @override
  String get memoryTitle => '记忆管理';

  @override
  String get memoryManage => 'AI 记忆';

  @override
  String get memoryEmptyTitle => '还没有存储任何记忆';

  @override
  String get memoryEmptySubtitle => 'AI 助手会在对话中自动学习并记住重要信息';

  @override
  String get memoryDeleteError => '删除失败，请重试';

  @override
  String get memoryClearAll => '清除全部';

  @override
  String get memoryClearAllConfirm => '确认清除所有记忆？此操作无法撤销。';

  @override
  String get memoryClearAllSuccess => '全部记忆已清除';

  @override
  String get memoryTypeAll => '全部';

  @override
  String get memoryTypeProfile => '个人信息';

  @override
  String get memoryTypeNote => '备注';

  @override
  String get memoryTypeEpisodic => '历史事件';

  @override
  String get memoryTypeProcedural => '行为规则';

  @override
  String get memoryTypeSummary => '对话摘要';

  @override
  String get chatTokens => 'tokens';

  @override
  String get chatTokenUsageDetail => 'Token 用量';

  @override
  String get chatTokenInput => '输入 Tokens';

  @override
  String get chatTokenOutput => '输出 Tokens';

  @override
  String get chatTokenThinking => '思考 Tokens';

  @override
  String get chatTokenTotal => '合计';

  @override
  String get chatContextWindow => '上下文窗口';

  @override
  String get chatContextUsed => '已使用';

  @override
  String chatContextWindowUsage(String used, String total) {
    return '$used / $total';
  }

  @override
  String get chatContextWindowDetail => '上下文窗口使用情况';

  @override
  String get chatContextWindowSize => '模型上下文大小';

  @override
  String chatContextWindowUsagePercent(String percent) {
    return '已使用 $percent%';
  }

  @override
  String get chatContextWindowUnknown => '未知模型上限';

  @override
  String get chatTokenConversationTotal => '对话累计';

  @override
  String chatTokenConversationTurns(int count) {
    return '$count轮';
  }

  @override
  String chatStreamingContext(String percent) {
    return '上下文 $percent';
  }

  @override
  String chatStreamingToolRound(int round) {
    return '工具轮次 $round';
  }

  @override
  String get settingsChangePassword => '修改密码';

  @override
  String get changePasswordTitle => '修改密码';

  @override
  String get changePasswordCurrentPassword => '当前密码';

  @override
  String get changePasswordNewPassword => '新密码';

  @override
  String get changePasswordConfirmPassword => '确认新密码';

  @override
  String get changePasswordSave => '保存';

  @override
  String get changePasswordSuccess => '密码已修改，其他设备将在下次刷新时自动退出';

  @override
  String get changePasswordCurrentRequired => '请输入当前密码';

  @override
  String get changePasswordNewRequired => '请输入新密码';

  @override
  String get changePasswordNewTooShort => '新密码至少需要 8 个字符';

  @override
  String get changePasswordConfirmRequired => '请再次输入新密码';

  @override
  String get changePasswordMismatch => '两次输入的密码不一致';

  @override
  String get retryButton => '重试';

  @override
  String get marketplaceTitle => '扩展市场';

  @override
  String get marketplaceAll => '全部';

  @override
  String get marketplaceSkill => 'Skills';

  @override
  String get marketplaceSearch => '搜索扩展...';

  @override
  String get marketplaceCategories => '分类';

  @override
  String get marketplaceSortPopular => '最热门';

  @override
  String get marketplaceSortNewest => '最新';

  @override
  String get marketplaceSortRating => '评分最高';

  @override
  String marketplaceTotal(int count) {
    return '共 $count 个';
  }

  @override
  String get marketplaceInstall => '安装';

  @override
  String get marketplaceInstalled => '已安装';

  @override
  String get marketplaceBuiltin => '内置';

  @override
  String get marketplaceUninstall => '移除';

  @override
  String get marketplaceInstallSuccess => '安装成功';

  @override
  String get marketplaceManageSkills => '管理技能';

  @override
  String get marketplaceUninstallSuccess => '已移除';

  @override
  String get marketplaceInstallFailed => '安装失败';

  @override
  String get marketplaceRating => '用户评分';

  @override
  String get marketplaceRateThis => '为这个扩展评分';

  @override
  String get marketplaceYourRating => '您的评分';

  @override
  String get marketplaceFeatured => '精选推荐';

  @override
  String get marketplaceExplore => '全部扩展';

  @override
  String get marketplaceDescription => '简介';

  @override
  String get marketplaceServerUrl => '服务器 URL';

  @override
  String get marketplaceRequiresAuth => '需要用户授权后方可使用';

  @override
  String get marketplaceTags => '标签';

  @override
  String get marketplaceAuthor => '作者';

  @override
  String get marketplaceNoItems => '暂无内容';

  @override
  String get marketplaceEndOfList => '已加载全部';

  @override
  String get marketplaceBrowseMarket => '浏览市场';

  @override
  String get marketplaceRegistriesTitle => '第三方市场';

  @override
  String get marketplaceRegistriesSubtitle =>
      '以下是社区维护的 MCP 与 Skills 第三方扩展市场，您可以在其中发现更多优质扩展。';

  @override
  String get marketplaceOpenInBrowser => '在浏览器中打开';

  @override
  String get marketplaceOpenFailed => '无法打开链接';

  @override
  String get marketplaceRegistryTypeBoth => 'MCP & Skills';

  @override
  String get websearchTitle => '网络搜索';

  @override
  String get websearchInfoTitle => '关于网络搜索';

  @override
  String get websearchInfoBody =>
      '配置付费搜索 API Key 可获得更好的搜索质量。未配置时自动使用 DuckDuckGo（免费，无需 API Key）。';

  @override
  String get websearchAddKey => '添加搜索 Key';

  @override
  String get websearchEditKey => '编辑搜索 Key';

  @override
  String get websearchProviderLabel => '搜索供应商';

  @override
  String get websearchApiKeyLabel => 'API Key';

  @override
  String get websearchApiKeyHint => '输入 API Key';

  @override
  String get websearchApiKeyRequired => '请输入 API Key';

  @override
  String get websearchActive => '当前使用';

  @override
  String get websearchActivate => '启用';

  @override
  String get websearchDeactivate => '停用（改用 DuckDuckGo）';

  @override
  String get websearchSaveSuccess => '搜索配置已保存';

  @override
  String get websearchDeleteTitle => '删除搜索配置';

  @override
  String websearchDeleteBody(String provider) {
    return '确认删除 $provider 的配置？';
  }

  @override
  String get websearchEmpty => '暂无搜索配置，默认使用 DuckDuckGo 免费搜索';

  @override
  String chatCitationsTitle(int count) {
    return '参考来源 ($count)';
  }

  @override
  String get actionCancel => '取消';

  @override
  String get actionDelete => '删除';

  @override
  String get actionSave => '保存';

  @override
  String get actionEdit => '编辑';

  @override
  String get actionRetry => '重试';

  @override
  String get genericError => '操作失败，请重试';

  @override
  String get subscriptionsTitle => '订阅推送';

  @override
  String get subscriptionsEmpty => '还没有订阅';

  @override
  String get subscriptionsEmptyHint => '点击右下角 + 新建，或在聊天中对话 AI 创建';

  @override
  String get newSubscription => '新建订阅';

  @override
  String get subscriptionName => '名称';

  @override
  String get subscriptionPrompt => '内容指令（告诉 AI 要搜索什么）';

  @override
  String get daily => '每天';

  @override
  String get weekly => '每周';

  @override
  String get dayOfWeek => '推送星期';

  @override
  String get deliveryTime => '推送时间';

  @override
  String get deleteSubscriptionTitle => '删除订阅';

  @override
  String deleteSubscriptionContent(String name) {
    return '确定删除订阅「$name」吗？';
  }

  @override
  String get inboxTitle => '消息收件箱';

  @override
  String get inboxEmpty => '收件箱为空';

  @override
  String get markAllRead => '全部已读';

  @override
  String get continueInChat => '在对话中继续';

  @override
  String get sources => '参考来源';

  @override
  String get aiSuggestionsEnabled => 'AI 个性化建议';

  @override
  String get settingsTaskNotification => '任务完成通知';

  @override
  String get settingsTaskNotificationSubtitle => 'App 在后台时，Agent 完成任务发送系统通知';

  @override
  String get retry => '重试';

  @override
  String get requiredField => '请填写必填项';

  @override
  String get editSubscription => '编辑订阅';

  @override
  String get selectDayOfWeek => '请选择推送星期';

  @override
  String get cancel => '取消';

  @override
  String get delete => '删除';

  @override
  String get save => '保存';

  @override
  String get voiceInputListening => '正在聆听...';

  @override
  String get voiceInputNotAvailable => '设备未配置语音识别服务，请在系统设置中开启语音输入';

  @override
  String get voiceInputPermissionDenied => '需要麦克风权限才能使用语音输入';

  @override
  String get voiceInputError => '语音识别出错，请重试';

  @override
  String get androidAgentControlTitle => 'Android Agent 控制';

  @override
  String get androidAgentControlEnabled => '无障碍服务已启用';

  @override
  String get androidAgentControlDisabled => '未启用 — 点击前往系统设置开启';

  @override
  String get androidAccessibilityHint => 'Agent 需要无障碍服务权限才能操作手机';

  @override
  String get androidAccessibilityHintAction => '去开启';

  @override
  String get pipAgentRunning => 'Agent 执行中…';

  @override
  String get pipAgentDone => '执行完成';

  @override
  String get overlayPermissionTitle => '悬浮窗权限';

  @override
  String get overlayPermissionEnabled => 'Agent 执行时可显示悬浮状态窗口';

  @override
  String get overlayPermissionDisabled => '未授权 — 点击前往系统设置开启';

  @override
  String get codeBlockCopy => '复制';

  @override
  String get codeBlockCopied => '已复制';

  @override
  String get mermaidDiagramLabel => 'Mermaid 流程图';

  @override
  String get thinkingLabel => '思考过程';

  @override
  String get thinkingCollapse => '收起';

  @override
  String get thinkingExpand => '展开';

  @override
  String get skillDetailSubtitle => 'Agent 技能';

  @override
  String get skillDetailInstructionsLabel => '技能指令';

  @override
  String get skillDetailBuiltinNote => 'Agent 内置技能，无需额外配置即可使用。';

  @override
  String get remoteDevicesTitle => '远程 PC 设备';

  @override
  String get remoteDevicesRefresh => '刷新';

  @override
  String get remoteDevicesEmpty =>
      '当前没有在线的 PC 设备\n\n在 PC 端登录账号后，Agent 将自动连接并显示在此。';

  @override
  String remoteDevicesOnline(int count) {
    return '当前在线：$count 台';
  }

  @override
  String get remoteDevicesHint => '在聊天界面选择一台 PC，即可通过 Agent 远程控制该电脑的文件和终端。';

  @override
  String get remoteDevicesSelectTitle => '选择远程 PC';

  @override
  String get remoteDevicesNone => '不使用远程 PC';

  @override
  String get remoteDevicesDisconnect => '断开连接';

  @override
  String get remoteDevicesDisconnectFailed => '断开失败';

  @override
  String get remoteDevicesNotConnected => '此设备尚未连接到 Agent 服务';

  @override
  String get imageLoadError => '图片加载失败';

  @override
  String get imageViewerClose => '关闭';

  @override
  String get imageLocalFile => '本地文件';

  @override
  String get capabilityVision => '视觉';

  @override
  String get capabilityAudio => '音频';

  @override
  String get capabilityVideo => '视频';

  @override
  String get capabilityImageGen => '绘图';

  @override
  String get capabilityReasoning => '推理';

  @override
  String get capabilityTools => '工具';

  @override
  String imageGenAvailable(String provider, String model) {
    return '可生成图片（$provider $model）';
  }

  @override
  String get imageGenChipLabel => 'AI 画图';

  @override
  String get imageGenInfoTitle => 'AI 图片生成';

  @override
  String get imageGenInfoBody =>
      '直接告诉 AI 你想要什么图片，例如：\n\n• \"帮我画一只在月光下奔跑的猫\"\n• \"生成一张日落海滩的壁纸，16:9\"\n\n支持指定风格、构图和画面比例。';

  @override
  String get imageGenInfoBodyI2I => '\n\n你还可以上传参考图片，让 AI 基于参考图进行创作（图生图）。';

  @override
  String get imageGenInfoGotIt => '知道了';

  @override
  String get imageGenSuggestion => '🎨 试试让 AI 画一张图';

  @override
  String get imageGenSuggestionPrompt => '帮我画一张';

  @override
  String get imageGenConfigHint => '✨ 此配置同时支持 AI 图片生成';

  @override
  String get imageGenConfigHintI2I => '✨ 此配置支持 AI 图片生成和图生图';

  @override
  String get imageGenCrossProviderHint =>
      '💡 添加一个 OpenAI 或 MiniMax 配置即可同时使用 AI 绘图功能，AI 会自动询问你选择哪个绘图模型';

  @override
  String get relatedImagesTitle => '相关图片';

  @override
  String get chatGeneratedImagesTitle => '已生成的图片';

  @override
  String get chatGeneratedImageViewTooltip => '查看大图';

  @override
  String get chatGeneratedImageSaveTooltip => '保存图片';

  @override
  String get chatGeneratedImageSaveDialogTitle => '保存生成的图片';

  @override
  String get chatGeneratedImageCopyTooltip => '复制图片链接';

  @override
  String get chatGeneratedImageSaved => '图片已保存';

  @override
  String chatGeneratedImageSaveFailed(String error) {
    return '保存图片失败：$error';
  }

  @override
  String get chatGeneratedImageLinkCopied => '图片链接已复制';

  @override
  String get chatGeneratedImageOpenFailed => '无法打开这张图片';

  @override
  String get relatedVideosTitle => '推荐视频';

  @override
  String get tapToView => '点击查看';

  @override
  String get workflowStepMemoryRetrieval => '记忆检索';

  @override
  String get workflowStepModelCall => '首字响应';

  @override
  String get workflowStepTotal => '总耗时';

  @override
  String get memorySheetTitle => '本次检索到的记忆';

  @override
  String get memorySheetEmpty => '本轮没有检索到任何记忆';

  @override
  String get memorySheetSourceVector => '向量';

  @override
  String get memorySheetSourceKeyword => '关键词';

  @override
  String get memorySheetSourceUnknown => '未知';

  @override
  String memorySheetItemCount(int count) {
    return '共 $count 条';
  }

  @override
  String get memoryGroupProfile => '用户画像';

  @override
  String get memoryGroupBehavioralRule => '行为规则';

  @override
  String get memoryGroupLesson => '经验教训';

  @override
  String get memoryGroupSkillSuggestion => '技能建议';

  @override
  String get memoryGroupSummary => '对话摘要';

  @override
  String get memoryGroupNote => '事实笔记';

  @override
  String get memoryGroupEpisodic => '历史事件';

  @override
  String get memoryGroupOther => '其他';

  @override
  String get memorySheetTapHint => '点击查看本次检索到的记忆条目';

  @override
  String get remoteToolExecuting => 'PC 正在执行';

  @override
  String get remoteToolCompleted => 'PC 执行完成';

  @override
  String get remoteToolFailed => 'PC 执行失败';

  @override
  String remoteToolAllCompleted(int count) {
    return 'PC 已完成 $count 项操作';
  }

  @override
  String remoteToolProgress(int completed, int total) {
    return 'PC 已完成 $completed/$total 项';
  }

  @override
  String get workerActivityTitle => '远程活动';

  @override
  String get workerActivityEmpty => '暂无远程活动';

  @override
  String get remoteObserverPanelTitle => '正在观察 Agent 输出';

  @override
  String get remoteObserverEmpty => '暂无 Agent 输出';

  @override
  String get clearAll => '清除';

  @override
  String workerExecutingTask(String name) {
    return '正在执行远程任务: $name';
  }

  @override
  String workerExecutingTasks(int count) {
    return '正在执行 $count 个远程任务';
  }

  @override
  String get approvalSettingsTitle => '自动审批模式';

  @override
  String get approvalSettingsSubtitle => '工具调用授权策略';

  @override
  String get outputCompressionTitle => '终端输出压缩';

  @override
  String get outputCompressionSubtitle => '智能去除命令输出中的噪音，减少 Token 消耗';

  @override
  String get approvalSettingsHelpTitle => '什么是自动审批？';

  @override
  String get approvalSettingsHelpContent =>
      'Agent 调用敏感工具（如执行系统命令、写入文件）时需要授权。开启自动审批后，Agent 会先用静态规则拦截高危操作，再由 LLM 评估剩余请求；危险操作永远会停下来征询您的同意。';

  @override
  String get approvalModeManualTitle => '手动审批（默认）';

  @override
  String get approvalModeManualSubtitle => '所有工具调用都弹出授权窗';

  @override
  String get approvalModeConservativeTitle => '保守自动审批';

  @override
  String get approvalModeConservativeSubtitle => '仅自动批准明显安全的操作';

  @override
  String get approvalModePermissiveTitle => '宽松自动审批';

  @override
  String get approvalModePermissiveSubtitle => '对常规读写操作放行，仅高危请求弹窗';

  @override
  String get approvalModeUpdated => '自动审批模式已更新';

  @override
  String get approvalModeUpdatedAgentCacheFailed =>
      '审批模式已保存，但Agent缓存刷新失败，可能需要等待几分钟生效';

  @override
  String approvalModeSaveFailed(String error) {
    return '保存失败：$error';
  }

  @override
  String get approvalAutoApproved => '已自动批准';

  @override
  String get approvalAutoDenied => '已自动拒绝';

  @override
  String get approvalSourceRule => '静态规则';

  @override
  String get approvalSourceLlm => 'LLM 判定';

  @override
  String get approvalSourceUserPref => '用户偏好';

  @override
  String get approvalSourceFallback => '安全降级';

  @override
  String get commonEdit => '编辑';

  @override
  String get commonDelete => '删除';

  @override
  String get commonSave => '保存';

  @override
  String get workspaceTitle => '工作空间';

  @override
  String get workspaceCreate => '新建工作空间';

  @override
  String get workspaceEmptyTitle => '还没有工作空间';

  @override
  String get workspaceEmptyHint =>
      '创建工作空间可以给 Agent 指定根目录、输出目录、偏好技能等，让 Agent 直接在你的项目内工作。';

  @override
  String get workspaceNoDescription => '暂无描述';

  @override
  String get workspaceDeleted => '工作空间已删除';

  @override
  String get workspaceDeleteTitle => '删除工作空间';

  @override
  String workspaceDeleteConfirm(String name) {
    return '确认删除 \"$name\"？已绑定的会话将自动解绑。';
  }

  @override
  String get workspaceFormTitleNew => '新建工作空间';

  @override
  String get workspaceFormTitleEdit => '编辑工作空间';

  @override
  String get workspaceFormName => '名称';

  @override
  String get workspaceFormNameHint => '如：我的博客项目';

  @override
  String get workspaceFormNameRequired => '请输入名称';

  @override
  String get workspaceFormDescription => '描述（可选）';

  @override
  String get workspaceFormDescriptionHint => '用一句话告诉 Agent 这个工作空间的用途';

  @override
  String get workspaceFormRootPaths => '根目录（可访问的文件夹，最多 8 个）';

  @override
  String get workspaceFormAddRoot => '选择文件夹';

  @override
  String get workspaceFormImageSourcePath => '图片来源目录（可选）';

  @override
  String get workspaceFormOutputPath => '输出目录（可选）';

  @override
  String get workspaceFormNotes => '备注（注入 Agent 上下文，可选）';

  @override
  String get workspaceFormNotesHint => '会作为 <workspace> 上下文注入到每次对话';

  @override
  String get workspaceFormPreferredSkills => '偏好技能（可选）';

  @override
  String get workspaceFormPreferredModel => '偏好模型（可选）';

  @override
  String get workspaceFormProvider => '模型提供商';

  @override
  String get workspaceFormModel => '模型名称';

  @override
  String get workspaceFormSaved => '已保存';

  @override
  String get workspacePickerTitle => '选择工作空间';

  @override
  String get workspacePickerNone => '不使用工作空间';

  @override
  String workspacePickerActive(String name) {
    return '当前会话已绑定 \"$name\"';
  }

  @override
  String get workspacePickerSwitchWarning =>
      '切换工作空间会改变 Agent 可访问的目录与输出位置，仅会影响后续轮次。';

  @override
  String workspaceBadgeTooltip(String name) {
    return '当前工作空间：$name';
  }

  @override
  String get workspaceNotFound => '工作空间不存在或已删除';

  @override
  String get workspacePlatformPc => '电脑';

  @override
  String get workspacePlatformAndroid => '安卓';

  @override
  String get workspaceStorageLocal => '本地';

  @override
  String get workspaceStorageCloud => '云端';

  @override
  String get workspaceDetailFilesSection => '文件';

  @override
  String get workspaceDetailNoRoot => '未配置根目录';

  @override
  String get workspaceDetailNoRootHint => '编辑工作空间并选择一个文件夹后即可浏览文件。';

  @override
  String get workspaceDetailBrowseUnsupported => '当前设备无法浏览此工作空间';

  @override
  String get workspaceDetailBrowseUnsupportedHint => '该工作空间属于其他平台类型，请在对应设备上打开。';

  @override
  String get workspaceFilesEmpty => '此目录为空';

  @override
  String workspaceFilesLoadError(String error) {
    return '加载失败：$error';
  }

  @override
  String get workspaceFileOpen => '打开';

  @override
  String get workspaceFileNewFolder => '新建文件夹';

  @override
  String get workspaceFileUpload => '上传文件';

  @override
  String get workspaceFileUploadHere => '上传到此处';

  @override
  String get workspaceFileRename => '重命名';

  @override
  String get workspaceFileDelete => '删除';

  @override
  String get workspaceFileRefresh => '刷新';

  @override
  String get workspaceFileNewFolderTitle => '新建文件夹';

  @override
  String get workspaceFileNewFolderHint => '文件夹名称';

  @override
  String get workspaceFileRenameTitle => '重命名';

  @override
  String get workspaceFileRenameHint => '新名称';

  @override
  String workspaceFileDeleteConfirm(String name) {
    return '确认删除 \"$name\"？';
  }

  @override
  String workspaceFileDeleteFolderConfirm(String name) {
    return '确认删除文件夹 \"$name\" 及其全部内容？';
  }

  @override
  String workspaceFileImported(int count) {
    return '已导入 $count 个文件';
  }

  @override
  String get workspaceFileCreated => '已创建文件夹';

  @override
  String get workspaceFileRenamed => '已重命名';

  @override
  String get workspaceFileDeletedMsg => '已删除';

  @override
  String get workspacePickerEmptyForPlatform => '当前设备暂无可用的工作空间，点击右上角创建。';

  @override
  String get workspaceFormStorageLabel => '存储位置';

  @override
  String get workspaceFormStorageCloudComingSoon => '云端工作空间 · 即将推出';

  @override
  String get workspaceFormPlatformLabel => '平台';

  @override
  String get workspaceFormAdvanced => '高级选项';

  @override
  String get workspaceFormAndroidRootInfo => '安卓工作空间使用应用专属目录，可直接在文件页上传文件。';

  @override
  String get chatToolRevertButton => '撤销编辑';

  @override
  String get chatToolReverted => '已撤销';

  @override
  String get chatToolRevertSuccess => '已成功撤销编辑';

  @override
  String get chatToolRevertFailed => '撤销编辑失败';

  @override
  String get fileArtifactOpen => '打开';

  @override
  String get fileArtifactCopyPath => '复制路径';

  @override
  String get fileArtifactRevealMac => '在访达中显示';

  @override
  String get fileArtifactRevealOther => '在文件管理器中打开';

  @override
  String get fileArtifactPathCopied => '文件路径已复制';

  @override
  String get adminSettingsSection => '管理';

  @override
  String get adminSettingsTitle => '系统设置';

  @override
  String get adminSettingsSubtitle => '管理 Agent 运行时参数';

  @override
  String get adminSettingsSaveButton => '保存';

  @override
  String get adminSettingsSaved => '系统设置已保存';

  @override
  String get adminSettingsSavedAgentRefreshFailed =>
      '系统设置已保存，但 Agent 刷新失败；下一次请求会重新拉取配置';

  @override
  String adminSettingsSaveFailed(String error) {
    return '保存失败：$error';
  }

  @override
  String adminSettingsLoadError(String error) {
    return '加载系统设置失败：$error';
  }

  @override
  String get adminCatAgentLoop => 'Agent 循环';

  @override
  String get adminCatTools => '工具';

  @override
  String get adminCatPlan => '计划';

  @override
  String get adminCatDraft => '草稿';

  @override
  String get adminCatApproval => '审批';

  @override
  String get adminCatCheckpoint => '检查点';

  @override
  String get adminCatSubagent => '子 Agent';

  @override
  String get adminCatContext => '上下文窗口';

  @override
  String get adminKeyMaxToolRounds => '最大工具轮次';

  @override
  String get adminDescMaxToolRounds => '单次 Agent.iter() 最大工具调用轮数（1-100）';

  @override
  String get adminKeyNonPlanMaxToolRounds => '非计划工具轮次';

  @override
  String get adminDescNonPlanMaxToolRounds => '非计划路径的工具预算（4-50）';

  @override
  String get adminKeyWebSearchMaxConcurrent => '搜索并发数';

  @override
  String get adminDescWebSearchMaxConcurrent => '单轮最大并发网络搜索数（1-10）';

  @override
  String get adminKeyToolDenyRules => '工具拒绝规则';

  @override
  String get adminDescToolDenyRules => '逗号分隔的工具名 glob 匹配模式';

  @override
  String get adminKeySkillContextToolNarrowingEnabled => 'Skill 工具收窄';

  @override
  String get adminDescSkillContextToolNarrowingEnabled =>
      '当 Skill 声明 allowedTools 时隐藏无关工具组';

  @override
  String get adminKeyToolOutputCompressionEnabled => '输出压缩开关';

  @override
  String get adminDescToolOutputCompressionEnabled => '终端工具输出压缩总开关';

  @override
  String get adminKeyToolOutputCompressionLevel => '输出压缩级别';

  @override
  String get adminDescToolOutputCompressionLevel => 'off | basic | aggressive';

  @override
  String get adminKeyPlanStepFailedAction => '步骤失败处理';

  @override
  String get adminDescPlanStepFailedAction => 'abort | skip | retry_once';

  @override
  String get adminKeyPlanStepToolBudgetSimple => '简单步骤预算';

  @override
  String get adminDescPlanStepToolBudgetSimple => '简单步骤工具调用预算（2-50）';

  @override
  String get adminKeyPlanStepToolBudgetMedium => '中等步骤预算';

  @override
  String get adminDescPlanStepToolBudgetMedium => '中等步骤工具调用预算（4-50）';

  @override
  String get adminKeyPlanStepToolBudgetComplex => '复杂步骤预算';

  @override
  String get adminDescPlanStepToolBudgetComplex => '复杂步骤工具调用预算（8-50）';

  @override
  String get adminKeyPlanEndStateEvalEnabled => '终态评估开关';

  @override
  String get adminDescPlanEndStateEvalEnabled => '计划完成后 LLM 终态评估开关';

  @override
  String get adminKeyDraftMaxContinuations => '草稿最大续写轮次';

  @override
  String get adminDescDraftMaxContinuations => '非计划路径最大 continuation 轮次（1-50）';

  @override
  String get adminKeyDefaultApprovalMode => '默认审批模式';

  @override
  String get adminDescDefaultApprovalMode =>
      'manual | conservative | permissive';

  @override
  String get adminKeyHitlPendingTtlSeconds => 'HITL 超时时间';

  @override
  String get adminDescHitlPendingTtlSeconds => '未响应中断服务端 TTL 秒数（60-86400）';

  @override
  String get adminKeyCheckpointTtlHours => '检查点保留时长';

  @override
  String get adminDescCheckpointTtlHours => '检查点数据保留小时数（1-8760）';

  @override
  String get adminKeySubagentEnabled => '子 Agent 开关';

  @override
  String get adminDescSubagentEnabled => '研究子 Agent 总开关';

  @override
  String get adminKeySubagentMaxIterations => '子 Agent 最大迭代';

  @override
  String get adminDescSubagentMaxIterations => '子 Agent 工具轮次预算（2-40）';

  @override
  String get adminKeySubagentTimeoutSeconds => '子 Agent 超时';

  @override
  String get adminDescSubagentTimeoutSeconds => '子 Agent 硬超时秒数（30-600）';

  @override
  String get adminKeyContextWindowSlideThreshold => '滑窗压缩阈值';

  @override
  String get adminDescContextWindowSlideThreshold => '滑窗压缩触发比例（0.3-0.9）';

  @override
  String get adminKeyContextWindowCriticalThreshold => '临界熔断阈值';

  @override
  String get adminDescContextWindowCriticalThreshold => '中途硬熔断触发阈值（0.6-0.95）';

  @override
  String get adminHelpClose => '关闭';

  @override
  String get adminHelpMaxToolRounds =>
      'Agent 单次运行中可调用工具的最大轮次。\n\n例如：设为 25 表示 Agent 最多调用 25 次工具（搜索、读文件、生成图片等）后必须停止。如果任务很简单（如问天气），可能只用 1-2 轮；如果写长文章则可能用满 25 轮。\n\n设得太低会导致复杂任务被中途截断，设得太高则可能浪费 Token。';

  @override
  String get adminHelpNonPlanMaxToolRounds =>
      '非计划模式下的工具轮次上限。\n\n例如：用户随口问一个问题（不触发计划），Agent 最多用 8 轮工具就必须回答。这避免了简单问题消耗太多资源。\n\n如果用户问「帮我查下明天天气」，8 轮绰绰有余；但如果经常有复杂的非计划任务被截断，可以适当调高。';

  @override
  String get adminHelpWebSearchMaxConcurrent =>
      '单轮对话中同时进行的网络搜索数量上限。\n\n例如：设为 3 表示 Agent 同时最多发起 3 个搜索请求。就像你同时打开 3 个浏览器标签页搜索不同关键词。\n\n设得太高可能导致搜索 API 限流，设得太低则影响多主题调研效率。';

  @override
  String get adminHelpToolDenyRules =>
      '禁止 Agent 使用的工具名称模式，用逗号分隔。\n\n例如：填写 \"desktop__*\" 会禁用所有桌面工具；填写 \"generate_image,run_code\" 会禁用图片生成和代码执行。留空表示不禁止任何工具。\n\n适用于想临时限制 Agent 能力的场景。';

  @override
  String get adminHelpSkillContextToolNarrowingEnabled =>
      '当 Skill 声明了允许使用的工具列表时，自动隐藏无关工具。\n\n例如：激活了「HTTP 配置查询」Skill 后，Agent 就看不到「生成图片」「编辑草稿」等无关工具了，只保留 HTTP 请求、网络搜索等相关工具。\n\n关闭后 Agent 能看到所有工具，但可能调用不相关的工具浪费轮次。';

  @override
  String get adminHelpToolOutputCompressionEnabled =>
      '是否压缩终端工具返回的长输出。\n\n例如：Agent 执行了一条命令返回了 5000 行日志，开启压缩后只保留关键信息（如错误行和摘要），大幅减少 Token 消耗。\n\n关闭后所有原始输出都会完整传给模型，适合需要精确调试的场景。';

  @override
  String get adminHelpToolOutputCompressionLevel =>
      '输出压缩的强度级别。\n\n• off：不压缩，保留全部原文\n• basic：移除空行和重复内容\n• aggressive：只保留关键摘要和错误信息\n\n例如：一段 1000 行的编译日志，basic 可能缩减到 300 行，aggressive 可能只保留 50 行关键错误。';

  @override
  String get adminHelpPlanStepFailedAction =>
      '计划中某一步执行失败时的处理方式。\n\n• abort：整个计划立即终止\n• skip：跳过失败步骤，继续下一步\n• retry_once：重试一次，仍失败则跳过\n\n例如：5 步写文章计划的第 3 步「生成配图」失败了——abort 会放弃整篇文章，skip 会跳过配图继续写后面内容。';

  @override
  String get adminHelpPlanStepToolBudgetSimple =>
      '简单步骤的工具调用预算。\n\n例如：「写一段引言」这种简单步骤最多用 8 次工具调用。通常搜索 1-2 次资料 + 保存 1 次草稿就够了。\n\n设得太低可能导致简单步骤也完成不了。';

  @override
  String get adminHelpPlanStepToolBudgetMedium =>
      '中等复杂度步骤的工具调用预算。\n\n例如：「调研并撰写产品对比分析」这种步骤需要搜索多个产品、对比参数、写入草稿，可能需要 18 次工具调用。\n\n这是大多数常规步骤的预算档位。';

  @override
  String get adminHelpPlanStepToolBudgetComplex =>
      '复杂步骤的工具调用预算。\n\n例如：「调研 10 个品牌并逐一撰写评测」这种步骤需要大量搜索、多次写入，可能需要 35 次工具调用。\n\n只有步骤被标记为「复杂」时才会使用此预算。';

  @override
  String get adminHelpPlanEndStateEvalEnabled =>
      '计划全部步骤完成后，是否让 LLM 做一次整体质量评估。\n\n例如：写完一篇 5 步的长文章后，评估器会检查「所有章节是否完整、是否遗漏了用户要求的内容」。\n\n关闭后计划完成即结束，不做额外质检。对于简短计划（1-2 步）会自动跳过评估以节省成本。';

  @override
  String get adminHelpDraftMaxContinuations =>
      '非计划路径下草稿续写的最大轮次。\n\n例如：用户说「帮我写一篇文章」但没有触发计划模式，Agent 最多续写 10 轮。每轮可以追加、修改或完善草稿内容。\n\n设得太低可能导致长文写到一半被截断。';

  @override
  String get adminHelpDefaultApprovalMode =>
      '工具调用的默认审批策略。\n\n• manual：所有敏感操作都需用户手动确认（最安全）\n• conservative：低风险操作自动通过，高风险仍需确认\n• permissive：大部分操作自动通过，仅极高风险需确认\n\n例如：manual 模式下 Agent 每次要执行命令都会弹窗问你；permissive 模式下只有删除文件等危险操作才会问。';

  @override
  String get adminHelpHitlPendingTtlSeconds =>
      'Agent 等待用户确认操作的超时时间（秒）。\n\n例如：Agent 请求执行一个命令并等待你确认，如果你 1800 秒（30 分钟）内没有回应，这个请求就会过期失效。\n\n设得太短可能导致你还没看到就已超时，设得太长则可能让过时的操作被意外执行。';

  @override
  String get adminHelpCheckpointTtlHours =>
      '对话状态快照（检查点）在服务器上保留的时间（小时）。\n\n例如：设为 48 表示你 2 天前的对话状态仍然可用，可以从中断处继续。超过 48 小时的旧状态会被自动清理。\n\n设得太短可能导致隔天打开对话发现无法恢复上下文。';

  @override
  String get adminHelpSubagentEnabled =>
      '是否允许 Agent 派遣子 Agent 做研究。\n\n例如：主 Agent 在写文章时需要调研某个话题，可以派一个子 Agent 专门去搜索和整理资料，完成后把精炼结果交回主 Agent。这样主 Agent 的上下文不会被大量中间搜索结果污染。\n\n关闭后所有调研都在主 Agent 内完成。';

  @override
  String get adminHelpSubagentMaxIterations =>
      '子 Agent 可使用的最大工具轮次。\n\n例如：子 Agent 被派去调研「最新 AI 框架对比」，最多用 25 轮工具（搜索 + 抓取网页等）来收集信息。\n\n设得太低可能导致调研不充分，设得太高则拖慢整体响应。';

  @override
  String get adminHelpSubagentTimeoutSeconds =>
      '子 Agent 的最大执行时间（秒）。\n\n例如：设为 120 表示子 Agent 最多运行 2 分钟。即使还没用完工具预算，超时后也必须返回已有结果。\n\n这是为了防止子 Agent 卡住导致用户长时间等待。';

  @override
  String get adminHelpContextWindowSlideThreshold =>
      '触发上下文窗口滑动压缩的使用比例。\n\n例如：模型上下文窗口有 128K Token，设为 0.6 表示当已用 Token 超过 60%（约 77K）时，自动压缩历史消息以腾出空间。\n\n设得太低会频繁压缩（可能丢失有用上下文），设得太高则可能来不及压缩就撞满。';

  @override
  String get adminHelpContextWindowCriticalThreshold =>
      '触发上下文窗口硬熔断的使用比例。\n\n例如：设为 0.85 表示当 Token 使用超过 85% 时，Agent 会立即停止当前工具循环并返回已有结果，防止撞上模型的硬限制导致请求失败。\n\n这是最后一道安全线，应始终高于滑动压缩阈值。';

  @override
  String get agentLearnedTitle => 'Agent 自我学习';

  @override
  String get agentLearnedMemory => '记忆更新';

  @override
  String get agentLearnedSkillPatch => '技能优化';

  @override
  String get agentLearnedSkillSuggestion => '技能建议';

  @override
  String get agentLearnedExperienceLesson => '经验学习';

  @override
  String get agentLearnedFailureLesson => '纠错学习';

  @override
  String get deviceAuthRequestTitle => '远程控制请求';

  @override
  String get deviceAuthRequestBody => '移动设备请求远程控制此电脑。';

  @override
  String get deviceAuthRequestAllow => '允许';

  @override
  String get deviceAuthRequestDeny => '拒绝';

  @override
  String get deviceAuthRequestTimeout => '授权请求已超时';

  @override
  String get deviceAuthActiveIndicator => '远程控制中';

  @override
  String get deviceAuthActiveIndicatorTooltip => '移动设备正在远程控制此电脑';

  @override
  String get deviceAuthTitle => '设备授权管理';

  @override
  String get deviceAuthEmpty => '暂无设备授权记录';

  @override
  String get deviceAuthSectionControlled => '我控制的设备';

  @override
  String get deviceAuthSectionOwned => '控制我设备的';

  @override
  String get deviceAuthRevokeAction => '撤销授权';

  @override
  String get deviceAuthRevokeConfirmTitle => '撤销授权';

  @override
  String deviceAuthRevokeConfirmBody(String deviceName) {
    return '确定撤销对设备 $deviceName 的远程控制授权？撤销后需重新授权才能继续控制。';
  }

  @override
  String get deviceAuthRevokeSuccess => '已撤销授权';

  @override
  String get deviceAuthRevokeFailed => '撤销失败';

  @override
  String get deviceAuthPairingCodeGenerate => '生成配对码';

  @override
  String get deviceAuthPairingCodeTitle => '设备配对码';

  @override
  String get deviceAuthPairingCodeInstructions => '在另一台设备上输入此配对码以授权远程控制';

  @override
  String deviceAuthPairingCodeExpiry(String minutes, String seconds) {
    return '有效期剩余 $minutes:$seconds';
  }

  @override
  String get deviceAuthPairingCodeExpired => '配对码已过期';

  @override
  String get deviceAuthPairingCodeCopied => '配对码已复制到剪贴板';

  @override
  String get deviceAuthPairingCodeError => '生成配对码失败';

  @override
  String get deviceAuthPairingCodeCopy => '复制';

  @override
  String get deviceAuthClaimTitle => '使用配对码连接';

  @override
  String get deviceAuthClaimHint => '请输入6位配对码';

  @override
  String get deviceAuthClaimAction => '连接';

  @override
  String get deviceAuthClaimSuccess => '配对成功，设备已授权';

  @override
  String get deviceAuthClaimFailed => '配对失败';

  @override
  String get deviceAuthClaimExpired => '配对码已过期，请重新生成';

  @override
  String get deviceAuthClaimInvalid => '无效的配对码';

  @override
  String get deviceAuthClaimOwnDevice =>
      '该配对码属于您自己的设备，同账号设备无需额外配对，可直接从设备列表中选择使用';

  @override
  String get remoteDevicesSectionOwn => '我的设备';

  @override
  String get remoteDevicesSectionAuthorized => '已授权控制的设备';

  @override
  String get remoteDevicesConnectPairingCode => '使用配对码连接';

  @override
  String get close => '关闭';
}
