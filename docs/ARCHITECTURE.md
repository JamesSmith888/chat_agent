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
