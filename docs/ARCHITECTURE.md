# 架构总览

## 三服务系统

| 仓库 | 语言 | 职责 |
|---|---|---|
| `chat_agent`（本仓库） | Dart / Flutter | 移动端客户端（iOS & Android）。UI、本地状态、HTTP/SSE 通信 |
| `ai-chat-agent` | Python | AI & Agent 层。LangGraph 外层编排 + PydanticAI 内层 Agent。LLM 编排、工具调用、RAG、Agent 循环 |
| `ai-chat-service` | Java / Spring Boot | 业务层。用户管理、会话历史、认证、持久化 |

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
- 实时聊天流式响应使用 **SSE**（Server-Sent Events），`POST /api/v1/chat/stream`
- Python 调用 Java 内部 REST 接口验证 JWT、保存消息、加载历史记录
- 认证：JWT 由 Java 签发；已登录用户每次请求携带 JWT；**匿名用户**不携带 JWT，Python 直接以 `user_id="anonymous"` 处理

## 匿名用户限制

- 未登录用户最多发送 `AppConstants.anonymousMessageLimit`（默认 5）条消息
- 超限后前端弹出登录引导对话框，输入框禁用
- 限制次数通过 **服务端 API 持久化**（`ai-chat-service` 的 `/api/v1/quota` 接口），重启后恢复
- 每台设备持有一个稳定的 UUID（`AppConstants.deviceIdKey`，存储在 `flutter_secure_storage`）作为匿名身份
- 登录/注册成功后调用 `transfer` 接口将设备计数迁移至已认证会话，额度无缝继承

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
| Markdown 渲染 | `gpt_markdown ^1.1.6`（chat 消息气泡：支持 LaTeX、streaming-aware codeBuilder）+ `flutter_markdown_plus ^1.0.7`（marketplace / 通知等静态页面） |
| 代码高亮 | `flutter_highlight ^0.7.0` + `highlight ^0.7.0`（190+ 语言，atom-one-light/dark 主题，用于代码块 Widget）|
| Mermaid 图表 | `webview_flutter ^4.13.0`（iOS / Android / macOS 上渲染 Mermaid 图表；Windows / Linux 降级为源码预览卡片）|
| UUID 生成 | `uuid`，用于生成设备唯一标识符 |
| 包信息 | `package_info_plus`，用于读取当前应用版本号 |
| URL 跳转 | `url_launcher`，用于在外部浏览器打开更新链接（iOS / 无 APK 时的降级路径）|
| 附件选择 | `image_picker ^1.1.2`（图片/相机）、`file_picker ^8.1.2`（文档/音频）、`mime ^2.0.0`（MIME 类型推断）|
| 语音输入 | `speech_to_text ^7.0.0`（调用系统原生 STT，免费、无需 API Key、设备端处理）|

## 目录结构

```
chat_agent/
├── AGENTS.md
├── docs/                                # 详细规范文档（见各文件）
├── pubspec.yaml
├── l10n.yaml                            # flutter gen-l10n 配置
├── lib/
│   ├── main.dart                        # 入口：async main 初始化 SharedPreferences，ProviderScope 注入，MaterialApp.router
│   ├── l10n/                            # 国际化生成文件（由 flutter gen-l10n 生成，勿手动修改）
│   │   ├── app_zh.arb                   # 中文字符串（模板文件）
│   │   ├── app_en.arb                   # 英文字符串
│   │   └── app_localizations.dart       # 生成的 l10n 入口
│   ├── core/
│   │   ├── constants/app_constants.dart # 路由路径、API 地址、token key、匿名消息上限等常量
│   │   ├── di/dio_client.dart           # Dio 实例 + AuthInterceptor + ErrorInterceptor
│   │   ├── locale/locale_provider.dart  # LocaleNotifier，持久化到 SecureStorage
│   │   ├── router/app_router.dart       # GoRouter 配置；首次启动重定向至 /onboarding
│   │   └── theme/                       # app_theme.dart（Material3）+ theme_provider.dart
│   ├── features/
│   │   ├── auth/                        # 登录 / 注册 / 修改密码；authHasTokenProvider 全局登录状态
│   │   ├── chat/                        # SSE 聊天、会话历史、匿名额度；ChatNotifier + ChatState
│   │   │   ├── data/chat_repository.dart          # SSE 流封装，返回 Stream<ChatStreamEvent>
│   │   │   ├── data/conversation_repository.dart  # 本地对话历史持久化（SharedPreferences）
│   │   │   ├── data/quota_repository.dart         # 匿名额度服务端 API
│   │   │   ├── domain/chat_message.dart            # ChatMessage / UsageInfo / ToolCallItem / ChatAttachment
│   │   │   └── presentation/
│   │   │       ├── chat_notifier.dart              # ChatNotifier + ChatState（核心状态机）
│   │   │       ├── widgets/tool_auth_card.dart     # 工具授权卡片（HITL interrupt_type=tool_authorization）
│   │   │       ├── widgets/clarification_form.dart # 动态澄清表单（HITL interrupt_type=clarification）
│   │   │       └── pages/chat_page.dart            # 聊天主页
│   │   ├── skills/                      # Agent Skills 管理（CRUD + SKILL.md 导入）
│   │   ├── apiconfig/                   # 用户 API Key 配置（create/update/list/activate/delete）
│   │   ├── memory/                      # 用户长期记忆管理（list/delete/clear）
│   │   ├── websearch/                   # 用户网络搜索 API Key 配置
│   │   ├── marketplace/                 # 扩展市场（MCP & Skills 官方市场 + 第三方注册表）
│   │   ├── mcp/                         # MCP 服务器配置（CRUD + 导入 + inspect）
│   │   ├── settings/                    # 设置页（主题/语言/账号/更新）
│   │   ├── subscriptions/               # 订阅推送（station 内信收件箱）
│   │   └── onboarding/                  # 首次启动引导（age gate + AI disclosure）
│   └── shared/widgets/loading_button.dart
└── test/
```

---

## 桌面平台架构

### DesktopToolExecutor

`DesktopToolExecutor`（`lib/core/services/desktop_tool_executor.dart`）在 macOS / Windows / Linux 平台可用（`isSupported` 属性检测），提供文件系统（read / write / list / search / create / move / delete / info）、只读 HTTP（http_request）和终端（run_command / run_script）操作。

**安全模型**：
1. 路径规范化（`p.canonicalize`）+ 符号链接解析阻断遍历攻击
2. 系统目录黑名单（`/System`、`/usr`、`/bin`、`/etc`、`/sbin`、`/var`、`C:\Windows`、`C:\Program Files`）禁止任何变更操作
3. 白名单根目录（用户 HOME 及其子目录）限定操作范围
4. 终端命令使用清洗后的环境变量（仅 PATH / HOME / LANG）
5. 输出截断（stdout+stderr 合计 100 KB）

`http_request` 是 Python `desktop__http_request` 的客户端执行分支，用于经用户授权从桌面网络读取内网/配置中心 HTTP 资源。它只支持 `GET` 与查询型 `POST`（Elasticsearch / Graylog / GraphQL 等搜索 API），仅允许 `http(s)`、无 URL 内嵌凭据，拒绝 `Authorization` / `Cookie` / `X-API-Key` 等敏感 header，响应限定为文本/JSON/XML/YAML/Form，默认 200 KB 上限、最多 3 次安全重定向。超限响应必须截断成功返回 `truncated=true`，且 `HttpClientResponse` body 读取只能使用单个 stream 订阅。它不改变文件沙盒，也不替代 Python 服务端 `fetch_url` 的公网 SSRF 防护。

`_streamResponse` 在每次 SSE 请求前通过 `DesktopToolExecutor.isSupported` 检测并在请求体中设置 `desktop_connected: bool`。Python 侧 `prepare_tools` 回调据此动态移除 `desktop__*` 工具。

### 桌面安全存储

`DesktopSafeStorage`（`lib/core/di/desktop_secure_storage.dart`）在所有平台均使用 `FlutterSecureStorage`，**不再回退到 `SharedPreferences`**（明文）。

**macOS — Data Protection Keychain（强制）**：使用 `MacOsOptions(useDataProtectionKeyChain: true, synchronizable: false)`，对应 iOS-style Data Protection API（`kSecAttrAccessibleAfterFirstUnlock`、按 application-identifier 隔离、并发安全）。旧的 legacy `useDataProtectionKeyChain: false` 走 `SecKeychain*` API，在 Release sandbox 下不可靠且并发 `Future.wait([writeAccess, writeRefresh])` 会丢一半写入；仅在 `_readWithMacOsLegacyFallback` 中保留作为**一次性**前向迁移读取入口（`_macOsMigrationAttempted: Set<String>` 保证 per-process at-most-once，命中后立即把值 best-effort 写入 modern store；所有失败 fail-open 不影响登录态）。**两个** macOS entitlements 文件都必须声明 `<key>keychain-access-groups</key><array><string>$(AppIdentifierPrefix)$(PRODUCT_BUNDLE_IDENTIFIER)</string></array>`：`macos/Runner/DebugProfile.entitlements`（`flutter run` debug + `flutter run --profile` 共用）与 `macos/Runner/Release.entitlements`（`flutter build macos --release`）。Data Protection Keychain 在 macOS 上**总是**要求该 entitlement，**与 `app-sandbox` 状态无关**——缺失即所有 `SecItem*` 调用返回 `errSecMissingEntitlement (-34018)`。生产事故：仅 Release 文件加 key 时，本地 `flutter run --profile` 100% 抛 -34018，用户每次冷启动均显示未登录。

**Windows**：DPAPI-backed Credential Manager；偶发"写入返回 OK 但实际丢数据"，由 `TokenRefreshManager._verifyAndRetryWrite` 读回校验 + 重试一次兜底。

**Linux**：libsecret / GNOME Keyring。

**TokenRefreshManager bootstrap 不变量**（`lib/core/auth/token_refresh_manager.dart`）：`bootstrap()` 必须**同时**读取 access 与 refresh 两个 token，任一缺失即把这次启动判定为孤儿态、调用 `_clearStorageOnly()` 后返回 `signedOut`。每条 catch 分支必须 bump `_storageHealth[]` counter（`bootstrap_read_failed` / `bootstrap_refresh_read_failed` / `bootstrap_missing_refresh_token` / `bootstrap_expired_token_cleared` / `refresh_no_token_post_bootstrap`），禁止用 `try / on Object {}` 把"key 不存在"和"storage 抛异常"折叠成同一条 null 路径。`_persistTokens` 必须**串行** `await` access 再 refresh，禁止 `Future.wait`——并发写入在 macOS legacy Keychain 与 Windows DPAPI 上都不可靠。所有计数器通过 `storageHealthCounters` 只读 map 暴露给 Settings 调试面板，便于 Release 构建下无 debugPrint 时的现场诊断。**禁止**在任何新的存储逻辑中使用 `SharedPreferences` 存储 Token 或敏感数据。

### 远程 PC Worker 服务

`DesktopWorkerService`（`lib/core/services/desktop_worker_service.dart`）：PC 客户端通过 `start()` 自动连接 Python 服务器。`start()` 由 `main.dart` `_AppState` 通过 `ref.listenManual(authHasTokenProvider, ..., fireImmediately: true)` 监听认证状态自动驱动——`AsyncData(true)` 时启动，`AsyncData(false)` 时调用 `stop()` 停止；`AsyncLoading` / `AsyncError` 保持服务当前状态不变，避免瞬态重评估打断活跃连接。mobile 平台 `start()` 因 `DesktopToolExecutor.isSupported == false` 为 no-op，可安全在所有平台调用。

`_connectLoop()` 指数退避重连（初始 2s，上限 30s）；收到 HTTP **401** 时先调用 `manager.refreshToken()` 尝试续签，续签成功则 `continue`（跳过退避延迟、立即重连），续签失败或 refresh token 已过期则 `_running = false` 永久停止；HTTP **403** 为硬权限失败直接停止，不尝试续签。每次连接调用 `_getOrCreateDeviceId()`（SharedPreferences key `desktop_worker_device_id`，首次随机生成 UUID 并持久化）获取稳定设备 ID，再发起 `GET /api/v1/desktop/worker/stream?device_id=<uuid>` SSE 长连接。

收到 `{type: "desktop_tool_request"}` 事件后，`_runAndReport()` 调用 `DesktopToolExecutor.executeCommand()` 本地执行，将结果 POST 到 `/api/v1/chat/client-tool-result`。**禁止**对 mobile (Android / iOS) 平台启动此服务。

### 远程设备选择

`ChatState.targetDeviceId: String?` 存储当前会话选中的远程 PC 设备 ID，通过 `selectTargetDevice(deviceId)` 持久化到 SharedPreferences（key `conv_<convId>_targetDeviceId`）。`_streamResponse()` 将 `state.targetDeviceId` 作为 `targetDeviceId` 传入 `_repo.streamChat()`，Python 侧将 `desktop__*` 工具路由至该 PC。聊天页顶栏（仅登录用户可见）展示 `_DeviceSelectorChip`（`computer_rounded` 图标，选中时显示 Badge 小圆点），点击后弹出底通 Sheet 展示当前在线设备列表。远程设备管理页（`RemoteDevicesPage`，路径 `AppConstants.remoteDevicesPath`）可查看所有在线 PC 并强制断开；通过 Settings → AI Config 卡片 → 远程 PC 设备 进入。

### 本地 stdio MCP 服务器

桌面平台用户可在本机运行 stdio MCP server（如 `npx @modelcontextprotocol/server-filesystem`），Agent 通过 Desktop Worker 双向信道透明调用这些本地工具。

- **依赖**：`mcp_dart: ^2.1.0`，正确 API：`McpClient(Implementation(name:, version:))`、`StdioClientTransport(StdioServerParameters(command:, args:, environment:))`、`client.connect(transport)`、`client.listTools()`、`client.callTool(CallToolRequest(name:, arguments:))`、`transport.close()`（**非** `client.disconnect()`）
- **`LocalMcpServerConfig`**（freezed + SharedPreferences）：`id, name, command, args, env, enabled, autoStart, createdAt`；存储 key `local_mcp_servers`
- **`LocalMcpManager`**（`lib/core/services/local_mcp_manager.dart`）：进程生命周期管理，命令白名单（`npx / uvx / node / python / python3 / deno / bun` + 绝对路径），`_buildEnv()` 用 `Platform.environment` 读取 PATH / HOME / LANG 等基线键 + 用户 env 覆盖（**禁止用 `String.fromEnvironment` 替代，那是编译期常量**），用户环境变量经 `_blockedEnvKeys` 黑名单过滤（`LD_PRELOAD` / `DYLD_*` / `NODE_OPTIONS` / `PYTHONPATH` / `CLASSPATH` 等 25 个危险变量），crash 后指数退避重启（最多 3 次，重启前显式 `_stopEntry` 清理死进程的 client/transport）；`isSupported` 仅桌面平台返回 true
- **Provider 链**：`sharedPreferencesProvider` → `_localMcpStorageProvider` → `localMcpManagerProvider`（`ref.onDispose(manager.dispose)`）→ `localMcpNotifierProvider`（`StateNotifierProvider`）。`localMcpManagerProvider` 从 `conversation_repository.dart` 导入 `sharedPreferencesProvider`，无需修改 `main.dart`
- **DesktopWorkerService 集成**：`connected` 事件触发 `unawaited(_startMcpServersAndReport(deviceId))`；`mcp_tool_request` 事件调用 `_executeMcpTool()`；`stop()` 中追加 `manager.stopAll()`。`_reportMcpTools()` 通过 `dioProvider` POST 到 `/api/v1/desktop/worker/mcp-tools` 上报工具清单
- **chat_notifier 路由**：`_isClientExecutedTool()` 增加 `toolName.startsWith('lm_')` 分支；`_handleClientTool()` 中 `lm_` 工具复用 `_desktopToolQueue` 串行队列，调用 `_handleLocalMcpTool()` 解析 `lm_{id6}_{toolName}` → 找到完整 serverId → `manager.callTool()` → POST 结果到 `/client-tool-result`
- **MCP Settings UI**：`mcp_settings_page.dart` 在桌面平台显示 Remote / Local 两个 Tab，Local tab 提供增删改、单独启停、状态指示（`LocalMcpServerStatus`：stopped / starting / running / error）、从 JSON 导入 `command` 类型条目
- **l10n 键**：`mcpRemoteServersTab` / `mcpLocalServersTab` / `mcpLocalAddServer` / `mcpLocalEmptyTitle` / `mcpLocalEmptySubtitle` / `mcpLocalServerCommand` / `mcpLocalServerCommandHint` / `mcpLocalServerCommandRequired` / `mcpLocalServerArgs` / `mcpLocalServerArgsHint` / `mcpLocalServerRunning` / `mcpLocalServerStopped` / `mcpLocalServerStarting` / `mcpLocalServerError` / `mcpLocalServerStart` / `mcpLocalServerStop` / `mcpLocalDeleteServer` / `mcpLocalDeleteConfirm` / `mcpLocalDeleteConfirmBody` / `mcpLocalDeleteConfirmYes` / `mcpLocalToolsCount` / `mcpImportJsonHintWithLocal`

### 文档导出

`desktop__export_document` 工具触发的客户端 Markdown → DOCX / PDF 转换管线（`lib/core/services/document/`）。经典编译器三阶段：Parse（`markdown_parser.dart`，`package:markdown` GFM）→ IR（`doc_elements.dart`，密封类层次 9 块级 + 7 行内）→ Render（`docx_generator.dart` OOXML ZIP / `pdf_generator.dart` `package:pdf`）。

`image_resolver.dart` 并发解析 `file:///`（本地）和 `https://`（网络）图片；**本地图片模糊匹配**：精确路径未命中时在同目录下按大小写不敏感文件名和子串匹配查找最佳候选（补偿 LLM 修改文件名的问题）。

`document_exporter.dart` 顶层协调器，`DesktopToolExecutor.executeCommand` switch 中 `'export_document'` 分支调用（`'index_images'` 命令映射到 `scanImagesForMatching`，与 `'find_images_matching'` 共用实现）。

DOCX CJK 引用系统字体（零成本），PDF CJK 懒加载 Noto Sans SC 至 `applicationSupportDirectory/fonts/`。**字体下载多 CDN 瀑布**（`pdf_generator.dart`）：jsDelivr（主，中国有节点）→ raw.githubusercontent.com → 原始 github.com，每个 URL 失败后自动尝试下一个；下载后校验文件 ≥1MB（拒绝 Git LFS 指针和错误页）；失败后 60s 冷却期内不重试，但冷却结束后允许重试。

输出至 `~/Documents/`，文件名自动去重。依赖：`markdown: ^7.2.2` / `pdf: ^3.11.2` / `archive: ^4.0.4` / `path_provider: ^2.1.5`。



## Workspace 模块

「Agent 工作空间」（Workspace）让用户在客户端定义一组项目级偏好（根目录、输出目录、图片素材目录、备注、可选首选模型），在每次发往 Python 服务的 `chat/stream` / `chat/resume` 请求体中携带；同时把 `root_paths` 注入 `DesktopToolExecutor` 白名单，让桌面工具能在用户授权目录下读写。

### 目录结构

```
lib/features/workspace/
├── domain/
│   ├── workspace.dart              # freezed Workspace + WorkspaceX.toRequestPayload()
│   ├── workspace.freezed.dart      # 由 build_runner 生成
│   └── workspace.g.dart            # JSON 序列化
├── data/
│   └── workspace_repository.dart   # 单点 CRUD + 校验 + WorkspaceValidationError
└── presentation/
    ├── workspace_notifier.dart     # WorkspaceState + StateNotifier
    ├── workspace_picker_sheet.dart # showWorkspacePicker(context) 底部 sheet
    └── pages/
        ├── workspace_list_page.dart    # /workspace-settings 路由
        └── workspace_form_page.dart    # /workspace-form 路由（state.extra=workspaceId?）
```

### 数据流

| 阶段 | 路径 |
|---|---|
| **创建** | UI → `WorkspaceNotifier.create()` → `WorkspaceRepository.create()` → `FlutterSecureStorage` |
| **激活** | UI（list page / picker sheet）→ `WorkspaceNotifier.setActive(id)` → 推 `DesktopToolExecutor.setWorkspaceRoots(rootPaths)` + `touchLastUsed` |
| **绑定到会话** | `chat_notifier.bindWorkspaceToConversation(id)` → `WorkspaceNotifier.setActive` + `convRepo.save(conv.copyWith(workspaceId: id))` + `state.copyWith(activeWorkspaceId: id)` |
| **会话加载恢复** | `loadConversation` → 读 `conversation.workspaceId` → 查 `WorkspaceRepository` → 推 `setWorkspaceRoots` + `state.copyWith(activeWorkspaceId)` |
| **每次 SSE** | `_streamResponse` → 从 `workspaceNotifierProvider` 解析活跃 workspace → `WorkspaceX.toRequestPayload()` → `chat_repository.streamChat(workspace: ...)` 入请求体 |
| **桌面工具沙盒** | Python 端不强制路径，由 Flutter 端 `DesktopToolExecutor._resolveAndValidatePath` 拦截：`_allowedRoots` getter 返回 `_buildAllowedRoots() + _workspaceRoots` 的 union |

### UI 入口

- **设置页 → 工作空间**（`AppConstants.workspaceSettingsPath`）：列表 + 新建 / 编辑 / 删除
- **聊天 AppBar `_WorkspaceBadge`**：显示当前活跃 workspace 名称（或 "工作空间" 占位），点击打开 `showWorkspacePicker(context)` 底部 sheet 切换

### 与服务端约束 #47 的契约

客户端 `WorkspaceX.toRequestPayload()` 输出的 JSON 字段集合必须与服务端 `app/agent/workspace.py::validate_workspace_payload` allow-list 严格对齐，当前包括 `project_context` 紧凑开发者上下文字段——allow-list 之外字段服务端会静默丢弃。任何字段新增必须**双源同步**（Flutter 模型 + Python validator）。

### 持久化

- Workspace 元数据：`flutter_secure_storage` 键 `workspace:_index` / `workspace:<id>` / `workspace:_last_used`（与约束 #2 同源走 `DesktopSafeStorage` 包装）
- 会话绑定：`Conversation.workspaceId` 走与会话主体同样的持久化路径（`conversation_repository.dart`）
- 桌面工具白名单：纯内存（进程重启后由 `loadConversation` 自动恢复）
