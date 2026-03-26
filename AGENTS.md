# AGENTS.md

本文件是 AI 编码 Agent 处理 **chat_agent**（Flutter 移动端客户端）项目时的权威指导文档。
开始任何修改前请先阅读本文件。每当架构、技术栈或规范发生变化时，必须同步更新本文件。

关联项目各自拥有独立的 AGENTS.md，Agent 自动读取离被编辑文件最近的那份：
- Python AI 服务：`/Users/xin.y/IdeaProjects/ai-chat-agent/AGENTS.md`
- Java 业务服务：`/Users/xin.y/IdeaProjects/ai-chat-service/AGENTS.md`

---

## 项目概述

面向移动端的 AI 聊天应用，内置自主 Agent。三个独立仓库协同构成完整系统：

| 仓库 | 语言 | 职责 |
|---|---|---|
| `chat_agent`（本仓库） | Dart / Flutter | 移动端客户端（iOS & Android）。UI、本地状态、WebSocket/HTTP 通信 |
| `ai-chat-agent` | Python | AI & Agent 层。**LangGraph 外层编排 + PydanticAI 内层 Agent**。LLM 编排、工具调用、RAG、Agent 循环 |
| `ai-chat-service` | Java / Spring Boot | 业务层。用户管理、会话历史、认证、持久化 |

---

## 系统架构

```
Flutter（移动端）
    |
    |-- HTTP/REST ---------> ai-chat-service（Java，端口 8080）
    |                              |
    |-- SSE（流式聊天） ---> ai-chat-agent（Python，端口 8001）
                                   |
                              ai-chat-service（内部 REST，JWT 验证 / 消息持久化）
```

- 所有对外 API 使用 JSON over HTTPS
- 实时聊天流式响应使用 **SSE**（Server-Sent Events），`POST /api/v1/chat/stream`（Flutter → Python）
- SSE 事件格式（每条 `data:` 为一行 JSON）：`{"type":"text","content":"<delta>"}`、`{"type":"tool_call","tool_name":"...","tool_call_id":"...","args":"..."}`、`{"type":"tool_result","tool_call_id":"...","result":"..."}`、`{"type":"citations","tool_call_id":"...","sources":[{"title":"...","url":"...","snippet":"..."}]}`（web_search 工具调用后紧跟，Flutter 在消息底部渲染可折叠"参考来源"面板；链接以 `LaunchMode.inAppBrowserView` 打开）、`{"type":"usage","total_tokens":123,"request_tokens":100,"response_tokens":23}`（token 用量统计）、`{"type":"usage","total_tokens":123,"request_tokens":100,"response_tokens":23,"context_window":128000}`（拘带模型上下文大小；custom/local 未知模型时为 null）、`{"type":"warning","message":"..."}`（非致命警告，如附件被剥离或上下文窗口使用率 > 85%）、`{"type":"error","message":"..."}`，结束符 `[DONE]`；Flutter 据此渲染文本与工具调用卡片（默认折叠）；收到 `warning` 事件时以 Snackbar 展示提示，收到 `error` 后关闭流
- Python 调用 Java 内部 REST 接口验证 JWT、保存消息、加载历史记录
- 认证：JWT 由 Java 签发；**已登录用户** 每次聊天请求携带 JWT，Python 转发给 Java 验证；**匿名用户** 不携带 JWT，Python 直接以 `user_id="anonymous"` 处理，不经过 Java

### 匿名用户限制

- 未登录用户最多发送 `AppConstants.anonymousMessageLimit`（默认 5）条消息
- 超限后前端弹出登录引导对话框，输入框禁用
- 限制次数通过 **服务端 API 持久化**（`ai-chat-service` 的 `/api/v1/quota` 接口），重启后恢复
- 每台设备持有一个稳定的 UUID（`AppConstants.deviceIdKey`，存储在 `flutter_secure_storage`）作为匿名身份
- 登录/注册成功后调用 `transfer` 接口将设备计数迁移至已认证会话，额度无缝继承
- 次数上限通过 `AppConstants.anonymousMessageLimit` 统一配置

---

## 技术栈

| 类别 | 包 / 版本 |
|---|---|
| 状态管理 | `flutter_riverpod ^2.6.1` + `riverpod_annotation ^2.6.1` |
| 路由 | `go_router ^14.8.1` |
| HTTP | `dio ^5.8.0+1` |
| 安全存储 | `flutter_secure_storage ^9.2.4` |
| 本地持久化 | `shared_preferences`，用于对话历史（非敏感数据） |
| 数据模型 | `freezed_annotation ^2.4.4` + `json_annotation ^4.9.0` |
| 代码生成 | `build_runner` + `freezed` + `json_serializable` + `riverpod_generator` |
| 国际化 | `flutter_localizations`（SDK 内置）+ `intl`，ARB 文件放 `lib/l10n/`，默认中文 |
| Markdown 渲染 | `flutter_markdown_plus`，仅用于 assistant 消息气泡 |
| UUID 生成 | `uuid`，用于生成设备唯一标识符 |
| 包信息 | `package_info_plus`，用于读取当前应用版本号 |
| URL 跳转 | `url_launcher`，用于在外部浏览器打开更新链接（iOS / 无 APK 时的降级路径）|
| 附件选择 | `image_picker ^1.1.2`（图片/相机）、`file_picker ^8.1.2`（文档/音频）、`mime ^2.0.0`（MIME 类型推断）|
| 语音输入 | `speech_to_text ^7.0.0`（调用系统原生 STT：iOS SFSpeechRecognizer / Android SpeechRecognizer，免费、无需 API Key、设备端处理）|

---

## 目录结构

```
chat_agent/
├── AGENTS.md
├── README.md
├── l10n.yaml                            # flutter gen-l10n 配置
├── pubspec.yaml
├── lib/
│   ├── main.dart                        # 入口：async main 初始化 SharedPreferences，ProviderScope 注入，MaterialApp.router（含 l10n 配置）
│   ├── l10n/                            # 国际化生成文件（由 flutter gen-l10n 生成，勿手动修改）
│   │   ├── app_zh.arb                   # 中文字符串（模板文件）
│   │   ├── app_en.arb                   # 英文字符串
│   │   └── app_localizations.dart       # 生成的 l10n 入口
│   ├── core/
│   │   ├── constants/
│   │   │   └── app_constants.dart       # 路由路径、API 地址、token key、用户信息 key、匿名消息上限等常量
│   │   ├── di/
│   │   │   └── dio_client.dart          # Dio 实例 + AuthInterceptor + ErrorInterceptor
│   │   ├── locale/
│   │   │   └── locale_provider.dart     # LocaleNotifier，持久化到 SecureStorage
│   │   ├── router/
│   │   │   └── app_router.dart          # GoRouter 配置；首次启动重定向至 /onboarding（age gate + AI disclosure）；完成后按登录状态路由
│   │   └── theme/
│   │       ├── app_theme.dart           # 亮/暗 ThemeData（Material3）
│   │       └── theme_provider.dart      # ThemeNotifier，持久化到 SecureStorage
│   ├── features/
│   │   ├── auth/
│   │   │   ├── data/
│   │   │   │   └── auth_repository.dart          # Dio HTTP 调用 + token / 用户信息存储（SecureStorage）；含 login/register/logout/deleteAccount/changePassword；含全局 authHasTokenProvider
│   │   │   ├── domain/
│   │   │   │   ├── user_model.dart               # freezed 用户模型
│   │   │   │   └── auth_response.dart            # freezed 认证响应模型
│   │   │   └── presentation/
│   │   │       ├── login_notifier.dart            # 登录状态机（sealed AuthState）
│   │   │       ├── register_notifier.dart         # 注册状态机（sealed RegisterState）
│   │   │       ├── change_password_notifier.dart  # 修改密码状态机（sealed ChangePasswordState）
│   │   │       └── pages/
│   │   │           ├── login_page.dart            # 登录页面（中文，使用 l10n）
│   │   │           ├── register_page.dart         # 注册页面（中文，使用 l10n）
│   │   │           └── change_password_page.dart  # 修改密码页面（fullscreenDialog，当前/新/确认三字段，成功后 Snackbar + pop）
│   │   ├── chat/
│   │   │   ├── data/
│   │   │   │   ├── chat_repository.dart          # SSE 流式请求封装，返回 Stream<ChatStreamEvent>（TextDeltaEvent/ToolCallEvent/ToolResultEvent/WarnEvent/UsageEvent/InterruptEvent/ErrorEvent/**SkillActivatedEvent**/**PlanUpdateEvent**）；含 streamChat(threadId, ..., configId?) + resumeChat(threadId, response)
│   │   │   │   ├── conversation_repository.dart  # 本地对话历史持久化（SharedPreferences）；含 Conversation 模型，持久化工具调用条目及 UsageInfo
│   │   │   │   └── quota_repository.dart         # 匿名额度服务端 API 封装（get / increment / transfer）
│   │   │   ├── domain/
│   │   │   │   └── chat_message.dart              # ChatMessage（role/content/streaming/toolCalls/attachments/usage）、UsageInfo（totalTokens/requestTokens/responseTokens，随消息持久化）、ToolCallItem（工具调用条目）、ChatAttachment（附件）、AttachmentType
│   │   │   └── attachment.dart                # ChatAttachment + AttachmentType（由 chat_message.dart re-export）
│   │   │   └── presentation/
│   │   │       ├── chat_notifier.dart             # ChatNotifier + ChatState（多会话、匿名计数服务端同步、历史持久化、工具调用事件累积、历史消息编辑后重发 / assistant 重新生成、附件编码传输、WarnEvent 处理、UsageEvent 四字段全量捕获（totalTokens/requestTokens/responseTokens/contextWindow）并写入 ChatMessage.usage）；含 contextWindow/lastRequestTokens 状态（用于上下文进度条）；含 InterruptData 类 + pendingInterrupt/isResuming 状态 + isInputBlocked getter + respondToInterrupt()/cancelInterrupt()；含 selectedConfigId（会话级 API Key 覆盖 UUID）+ selectConfig() 方法；使用 UUID v4 生成新对话 thread_id；**`client__` 工具拦截**：SSE loop 中检测 `tool_name.startsWith('client__')` → `_handleClientTool()` → `_launchAmapNavigation()`（自动唤起高德地图，支持 iOS/Android）；**Skills 支持**：处理 `SkillActivatedEvent` → `_addActivatedSkill(msgId, skillName)` 将技能名追加到 `ChatMessage.activatedSkills`（渐进式披露 Tier 2 客户端侧）；**Plan 支持**：处理 `PlanUpdateEvent` → `_updatePlanSteps(msgId, steps)` 全量替换 `ChatMessage.planSteps`（实时渲染进度面板）；提供 `resumePendingPlan()`：在移动端冷启动或系统回收后，向同一 `thread_id` 发送隐藏的 `"[PLAN_RESUME]"` 恢复提示，并继续续写到原 assistant 消息；**站内信续对话**：`openNotificationInChat()` 将站内信 title/content/citations 注入为合成 user + assistant 消息对（citations 正确写入 assistantMsg 以便持久化和 UI 渲染），用户可在此基础上继续 Agent 对话
│   │   │       ├── widgets/
│   │   │       │   ├── tool_auth_card.dart         # 工具授权卡片（内联）：显示工具名、风险等级徽章（高/中/低）、描述；授权/拒绝按钮；interrupt_type=tool_authorization
│   │   │       │   └── clarification_form.dart    # 动态澄清表单（内联）：single_select/multi_select/text/confirm 字段类型；使用 RadioGroup<String>；提交/取消按钮；interrupt_type=clarification
│   │   │       └── pages/
│   │   │           └── chat_page.dart             # 聊天主页（Drawer 历史、匿名额度 Banner、消息气泡 + 流式打字 + 工具调用卡片默认折叠；消息菜单支持复制 / 编辑 / 重新生成；附件按针在 supportsVision=true 时可见；warning Snackbar；**语音输入**：输入框右侧按钮动态切换——文字为空时显示麦克风图标（`_MicButton`），点击后以懒加载方式初始化 `SpeechToText`（首次触发权限弹窗），录音期间显示脉冲动画麦克风（`_ListeningButton`，`ScaleTransition 1.0→1.2`），识别结果实时填入输入框，final result 时光标移至末尾并停止录音；发送时 `isSending=true` 右侧变为停止按钮；输入框有文字时显示发送按钮；`_toggleVoiceInput()` 为懒初始化 + 权限拒绝 Snackbar 兜底；`localeId` 由 `localeProvider` 动态映射（zh→zh_CN / en→en_US）；_TokenUsageBadge 显示每条 assistant 消息的 token 用量徽章，含 request→response 分解与总计）；_ContextWindowIndicator 在输入框上方展示会话上下文使用量进度条（彩色分级：绶<50%/黄<75%/橙<90%/红≥ 90%）；待中断时在消息列表末尾内联渲染 ToolAuthCard 或 ClarificationForm；输入框在中断/发送/恢复期间禁用（isInputBlocked）；左上角 _ModelSelectorBadge：登录用户始终可见；无自有 API Key 时显示平台模型选择器（官方模式，调用 `provider=platform` 接口，选择结果存入 ChatState/SharedPreferences）；有自有 API Key 时可通过 _ConfigPickerSheet 底部汉择择定会话级配置覆盖（选定后调用 selectConfig(configId)）；计划执行时在输入框上方显示可折叠 `_StickyPlanBar`，系统回收/冷启动后若存在未完成步骤则展示"继续执行"按钮；_changeModel 选模型后调用 apiConfigNotifier.update()；_buildMarkdown 含 **onTapLink** 回调：通过 `Uri.tryParse(href)` 直接解析（不用 encodeFull，避免 markdown 库已编码的中文被二次编码）+ `launchUrl(externalApplication)` 直接唤起高德地图等原生 App；**性能优化**：streaming 期间 `_buildMarkdown` 以**分段渲染**（chunked rendering）减少 MarkdownBody 重解析——在最后一个 `\n\n` 处分割，已完成的"冻结前缀"赋予 `ValueKey('md_frozen_${len}')` 使 Flutter 跳过 diff，仅对末尾活跃段做 AST 解析；streaming 结束后退化为完整 `MarkdownBody(selectable: true)`；`_buildMarkdownStyleSheet()` 缓存 MarkdownStyleSheet（`identical(theme)` 身份检测，主题切换时才重建，避免每帧分配 15+ 对象）；`_MessageBubble` 为 `StatefulWidget` + `AutomaticKeepAliveClientMixin`，`wantKeepAlive = !isStreaming`，streaming 结束时 `updateKeepAlive()` 锁定，`ValueKey(message.id)` 确保跨操作正确 reconcile；`ListView.builder cacheExtent: 1200`（扩大预渲染区域）；streaming 状态更新节流 64ms（~16fps）；**智能自动滚动**：`_autoScroll` bool 标志控制是否跟随 LLM 输出自动滚底；`NotificationListener<UserScrollNotification>` 包裹消息列表，`ScrollDirection.reverse` 时设 `_autoScroll = false`（暂停）；`_onScrollPositionChanged`（ScrollController listener）检测距底部 < 80px 时恢复；暂停期间右下角显示"回到底部"FAB（`heroTag: 'scrollToBottom'`），点击后 `_autoScroll = true` + `_scrollToBottom(force: true)`；发送新消息 / regenerate / 切换会话时均强制重置 `_autoScroll = true`
│   │   ├── agent/                                 # Agent 控制面板（工具授权卡片 + 澄清表单已迁移至 chat/presentation/widgets/）
│   │   ├── skills/                                # Agent Skills 管理
│   │   │   ├── data/
│   │   │   │   └── skill_repository.dart          # Dio HTTP 调用 Java Skills API（create / list / update / delete / toggle）
│   │   │   ├── domain/
│   │   │   │   └── user_skill.dart                # freezed UserSkill 模型（id/name/description/body/enabled/createdAt）
│   │   │   └── presentation/
│   │   │       ├── skill_notifier.dart            # SkillNotifier + SkillState（sealed：SkillLoading/SkillLoaded/SkillError）
│   │   │       └── pages/
│   │   │           └── skill_settings_page.dart   # Agent Skills 管理页（增删改查 + SKILL.md 导入 + 脚本执行说明横幅）；AppBar 右上角"浏览市场"按钮导航至 marketplacePath(extra:'SKILL')
│   │   ├── apiconfig/                             # 用户 API Key 配置
│   │   │   ├── data/
│   │   │   │   ├── apiconfig_repository.dart      # Dio HTTP 调用 Java ApiConfig API（create / update / list / activate / delete / active）；每次写操作（create/update/activate/delete）后 fire-and-forget 调用 Python `POST /api/v1/apiconfig/invalidate-cache` 清除 Agent 侧缓存
│   │   │   │   └── model_list_repository.dart     # agentDio 调用 Python models/list（验证 key + 返回模型列表）
│   │   │   ├── domain/
│   │   │   │   ├── user_api_config.dart           # freezed UserApiConfig 模型（含 label、needsUpdate、supportsVision 标志）
│   │   │   │   └── model_info.dart                # freezed ModelInfo（id/displayName/supportsVision）
│   │   │   └── presentation/
│   │   │       ├── apiconfig_notifier.dart        # ApiConfigNotifier + ApiConfigState（sealed）；ModelListState 子状态；create() / update() 支持 supportsVision 参数
│   │   │       └── pages/
│   │   │           └── apiconfig_settings_page.dart # API Key 配置页（编辑模式进入自动加载模型列表，供应商展示卡片不可变，API Key 输入框默认只读展示脉码；支持 deepseek/openai/anthropic/google/custom 五个供应商；保存时携带 supportsVision）
│   │   ├── memory/                                # 用户长期记忆管理
│   │   │   ├── data/
│   │   │   │   └── memory_repository.dart         # Dio HTTP 调用 Java Memory API（list / delete / clear）
│   │   │   ├── domain/
│   │   │   │   └── user_memory.dart               # freezed UserMemory 模型（id/memoryType/namespace/memKey/value/createdAt/updatedAt）
│   │   │   └── presentation/
│   │   │       ├── memory_notifier.dart           # MemoryNotifier + MemoryState（sealed：Loading/Loaded/Error）；支持按类型过滤、单条删除、清除全部
│   │   │       └── pages/
│   │   │           └── memory_page.dart           # 记忆管理页（FilterChip 按类型过滤；列表展示 value 预览；单条删除；清除全部确认对话框）
│   │   ├── websearch/                             # 用户网络搜索 API Key 配置
│   │   │   ├── data/
│   │   │   │   └── websearch_repository.dart      # Dio HTTP 调用 Java WebSearch API（save(upsert) / list / activate / deactivate / delete / active）；写操作后 fire-and-forget 清除 Python 搜索缓存
│   │   │   ├── domain/
│   │   │   │   └── user_search_config.dart        # freezed UserSearchConfig 模型（id/provider/maskedApiKey/active/timestamps）
│   │   │   └── presentation/
│   │   │       ├── websearch_notifier.dart        # WebSearchNotifier + WebSearchState（sealed：Loading/Loaded/Error）；save/activate/deactivateAll/delete
│   │   │       └── pages/
│   │   │           └── websearch_settings_page.dart # 网络搜索配置页（列表含当前激活标记 + PopupMenu 编辑/停用/删除；新增页 ChoiceChip 选供应商 + API Key 输入）；路由：websearchSettingsPath
│   │   ├── marketplace/                           # 扩展市场（MCP & Skills 官方市场 + 第三方注册表链接）
│   │   │   ├── data/
│   │   │   │   └── marketplace_repository.dart    # Dio HTTP 调用 Java Marketplace API（list/featured/categories/detail/install/uninstall/rate/registries）
│   │   │   ├── domain/
│   │   │   │   └── marketplace_item.dart          # freezed 模型：MarketplaceItemSummary/MarketplaceItemDetail/MarketplaceCategory/MarketplaceListResult/MarketplaceRegistry；枚举：MarketplaceItemType/MarketplaceSortBy
│   │   │   └── presentation/
│   │   │       ├── marketplace_notifier.dart      # MarketplaceNotifier（sealed：Loading/Loaded/Error）；selectedType nullable（null=全部）；filterByType/filterByCategory/changeSortBy/search/loadMore/install/uninstall/rate；MarketplaceDetailNotifier（item 详情独立 family provider）
│   │   │       ├── widgets/
│   │   │       │   └── marketplace_item_card.dart # MarketplaceItemCard（卡片，含 icon/type badge/stats/安装按钮）；RatingStars（只读）；InteractiveRatingStars（可交互）
│   │   │       └── pages/
│   │   │           ├── marketplace_page.dart      # 主市场页（SegmentedButton 类型筛选 + FilterChip 分类 + 排序 + 精选横向滚动 + 分页 Grid；搜索展开；右上角第三方市场链接）
│   │   │           ├── marketplace_detail_page.dart # 详情页（大图标+统计+安装/移除按钮+Markdown描述+标签+评分输入）；传入 MarketplaceItemSummary as GoRouter extra
│   │   │           └── third_party_registries_page.dart # 第三方注册表列表页（名称+描述+类型徽章+在浏览器打开按钮）
│   │   ├── mcp/                                   # MCP 工具管理
│   │   │   ├── data/
│   │   │   │   └── mcp_repository.dart            # Dio HTTP 调用 Java MCP API（CRUD + 导入 + inspect）；create() 携带 requiresAuth 参数
│   │   │   ├── domain/
│   │   │   │   ├── mcp_server_config.dart         # freezed MCP 服务器配置模型；含 requiresAuth 字段（@Default(false)）
│   │   │   │   └── mcp_server_detail.dart         # freezed MCP 详情模型（tools/resources/prompts）
│   │   │   └── presentation/
│   │   │       ├── mcp_notifier.dart              # McpNotifier + McpState（sealed）；McpInspectNotifier + McpInspectState；create() 携带 requiresAuth
│   │   │       └── pages/
│   │   │           ├── mcp_settings_page.dart     # MCP 图形化配置页（增删改查 + JSON 导入，点击查看详情）；新增对话框含 requiresAuth SwitchListTile；服务器卡片有"需要授权"徽章；AppBar 右上角"浏览市场"按钮导航至 marketplacePath(extra:'MCP')
│   │   │           └── mcp_server_detail_page.dart # MCP 详情页（tools/resources/prompts 三标签）
│   │   └── settings/
│   │       ├── data/
│   │       │   ├── update_repository.dart        # 检查更新：Gitee（默认）→ GitHub 降级，语义化版本比较；含 packageInfoProvider；从 release assets 提取 `.apk` 直链写入 AppRelease.apkDownloadUrl
│   │       │   └── apk_installer.dart            # Flutter MethodChannel/EventChannel 封装（Android 专用）；startDownload/installApk/canInstallPackages/requestInstallPermission/cancelDownload；downloadEvents Stream 返回 DownloadProgress/DownloadComplete/DownloadFailed 事件；apkInstallerProvider
│   │       ├── domain/
│   │       │   └── app_release.dart              # AppRelease 不可变数据类（tagName/releaseName/releaseNotes/releaseUrl/preRelease/apkDownloadUrl?）；apkDownloadUrl 非空时 Android 可执行应用内下载安装
│   │       └── presentation/
│   │           ├── update_notifier.dart           # UpdateNotifier（sealed UpdateState：idle/checking/upToDate/available/downloading/readyToInstall/error）；新增 startDownload()/installApk()/cancelDownload()；通过 apkInstallerProvider 驱动 DownloadManager
│   │           └── pages/
│   │           └── settings_page.dart        # 设置页（已登录/匿名；主题/语言；Privacy & Legal（隐私政策+服务条款链接）；关于；账号管理 + 危险区域）
│                                          # 分区结构：账号（用户信息+退出） → AI 配置（扩展市场[无需登录]+自定义提示词+MCP+Skills+API Key+**网络搜索**+AI 记忆，仅登录可见）
│                                          # → 外观（主题+语言合并，SegmentedButton 紧凑布局） → 隐私与法律 → 关于 → 危险区域（删除账号，沉底，仅登录可见）
│                                          # 更新对话框：Android 有 apkDownloadUrl 时走应用内下载+安装流程（_UpdateDialog ConsumerWidget 含进度条）；iOS 或无 apkUrl 时退化为跳转外部链接
│   ├── subscriptions/                         # 订阅推送（站内信）
│   │   ├── data/
│   │   │   └── subscription_repository.dart  # Dio HTTP 调用 Java Subscriptions/Notification API（create/list/update/delete/toggle/listInbox/getDetail/markRead/markAllRead）
│   │   ├── domain/
│   │   │   ├── notification_content.dart      # freezed NotificationContent（id/title/content/summary/citations/isRead/createdAt）+ CitationSource + NotificationInboxResult
│   │   │   └── user_subscription.dart         # freezed UserSubscription（id/name/prompt/frequency/hourUtc/minuteUtc/dayOfWeek/enabled/nextExecuteAt/createdAt）
│   │   └── presentation/
│   │       ├── subscription_notifier.dart     # SubscriptionNotifier + InboxNotifier（sealed states）
│   │       └── pages/
│   │           ├── subscription_page.dart     # 订阅管理页（定时推送任务 CRUD）
│   │           └── notification_inbox_page.dart # 收件箱列表 + 详情 bottom sheet；详情 sheet 为 ConsumerStatefulWidget，initState 调用 getDetail API 获取完整正文（列表接口 content 为空字符串），以 MarkdownBody 渲染；底部 FilledButton "在对话中继续" 调用 chatNotifier.openNotificationInChat() 后跳转 homePath
│   ├── onboarding/                            # 首次启动引导流程（合规要求）
│   │   └── presentation/
│   │       └── pages/
│   │           └── onboarding_page.dart       # Age gate（18+ 确认）+ AI 内容披露 + Privacy Policy / ToS 同意；双 checkbox 通过后写入 SharedPreferences onboarding_seen=true
│   └── shared/
│       └── widgets/
│           └── loading_button.dart               # 带加载态的通用按钮
└── test/
```

---

## 开发环境启动

```bash
flutter pub get
flutter run                  # iOS 模拟器或 Android 模拟器
flutter test                 # 所有测试
flutter analyze              # Lint 检查

# 代码生成（修改 freezed / json_serializable 模型后执行）
dart run build_runner build --delete-conflicting-outputs

# 国际化（修改 lib/l10n/app_zh.arb 或 app_en.arb 后执行）
flutter gen-l10n
```

- Flutter SDK：**3.11+**
- Dart SDK：**^3.11.1**

---

## 编码规范

### 状态管理

使用 **Riverpod**。Widget 中禁止包含业务逻辑，Notifier 与 UI 严格分离。
Notifier 文件直接放在 `presentation/` 下，与同功能的 page 文件同层。

### 目录规范

`lib/features/<feature>/` 下分三层：
- `data/`：Repository 实现、数据源（依赖 `core/di/dio_client.dart` 中的 `dioProvider`）
- `domain/`：数据模型（freezed）、Repository 接口
- `presentation/`：页面（`pages/` 子目录）、Widget、Notifier（直接放 `presentation/` 下，不新建 `notifiers/` 子目录）

### 数据模型

使用 `freezed` + `json_serializable`，所有数据类必须不可变。
修改模型后必须重新运行 `build_runner`。

### 国际化

- 所有用户可见文本必须通过 `AppLocalizations.of(context)!` 获取，禁止在 Widget 中写死字符串
- ARB 文件放在 `lib/l10n/`，`app_zh.arb` 为模板文件（中文），`app_en.arb` 为英文翻译
- 修改 ARB 文件后执行 `flutter gen-l10n` 重新生成，生成的 `.dart` 文件不提交到版本控制（已在 .gitignore 中）
- 新增文本时，两个 ARB 文件必须同步添加，key 使用小驼峰命名，按功能分组（`login*`、`chat*`、`settings*` 等）
- 语言切换通过 `core/locale/locale_provider.dart` 的 `localeProvider` 管理，持久化到 SecureStorage
- 导入路径使用相对路径：`import '../../l10n/app_localizations.dart'`（相对于文件位置调整层数）

### 网络层

- 所有 Dio 请求通过 `core/di/dio_client.dart` 中的 `dioProvider` 获取实例
- `AuthInterceptor`：自动从 SecureStorage 读取 access token 并注入 `Authorization` header；**必须后于 `ErrorInterceptor` 注册**，因为 Dio 的 `onError` 逆序执行，确保 `AuthInterceptor.onError` 先于 `ErrorInterceptor.onError` 运行
- `ErrorInterceptor`：将 HTTP 状态码统一转换为可读错误消息；**必须先于 `AuthInterceptor` 注册**
- 禁止在 Widget 或 Notifier 中直接调用 HTTP，必须通过 Repository
- 禁止在 Repository 之外直接实例化 `Dio`
- **SSE 流式请求**：使用 `ResponseType.stream` + 独立 `Dio` 实例（`agentBaseUrl`），不走 `dioProvider`；在 `features/chat/data/chat_repository.dart` 中封装，返回 `Stream<ChatStreamEvent>`；调用目标为 `AppConstants.agentBaseUrl`（Python，端口 8001）。事件类型：`TextDeltaEvent`（文本 delta）、`ToolCallEvent`（MCP 工具调用）、`ToolResultEvent`（工具返回）、`WarnEvent`（非致命警告）、`UsageEvent`（token 用量）、`InterruptEvent`（Agent 暂停等待用户输入）、`ErrorEvent`（服务端错误）、`SkillActivatedEvent`（Agent Skill Tier 2 激活通知，携带 `skillName`；客户端在消息气泡底部渲染技能名称 Chip 徽章）、`PlanUpdateEvent`（多步计划状态快照， `List<PlanStep>` 全量替换；Flutter 实时更新消息顶部 Plan 进度面板）；客户端据此更新消息内容与工具调用卡片。
- **`client__` 工具拦截**：`ToolCallEvent` 中 `toolName.startsWith('client__')` 时，`ChatNotifier._handleClientTool()` 在渲染卡片的同时同步触发原生操作。当前支持 `client__launch_url`：Flutter 按平台选 `ios_url`/`android_url`，调用 `canLaunchUrl → launchUrl(externalApplication)`；主 URL 失败时自动降级到 `fallback_url`。该工具覆盖所有 URL Scheme 场景（App 唤起、`tel:`、`sms:`、`https://`），**新增基于 URL 的 App 支持无需修改 Flutter 代码**，只需在 Python Skill 中构造对应 URL。若需新增真正的设备能力（拍照、剪贴板等），才需要：① 在 `_handleClientTool` 添加新分支；② 在 `AndroidManifest <queries>` 和 `Info.plist LSApplicationQueriesSchemes` 添加对应 URI Scheme。
- **Human-in-the-loop**：收到 `InterruptEvent` 后，`ChatNotifier` 将该事件转化为 `InterruptData`，存入 `ChatState.pendingInterrupt`；聊天页展示 ToolAuthCard 或 ClarificationForm；用户响应后调用 `respondToInterrupt(response)`，进而调用 `ChatRepository.resumeChat(threadId, response)` 返回新 SSE 流。
- **thread_id**：`ChatState.activeConversationId`（UUID v4）就是 LangGraph `thread_id`；新对话在 `_submitUserTurn` 内生成并固化，返回对话从持久化 ID 加载；每次请求携带相同 UUID，LangGraph 可恢复中断状态。若移动端被系统回收导致 SSE 断开，重新进入同一会话后 `resumePendingPlan()` 会继续使用相同 `thread_id` 恢复未完成的多步计划。
- **resumeChat**：`ChatRepository.resumeChat(threadId, response)` 发 POST 到 `AppConstants.chatResumePath`，返回类型相同的 SSE 流，包括可能的新 `InterruptEvent`（流中暗含的中断）。
- **agentDioProvider**：定义在 `core/di/dio_client.dart`，以 `AppConstants.agentBaseUrl` 为 baseUrl，挂载同套 `ErrorInterceptor` + `AuthInterceptor`（自动注入 JWT）；供 `features/apiconfig/data/model_list_repository.dart` 调用 Python `POST /api/v1/models/list`（`api_key` 可选：省略时 Python 使用用户已保存的激活配置；`provider="platform"` 时服务端使用自有 API Key 返回平台模型列表，无需用户 api_key）。
- **匿名聊天**：无 token 时不携带 `Authorization` header，Python 侧以 `user_id="anonymous"` 处理，不经过 Java 验证

#### JWT 自动续签（AuthInterceptor）

`AuthInterceptor` 实现了透明的 token 刷新机制，**业务代码无需感知 token 过期**：

1. 服务端返回 401 时，`AuthInterceptor.onError` 介入
2. 读取本地 refresh token；若存在，调用 `/api/v1/auth/refresh` 换取新的 access token 和 refresh token
3. 将新 token 写入 `flutter_secure_storage`，并以新 token 重试原始请求
4. 若 refresh token 也已失效（续签请求返回错误），清除所有本地 token（`accessToken`、`refreshToken`、`username`、`email`），并调用 `onTokensCleared` 回调
5. `onTokensCleared` 在 `main.dart` 的 `App.build` 里通过全局变量 `onTokensClearedHook` 注册，调用 `ref.invalidate(authHasTokenProvider)`，所有 watcher 立即感知用户已登出

**注意**：
- 续签流程使用独立的无拦截器 `Dio` 实例，避免循环触发 `AuthInterceptor`
- `onTokensClearedHook` 是定义在 `core/di/dio_client.dart` 中的顶层变量，用于绕开 `dioProvider → authRepositoryProvider → authHasTokenProvider → dioProvider` 的循环依赖

### 路由导航规范

- 从 ChatPage 跳转到 login / register / settings，统一使用 `context.push()`，确保路由栈有历史记录
- 子页面（login、register、settings）返回上一层统一使用 `context.pop()`，或 `context.canPop() ? context.pop() : context.go(homePath)` 作为兜底
- 禁止在子页面内使用 `context.go()` 导航回首页（会清空栈，导致手势返回直接退出 App）
- 登录/注册成功后必须先调用 `ref.invalidate(authHasTokenProvider)` 再执行导航，确保 ChatPage 的登录状态即时刷新

### 登录状态管理

- 全局登录状态通过 `authHasTokenProvider`（定义在 `features/auth/data/auth_repository.dart`）统一管理
- 任何需要响应登录/注销变更的 Widget，watch `authHasTokenProvider` 而非创建私有 FutureProvider
- 登录、注册、登出操作完成后，必须调用 `ref.invalidate(authHasTokenProvider)` 使所有订阅者刷新

### 安全

- 令牌（`access_token`、`refresh_token`）和用户信息（`username`、`email`）必须存储在 `flutter_secure_storage`，禁止使用 SharedPreferences 存储任何敏感数据
- 设备匿名 ID（`device_id`）也存储在 `flutter_secure_storage`（key：`AppConstants.deviceIdKey`），首次启动自动生成 UUID v4
- `secureStorageProvider` 在 `core/di/dio_client.dart` 中统一定义，全局共用同一实例
- `SharedPreferences` 仅用于存储非敏感的本地数据（如对话历史、onboarding 完成状态），通过 `sharedPreferencesProvider` 注入，在 `main()` 中异步初始化后通过 `ProviderScope.overrides` 提供
- Onboarding 完成状态存储在 `SharedPreferences` key `AppConstants.onboardingSeenKey`（`onboarding_seen`），路由层读取，首次启动强制跳转至 `/onboarding`

### 主题

- 亮/暗/跟随系统三档，通过 `core/theme/theme_provider.dart` 的 `themeProvider` 管理
- 用户选择持久化到 SecureStorage，key 为 `theme_mode`
- 主题样式定义在 `core/theme/app_theme.dart`，风格参考 Google Material3

---

## 测试要求

- 每个页面必须有 Widget 测试
- 每个 Notifier 必须有单元测试
- 运行 `flutter test` 必须全部通过后再提交

---

## 日志规范

- 日志使用英文，不含特殊符号或 emoji
- 线上不允许打印敏感信息（JWT、用户凭证）

---

## 安全规范

- JWT 访问令牌有效期 15 分钟，刷新令牌有效期 7 天
- 令牌存储在 `flutter_secure_storage`
- 禁止将 LLM API Key 暴露给客户端
- Agent 的设备操作功能为可选项，每次会话需要用户明确授权

---

## API 版本管理

所有 REST 端点统一版本前缀：`/api/v1/...`
破坏性变更需升级版本号，先废弃后删除。

---

## 如何保持本文件更新

**发生以下任何变更时，必须同步更新本文件：**

- 服务间通信协议变更（新增端点、Schema 变更、新增服务；含 **SSE 事件类型或字段**）
- 技术栈引入新框架或依赖（需同步更新技术栈表格）
- 目录结构或模块边界发生变化（需同步更新目录结构图）
- 新增编码规范或设计模式
- 新增环境变量
- 安全模型变更

将本文件视为活的文档，不允许与实际代码状态不一致。

---

## 嵌套 AGENTS.md 规范

本项目遵循 [agents.md](https://agents.md/) 开放格式。所有子模块或目录层级的补充规范文档，必须遵守以下约定：

- **文件名固定为 `AGENTS.md`**，禁止使用其他名称（如 `STANDARDS.md`、`RULES.md` 等）
- 文件放置在对应目录下，Agent 会自动按目录树向上查找，读取距离被编辑文件最近的 `AGENTS.md`
- 嵌套 `AGENTS.md` 只写该层级的**补充规范**，不重复父级已有内容
- 内容使用**中文**，与项目主文档语言一致

新增子模块时，如有额外约定（超出本文件范围），在对应目录下新建 `AGENTS.md` 补充说明。

---

## Git 提交规范

提交信息使用英文，祈使语气：

```
add chat message streaming via websocket
fix token refresh loop on 401 response
refactor chat feature to use Riverpod notifier
```

### UI 与样式规范
- 页面风格要求现代化，避免使用过时的 `AlertDialog` 作为复杂表单的输入框。
- 新增/编辑页（如 MCP配置、Skills配置、API Key配置）统一使用满屏效果（`MaterialPageRoute(fullscreenDialog: true)`）。

### 设置页信息架构规范
设置页分区遵循"职责单一、危险操作隔离"原则：
- **账号**：仅放用户身份信息 + 退出登录，不混入功能配置
- **AI 配置**（仅登录可见）：自定义提示词 / MCP / Agent Skills / API Key 等所有 AI 能力配置
- **外观**：主题与语言合并为一个 Card，使用 `SegmentedButton` 紧凑展示，不单独成区
- **危险区域**：删除账号等破坏性操作沉底独立展示，使用 `error` 色调标记，仅登录可见
- 新增功能性配置项 → 放入"AI 配置"分区；新增账号管理操作 → 放入"账号"分区；破坏性操作 → 放入"危险区域"
