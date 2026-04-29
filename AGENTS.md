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
