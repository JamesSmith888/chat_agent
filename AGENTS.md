# AGENTS.md

本文件是 AI 编码 Agent 处理 **chat_agent**（Flutter 移动端客户端）时的权威入口文档。
开始任何修改前请先阅读本文件及相关 `docs/` 文档。每当架构或规范发生变化时，必须同步更新本文件。

关联项目各自拥有独立的 AGENTS.md：
- Python AI 服务：`/Users/xin.y/IdeaProjects/ai-chat-agent/AGENTS.md`
- Java 业务服务：`/Users/xin.y/IdeaProjects/ai-chat-service/AGENTS.md`

---

## 项目概述

面向移动端的 AI 聊天应用，内置自主 Agent。三服务协同：
- **Flutter（本仓库）**：UI、本地状态、HTTP/SSE 通信，iOS & Android & 桌面（macOS / Windows / Linux）
- **ai-chat-agent（Python）**：LangGraph + PydanticAI，LLM 编排、工具调用、Agent 循环，端口 8001
- **ai-chat-service（Java）**：用户管理、会话历史、认证、持久化，端口 8080

---

## 文档索引

详细规范已拆分到 `docs/` 目录，按需查阅：

| 文档 | 内容 |
|------|------|
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) | 三服务架构图、技术栈、目录结构、匿名用户限制；桌面平台架构（DesktopToolExecutor / 远程 PC Worker / 远程设备选择 / 本地 stdio MCP / 文档导出） |
| [docs/SSE_AND_NETWORK.md](docs/SSE_AND_NETWORK.md) | SSE 事件类型全表、Dio / AuthInterceptor、JWT 续签、`client__` / `android__` / `desktop__` / `lm_` 工具拦截、HITL、thread_id；SSE 流细则与异常处理（生命周期 / UTF-8 解码 / 缓冲区溢出 / CancelToken / ErrorEvent 自动恢复 / Token 生命周期）；客户端工具分发与设备控制（Accessibility / 悬浮窗 / PiP）；远程媒体与展示 |
| [docs/CODING_STANDARDS.md](docs/CODING_STANDARDS.md) | Riverpod、路由、i18n、安全存储、UI 样式、测试、Git 规范；Marketplace ↔ Skills 同步、桌面剪贴板图片粘贴、图片生成 UX 解耦、用户消息气泡 tap 语义与流式自动滚动接管 |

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

## 核心约束（必须遵守）

> 这 10 条是不可妥协的工程红线与跨服务契约。所有详细技术规范见 `docs/` 文档。

1. **Repository 边界**：禁止 Widget 或 Notifier 直接调用 HTTP；禁止在 Repository 之外实例化 `Dio`。SSE 流必须使用独立 `Dio` 实例（`agentBaseUrl`），不走 `dioProvider`，且每次请求结束在 `finally` 中 `dio.close(force: true)`。详见 [docs/SSE_AND_NETWORK.md](docs/SSE_AND_NETWORK.md#sse-dio-生命周期)。
2. **凭据存储**：所有 token / 密钥 / 用户身份信息存储在 `flutter_secure_storage`，**所有平台**（包括桌面）一律使用 `DesktopSafeStorage` 包装，禁止使用 `SharedPreferences` 存储任何敏感数据。详见 [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md#桌面安全存储)。
3. **i18n 双语同步**：所有用户可见文本必须通过 `AppLocalizations.of(context)!` 获取，禁止写死字符串。新增文本必须**同步**更新 `app_zh.arb` + `app_en.arb`，缺一不可。
4. **登录状态广播**：登录 / 注册 / 注销完成后必须调用 `ref.invalidate(authHasTokenProvider)`。`App` 根 Widget 必须是 `ConsumerStatefulWidget` 以注册 / 注销 `AuthLifecycleObserver`。
5. **客户端工具命名空间统一识别**：SSE `tool_call` 是否本地执行**只**通过 `_isClientExecutedTool(toolName)` 判断（`client__` / `android__` / `desktop__` / `lm_`），禁止在 SSE 循环中散写 `startsWith`。新增命名空间只改这一处。详见 [docs/SSE_AND_NETWORK.md](docs/SSE_AND_NETWORK.md#客户端工具分发与设备控制)。
6. **客户端工具结果回传**：`android__` / `desktop__` / `lm_` 工具**必须等待**本地执行完成并 POST 到 `/api/v1/chat/client-tool-result` 后才返回；不得 fire-and-forget。
7. **设备能力状态上报**：`_streamResponse()` 在每次 SSE 请求前必须读取 `AndroidAccessibilityService.isEnabled()` 与 `DesktopToolExecutor.isSupported`，在请求体中传 `accessibility_connected` 与 `desktop_connected`，让 Python 侧 `prepare_tools` 动态过滤工具可见性。
8. **Token 生命周期**："永不退出"策略：网络错误（超时 / DNS / 无连接）**不**清除 token；只有服务端返回 HTTP 401 / 403 才清除 session。`AuthInterceptor` 透明续签；详见 [docs/SSE_AND_NETWORK.md](docs/SSE_AND_NETWORK.md#token-生命周期与自动登录)。
9. **Marketplace ↔ Skills 双向同步**：从详情页安装 / 卸载用 `syncInstalled` / `syncUninstalled`（不发请求），不要再调 `install` / `uninstall`；卸载 SKILL 类型时必须同时 `ref.invalidate(skillNotifierProvider)`，从 Skills 页删除时必须 `ref.invalidate(marketplaceNotifierProvider)`。详见 [docs/CODING_STANDARDS.md](docs/CODING_STANDARDS.md#marketplace--skills-状态同步)。
10. **每轮流式状态隔离**：`_streamResponse()` 第一条语句必须是 `_cancelledByBackground = false;`。任何新增的 per-stream 布尔标志均应在此处重置，不得依赖外部生命周期回调。`ErrorEvent` handler 在 `return` 之前必须 `cancelToken.cancel('sse_error')` 强制释放后端 thread_id 锁。详见 [docs/SSE_AND_NETWORK.md](docs/SSE_AND_NETWORK.md#sse-errorevent-断连与自动恢复)。
11. **`silent_tool_call` 与 `PlanStepStatus.evaluating`**（与服务端约束 #93 对齐）：
    - **`silent_tool_call` SSE**：`chat_repository.dart` 的两个 SSE 解析循环都必须识别 `silent_tool_call` 并发出 `SilentToolCallEvent(toolName, toolCallId, args)`；`chat_notifier.dart` 的两个 SSE 处理循环对 `SilentToolCallEvent` **必须**仅当 `_isClientExecutedTool(toolName)` 为 true 时调 `_handleClientTool(toolName, args)`，**绝不**调 `_addToolCall`（不渲染工具卡片）。这是框架内部派发链（如 `desktop__save_generated_image` 本地写图），与公开的 `tool_call` 严格区分。
    - **`save_generated_image` 子命令**：`DesktopToolExecutor.executeCommand` 通过 `'save_generated_image' => await saveGeneratedImage(args)` 分支处理；`saveGeneratedImage` 必须使用 `_resolveAndValidatePath(checkSystemDirs:true)` 沙盒 + symlink 解析、扩展名白名单（`.jpg/.jpeg/.png/.webp/.gif`）、20 MB 上限、`<path>.part` 原子重命名（Windows 提前 delete 目标）；返回字段不可以是 `Uri.parse` 重新编码后的字符串，必须是绝对 path（服务端用 `pathname2url` 自行构造 RFC 8089 file:// URL）。
    - **`PlanStepStatus.evaluating`**：服务端为 plan step 在 LLM-as-judge 阶段下发 `status="evaluating"`（见 `docs/SSE_PROTOCOL.md` PlanStep）。Flutter 端把它视为 `running` 的子态——所有 in-progress 谓词（resume 检测、loadConversation 断点检测、`_buildPlanResumePrompt` indexWhere）都必须把 `evaluating` 与 `running`/`pending`/`interrupted` 一并视为"未完成"；`_markPlanInterrupted` / `_normalizeInterruptedPlans` 必须把 `running||evaluating` 都降级为 `interrupted`；UI 渲染 spinner 与 `running` 同形状、标题加 `· 评估中…` 后缀、`fontWeight=w600`。
    - **图片显示**：服务端现在统一返回 `file:///...` URL 给气泡显示与 Word 嵌图（Phase 1，约束 #93 A）。`_LocalFileMarkdownImage` 与 `image_resolver._readLocal` 已支持 `file://`，**禁止**对 https URL 用 `Uri.parse` 重新编码再走 NetworkImage（生产事故 2026-04-27 OSS 预签 URL `%2B`/`%3D` 二次编码导致 403 SignatureDoesNotMatch 的根因）。
    - **Word 导出图片不可达必须返结构化错误**：`document_exporter.dart::exportDocument` 在 `images.length < imageSources.length` 时**不**继续生成丢图的 docx/pdf，而是返回 `{ok:false, error:"image_fetch_failed", data:{failed_urls, resolved_count, total_count, message}}`；Python 端用 `image_fetch_failed` ModelRetry 强制重新生成本地图片后再次导出。
12. **`DesktopToolExecutor._resolveAndValidatePath` 必须做 OS-level symlink 解析**（[lib/core/services/desktop_tool_executor.dart](lib/core/services/desktop_tool_executor.dart)::`_resolveAndValidatePath` + `_resolveSymlinksOrAncestor`）：`p.canonicalize` 仅做**纯文本**的 `..`/`.`/case 归一化，**不**追溯文件系统符号链接。历史漏洞：恶意或意外的符号链接 `~/Desktop/x → /etc/passwd` 通过白名单文本检查，但实际写入到 `/etc/passwd`，绕过 `_systemDirPrefixes` 黑名单。修复：在 `p.canonicalize` 之后调用 `FileSystemEntity.resolveSymbolicLinksSync`；对不存在的叶子节点（典型场景：`writeFile` 写新文件）走 `_resolveSymlinksOrAncestor` 向上查找最深存在祖先并解析其符号链接，再 rejoin 拖尾段并 `p.canonicalize` 二次归一化；I/O 失败（permission denied、broken link、transient）**fail-closed** 返回 `path_outside_sandbox`。系统目录黑名单与 allowed-roots 白名单都必须在**解析后**的路径上检查。所有 `_resolveAndValidatePath` 的调用方（readFile / writeFile / moveFile / saveGeneratedImage / 终端 cwd 等 18 处）已自动覆盖。新增任何接受文件路径的 desktop 工具必须复用 `_resolveAndValidatePath`，**禁止**自行实现路径校验。

13. **SSE `error` 事件 `code` 字段必须双源同步 + content_filter 错误必须跳过自动恢复 + AuthLifecycleObserver 必须 60s 防抖**（与服务端约束 #112 对齐）：
    - **`ErrorEvent.code`**：`chat_repository.dart` 的 `ErrorEvent` 必须含 `final String? code;` 命名参数；两个 SSE 解析循环（`streamResponse` / `resume`）必须 `final code = json['code'] as String?;` 解析后 `ErrorEvent(message, code: code)` 透传——单源会让服务端 schema 静默丢失。Python 端 `app/api/chat.py::_classify_error` 对内容审查触发的上游异常（`DataInspectionFailed` / `inappropriate content` / `content_filter` / `content_policy_violation` / `ResponsibleAIPolicyViolation` / `content management policy`）返回 `code="content_filter"`。
    - **跳过自动恢复**：`chat_notifier.dart` 两处 `ErrorEvent` handler 必须 `case ErrorEvent(:final message, :final code)` destructure 后判断 `code == 'content_filter'` 时**不**调用 `_scheduleAutoResume()`，避免触发 5 次自动重试 / 拉黑节流——内容审查错误是用户输入问题、重试无意义。其他错误（网络 / 502 / 上游 5xx）继续走原自动恢复路径。
    - **AuthLifecycleObserver 60s 防抖**：[lib/core/auth/auth_lifecycle_observer.dart](lib/core/auth/auth_lifecycle_observer.dart) 必须维护 `static const Duration _minRefreshInterval = Duration(seconds: 60);` + `DateTime? _lastRefreshAt`；`_onResumed` 在 `manager.hasToken` 守卫之后做 `now.difference(_lastRefreshAt!) < _minRefreshInterval` 差分检查，60 秒内重复 resume 直接 return。**根因**：iOS / Android 系统权限弹窗（相机 / 相册 / 蓝牙）/ 桌面文件选择器往返都会触发 `AppLifecycleState.resumed`，无防抖时单次操作可炸出 5–10 次 refresh 请求 → 烧光上游 rate-limit + rotating-refresh-token 部署下 mid-flight 失效。**红线**：防抖间隔必须 ≤ access token 寿命的 1/10（默 access 15min ÷ 10 = 90s，60s 留 margin），更长会让真实需要 refresh 的场景错失。

14. **`subagent_progress` SSE 必须双源同步 + `_ToolCallCard` 对长执行工具默认展开 + 5s 自动折叠不可覆盖用户手势**（与服务端约束 #113 对齐）：
    - **双源解析**：`chat_repository.dart` 的两个 SSE 解析循环（`streamResponse` / `resume`）都必须识别 `type == "subagent_progress"` 并发出 `SubagentProgressEvent(toolCallId, phase, tool, preview, iter, elapsedMs, ok?, hits?)`；`chat_notifier.dart` 的两个 SSE 处理 switch（stream + resume handler）都必须 `case SubagentProgressEvent` 调 `_appendSubagentProgress(messageId/assistantId, toolCallId, SubagentProgressItem(...))`。遗漏任一处 = 字段被静默丢弃（与约束 #11 / #13 同源）。
    - **`ToolCallItem.progress` 持久态边界**：`SubagentProgressItem` 列表挂在内存的 `ToolCallItem.progress` 上，**不**进入会话本地持久化（`conversation_repository.dart` 不序列化该字段）；重新加载历史会话时 `progress` 为空数组，与 `ToolCallItem` 其他临时态（如 `args` 流式累积中间态）同处理。`withResult` / `appendArgs` immutable copy 必须保留 `progress` 字段，否则下一条 progress 事件会让先前累积的列表丢失。
    - **`_ToolCallCard` 自动展开 + 自动折叠**：[lib/features/chat/presentation/pages/chat_page.dart](lib/features/chat/presentation/pages/chat_page.dart) `_ToolCallCardState` 维护模块级常量 `_autoExpandWhileRunningTools = {'spawn_research_subagent'}`（未来扩长执行工具沿同模式追加）+ `_autoCollapseAfterResult = Duration(seconds: 5)`；`initState` 仅在该集合命中且 `!hasResult` 时令 `_expanded = true`；`didUpdateWidget` 在 `old.toolCall.hasResult==false && widget.toolCall.hasResult==true && _autoCollapseScheduled==false && _expanded==true` 四件齐备时一次性 schedule auto-collapse，`_autoCollapseScheduled` 哨兵保用户手动重新展开后**不被**框架二次抢占；`onTap` 任何手势必须 `_autoCollapseTimer?.cancel()`，dispose 必须 cancel timer 防 setState-after-dispose。**红线**：① 自动折叠仅一次性、不可循环触发；② 任何用户 tap 立即取消计时器，框架不与用户手势竞争；③ `_autoExpandWhileRunningTools` 扩展须有生产事故证据驱动，禁止"为对称性"扩集合。
    - **进度行渲染**：`_SubagentProgressSection` 按 `iter` 分组（`tool_end` 优先 `tool_start`），未完成行显示 `…` 占位、完成行显示 `${(elapsedMs/1000).toStringAsFixed(1)}s` + 可选 `· hits`；i18n key `chatSubagentProgressTitle` 必须双语同步（约束 #3）。

15. **应用级通知系统是唯一用户提示通道，禁止 `ScaffoldMessenger.showSnackBar` / `SnackBar`**（[lib/core/notifications/](lib/core/notifications/) + [lib/main.dart](lib/main.dart) `MaterialApp.router.builder` 挂载点 + 详细规范见 [docs/CODING_STANDARDS.md](docs/CODING_STANDARDS.md#应用级通知系统顶部-toast)）：所有面向用户的错误 / 警告 / 成功 / 信息提示必须通过 `ref.notify.error(...)` / `.warning(...)` / `.success(...)` / `.info(...)` 公共扩展弹出（无 ref 上下文用 `ProviderScope.containerOf(context).read(appNotifierProvider.notifier).<severity>(...)`），渲染为屏幕顶部居中、最大宽度 560、最多同时 3 张可见的 Material 卡片栈，自动按严重级派生颜色 + 4px accent bar + i18n 文案 + 可选 `NotificationAction` 业务回调按钮 + swipe-to-dismiss + press-to-pause-timer 交互。**红线**：① `lib/` 下除 `lib/core/notifications/` 自身外**禁止**出现 `ScaffoldMessenger.of(...).showSnackBar` 或裸 `SnackBar(...)` 构造；② 所有 toast 文案走 `AppLocalizations` 双语同步（与约束 #3 同源）；③ `NotificationAction.onPressed` 内**禁止**同步再次 `ref.notify` 形成重入；④ 不得通过把 `StatelessWidget` 改写成 `ConsumerWidget` 来"获取" ref，必须用 `ProviderScope.containerOf` 路径；⑤ 默认时长（error 6s / warning 5s / info 4s / success 3s）通过 `_defaultDurations` 集中维护，业务侧禁止散写 `Duration(seconds: X)`——除非天然需要常驻（`Duration.zero`）或带 `NotificationAction` 倒计时（如 SavedNeedsActivation 10s）。详见 [docs/CODING_STANDARDS.md](docs/CODING_STANDARDS.md#应用级通知系统顶部-toast)。

16. **`generated_image` SSE 必须双源同步 + 渲染时按 markdown URL 做 dedup**（与服务端约束 #116 对齐）：服务端 `generate_image` 工具在成功路径（含幂等缓存命中）后**额外**通过 `generated_image` SSE 事件直接下发图片资源给客户端，与 LLM `text_delta` 流并行；目的是消除"远端公网测试环境模型 paraphrase 后丢失 `![alt](url)` markdown 行导致用户看不到图"的生产事故。Flutter 端契约：
    - **解析**：[lib/features/chat/data/chat_repository.dart](lib/features/chat/data/chat_repository.dart) 的两个 SSE 解析循环（`streamResponse` / `resume`）必须识别 `eventType == 'generated_image'` 并发出 `GeneratedImageEvent(imageUrl, prompt, model, aspectRatio, cached)`，`imageUrl` 为空时 `continue` 跳过。
    - **状态合并**：[lib/features/chat/presentation/chat_notifier.dart](lib/features/chat/presentation/chat_notifier.dart) 的两个 SSE 处理 switch（stream + resume handler）都必须 `case GeneratedImageEvent` 调 `_appendGeneratedImage(messageId, event)`，按 `imageUrl` dedup（plan-loop 重入 / HITL resume / 缓存命中可能多次到达，只保留一条）。
    - **持久化**：[lib/features/chat/data/conversation_repository.dart](lib/features/chat/data/conversation_repository.dart) 必须在 `_messageToJson` / `_messageFromJson` 中序列化 `generatedImages`（与 `relatedImages` / `relatedVideos` 同模式）——重新加载会话仍要展示图片，否则原 LLM 没回显的场景再开会话又看不到图。
    - **渲染 + markdown dedup**：[lib/features/chat/presentation/pages/chat_page.dart](lib/features/chat/presentation/pages/chat_page.dart) 的 `_GeneratedImagesGallery` 插入在助手消息文本气泡之后、动作栏之前。渲染前用 `_generatedImageMarkdownUrlRegex`（`!\[[^\]]*\]\(([^)\s]+)`）扫描 `widget.message.content`，过滤掉 `imageUrl` 已出现在 markdown 中的条目——LLM 如实回显 markdown 的 happy path 下不会重复显示，paraphrase / 丢失 markdown 时仍 surface 图片。复用 `MarkdownImage` widget 同时处理 `file://`（本地持久化路径，约束 #11(C)）与 `https://` URL；**禁止**对 https 用 `Uri.parse` 二次编码后再走 `NetworkImage`（约束 #11 同源）。
    - **i18n**：标题 `chatGeneratedImagesTitle` 必须双语同步（约束 #3）。
    - **统一红线**：① 任何新 SSE 事件 schema 必须双源同步——服务端 emitter + Flutter 两个解析循环 + 两个 switch handler，遗漏任一处即字段静默丢弃（与约束 #11 / #13 / #14 同源）；② `generatedImages` 进入持久化（与 `subagent_progress` 仅内存的 `progress` 字段相反），保证重载后仍可展示；③ 任何未来"模型可能不回显但用户必须看到"的工具产物（如 `generate_video`、`generate_chart`）必须复用同一双通道 + dedup 模式，不再依赖 LLM markdown 回显。

17. **设计 token 与响应式判定必须走 `lib/core/{theme,responsive,widgets}/` 的统一基建**（[lib/core/theme/app_spacing.dart](lib/core/theme/app_spacing.dart)::`AppSpacing` / `AppRadius` + [lib/core/responsive/breakpoints.dart](lib/core/responsive/breakpoints.dart)::`ScreenSize` / `screenSizeOf` / `isDesktop`(viewport) / `isDesktopPlatform`(host) / `pagePadding` / `kSidebarWidth` / `kContentMaxWidth` / `kChatContentMaxWidth` / `kChatImageMaxWidth` / `kChatImageMaxHeight` + [lib/core/widgets/app_card.dart](lib/core/widgets/app_card.dart)::`AppCard` + [lib/features/chat/presentation/widgets/markdown_image.dart](lib/features/chat/presentation/widgets/markdown_image.dart)::`MarkdownImage`）：UI 层禁止散写 spacing/radius magic number、禁止散写 `kIsWeb || Platform.isMacOS || Platform.isWindows || Platform.isLinux` 字面组合、禁止散写 `Card(margin: EdgeInsets.symmetric(horizontal: 16, vertical: 4), ...)`。**(A) 双语义断点**：`isDesktop(BuildContext)` 是**视口**判定（≥ 1200dp），用于布局决策（grid 列数、是否显示侧栏）；`isDesktopPlatform`（无参数 getter，含 web）是**宿主平台**判定，用于交互能力 / 视觉 affordance（关闭 splash、悬停目标、Enter 发送、桌面键盘快捷键）；两者语义独立，**禁止互换**。**(B) capability check 中 `!kIsWeb && Platform.is*` 的写法**（如 `clipboard_image_reader.dart` / `desktop_tool_executor.dart` 检查"原生 dart:io 才能跑的 plugin"）允许保留——这是"必须排除 web"的明确意图，与 `isDesktopPlatform` 的"含 web"语义相反。**(C) `AppSpacing` xs/sm/md/lg/xl/xxl = 4/8/12/16/24/32**，`AppRadius` xs/sm/md/pill = 8/12/16/28；新值禁止内联，必须扩 token 表。**(D) `AppCard` 默认 margin 16/4 与历史 `Card(margin: EdgeInsets.symmetric(horizontal: 16, vertical: 4))` 字节对齐**，迁移是无视觉回归的纯收口；`AppCard.flat` 用于 sliver 内部容器已自带 padding 的场景。**(E) 内容列宽双 token + 图片尺寸双 token**：`kContentMaxWidth = 900` 用于**文本密集**的设置 / 市场详情 / API 配置等页面（Material 3 centred body 推荐值，长 prose 易扫读）；`kChatContentMaxWidth = 1100` 用于**聊天主面板**（消息气泡 / 工具卡 / 生成图 / plan 卡 / draft 快照等富内容混排，1920 PC 上可消化原 900 dp 留下的两侧 ~370 dp 浪费）；两者语义不重叠——任何聊天面板新增的居中内容控件（sticky plan bar / 输入栏 / suggestion chips / 未来内联工具卡）必须用 `kChatContentMaxWidth`，禁止再回写裸 `900` 字面量；其他文本页面继续用 `kContentMaxWidth`。`kChatImageMaxWidth = 420` / `kChatImageMaxHeight = 420` 是**所有聊天区图片**（inline markdown、`_GeneratedImagesGallery`、未来工具产出的缩略图）的统一渲染上限——`MarkdownImage` 在 `maxWidth` / `maxHeight` 未传时自动套用，并以 `BoxFit.contain` + `Align(centerLeft)` 保持气泡视觉清爽，用户可 tap 进入 `_FullscreenImagePage` 看原图；多图场景用 `Wrap(spacing: AppSpacing.sm)` 让图片自适应并排而非纵向堆栈。任何新增聊天区图片渲染**必须**复用 `MarkdownImage` 与这两个 token，禁止散写 `BoxConstraints(maxWidth: 360 / 400 / ...)` 等字面量；如需覆盖（如全屏 viewer），可显式传 `double.infinity`。**红线**：① 任何新页面外边距必须 `pagePadding(context)` 或 `AppSpacing.*` 显式拼装；② 任何新平台门控 UI 分支必须 `isDesktopPlatform` 或 `isDesktop(context)` 二选一明确语义；③ 任何新 Card 必须 `AppCard` 或 `AppCard.flat`;④ 新增 spacing/radius/breakpoint/content-max-width/chat-image-size 必须扩对应 token 类，禁止业务侧硬编码字面量；⑤ 调整 `kChatContentMaxWidth` 数值必须同时审视输入栏 / sticky plan bar / 消息列表三个共享同一 token 的接缝是否仍对齐，避免视觉错位；⑥ 调整 `kChatImageMaxWidth/Height` 数值需同时回归 inline markdown 图片、`_GeneratedImagesGallery` 多图布局与 `_FullscreenImagePage`（应不受影响）三处。

18. **Agent Workspace 必须经 `WorkspaceRepository` 单点 CRUD + 路径校验镜像 `DesktopToolExecutor` 系统目录黑名单 + `setWorkspaceRoots` 动态注入白名单 + 绑定持久化到 `Conversation.workspaceId` + 每次 SSE 请求重传**（[lib/features/workspace/domain/workspace.dart](lib/features/workspace/domain/workspace.dart) + [lib/features/workspace/data/workspace_repository.dart](lib/features/workspace/data/workspace_repository.dart) + [lib/features/workspace/presentation/workspace_notifier.dart](lib/features/workspace/presentation/workspace_notifier.dart) + [lib/features/workspace/presentation/workspace_picker_sheet.dart](lib/features/workspace/presentation/workspace_picker_sheet.dart) + [lib/core/services/desktop_tool_executor.dart](lib/core/services/desktop_tool_executor.dart)::`setWorkspaceRoots` / `debugCurrentAllowedRoots` + [lib/features/chat/presentation/chat_notifier.dart](lib/features/chat/presentation/chat_notifier.dart)::`bindWorkspaceToConversation` + [lib/features/chat/data/chat_repository.dart](lib/features/chat/data/chat_repository.dart)::`streamChat(workspace=)` + [lib/features/chat/data/conversation_repository.dart](lib/features/chat/data/conversation_repository.dart)::`Conversation.workspaceId`）：与服务端约束 #47 配合形成完整闭环。Workspace 是用户在客户端创建的「项目级偏好集合」，必须以**结构化、本地持久化、跨会话可恢复**的方式管理。**(A) 单点 CRUD**：`WorkspaceRepository(FlutterSecureStorage)` 走 `DesktopSafeStorage`（与约束 #2 同源）持久化，键名 `workspace:_index` / `workspace:<id>` / `workspace:_last_used`；`create` / `update` / `delete` / `listAll` / `getById` / `setLastUsedId` / `touchLastUsed` 全收口在该类，UI 层禁止直接读写底层 storage。**(B) 校验**：`_validateName`（≤ 64 字符，trim 后非空，dedup）/ `_validatePath`（≤ 512 字符，无 NUL，`_isInsideSystemDir` 黑名单）/ `_validateRootPaths`（≤ 8 条，dedup，每条走 `_validatePath`）/ `_validateNotes`（≤ 4096 字符）；违反抛 `WorkspaceValidationError(code, message)` + `WorkspaceValidationCode` enum（`emptyName` / `nameTooLong` / `duplicateName` / `invalidPath` / `systemPathBlocked` / `tooManyRoots` / `duplicateRoot` / `notFound`），UI 通过 `ref.notify.error(e.message)`（约束 #15）surface 给用户。**(C) 系统目录黑名单镜像 `DesktopToolExecutor`**：`_isInsideSystemDir` 的硬编码列表（macOS/Linux: `/etc` `/usr` `/sbin` `/bin` `/var` `/private` `/Library` `/System`；Windows: `C:\Windows` `C:\Program Files*` `C:\ProgramData` 等）必须**逐字镜像** `DesktopToolExecutor._systemDirPrefixes`（约束 #12 红线）；任何 OS 沙盒边界更新必须**同步**两处。Defence-in-depth：即便用户绕过 UI 直接写 storage，per-call `DesktopToolExecutor._resolveAndValidatePath` 仍会拒绝。**(D) `setWorkspaceRoots` 动态白名单**：`DesktopToolExecutor.setWorkspaceRoots(List<String>)` 接收 workspace 的 `rootPaths`，做 HOME 展开 + `p.canonicalize` + dedup 后**追加**到 `_allowedRoots` getter 的 union；空列表清空 workspace 贡献。**绝不**修改 `_systemDirPrefixes` 黑名单（per-call `_resolveAndValidatePath` 是终极守门）。`@visibleForTesting List<String> debugCurrentAllowedRoots()` 用于单元测试断言。**(E) 绑定持久化**：`Conversation.workspaceId: String?` 字段（可空，旧会话向后兼容）。`bindWorkspaceToConversation(String? workspaceId)` 在 chat_notifier 处理：(a) 通过 `WorkspaceNotifier.setActive(id)` 更新内存活跃 ID + 推 `DesktopToolExecutor.setWorkspaceRoots(ws.rootPaths)`；(b) 把 `workspaceId` 写入当前 conversation 持久化（`convRepo.save(conversation.copyWith(workspaceId: id))`）；(c) 更新 `ChatState.activeWorkspaceId`。`loadConversation` 反向恢复——读 `conversation.workspaceId` → 从 `WorkspaceRepository` 查找 → 推 `setWorkspaceRoots`，让用户切换会话时自动恢复对应 workspace 的桌面工具沙盒。**(F) 每次 SSE 请求重传**：`chat_repository.streamChat(workspace: Map<String, dynamic>?)` 接收当前活跃 workspace 的 `toRequestPayload()` 序列化结果（与服务端 `validate_workspace_payload` allow-list 对齐），`_streamResponse` 在每次请求前从 `workspaceNotifierProvider` 解析活跃 workspace 并构造 payload；服务端不依赖 checkpoint 持久化 workspace（约束 #47-D 单向流），客户端**必须**每次重传。**统一红线**：① workspace CRUD **只能**经 `WorkspaceRepository`，UI 直接读写 storage 是事故；② `_isInsideSystemDir` 列表必须与 `DesktopToolExecutor._systemDirPrefixes` 字节同步——任何一方更新必须同步另一方；③ `setWorkspaceRoots` 只动白名单，**永不**触碰黑名单——per-call 沙盒（`_resolveAndValidatePath`）才是终极守门；④ `bindWorkspaceToConversation` 必须同时更新内存状态 + 持久化 + 桌面工具白名单三件套，遗漏任一即出现"切会话桌面沙盒不变"或"重启丢失绑定"事故；⑤ 任何新增 workspace 字段必须先扩 `Workspace` freezed 模型 + `WorkspaceX.toRequestPayload()` allow-list + 服务端 `validate_workspace_payload` allow-list 三处同步；⑥ Workspace UI 文案走 `AppLocalizations`（与约束 #3 同源），workspace 错误 / 切换提示走 `ref.notify.*`（与约束 #15 同源），禁止 `ScaffoldMessenger.showSnackBar`。详见 [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md#workspace-模块) + [docs/CODING_STANDARDS.md](docs/CODING_STANDARDS.md#agent-workspace-状态传播与路径校验)。

19. **In-flight user supplement 必须经独立 REST + 三 SSE 事件双源同步 + 用户气泡 supplement 元数据持久化 + 输入栏流式期间复用 + 默认 steer 长按选 enqueue**（与服务端约束 #49 对齐；[lib/features/chat/data/supplement_repository.dart](lib/features/chat/data/supplement_repository.dart) + [lib/features/chat/data/chat_repository.dart](lib/features/chat/data/chat_repository.dart)::`SupplementAcknowledgedEvent` / `SupplementFollowupQueuedEvent` / `SupplementRejectedEvent` + [lib/features/chat/presentation/chat_notifier.dart](lib/features/chat/presentation/chat_notifier.dart)::`sendSupplement` / `renderSupplementBubble` / `_markSupplementAcknowledged` / `_handleSupplementFollowup` / `_surfaceSupplementRejected` + [lib/features/chat/domain/chat_message.dart](lib/features/chat/domain/chat_message.dart)::`isSupplement` / `supplementId` / `supplementMode` / `supplementAcknowledged` / `supplementAutoSent` + [lib/features/chat/data/conversation_repository.dart](lib/features/chat/data/conversation_repository.dart) `_messageToJson` / `_messageFromJson` 五字段持久化 + [lib/features/chat/presentation/pages/chat_page.dart](lib/features/chat/presentation/pages/chat_page.dart)::`_sendSupplement` / `_InputBar.onSendSupplement` / `_SupplementButton` / `_SupplementChip` + 10 i18n keys 同步 `app_zh.arb` / `app_en.arb`）：服务端 `[USER_SUPPLEMENT]` 注入机制要求客户端在 Agent 串流期间额外提供"补充"通道，让用户在不打断当前 turn 的前提下追加上下文（典型场景：模型刚开始执行 plan，用户突然想到一句关键约束）。**(A) 三 SSE 事件双源同步**：`chat_repository.dart` 的两个 SSE 解析循环（`streamResponse` / `resume`）都必须识别 `eventType ∈ {supplement_acknowledged, supplement_followup_queued, supplement_rejected}` 并发出对应 sealed-class 事件；`chat_notifier.dart` 的两个 SSE 处理 switch 必须 `case` 三个事件类型——遗漏任一处即字段被静默丢弃（与约束 #11 / #13 / #14 / #16 同源 dual-source rule）。**(B) ChatMessage supplement 元数据 5 字段必须**进**持久化**：`isSupplement` / `supplementId` / `supplementMode` / `supplementAcknowledged` / `supplementAutoSent` 全部走 `_messageToJson` / `_messageFromJson` 序列化，与 `generatedImages`（约束 #16）同处理——重新加载会话仍要展示"已采纳"chip，否则用户看不出哪些气泡是补充。`subagent_progress` 的 `progress` 字段则反向（仅内存，不持久化）。**(C) 输入栏行为**：`_InputBar.onSendSupplement` 回调在 `widget.isSending && _hasText && !widget.isDisabled` 三件齐备时启用——`_buildRightButton` 在原"streaming → stop"分支前插入"streaming + has text → 补充按钮"分支；`_SupplementButton` 是带 `↩` 图标的 1.5px outlined primary-tint 圆形按钮（与默认填充 `_SendButton` / 红色 `_StopButton` 视觉区分），单击 = `steer` 模式（默认），长按弹 PopupMenu 选 `steer` / `enqueue`；hint text 在 streaming 期间从 `chatInputHint` 切到 `composerHintSupplement`；`onSubmitted`（Enter）在 streaming + has text 时也走 supplement steer 路径。**(D) `_sendSupplement(mode)` 处理 4 种 SupplementResult**：`SupplementQueued` → 调 `notifier.renderSupplementBubble(text, supplementId, mode)` 立即展示乐观气泡 + `ref.notify.info` 提示注入/排队成功；`SupplementInactive`（race：流刚结束）→ 把文本回填输入栏后透明降级走 `_sendMessage()` 起新 turn；`SupplementRejected(reason)` → 文本回填 + 按 `reason` 字面值映射 `supplementRejectedQueueFull` / `supplementRejectedRateLimited` / `supplementRejectedTextTooLong` warning；`SupplementNetworkError` → 文本回填 + `ref.notify.error`。**(E) Followup 自动续发**：`_handleSupplementFollowup(supplementId, text)` 把原 `mode='enqueue'` 气泡标记 `supplementAutoSent: true`（chip 从"补充"演进为"自动续发"），通过 `_pendingSupplementFollowupId` single-shot 标志透传给下一次 `sendMessage` 创建的新 user bubble，让 fresh turn 的气泡也带 `supplementAutoSent: true` 形成视觉连续。**(F) 用户气泡三 chip 渲染**：`_UserMessageSurface` 在原 `_copied` 块之后渲染 `Wrap` 容器，按三个独立布尔 (`isSupplement` / `supplementAcknowledged` / `supplementAutoSent`) 各自亮起一个 `_SupplementChip`，文案分别 `supplementBubbleBadge` / `supplementBubbleAcknowledged` / `supplementBubbleAutoSent`。**红线**：① 三个 SSE 事件 schema 必须**双源同步**——遗漏任一处即特性失效（与所有现存 dual-source 约束同源）；② supplement 元数据 5 字段进持久化（区别于 `progress` 临时态），保 reload 后 chip 一致性；③ 流式期间**禁止**禁用 TextField（`enabled` 仅看 `isDisabled` 不看 `isSending`），否则用户根本无法输入补充；④ 默认必须 `steer` 模式 + 长按选 `enqueue`——反过来即破坏"用户突然想到一句"的核心 UX；⑤ `SupplementInactive` 必须透明降级到 `_sendMessage`，绝不静默丢弃用户文字；⑥ `_pendingSupplementFollowupId` single-shot 标志 consumed 后必须立刻清零，避免下一次正常 `sendMessage` 误标 `supplementAutoSent`；⑦ 10 个 i18n key 必须双语同步（约束 #3）；⑧ supplement 错误 / 成功提示走 `ref.notify.*`（约束 #15），禁止 `ScaffoldMessenger.showSnackBar`。详见 [docs/SSE_AND_NETWORK.md](docs/SSE_AND_NETWORK.md)「In-flight Supplement Request」节 + [docs/CODING_STANDARDS.md](docs/CODING_STANDARDS.md)「In-flight Supplement UX」节。

---

## 嵌套 AGENTS.md 规范

本项目遵循 [agents.md](https://agents.md/) 开放格式：
- **文件名固定为 `AGENTS.md`**，禁止使用其他名称
- 文件放置在对应目录下，Agent 会自动按目录树向上查找最近的 `AGENTS.md`
- 嵌套 `AGENTS.md` 只写该层级的**补充规范**，不重复父级已有内容
- 内容使用**中文**，与项目主文档语言一致

---

## 如何保持本文件更新

发生以下变更时，必须同步更新本文件及对应 `docs/` 文档：

- 新增 SSE 事件类型或修改 SSE Schema → 更新 `docs/SSE_AND_NETWORK.md`
- 新增 feature 模块或改变目录结构 → 更新 `docs/ARCHITECTURE.md`
- 新增编码规范或设计模式 → 更新 `docs/CODING_STANDARDS.md`
- 技术栈引入新依赖 → 更新 `docs/ARCHITECTURE.md`
- 新增"核心约束"级别的不可妥协红线 → 在本文件"核心约束"列表中追加并附 docs 链接

---

## Git 提交规范

英文，祈使语气：

```
add chat message streaming via websocket
fix token refresh loop on 401 response
refactor chat feature to use Riverpod notifier
```
