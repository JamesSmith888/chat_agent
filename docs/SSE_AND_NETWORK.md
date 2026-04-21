# SSE 协议与网络层

## SSE 事件类型全表

聊天流 `POST /api/v1/chat/stream` 返回 SSE，每条 `data:` 为一行 JSON。

| 事件类型 | 结构 | 说明 |
|---|---|---|
| `text` | `{"type":"text","content":"<delta>"}` | LLM 文本增量 |
| `tool_call_start` | `{"type":"tool_call_start","tool_name":"...","tool_call_id":"..."}` | 模型开始生成工具参数（UI 创建工具卡+旋转指示器） |
| `tool_call_delta` | `{"type":"tool_call_delta","tool_call_id":"...","args_delta":"..."}` | 工具参数增量文本（展开卡片可实时查看） |
| `tool_call` | `{"type":"tool_call","tool_name":"...","tool_call_id":"...","args":"..."}` | 工具调用完整参数（执行前） |
| `tool_result` | `{"type":"tool_result","tool_call_id":"...","result":"..."}` | 工具返回结果 |
| `citations` | `{"type":"citations","tool_call_id":"...","sources":[{"title":"...","url":"...","snippet":"..."}]}` | web_search 结果引用；Flutter 在消息底部渲染可折叠"参考来源"面板 |
| `usage` | `{"type":"usage","total_tokens":123,"request_tokens":100,"response_tokens":23,"context_window":128000}` | token 用量；`context_window` 为 null 时表示未知 |
| `warning` | `{"type":"warning","message":"..."}` | 非致命警告（附件被剥离、上下文使用率>85%、plan 步骤被 Evaluator 拒绝后重试）；Flutter 以 Snackbar 展示 |
| `error` | `{"type":"error","message":"..."}` | 服务端错误；Flutter 收到后关闭流 |
| `skill_activated` | `{"type":"skill_activated","skill_name":"..."}` | Agent Skill Tier 2 激活通知；客户端在消息气泡底部渲染技能名 Chip 徽章 |
| `plan_update` | `{"type":"plan_update","steps":[...]}` | 多步计划状态快照（`List<PlanStep>` 全量替换）；步骤状态可从 `running` 退回 `pending`（Python Evaluator 拒绝后自动重排队，客户端透明处理）|
| `workflow_step` | `{"type":"workflow_step","step":"memory_retrieval"\|"model_call","status":"started"\|"completed","duration_ms":860,"cached":false}` | 服务端准备阶段进度指示；Flutter 在模型文本到达前渲染 `_WorkflowStepsIndicator` 紧凑进度行 |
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
- `ChatRepository.resumeChat(threadId, response)` → `POST AppConstants.chatResumePath`，返回相同类型的 SSE 流

## 匿名聊天

无 token 时不携带 `Authorization` header，Python 侧以 `user_id="anonymous"` 处理，不经过 Java 验证。
