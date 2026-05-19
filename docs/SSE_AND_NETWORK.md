# SSE 协议与网络层

## SSE 事件类型全表

聊天流 `POST /api/v1/chat/stream` 返回 SSE，每条 `data:` 为一行 JSON。

Flutter 端所有 JSON 事件必须先经过 `chat_repository.dart::parseChatStreamEvent(...)` 单点解析，再由 `_startStreaming` / `_startResume` 两条消费循环发送到 `ChatNotifier`。新增 SSE 事件时禁止在两个循环内复制 `if/else` 解析分支；应扩展单点 parser、补 parser 单测，并同步检查 `chat_notifier.dart` 的 stream / resume 两个 handler 是否都处理该事件。

| 事件类型 | 结构 | 说明 |
|---|---|---|
| `text` | `{"type":"text","content":"<delta>"}` | LLM 文本增量 |
| `tool_call_start` | `{"type":"tool_call_start","tool_name":"...","tool_call_id":"..."}` | 模型开始生成工具参数（UI 创建工具卡+旋转指示器） |
| `tool_call_delta` | `{"type":"tool_call_delta","tool_call_id":"...","args_delta":"..."}` | 工具参数增量文本（展开卡片可实时查看） |
| `tool_call` | `{"type":"tool_call","tool_name":"...","tool_call_id":"...","args":"..."}` | 工具调用完整参数（执行前） |
| `tool_result` | `{"type":"tool_result","tool_call_id":"...","result":"..."}` | 工具返回结果 |
| `subagent_progress` | `{"type":"subagent_progress","tool_call_id":"<parent spawn_research_subagent id>","phase":"tool_start"\|"tool_end","tool":"web_search"\|"fetch_url","preview":"<≤240 char preview>","iter":1,"elapsed_ms":1234,"ok":true,"hits":5}` | 子 Agent 内部工具调用实时进度（约束 #113）。`tool_call_id` 指向**父级** `spawn_research_subagent` 卡片；`phase=tool_start` 立即下发，`phase=tool_end` 携带 `ok` / `hits`（仅 web_search）。Flutter 解析为 `SubagentProgressEvent` → `_appendSubagentProgress` → `ToolCallItem.progress`；`_ToolCallCard` 对 `spawn_research_subagent` 默认展开、按 `iter` 分组渲染进度行、`hasResult` 后 5s 自动折叠 |
| `citations` | `{"type":"citations","tool_call_id":"...","sources":[{"title":"...","url":"...","snippet":"..."}]}` | web_search 结果引用；Flutter 在消息底部渲染可折叠"参考来源"面板 |
| `usage` | `{"type":"usage","total_tokens":123,"request_tokens":100,"response_tokens":23,"context_window":128000}` | token 用量；`context_window` 为 null 时表示未知 |
| `warning` | `{"type":"warning","message":"..."}` | 非致命警告（附件被剥离、上下文使用率>85%、plan 步骤被 Evaluator 拒绝后重试）；Flutter 通过应用级通知 / warning 状态展示 |
| `error` | `{"type":"error","message":"..."}` | 服务端错误；Flutter 收到后关闭流 |
| `skill_activated` | `{"type":"skill_activated","skill_name":"..."}` | Agent Skill Tier 2 激活通知；客户端在消息气泡底部渲染技能名 Chip 徽章 |
| `plan_update` | `{"type":"plan_update","steps":[...]}` | 多步计划状态快照（`List<PlanStep>` 全量替换）；步骤状态可从 `running` 退回 `pending`（Python Evaluator 拒绝后自动重排队，客户端透明处理）；当 `status="failed"` 时携带 `failure_reason: String?` 诊断字段（约束 #83 D），UI 可在失败步骤旁渲染|
| `workflow_step` | `{"type":"workflow_step","step":"memory_retrieval"\|"model_call","status":"started"\|"completed","duration_ms":860,"cached":false,"items":[{"type":"profile","mem_key":"name","value_preview":"Alice","source":"vector"}]}` | 服务端准备阶段进度指示；`memory_retrieval` = 记忆检索耗时，`model_call` = 首字响应延迟（从发送请求到模型输出第一个 token 的 TTFT）。Flutter 在模型文本到达前渲染 `_WorkflowStepsIndicator` 紧凑进度行；流结束后 `ChatMessage.totalDurationMs`（客户端 Stopwatch 测量）追加"总耗时"行。**`items` 字段（可选）**：仅 `memory_retrieval:completed` 在命中检索时附带的 sanitised 摘要数组，每条 `{type, mem_key, value_preview, source}`，由 Flutter 解析为 `RetrievedMemoryItem` 列表挂在 `WorkflowStep.items`，UI 在该步骤行附 dotted-underline + info icon 提示用户点击，弹出 `_RetrievedMemoriesSheet` bottom sheet 按 `type` 分组展示。空数组或字段缺省即不显示明细入口（向后兼容） |
| `auto_approved` | `{"type":"auto_approved","tool_name":"...","decision":"APPROVED"\|"DENIED","source":"rule"\|"llm","reasoning":"...","mode":"manual"\|"conservative"\|"permissive","confidence":0.92,"risk_level":"low","description":"...","ts":1714000000.0}` | 自动审批级联（约束 #86）作出 `APPROVED`/`DENIED` 终态判定；总在对应 `tool_call` **之前**到达，DEFER 不发本事件而走原 `interrupt`；客户端解析为 `AutoApprovedEvent`，过渡期通过 `WarnEvent` 通道 surface（Phase 4 切到工具卡片上方独立 chip） |
| `interrupt` | `{"type":"interrupt","interrupt_type":"tool_authorization"\|"clarification","..."}` | Agent 暂停等待用户输入；见 HITL 小节 |
| `[DONE]` | 纯文本结束符 | 流结束 |

### `interrupt` 事件结构

```json
// interrupt_type = tool_authorization
{"type":"interrupt","interrupt_type":"tool_authorization","tool_name":"...","risk_level":"high"|"medium"|"low","description":"..."}

// interrupt_type = clarification
{"type":"interrupt","interrupt_type":"clarification","questions":[{"id":"...","type":"single_select"|"multi_select"|"text"|"confirm","label":"...","options":["..."]}]}
```

## Dio 网络层

- 所有标准 HTTP 请求通过 `core/di/dio_client.dart` 中的 `dioProvider` 获取实例（`baseUrl = AppConstants.serviceBaseUrl`，端口 8080）
- **`ErrorInterceptor`** 将 HTTP 状态码统一转换为可读错误消息；**必须先于 `AuthInterceptor` 注册**（`onError` 逆序执行）
- **`AuthInterceptor`** 从 SecureStorage 读取 access token 注入 `Authorization` header；**必须后于 `ErrorInterceptor` 注册**
- SSE 流式请求使用独立 `Dio` 实例（`baseUrl = AppConstants.agentBaseUrl`，端口 8001），`ResponseType.stream`，不走 `dioProvider`
- **`agentDioProvider`** 定义在 `core/di/dio_client.dart`，以 `agentBaseUrl` 为 base，挂载同套拦截器，供调用 Python `/api/v1/models/list` 接口使用

**禁止**在 Widget / Notifier 中直接调用 HTTP；**禁止**在 Repository 之外实例化 `Dio`。

## JWT 自动续签（AuthInterceptor）

业务代码无需感知 token 过期，`AuthInterceptor` 透明处理：

1. 服务端返回 401 → `AuthInterceptor.onError` 介入
2. 读取 refresh token；存在时调用 `/api/v1/auth/refresh` 换取新 token 对
3. 新 token 写入 `flutter_secure_storage`，以新 token **重试原始请求**
4. refresh token 失效 → 清除所有本地 token（`accessToken`/`refreshToken`/`username`/`email`），调用 `onTokensCleared`
5. `onTokensCleared` 在 `main.dart` 通过 `onTokensClearedHook` 全局变量注册，调用 `ref.invalidate(authHasTokenProvider)`

> 续签流程使用独立的无拦截器 `Dio` 实例，避免循环触发。
> `onTokensClearedHook` 绕开 `dioProvider → authRepositoryProvider → authHasTokenProvider → dioProvider` 循环依赖。

## `client__` 工具拦截

`ToolCallEvent` 中 `toolName.startsWith('client__')` 时，`ChatNotifier._handleClientTool()` 在渲染卡片的同时同步触发原生操作：

- **`client__launch_url`**：Flutter 按平台选 `ios_url`/`android_url`，调用 `canLaunchUrl → launchUrl(externalApplication)`；主 URL 失败时降级到 `fallback_url`
- 覆盖所有 URL Scheme 场景（App 唤起、`tel:`、`sms:`、`https://`）
- **新增基于 URL 的 App 支持无需修改 Flutter 代码**，只需在 Python Skill 中构造对应 URL
- 若需新增真正的设备能力（拍照、剪贴板等），才需要：① 在 `_handleClientTool` 添加新分支；② 在 `AndroidManifest <queries>` 和 `Info.plist LSApplicationQueriesSchemes` 添加对应 URI Scheme

## `android__` 工具（双向 Android 控制）

`ToolCallEvent` 中 `toolName.startsWith('android__')` 时，`ChatNotifier._handleClientTool()` 调用 `_handleAndroidTool()`，**异步执行并回传结果**：

```
SSE tool_call (android__xxx)
  → Flutter _handleAndroidTool()
    → AndroidAccessibilityService.executeCommand()   # MethodChannel → Kotlin
    → ClientResultRepository.submitClientToolResult() # POST /client-tool-result
      → Python resolve_client_result()               # Future.set_result()
        → android__ 工具函数恢复，返回结果给 LLM
```

与 `client__` 的核心区别：
- `client__`：fire-and-forget，LLM 不等结果
- `android__`：Python 工具函数**挂起**等待（最长 30s），LLM **看到实际执行结果**后再决定下一步

### POST /api/v1/chat/client-tool-result

```json
{
  "thread_id": "<uuid>",
  "result": {
    "ok": true,
    "data": "<base64 JPEG 或文字树或 null>",
    "error": null
  }
}
```

响应：
- `{"ok": true}` — 成功解析，Python 工具恢复
- `404` — 该 thread_id 无等待中的工具（Agent 已超时或会话已结束，非致命）

### 无障碍服务状态

- Settings 页（Android-only）展示服务启用状态，`_AndroidAgentControlTile` widget
- 每次从系统设置返回时自动刷新状态（`WidgetsBindingObserver.didChangeAppLifecycleState`）
- 服务关闭时 Flutter 仍会 POST `{"ok": false, "error": "accessibility_not_enabled"}`，LLM 收到 `ModelRetry` 后可告知用户开启服务

## Human-in-the-Loop（HITL）

1. 收到 `InterruptEvent` → `ChatNotifier` 转化为 `InterruptData`，存入 `ChatState.pendingInterrupt`
2. 聊天页在消息列表末尾内联渲染 `ToolAuthCard`（`interrupt_type=tool_authorization`）或 `ClarificationForm`（`interrupt_type=clarification`）
3. 输入框在中断/发送/恢复期间禁用（`isInputBlocked` getter）
4. 用户响应后调用 `respondToInterrupt(response)` → `ChatRepository.resumeChat(threadId, response)` → 返回新 SSE 流
5. 新 SSE 流可能包含新的 `InterruptEvent`（连续中断）

## thread_id 与 resumeChat

- `ChatState.activeConversationId`（UUID v4）就是 LangGraph `thread_id`
- 新对话在 `_submitUserTurn` 内生成并固化；返回对话从持久化 ID 加载
- 每次请求携带相同 UUID，LangGraph 可恢复中断状态
- 移动端被系统回收后，重新进入同一会话，`resumePendingPlan()` 发送隐藏的 `"[PLAN_RESUME]"` 消息并继续使用相同 `thread_id` 恢复未完成多步计划
- `ChatRepository.resumeChat(threadId, response, ...)` → `POST AppConstants.chatResumePath`，返回相同类型的 SSE 流。Resume 请求必须与 stream 请求一样携带 `accessibility_connected`、`desktop_connected`、`target_device_id`、`workspace` 与 `execution_environment`，否则 HITL 授权后 Python checkpoint 会继续使用旧平台 / 旧远程 PC 事实。

## 会话档案同步

登录用户的本地会话在 `_persistCurrentConversation()` 保存到 SharedPreferences 后，会通过 `ConversationSyncRepository` 异步同步到 Java `/api/v1/conversations/sync`。本地 SharedPreferences 仍是 UI/offline cache；服务端 `conversations` / `conversation_messages` 是跨设备、跨会话检索档案层，供 Python `session_search` 查询“之前那次会话/我让你画过的提示词是什么”等历史记录。

同步 payload 包含普通消息正文、`generatedImages` 的 `prompt/image_url/model/aspect_ratio/cached`、工具调用/结果摘要、顶层 `citations` / `usageMetadata` / `planMetadata`，以及 `metadata` 中 supplement 5 字段。`metadata` 只允许 supplement 状态，禁止携带 citations、usage、plan、activatedSkills、duration 等非 allow-list 字段。工具结果只传 bounded summary，不上传完整 payload、文件全文或凭据。匿名用户不上传；启动时登录用户会 best-effort 补同步已有本地会话，失败不影响 UI。删除本地会话时同步调用 `/api/v1/conversations/delete` 软删除服务端档案。

## 匿名聊天

无 token 时不携带 `Authorization` header，Python 侧以 `user_id="anonymous"` 处理，不经过 Java 验证。

---

## SSE 流细则与异常处理

### SSE Dio 生命周期

`_startStreaming` 与 `_startResume` 内部为每次请求**独立创建** `Dio` 实例，必须在 `finally` 块中调用 `dio.close(force: true)` 释放连接，防止套接字泄漏。禁止在 SSE 流外部共享或复用该 `Dio` 实例。

### SSE 字节流 UTF-8 解码

消费 `ResponseBody.stream`（`Stream<Uint8List>`）时**必须**使用 `stream.transform(utf8.decoder)` 而非 `utf8.decode(chunk)`。Dart 的 `Utf8Decoder` StreamTransformer 会跨 chunk 缓冲未完成的多字节序列（中文 3 字节、emoji 4 字节），TCP 分包切断字符时不抛异常。直接调用 `utf8.decode(chunk)` 在任何多字节字符被 TCP 分包切断时均会抛出 `FormatException: Unfinished UTF-8 octet sequence`，且该问题与设备 TCP 缓冲区大小、网络状况（5G vs WiFi）及响应长度强相关，表现为间歇性复现。

### SSE 缓冲区溢出保护

`_startStreaming` / `_startResume` / `DesktopWorkerService` 的 SSE 消费循环中，`buffer.write(chunk)` 之后须检查 `buffer.length > 1_000_000`——超限时立即调用 `controller.addError(StateError('SSE buffer overflow'))` 触发断线重连，防止恶意或异常 SSE 流导致内存溢出崩溃。`_startResume` 中的 401 retry 路径与 `_startStreaming` 一致，均通过 `shouldCloseOnFinally = false` 标志阻止 `finally` 块在 retry 调用期间提前关闭 StreamController。

### CancelToken 并发安全

`chat_notifier.dart` 中取消令牌必须先存入局部变量（`final cancelToken = CancelToken(); _cancelToken = cancelToken;`），请求对象接收局部变量的引用，`finally` 块中以 `identical(_cancelToken, cancelToken)` 判断后才将 `_cancelToken` 置 `null`，防止并发请求之间互相清空对方的令牌。

### `_cancelledByBackground` 每轮重置

`_streamResponse()` 的**第一条语句**必须是 `_cancelledByBackground = false;`。该标志由 `didChangeAppLifecycleState(paused)` 置 `true`，正常由 `resumed` 回调清除；但在 App 快速恢复前台或 resumed 回调尚未触发时用户重新发消息，标志仍为 `true`，导致本轮真实的网络错误被误认为后台取消而静默吞噬（不展示错误提示）。每轮流式请求开始时主动重置可防止跨 turn 状态污染。如将来新增其他 per-stream 布尔标志，均应在 `_streamResponse()` 开头重置，而非依赖外部生命周期回调。

### SSE ErrorEvent 断连与自动恢复

`_streamResponse` 和 `respondToInterrupt` 中的 `ErrorEvent` handler 在 `return` 之前**必须**执行 `cancelToken.cancel('sse_error')`，强制关闭底层 Dio 连接。

**问题根因**：Notifier 收到 SSE `error` 事件后 `return` 退出流循环，但 Repository 的 `_startStreaming` 仍然在 drain SSE buffer（设计上 error 后继续读取直到 `[DONE]`），后端 `stream_from_graph` 的 `_active_thread_ids` 锁未释放，用户点击"继续执行"被拒绝（"该对话当前正在执行中"）。

**Cancel 触发链**：`cancelToken.cancel()` → Dio 抛 `DioException.cancel` → repository `_startStreaming` 的 `on DioException` 捕获 → `CancelToken.isCancel(e)` 静默 return → finally（controller.close, dio.close）→ TCP 连接关闭 → 后端 Starlette 检测 disconnect → `aclosing.__aexit__` → `stream_from_graph` finally 释放 thread_id 锁 → 用户可安全 resume。

**自动恢复机制**：`_scheduleAutoResume()` 在 ErrorEvent 中断 plan 步骤后启动 `Timer(_autoResumeCooldown=3s, resumePendingPlan)`，最多 `_maxAutoResumeAttempts=2` 次连续自动重试。3 秒冷却覆盖后端 thread lock 释放 + checkpoint 写入的最坏延迟。`_autoResumeAttempts` 在正常流完成或用户新消息时重置为 0。`hasResumablePlan` getter 增加冷却期检查：距上次 error < 3s 时返回 false，防止在 thread lock 未释放前发起 resume。`resumePendingPlan()` 增加 `_cancelToken != null` 前置检查：上一个流的 token 未清理说明连接可能仍在 drain，跳过本次 resume。

### Token 生命周期与自动登录

`TokenRefreshManager` 实现"永不退出"策略——

1. access token 临期（距过期 < 2 分钟）时 `getAccessToken()` 触发后台无阻塞 proactive refresh
2. 401 响应由 `AuthInterceptor` 拦截，调用 `refreshToken()` 后重试原请求
3. **网络错误（超时/DNS/无连接）不清除 token**，只有服务端返回 HTTP 401/403 才清除 session 并退出登录
4. App 恢复前台时 `AuthLifecycleObserver`（`lib/core/auth/auth_lifecycle_observer.dart`）主动刷新 token，避免第一个请求必然失败
5. 修改密码服务端 `revokeAllByUserId()`，客户端在下次请求时收到 401 → refresh 失败 → 正常退出

`App` 根 Widget 必须是 `ConsumerStatefulWidget` 以注册/注销 `AuthLifecycleObserver`。

---

## 客户端工具分发与设备控制

### 工具命名空间识别

SSE 流收到 `tool_call` 事件时，由 `_isClientExecutedTool(toolName)` 判断是否需要本地执行（目前识别 `client__`、`android__`、`desktop__`、`lm_` 四个命名空间）。**新增客户端工具命名空间只需修改 `_isClientExecutedTool` 一处**，不得在 SSE 循环中直接散写 `startsWith` 判断。`android__` 工具经 `_handleAndroidTool()` 异步执行 AccessibilityService 命令后 POST `/api/v1/chat/client-tool-result`；`desktop__` 工具经 `_handleDesktopTool()` 异步执行 `DesktopToolExecutor.executeCommand()` 后 POST 同一端点；**不能** fire-and-forget（必须等待本地执行完成后再回传）。

`desktop__check_environment` 对应 `DesktopToolExecutor.executeCommand('check_environment', args)`：只检查 Python active Skill contract 声明过的 env 名称在桌面 app 进程环境里是否存在，结果仅含 `name` / `present` / `source=desktop_process_env`，禁止返回值、长度、hash、前缀或任何可派生 secret 的信息。

`desktop__http_request` 对应 `DesktopToolExecutor.executeCommand('http_request', args)`：执行授权后的桌面网络 HTTP 查询，支持 `GET` 与查询型 `POST`（如 Elasticsearch `_search`、Graylog `/search/messages`、GraphQL），用于 Python 已经完成授权判断后的内网/配置中心读取；客户端仍必须执行 GET/POST-only、`http(s)`-only、敏感 header 拒绝、文本/JSON/XML/YAML/Form 响应、响应大小、重定向上限等防护。Python 可传 `url_from_env` 与 `auth_from_env` 让 Flutter 本地读取 env 并注入 URL/Auth，secret 值不得回传给 Python 或模型；客户端必须在初始 URL 和每次重定向后校验 `allowed_hosts`。响应超过 `max_response_bytes` 时必须成功返回已读前缀并设置 `truncated=true`，不得硬拒绝；body 读取一旦开始只能由当前 `HttpClientResponse` 订阅消费，禁止在同一响应上再次调用 `drain()` 或附加第二个监听器。该命令的结果同其他 desktop 工具一样 POST 回 `/client-tool-result`，不得在客户端自行解释业务含义。

`desktop__install_skill_directory` 对应 `DesktopToolExecutor.executeCommand('install_skill_directory', args)`（兼容别名 `package_skill_directory`）：只读取经过 `_resolveAndValidatePath` realpath + workspace/root allow-list 校验的本地目录，要求目录下存在 `SKILL.md`，递归打包 UTF-8 文本文件，跳过 symlink、二进制、依赖/build 目录和超限文件，返回 `{root_path, skill_markdown, files, skipped, total_files, total_chars}` 给 Python；客户端不写 Java、不解释 frontmatter、不保存完整包到本地 conversation cache。

`desktop__run_skill_script` 对应 `DesktopToolExecutor.executeCommand('run_skill_script', args)`，但普通 SSE `tool_call` 会由 Python 抑制：Python 先从 Java/builtin Skill store 解析 `files` bundle，再通过 `silent_tool_call` 或 PC worker request 下发给客户端。Flutter 只 materialize 已解析 bundle 到临时目录，设置 `CLAUDE_SKILL_DIR` / `SKILL_DIR`，用 `Process.run(exe, [scriptPath, ...args])` 无 shell 执行并在 finally 删除目录。移动端本机不执行脚本；只有连接 PC worker 时才经同一 executor 路径执行。

### Accessibility 状态上报

`_streamResponse()` 在每次发起 `/api/v1/chat/stream` 请求前调用 `AndroidAccessibilityService.isEnabled()` 获取连接状态，通过请求体字段 `accessibility_connected: bool` 发送给 Python。Python 侧 `prepare_tools` 回调据此动态移除 `android__*` 工具，模型不会看到不可用的工具。`desktop_connected: bool` 同理由 `DesktopToolExecutor.isSupported` 检测。`respondToInterrupt()` 也必须重新采集这两个值并透传到 `/api/v1/chat/resume`，不能复用上一次 stream 的旧快照。

### Execution Environment 上报

每次 `streamChat` 与 `resumeChat` 都必须通过 `lib/core/services/execution_environment.dart::buildExecutionEnvironmentPayload(...)` 构造 `execution_environment` 请求体。该 payload 区分两层事实：

- `client.platform`：聊天界面所在平台（Android / iOS / macOS / Windows / Linux / Web / unknown）。
- `desktop_execution.mode/platform`：`desktop__*`、`codebase__*`、`lm_` 等桌面工具实际执行的位置和平台。Android/iOS 连接远程 PC 时 mode 必须是 `remote_desktop`，platform 取远程 PC worker 上报值，而不是手机或当前开发机。

`DesktopWorkerService` 连接 `/api/v1/desktop/worker/stream` 时必须追加 `platform`、`platform_version`、`display_name`、`app_surface=desktop_worker` query 参数；远程设备列表解析这些字段并在选择器中显示平台标签。Python 服务端会用 worker 注册元数据覆盖客户端 payload 中的远程执行平台，防止长期记忆里旧的 Mac/Windows 信息污染当前决策。

### AccessibilityService 心跳

`AgentAccessibilityService` 通过 `AccessibilityPlugin.notifyConnected/Disconnected()` 实时推送连接状态至 `EventChannel`（`com.chat.chat_agent/accessibility_events`）；Settings tile 订阅此流，无需轮询即可即时更新。AccessibilityService 入口仅在 Settings 页/Android 平台显示；不强制跳转，用户主动授权。

### 悬浮窗（Overlay）

`android__` 工具执行时，**仅在 app 已切换至后台**（`_isAppInForeground == false`）才显示 `FloatingOverlayService`（`SYSTEM_ALERT_WINDOW`，前台服务保活）；唯一例外是 `launch_app` 命令，需在跳转前提前调用 `showOverlay()` 以确保切走后立即可见。当用户仍在本 app 聊天页时（前台），overlay **禁止出现**，避免浮在自身 UI 之上。`_isAppInForeground` 由 `didChangeAppLifecycleState`（`paused → false`，`resumed → true`）维护，初始值 `true`。权限未授权时仅 `launch_app` 降级回 PiP；其余工具在前台静默执行不弹窗。Settings 页提供"悬浮窗权限"tile 引导用户开启。`FloatingOverlayService.hideOverlay()` 在每个 SSE 流的 `finally` 块中必须调用。

### PiP 画中画

当 `client__launch_url` 打开外部 app 且悬浮窗权限不可用时自动进入 PiP 模式（Android 8.0+）。原生插件 `PipPlugin.kt` 通过 MethodChannel `com.chat.chat_agent/pip` 暴露 `enterPipMode` / `isPipSupported`，EventChannel `com.chat.chat_agent/pip_events` 推送模式变更。ChatPage 检测 `isInPipMode` 渲染紧凑视图（`_PipCompactView`），仅展示执行状态。iOS/desktop 上为 no-op。

### PiP EventChannel 订阅管理

`Notifier.build()` 中订阅 `PipService.onPipModeChanged` 流之前必须先 `_pipSubscription?.cancel()`，避免 Notifier 重建时叠加重复监听器导致状态逻辑混乱。

---

## 远程媒体与展示

### Markdown 图片渲染

`MarkdownImage` widget（`lib/features/chat/presentation/widgets/markdown_image.dart`）处理 AI 回复中嵌入的图片 URL。URL 方案三分支：`https://` → `CachedNetworkImage`（加载中 shimmer 占位，点击全屏 `InteractiveViewer`）；`file:///` → `Image.file()`（仅非 Web 平台，用于 `desktop__preview_image` 返回的本地图片路径）；其他方案 → `SizedBox.shrink()`（安全拒绝，不发起任何请求）。通过 `GptMarkdown` 的 `imageBuilder: (context, url) => MarkdownImage(url: url)` 回调接入。**依赖**：`cached_network_image: ^3.4.1`。全屏查看器使用 Flutter 内置 `InteractiveViewer`（minScale: 0.5, maxScale: 8.0）。`openMarkdownImageFullscreen(context, imageProvider)` 为公开 helper，供 `_RelatedImagesGallery` 等其他 widget 复用同一全屏体验。

### 补充媒体展示

当助手消息执行了 web_search 时，Python 服务端会通过 `related_images` / `related_videos` SSE 事件推送补充媒体，Flutter 端在消息气泡动作栏下方渲染两个横向可滑动组件。`RelatedImageItem` / `RelatedVideoItem` 数据类定义于 `chat_message.dart`；SSE 解析在 `chat_repository.dart`（`RelatedImagesEvent` / `RelatedVideosEvent`）；状态更新在 `chat_notifier.dart`（dedup by URL）；本地持久化在 `conversation_repository.dart`（`relatedImages` / `relatedVideos` JSON 字段）。`_RelatedImagesGallery` 130px 高水平列表（155×130 卡片，渐变叠层 + 标题，点击全屏）；`_VideoRecommendationsRow` 170px 高水平列表（200px 宽卡片，16:9 缩略图 + 居中播放按钮 + 时长角标，点击 `launchUrl(LaunchMode.inAppBrowserView)`）。两个组件均 fail-open（无媒体数据时不渲染）。l10n 键：`relatedImagesTitle` / `relatedVideosTitle`。

### `generate_image` 双通道下发与 markdown dedup

`generate_image` 工具在服务端成功（含幂等缓存命中，约束 #71）后，除把 `![alt](file:///...)` markdown 作为工具结果返回给 LLM 外，还**额外**通过 `generated_image` SSE 事件直接把图片资源单独下发给客户端，与 LLM 的 `text_delta` 流并行。**根因**：远端公网测试环境曾出现"本地能回显图片、远端不能"的事故——LLM（如 `qwen3.6-plus`）在拼接最终回复时会概率性 paraphrase / 删去 markdown 图片行，本地幸运保留、远端被丢弃，导致用户看不到图片。

Flutter 端契约（与服务端约束 #116 对齐）：
- **解析**：`chat_repository.dart::parseChatStreamEvent(...)` 必须识别 `type == "generated_image"` 并发出 `GeneratedImageEvent(imageUrl, prompt, model, aspectRatio, cached)`，`imageUrl` 为空时返回 `null` 跳过；`streamResponse` / `resume` 两条消费循环只调用该 parser，不得复制解析分支。
- **状态合并**：`chat_notifier.dart` 两个 SSE 处理 switch 都必须 `case GeneratedImageEvent` 调 `_appendGeneratedImage(messageId, event)`，按 `imageUrl` dedup（同 URL 多次到达只保留一条，例如 plan-loop 重入 / HITL resume / 缓存命中）。
- **持久化**：`conversation_repository.dart` 在 `_messageToJson` / `_messageFromJson` 中序列化 `generatedImages` 数组（与 `relatedImages` / `relatedVideos` 同模式），保证重新加载会话仍能展示。
- **渲染 + markdown dedup + 图片操作**：`GeneratedImagesGallery`（`widgets/generated_images_gallery.dart`）插入在助手消息文本气泡之后、动作栏之前。渲染前用 `extractGeneratedImageMarkdownUrls(...)`（`!\[[^\]]*\]\(([^)\s]+)`）扫描 `message.content`，过滤掉 `imageUrl` 已出现在 markdown 中的条目——LLM 如实回显 markdown 的 happy path 下不会重复显示，丢失 markdown 时仍会 surface 图片。图库必须是紧凑横向缩略图列表，多图不纵向堆叠；组件自身不渲染标题或额外内边距；点击图片本体进入全屏查看，右上角只保留保存/下载、复制图片链接两个小型悬浮图标按钮。保存/下载使用系统 save dialog 与应用级通知系统，禁止 `SnackBar`。复用 `MarkdownImage` widget 同时支持 `file://` 与 `https://`。l10n 键：`chatGeneratedImage*`。
- **`progress` / 临时态边界**：`generatedImages` 与 `relatedImages` 同样进入本地持久化（与 `subagent_progress` 仅内存的 `progress` 字段相反）——这是必须的，否则重载会话后用户会再次面对"模型当时没回显图片"的场景。

### `file_edit_applied` 文件编辑回滚

`codebase__edit_file` 在 `dry_run=False` 成功后，Flutter 侧 `DesktopToolExecutor.editFile()` 在写入前自动备份原始内容到内存栈，返回 `backup_id`。Python 侧通过 `file_edit_applied` SSE 事件把 `backup_id` 下发给客户端。

Flutter 端契约：
- **解析**：`chat_repository.dart::parseChatStreamEvent(...)` 必须识别 `type == "file_edit_applied"` 并发出 `FileEditAppliedEvent(toolCallId, path, backupId, editCount)`，`backupId` 为空时返回 `null` 跳过。
- **状态合并**：`chat_notifier.dart` 两个 SSE 处理 switch 都必须 `case FileEditAppliedEvent` 调 `_attachFileEditBackupId(messageId, toolCallId, backupId)`，把 `backupId` 关联到对应 `ToolCallItem`。
- **持久化**：`conversation_repository.dart` 在 `_toolCallToJson` / `_toolCallFromJson` 中序列化 `backupId` 与 `reverted` 字段，保证重新加载会话仍能展示 Revert 按钮或"已撤销"状态。
- **Revert UI**：`_ToolCallCard` 在 `codebase__edit_file` 工具结果区域，当 `backupId != null && !reverted` 时渲染 `_RevertEditButton`；点击调用 `chatNotifier.revertFileEdit(messageId, toolCallId, backupId)` → `DesktopToolExecutor.executeCommand('revert_edit', {'backup_id': backupId})`；成功后标记 `reverted: true` 展示"已撤销"标签。
- **备份栈限制**：per-file FIFO 10 条 / 全局 FIFO 50 条（`_maxBackupsPerFile` / `_maxBackupsGlobal`），内存中持有，应用重启后丢失。`backupId` 一次性消费，Revert 成功后从内存栈移除，防止重复撤销。

`MarkdownImage` widget（`lib/features/chat/presentation/widgets/markdown_image.dart`）处理 AI 回复中嵌入的图片 URL。URL 方案三分支：`https://` → `CachedNetworkImage`（加载中 shimmer 占位，点击全屏 `InteractiveViewer`）；`file:///` → `Image.file()`（仅非 Web 平台，用于 `desktop__preview_image` / `generate_image` 本地持久化路径）；其他方案 → `SizedBox.shrink()`。详见约束 #11 / #16。

### 远程 PC 工具执行可视化

当 `desktop__*` 或 `lm_*` 工具通过 Desktop Worker 路由至远程 PC 执行时，Python 端发射 `remote_tool_status` SSE 事件，移动端和 PC 端同时提供执行可视化。

**移动端**：`RemoteToolStatus` 数据模型 + `RemoteToolStatusEvent` SSE 事件 + `_updateRemoteToolStatus()` 合并逻辑 + `_RemoteToolStatusIndicator` 紧凑 widget（每行：spinner/✓ + 🖥 + 状态文本 + 工具名，流式结束后自动折叠为摘要）。

**PC 端**：双层可视化——① `_WorkerActivityStrip`（主聊天区域浮动条，`Positioned(top:0)`）有执行中任务时显示 primaryContainer 底色圆角条；② `_WorkerActivityBadge`（sidebar 标题行，桌面平台常驻）+ `_WorkerActivityPanel`（底部 Sheet，活动列表含图标/命令名/参数摘要/状态/耗时）。`WorkerActivityNotifier`（`StateNotifier<List<WorkerActivityEvent>>`，上限 50 条）+ `workerActivityNotifierProvider`。

l10n 键：`remoteToolExecuting` / `remoteToolCompleted` / `remoteToolFailed` / `remoteToolAllCompleted` / `remoteToolProgress` / `workerActivityTitle` / `workerActivityEmpty` / `clearAll` / `workerExecutingTask` / `workerExecutingTasks`。

