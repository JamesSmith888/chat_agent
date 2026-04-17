# AGENTS.md

本文件是 AI 编码 Agent 处理 **chat_agent**（Flutter 移动端客户端）时的权威入口文档。
开始任何修改前请先阅读本文件及相关 `docs/` 文档。每当架构或规范发生变化时，必须同步更新本文件。

关联项目各自拥有独立的 AGENTS.md：
- Python AI 服务：`/Users/xin.y/IdeaProjects/ai-chat-agent/AGENTS.md`
- Java 业务服务：`/Users/xin.y/IdeaProjects/ai-chat-service/AGENTS.md`

---

## 项目概述

面向移动端的 AI 聊天应用，内置自主 Agent。三服务协同：
- **Flutter（本仓库）**：UI、本地状态、HTTP/SSE 通信，iOS & Android
- **ai-chat-agent（Python）**：LangGraph + PydanticAI，LLM 编排、工具调用、Agent 循环，端口 8001
- **ai-chat-service（Java）**：用户管理、会话历史、认证、持久化，端口 8080

---

## 文档索引

详细规范已拆分到 `docs/` 目录，按需查阅：

| 文档 | 内容 |
|------|------|
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) | 三服务架构图、技术栈表、完整目录结构、匿名用户限制 |
| [docs/SSE_AND_NETWORK.md](docs/SSE_AND_NETWORK.md) | SSE 事件类型全表、Dio/AuthInterceptor、JWT 续签、`client__` 工具拦截、HITL、thread_id |
| [docs/CODING_STANDARDS.md](docs/CODING_STANDARDS.md) | Riverpod 规范、路由、i18n、安全存储、UI 样式、测试、Git 规范 |

---

## 快速启动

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

Flutter SDK：**3.11+** | Dart SDK：**^3.11.1**

---

## 关键约束（必须遵守）

1. **禁止** Widget 或 Notifier 直接调用 HTTP，所有网络请求必须通过 Repository
2. **禁止** 在 Repository 之外实例化 `Dio`
3. **SSE 流** 使用独立 `Dio` 实例（`agentBaseUrl`），不走 `dioProvider`
4. **所有 token / 密钥** 存储在 `flutter_secure_storage`，禁止放 SharedPreferences
5. **所有用户可见文本** 通过 `AppLocalizations.of(context)!` 获取，禁止写死字符串
6. **新增文本** 必须同步更新 `app_zh.arb` + `app_en.arb`，两文件缺一不可
7. **登录/注销** 完成后必须调用 `ref.invalidate(authHasTokenProvider)`
17. **Marketplace ↔ Skills 状态同步**：从 Marketplace 详情页安装/卸载后，**禁止**向 `marketplaceNotifierProvider.notifier` 调用 `install()`/`uninstall()`（这两个方法会再次发起 API 请求，导致"已安装/未安装"错误）——应调用 `syncInstalled(itemId)` / `syncUninstalled(itemId)`（仅更新本地 `installedItemIds` + 调用 `invalidateAgentCache()`，不触发 API）。列表页的直接安装按钮（`onInstall` 回调）仍使用 `install()` 因为不经过详情页。卸载后若 `detail.itemType == 'SKILL'`，必须同时执行 `ref.invalidate(skillNotifierProvider)`，与安装路径对称。从 Skills 管理页删除 skill 后，必须执行 `ref.invalidate(marketplaceNotifierProvider)`，使商店在下次进入时从服务器重新拉取已安装列表，防止"删了还显示已安装"的状态残留。
16. **Token 生命周期与自动登录**：`TokenRefreshManager` 实现"永不退出"策略——① access token 临期（距过期 < 2 分钟）时 `getAccessToken()` 触发后台无阻塞 proactive refresh；② 401 响应由 `AuthInterceptor` 拦截，调用 `refreshToken()` 后重试原请求；③ **网络错误（超时/DNS/无连接）不清除 token**，只有服务端返回 HTTP 401/403 才清除 session 并退出登录；④ App 恢复前台时 `AuthLifecycleObserver`（`lib/core/auth/auth_lifecycle_observer.dart`）主动刷新 token，避免第一个请求必然失败；⑤ 修改密码服务端 `revokeAllByUserId()`，客户端在下次请求时收到 401 → refresh 失败 → 正常退出。`App` 根 Widget 必须是 `ConsumerStatefulWidget` 以注册/注销 `AuthLifecycleObserver`
8. **客户端工具分发**：SSE 流收到 `tool_call` 事件时，由 `_isClientExecutedTool(toolName)` 判断是否需要本地执行（目前识别 `client__`、`android__` 和 `desktop__` 三个命名空间）。**新增客户端工具命名空间只需修改 `_isClientExecutedTool` 一处**，不得在 SSE 循环中直接散写 `startsWith` 判断。`android__` 工具经 `_handleAndroidTool()` 异步执行 AccessibilityService 命令后 POST `/api/v1/chat/client-tool-result`；`desktop__` 工具经 `_handleDesktopTool()` 异步执行 `DesktopToolExecutor.executeCommand()` 后 POST 同一端点；**不能** fire-and-forget（必须等待本地执行完成后再回传）
9. **AccessibilityService 入口**仅在 Settings 页/Android 平台显示；不强制跳转，用户主动授权
10. **Accessibility 状态上报**：`_streamResponse()` 在每次发起 `/api/v1/chat/stream` 请求前调用 `AndroidAccessibilityService.isEnabled()` 获取连接状态，通过请求体字段 `accessibility_connected: bool` 发送给 Python。Python 侧 `prepare_tools` 回调据此动态移除 `android__*` 工具，模型不会看到不可用的工具
10. **悬浮窗（Overlay）**：android__ 工具执行时，**仅在 app 已切换至后台**（`_isAppInForeground == false`）才显示 `FloatingOverlayService`（`SYSTEM_ALERT_WINDOW`，前台服务保活）；唯一例外是 `launch_app` 命令，需在跳转前提前调用 `showOverlay()` 以确保切走后立即可见。当用户仍在本 app 聊天页时（前台），overlay **禁止出现**，避免浮在自身 UI 之上。`_isAppInForeground` 由 `didChangeAppLifecycleState`（`paused → false`，`resumed → true`）维护，初始值 `true`。权限未授权时仅 `launch_app` 降级回 PiP；其余工具在前台静默执行不弹窗。Settings 页提供"悬浮窗权限"tile 引导用户开启。`FloatingOverlayService.hideOverlay()` 在每个 SSE 流的 `finally` 块中必须调用
11. **AccessibilityService 心跳**：`AgentAccessibilityService` 通过 `AccessibilityPlugin.notifyConnected/Disconnected()` 实时推送连接状态至 `EventChannel`（`com.chat.chat_agent/accessibility_events`）；Settings tile 订阅此流，无需轮询即可即时更新
12. **PiP 画中画**：当 `client__launch_url` 打开外部 app 且悬浮窗权限不可用时自动进入 PiP 模式（Android 8.0+）。原生插件 `PipPlugin.kt` 通过 MethodChannel `com.chat.chat_agent/pip` 暴露 `enterPipMode` / `isPipSupported`，EventChannel `com.chat.chat_agent/pip_events` 推送模式变更。ChatPage 检测 `isInPipMode` 渲染紧凑视图（`_PipCompactView`），仅展示执行状态。iOS/desktop 上为 no-op
13. **SSE Dio 生命周期**：`_startStreaming` 和 `_startResume` 内部为每次请求独立创建 `Dio` 实例，必须在 `finally` 块中调用 `dio.close(force: true)` 释放连接，防止套接字泄漏。禁止在 SSE 流外部共享或复用该 `Dio` 实例
18. **SSE 字节流 UTF-8 解码**：`_startStreaming` 和 `_startResume` 中消费 `ResponseBody.stream`（类型 `Stream<Uint8List>`）时，**必须**使用 `stream.transform(utf8.decoder)` 而非 `utf8.decode(chunk)`。Dart 的 `Utf8Decoder` StreamTransformer 会跨 chunk 缓冲未完成的多字节序列（中文 3 字节、emoji 4 字节），TCP 分包切断字符时不抛异常。直接调用 `utf8.decode(chunk)` 在任何多字节字符被 TCP 分包切断时均会抛出 `FormatException: Unfinished UTF-8 octet sequence`，且该问题与设备 TCP 缓冲区大小、网络状况（5G vs WiFi）及响应长度强相关，表现为间歇性复现
14. **CancelToken 并发安全**：`chat_notifier.dart` 中取消令牌必须先存入局部变量（`final cancelToken = CancelToken(); _cancelToken = cancelToken;`），请求对象接收局部变量的引用，`finally` 块中以 `identical(_cancelToken, cancelToken)` 判断后才将 `_cancelToken` 置 `null`，防止并发请求之间互相清空对方的令牌

22. **`_cancelledByBackground` 每轮重置**（`chat_notifier.dart`）：`_streamResponse()` 的**第一条语句**必须是 `_cancelledByBackground = false;`。该标志由 `didChangeAppLifecycleState(paused)` 置 `true`，正常由 `resumed` 回调清除；但在 App 快速恢复前台或 resumed 回调尚未触发时用户重新发消息，标志仍为 `true`，导致本轮真实的网络错误被误认为后台取消而静默吞噬（不展示错误提示）。每轮流式请求开始时主动重置可防止跨 turn 状态污染。**同理**：如将来新增其他 per-stream 布尔标志，均应在 `_streamResponse()` 开头重置，而非依赖外部生命周期回调
15. **PiP EventChannel 订阅管理**：`Notifier.build()` 中订阅 `PipService.onPipModeChanged` 流之前必须先 `_pipSubscription?.cancel()`，避免 Notifier 重建时叠加重复监听器导致状态逻辑混乱
19. **桌面工具执行器**（`lib/core/services/desktop_tool_executor.dart`）：`DesktopToolExecutor` 在 macOS/Windows/Linux 平台可用（`isSupported` 属性检测），提供文件系统（read/write/list/search/create/move/delete/info）和终端（run_command/run_script）操作。**安全模型**：① 路径规范化（`p.canonicalize`）+ 符号链接解析阻断遍历攻击；② 系统目录黑名单（`/System`、`/usr`、`/bin`、`/etc`、`/sbin`、`/var`、`C:\Windows`、`C:\Program Files`）禁止任何变更操作；③ 白名单根目录（用户 HOME 及其子目录）限定操作范围；④ 终端命令使用清洗后的环境变量（仅 PATH/HOME/LANG）；⑤ 输出截断（stdout+stderr 合计 100 KB）。`_streamResponse` 在每次 SSE 请求前通过 `DesktopToolExecutor.isSupported` 检测并在请求体中设置 `desktop_connected: bool`。Python 侧 `prepare_tools` 回调据此动态移除 `desktop__*` 工具。**桌面安全存储**：`DesktopSafeStorage`（`lib/core/di/desktop_secure_storage.dart`）在所有平台均使用 `FlutterSecureStorage`，不再回退到 `SharedPreferences`（明文）。macOS 使用 `MacOsOptions(useDataProtectionKeyChain: false)` 访问 Keychain，无需 Keychain Sharing 授权；Windows 使用 DPAPI-backed Credential Manager；Linux 使用 libsecret/GNOME Keyring。**禁止**在任何新的存储逻辑中使用 `SharedPreferences` 存储 Token 或敏感数据
20. **远程 PC Worker 服务**（`lib/core/services/desktop_worker_service.dart`）：PC 客户端通过 `DesktopWorkerService` 自动连接 Python 服务器。`start()` 在 `main.dart` 的 `app.dart` 初始化时调用（仅 desktop 平台），内部 `_connectLoop()` 指数退避重连（初始 2s，上限 30s）。每次连接调用 `_getOrCreateDeviceId()`（SharedPreferences key `desktop_worker_device_id`，首次随机生成 UUID 并持久化）获取稳定设备 ID，再发起 `GET /api/v1/desktop/worker/stream?device_id=<uuid>` SSE 长连接。收到 `{type: "desktop_tool_request"}` 事件后，`_runAndReport()` 调用 `DesktopToolExecutor.executeCommand()` 本地执行，将结果 POST 到 `/api/v1/chat/client-tool-result`。**禁止**对 mobile (Android/iOS) 平台启动此服务。**SSE 缓冲区溢出保护**：`_startStreaming` / `_startResume` / `DesktopWorkerService` 的 SSE 消费循环中，`buffer.write(chunk)` 之后均须检查 `buffer.length > 1_000_000`——超限时立即调用 `controller.addError(StateError('SSE buffer overflow'))` 触发断线重连，防止恶意或异常 SSE 流导致内存溢出崩溃。`_startResume` 中的 401 retry 路径与 `_startStreaming` 一致，均通过 `shouldCloseOnFinally = false` 标志阻止 `finally` 块在 retry 调用期间提前关闭 StreamController
21. **远程设备选择**（`ChatState.targetDeviceId` + `_DeviceSelectorChip`）：`ChatState.targetDeviceId: String?` 存储当前会话选中的远程 PC 设备 ID，通过 `selectTargetDevice(deviceId)` 持久化到 SharedPreferences（key `conv_<convId>_targetDeviceId`）。`_streamResponse()` 将 `state.targetDeviceId` 作为 `targetDeviceId` 传入 `_repo.streamChat()`，Python 侧将 `desktop__*` 工具路由至该 PC。聊天页顶栏（仅登录用户可见）展示 `_DeviceSelectorChip`（`computer_rounded` 图标，选中时显示 Badge 小圆点），点击后弹出底通 Sheet 展示当前在线设备列表，用户选择后更新 `targetDeviceId`。远程设备管理页（`RemoteDevicesPage`，路径 `AppConstants.remoteDevicesPath`）可查看所有在线 PC 并强制断开；通过 Settings → AI Config 卡片 → 远程 PC 设备 进入。**新增客户端工具命名空间规范延伸**：`_isClientExecutedTool()` 已包含 `desktop__` 命名空间判断，远程 PC 执行路径完全服用同一回传端点 `/api/v1/chat/client-tool-result`，PC 侧不感知 mobile 的 `targetDeviceId`。

23. **Markdown 图片渲染**（`lib/features/chat/presentation/widgets/markdown_image.dart`）：`MarkdownImage` widget 处理 AI 回复中嵌入的图片 URL。URL 方案三分支：`https://` → `CachedNetworkImage`（加载中 shimmer 占位，点击全屏 `InteractiveViewer`）；`file:///` → `Image.file()`（仅非 Web 平台，用于 `desktop__preview_image` 返回的本地图片路径）；其他方案 → `SizedBox.shrink()`（安全拒绝，不发起任何请求）。通过 `GptMarkdown` 的 `imageBuilder: (context, url) => MarkdownImage(url: url)` 回调接入，`gpt_markdown` 的 `ImageBuilder` typedef 签名为 `Widget Function(BuildContext, String)` — 仅传 URL 不含 alt 文本。**依赖**：`cached_network_image: ^3.4.1`（pubspec.yaml 已添加）。全屏查看器使用 Flutter 内置 `InteractiveViewer`（无额外依赖），支持 pinch-to-zoom（minScale: 0.5, maxScale: 8.0）。**`desktop__preview_image` Flutter 侧实现**（`DesktopToolExecutor.previewImage()`）：扩展名白名单校验 → 路径安全校验（`_resolveAndValidatePath`）→ 返回文件名、格式、大小（MB）和正确的 `file:///` 路径 Markdown 嵌入片段；200 MB 大小上限保护；纯只读无权限门禁。**`desktop__find_images_matching` Flutter 侧实现**（`DesktopToolExecutor.scanImagesForMatching()`）：扫描目录中图片文件（`.jpg`/`.jpeg`/`.png`/`.gif`/`.webp`/`.bmp`），按修改时间倒序排列（最新优先），读取 `.ai_image_index.json` 缓存文件（如存在）；对未缓存的图片在 `compute()` isolate 中使用 `package:image`（`image: ^4.5.3`）解码/缩放至 512px 最长边/JPEG 75% 质量生成缩略图（每张约 50-100KB），返回 `{files: [{filename, path, size_bytes, cached_caption?, base64_thumb?, mime_type?}]}` 供 Python 侧 Vision LLM 分析。20MB 单文件上限，max_files 参数控制扫描数量

---

## 如何保持本文件更新

发生以下变更时，必须同步更新本文件及对应 `docs/` 文档：

- 新增 SSE 事件类型或修改 SSE Schema → 更新 `docs/SSE_AND_NETWORK.md`
- 新增 feature 模块或改变目录结构 → 更新 `docs/ARCHITECTURE.md`
- 新增编码规范或设计模式 → 更新 `docs/CODING_STANDARDS.md`
- 技术栈引入新依赖 → 更新 `docs/ARCHITECTURE.md`

---

## 嵌套 AGENTS.md 规范

本项目遵循 [agents.md](https://agents.md/) 开放格式：
- **文件名固定为 `AGENTS.md`**，禁止使用其他名称
- 文件放置在对应目录下，Agent 会自动按目录树向上查找最近的 `AGENTS.md`
- 嵌套 `AGENTS.md` 只写该层级的**补充规范**，不重复父级已有内容
- 内容使用**中文**，与项目主文档语言一致

---

## Git 提交规范

英文，祈使语气：

```
add chat message streaming via websocket
fix token refresh loop on 401 response
refactor chat feature to use Riverpod notifier
```
