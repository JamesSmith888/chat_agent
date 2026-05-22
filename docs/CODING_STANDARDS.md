# 编码规范

## 状态管理

使用 **Riverpod**。Widget 中禁止包含业务逻辑，Notifier 与 UI 严格分离。
Notifier 文件直接放在 `presentation/` 下，与同功能的 page 文件同层，**不**新建 `notifiers/` 子目录。

## 目录规范

`lib/features/<feature>/` 下分三层：
- `data/`：Repository 实现、数据源（依赖 `core/di/dio_client.dart` 中的 `dioProvider`）
- `domain/`：数据模型（freezed）、Repository 接口
- `presentation/`：页面（`pages/` 子目录）、Widget、Notifier

## 数据模型

使用 `freezed` + `json_serializable`，所有数据类必须不可变。
修改模型后必须重新运行：
```bash
dart run build_runner build --delete-conflicting-outputs
```

## 国际化

- 所有用户可见文本必须通过 `AppLocalizations.of(context)!` 获取，**禁止写死字符串**
- ARB 文件放在 `lib/l10n/`，`app_zh.arb` 为模板（中文），`app_en.arb` 为英文翻译
- 修改 ARB 文件后执行 `flutter gen-l10n` 重新生成；生成的 `.dart` 文件不提交版本控制
- 新增文本时，**两个 ARB 文件必须同步添加**，key 使用小驼峰命名，按功能分组（`login*`、`chat*`、`settings*`）
- 语言切换通过 `core/locale/locale_provider.dart` 的 `localeProvider` 管理，持久化到 SecureStorage

## 路由导航规范

- ChatPage 跳转到 login / register / settings：统一使用 `context.push()`，确保路由栈有历史记录
- 子页面返回上一层：使用 `context.pop()`，或 `context.canPop() ? context.pop() : context.go(homePath)` 作为兜底
- **禁止**在子页面内使用 `context.go()` 导航回首页（会清空栈，导致手势返回直接退出 App）
- 登录/注册成功后先调用 `ref.invalidate(authHasTokenProvider)` 再执行导航

## 登录状态管理

- 全局登录状态通过 `authHasTokenProvider`（定义在 `features/auth/data/auth_repository.dart`）统一管理
- 任何需要响应登录/注销变更的 Widget，watch `authHasTokenProvider` 而非创建私有 FutureProvider
- 登录、注册、登出操作完成后，必须调用 `ref.invalidate(authHasTokenProvider)` 使所有订阅者刷新

## 安全规范

- 令牌（`access_token`、`refresh_token`）和用户信息（`username`、`email`）必须存储在 `flutter_secure_storage`，**禁止**使用 SharedPreferences 存储任何敏感数据
- 设备匿名 ID（`device_id`）存储在 `flutter_secure_storage`（key：`AppConstants.deviceIdKey`），首次启动自动生成 UUID v4
- `secureStorageProvider` 在 `core/di/dio_client.dart` 中统一定义，全局共用同一实例
- `SharedPreferences` 仅用于存储非敏感本地数据（对话历史、onboarding 完成状态）
- Onboarding 完成状态 key：`AppConstants.onboardingSeenKey`（`onboarding_seen`），路由层读取，首次启动强制跳转 `/onboarding`
- **禁止**将 LLM API Key 暴露给客户端
- Agent 设备操作功能为可选项，每次会话需要用户明确授权（HITL）

### 安全存储写入规范

- **任何新增持久化的 secret** 必须经 `DesktopSafeStorage` / `TokenRefreshManager`，禁止直接 `FlutterSecureStorage(...)` 构造或使用 `SharedPreferences`。
- **禁止 `Future.wait`**：写入多个 secret 必须**串行 `await`**——`FlutterSecureStorage` 在 macOS legacy Keychain 与 Windows DPAPI 后端下对同一 service 的并发写入不可靠（生产事故：access token 写入成功、refresh token 静默丢失，下次启动孤儿态自动登出）。
- **写后校验**：关键 secret 写入后调用 `_verifyAndRetryWrite(key, expectedValue)` 读回校验，不一致则重试一次并 bump `_storageHealth['persist_verify_mismatch_<key>']` counter（暴露在 Settings 调试面板）。
- **bootstrap 失败必须计数**：所有从 secure storage 读取失败 / 缺失关键键的路径都必须 bump 一个具名 `_storageHealth[]` counter；**禁止**用 `try / on Object {}` 把"key 不存在"（合法未登录态）和"storage 抛异常"（必须计数的故障）折叠成同一条 null 路径。
- **macOS Keychain 模式**：`MacOsOptions(useDataProtectionKeyChain: true, synchronizable: false)` 是唯一允许的现代后端；legacy `false` 仅保留在 `_readWithMacOsLegacyFallback` 中作一次性前向迁移读取入口，命中即 best-effort 写回 modern store。`macos/Runner/DebugProfile.entitlements` 与 `macos/Runner/Release.entitlements` **两个文件**都必须含 `keychain-access-groups = $(AppIdentifierPrefix)$(PRODUCT_BUNDLE_IDENTIFIER)`——Data Protection Keychain 与 `app-sandbox` 状态无关，缺失即所有 `SecItem*` 调用抛 `errSecMissingEntitlement (-34018)`。`_persistTokens` 中所有 `_storage.write` 必须经 `_safeWrite`（try/catch + 计数器），禁止裸 await 让异常冒泡到登录 UI——内存缓存是当前进程的安全网。

## 主题

- 亮/暗/跟随系统三档，通过 `core/theme/theme_provider.dart` 的 `themeProvider` 管理
- 用户选择持久化到 SecureStorage，key 为 `theme_mode`
- 主题样式定义在 `core/theme/app_theme.dart`，风格参考 Google Material3

## UI 与样式规范

- 页面风格要求现代化，避免使用过时的 `AlertDialog` 作为复杂表单的输入框
- 新增/编辑页（MCP配置、Skills配置、API Key配置等）统一使用满屏效果（`MaterialPageRoute(fullscreenDialog: true)`）
- **大屏及桌面端适配**：表单页面需使用 `Align(alignment: Alignment.topCenter)` + `ConstrainedBox(maxWidth: 600/800)` 限制最大显示宽度，防止在大屏下水平过度拉伸；对于通过鼠标点击交互的桌面端列表项或展开卡片，建议动态取消移动端的点击涟漪动画（`splashFactory: NoSplash.splashFactory, highlightColor: Colors.transparent`），使体验贴近原生桌面应用。列表呈现需改用 `SliverGridDelegateWithMaxCrossAxisExtent` 自适应调整列数及卡片高宽比。

### 设计 token 与响应式判定

- 所有 UI spacing / radius 走 [lib/core/theme/app_spacing.dart](../lib/core/theme/app_spacing.dart) 的 `AppSpacing` / `AppRadius`，新增视觉间距或圆角先扩 token，禁止页面内散写一组新的 magic number。
- 稳定语义强调色走 [lib/core/theme/app_colors.dart](../lib/core/theme/app_colors.dart) 的 `AppColors`，包括 provider/model badge、风险等级、计划状态、token usage、评分星色等。页面内允许使用 `ColorScheme` 派生 surface/text 色；重复 `Color(0x...)` 色表必须收口到 `AppColors`。
- 视觉动画时长和曲线走 [lib/core/theme/app_animation.dart](../lib/core/theme/app_animation.dart) 的 `AppDuration` / `AppCurves`。网络超时、鉴权冷却、重试退避、业务倒计时不是视觉动画，必须留在业务代码附近，不迁移到 animation token。
- 视口布局判定用 `isDesktop(context)` / `isTablet(context)` / `isMobile(context)`；宿主平台交互能力判定用 `isDesktopPlatform`。只有必须排除 Web 并调用 native `dart:io` 或插件能力时，才保留 `!kIsWeb && Platform.is*` capability check，并在代码注释说明原因。
- 新 Card 使用 `AppCard` / `AppCard.flat`；需要交互、section 或列表变体时扩展共享组件，不在页面里复制 `Card(margin: EdgeInsets.symmetric(...))`。

### 聊天侧栏与导航列表

- 聊天历史侧栏统一使用 [lib/features/chat/presentation/widgets/conversation_sidebar.dart](../lib/features/chat/presentation/widgets/conversation_sidebar.dart) 的 `ConversationSidebar`，页面层只负责传入会话数据、未读数、工具状态徽章和导航/会话回调；侧栏组件内禁止直接读取 `ChatNotifier`、路由常量或业务 Repository。
- 响应式行为保持单一语义：`isDesktop(context)` 为 true 时渲染常驻 panel，宽度必须使用 [lib/core/responsive/breakpoints.dart](../lib/core/responsive/breakpoints.dart) 的 `kSidebarWidth`；compact/medium 视口继续使用标准 `Drawer`。
- 侧栏 header、空态、列表项和删除背景都必须使用 `AppSpacing` / `AppRadius` / `AppDuration` 与 `ColorScheme` surface/text 派生色。禁止在侧栏内散写新的宽度、间距、圆角或固定色值。
- 会话列表保持 `ListView.builder` + `ValueKey(conversation.id)` 模式；不要在 build 阶段加入昂贵的全量分组、搜索正则或日期格式初始化。需要搜索、pin、日期分组等新信息架构时，应作为独立产品改动设计和测试。
- 桌面列表项可用 `isDesktopPlatform` 调整 hover / splash affordance，但不得用宿主平台判定决定侧栏是否常驻；常驻与 Drawer 的选择只能由 viewport 断点决定。

### 动态 Markdown 渲染

- AI 回复、Skill 指令预览等运行期动态 Markdown 统一使用 [lib/core/widgets/app_markdown.dart](../lib/core/widgets/app_markdown.dart) 的 `AppMarkdown`。该组件封装 `gpt_markdown`、代码块、Mermaid、表格、链接与图片渲染；业务页面禁止复制 ChatPage 私有 Markdown helper 或直接跨 feature 导入聊天组件。
- 代码块、Mermaid 与 Markdown 图片的基础组件分别位于 [lib/core/widgets/code_block_widget.dart](../lib/core/widgets/code_block_widget.dart)、[lib/core/widgets/mermaid_diagram_widget.dart](../lib/core/widgets/mermaid_diagram_widget.dart)、[lib/core/widgets/markdown_image.dart](../lib/core/widgets/markdown_image.dart)。`lib/features/chat/presentation/widgets/` 下同名文件仅作兼容 re-export，新代码优先导入 core 路径。
- Skill 指令编辑必须默认显示原文，使用 [lib/features/skills/presentation/widgets/skill_body_editor.dart](../lib/features/skills/presentation/widgets/skill_body_editor.dart) 的原文/预览切换。预览只读取 `TextEditingController.text` 并渲染，不得在保存、导入或编辑流程中改写用户 Markdown 原文。
- 静态说明页、政策页等非 AI 动态内容可继续使用 `flutter_markdown_plus` 与 `buildAppMarkdownStyleSheet`；不要把静态页面样式需求塞进 `AppMarkdown`。

## 设置页信息架构规范

设置页分区遵循"职责单一、危险操作隔离"原则：

| 分区 | 内容 | 可见性 |
|---|---|---|
| **账号** | 用户身份信息 + 退出登录 | 仅登录可见 |
| **AI 配置** | 扩展市场 / 自定义提示词 / MCP / Skills / API Key / 网络搜索 / AI 记忆 | 扩展市场全员可见；其余仅登录 |
| **外观** | 主题与语言（合并为一个 Card，`SegmentedButton` 紧凑布局） | 全员可见 |
| **隐私与法律** | 隐私政策 + 服务条款链接 | 全员可见 |
| **危险区域** | 删除账号（`error` 色调，沉底） | 仅登录可见 |

- 新增功能性配置项 → 放入"AI 配置"分区
- 新增账号管理操作 → 放入"账号"分区
- 破坏性操作 → 放入"危险区域"

## 测试要求

- 每个页面必须有 Widget 测试
- 每个 Notifier 必须有单元测试
- 运行 `flutter test` 必须全部通过后再提交

## 日志规范

- 日志使用英文，不含特殊符号或 emoji
- 线上不允许打印敏感信息（JWT、用户凭证）

## Git 提交规范

英文，祈使语气：

```
add chat message streaming via websocket
fix token refresh loop on 401 response
refactor chat feature to use Riverpod notifier
```

---

## Marketplace ↔ Skills 状态同步

从 Marketplace 详情页安装/卸载后，**禁止**向 `marketplaceNotifierProvider.notifier` 调用 `install()` / `uninstall()`（这两个方法会再次发起 API 请求，导致"已安装/未安装"错误）——应调用 `syncInstalled(itemId)` / `syncUninstalled(itemId)`（仅更新本地 `installedItemIds` + 调用 `invalidateAgentCache()`，不触发 API）。列表页的直接安装按钮（`onInstall` 回调）仍使用 `install()` 因为不经过详情页。

卸载后若 `detail.itemType == 'SKILL'`，必须同时执行 `ref.invalidate(skillNotifierProvider)`，与安装路径对称。

从 Skills 管理页删除 skill 后，必须执行 `ref.invalidate(marketplaceNotifierProvider)`，使商店在下次进入时从服务器重新拉取已安装列表，防止"删了还显示已安装"的状态残留。

## 桌面剪贴板附件粘贴

桌面平台（macOS / Windows / Linux）在聊天输入框中支持 Cmd+V / Ctrl+V 直接粘贴剪贴板中的文件或图片为附件（`lib/core/services/clipboard_image_reader.dart` + `chat_page.dart` `_ClipboardAttachmentPasteOverride` / `_PasteWithAttachmentAction` + `_AttachmentThumb`）。

**架构**：通过 Flutter `Actions` 机制覆盖 `PasteTextIntent`（而非 `onKeyEvent` 拦截），统一处理键盘快捷键和 macOS 菜单栏 `Edit → Paste` 两个粘贴路径。`_ClipboardAttachmentPasteOverride` 仅在 `canAttach=true`（非编辑模式）且桌面平台时包裹 `TextField`。`_PasteWithAttachmentAction.invoke()` 同步捕获 `callingAction`（默认 `_PasteSelectionAction`），再异步调用 `ClipboardAttachmentReader`：先读 `Pasteboard.files()` 中的文档/文件，再检查文本 fallback，最后才读取 raw image bytes。**禁止**把 raw image 读取放在文件/文本之前——Word / Finder 常同时暴露 PNG 预览和真实 `.docx` 文件，image-first 会把文档误判成 `clipboard_*.png`。

`ClipboardAttachmentReader` / `ClipboardImageReader`（`pasteboard` 包）：文档扩展名白名单为 `docx/xlsx/xls/txt/md/csv`；图片粘贴仍走 magic-byte MIME 检测（PNG/JPEG/GIF/WebP/BMP）；所有直接上传附件统一使用 `ChatAttachmentLimits.maxDirectUploadBytes = 7 MiB`，低于 Python `Attachment.data` base64 上限，避免客户端显示 20 MB 但服务端 422。移动端不受影响——桌面平台门控 `isDesktop && widget.canAttach`。

**`_AttachmentThumb` 渲染优先级**：`AttachmentType.image` 时优先渲染 `attachment.bytes`（`Image.memory`，剪贴板粘贴/刚选择的图片走此分支），其次渲染 `attachment.filePath`（相册选择的有磁盘路径），均无则展示占位图标。**禁止**仅以 `filePath.isNotEmpty` 作为图片预览判断条件——剪贴板图片的 `filePath` 始终为空，否则会回退到通用文件 chip 仅显示"附件"label 而非缩略图。

## 图片生成 UX 解耦

附件按钮（`canAttach`）的可见性只受编辑状态限制：文档是文本摄入能力，不依赖 vision 或图片生成。图片/相机选项仍由 `modelSupportsVision || imageGenAvailable` 控制；不支持图片能力的模型仍可上传/粘贴文本可解析文档。`_imageGenCapabilityProvider`（`FutureProvider`）通过 `/models/image-gen-capability` 接口检测可用性。

**`_ImageGenIndicator`**：从 14px 图标升级为 `ActionChip`（`l10n.imageGenChipLabel`），点击弹出 `ModalBottomSheet` 展示使用指南（含 I2I 提示，按 provider 动态显示）。

**空态建议芯片**：对话为空且 imageGen 可用时，在 suggestion chips 下方显示独立的 `🎨 试试让 AI 画一张图` ActionChip，点击预填输入框并聚焦。

**API 配置页提示**：`apiconfig_settings_page.dart` 在保存按钮下方根据 `_imageGenProviders` / `_i2iProviders` 常量显示对应提示；当 provider 不支持图片生成时显示 `imageGenCrossProviderHint`，引导用户添加跨 provider 绘图配置。

l10n 键：`imageGenChipLabel` / `imageGenInfoTitle` / `imageGenInfoBody` / `imageGenInfoBodyI2I` / `imageGenInfoGotIt` / `imageGenSuggestion` / `imageGenSuggestionPrompt` / `imageGenConfigHint` / `imageGenConfigHintI2I` / `imageGenCrossProviderHint`。

## 用户消息气泡 tap 语义与流式自动滚动接管

两条独立的聊天交互规范（`lib/features/chat/presentation/pages/chat_page.dart`）。

### 整行点菜单 & 文本选择

用户消息（右对齐气泡）外层包 `_UserMessageRow`——`GestureDetector(behavior: HitTestBehavior.translucent, onTap/onLongPress: _openMenu) → Row(end-aligned) → Flexible(_UserMessageSurface(key: GlobalKey))`，使气泡左侧空白也能命中"复制/编辑"菜单，同时 `translucent` 让气泡内的 `SelectionArea` 手势正常穿透。`_UserMessageSurface` 暴露公开方法 `openMenu(BuildContext)`（注意**不能命名为 `showMenu`**——会与 `package:flutter/material.dart` 全局函数冲突），由 `_UserMessageRow` 通过 `GlobalKey<_UserMessageSurfaceState>` 调用，菜单仍以气泡 `RenderBox` 为锚点定位。

气泡文本内容包裹在 `SelectionArea(contextMenuBuilder: _buildContextMenu)` 中，支持桌面拖选与移动端长按选择。`contextMenuBuilder` 在平台默认的 Copy / Select All 之外追加自定义"编辑并重发"按钮（通过 `AdaptiveTextSelectionToolbar.buttonItems`）。展开/收起改为底部 chevron 行的独立 `GestureDetector(behavior: opaque, onTap: setState(_expanded=!_expanded))` 触发，并以 `Semantics(button: true)` 标注。

### Assistant 消息文本选择

Assistant 消息的全部可选内容（markdown 文本段 + 工具卡）统一包裹在**单一** `SelectionArea` 中（`_buildSelectableContent`），仅对已完成（非 streaming）的消息启用。好处：用户可跨工具卡片段连续选中文本。Streaming 期间不包裹 `SelectionArea`（内容高频变化，选择体验极差；ChatGPT / Claude 标准行为）。

**代码块**（`CodeBlockWidget`）使用 `SelectionContainer.disabled` 隔离——`SingleChildScrollView(horizontal)` 不支持 `SelectionArea` 子级选择；用户通过 header copy 按钮复制代码。

**ThinkingBubble** 使用 `SelectionContainer.disabled` 隔离——内部 `SelectableText` 保持独立选择能力，不与父级 `SelectionArea` registrar 冲突。

**MermaidDiagramWidget** `_SourcePreview` 同理：`SelectionContainer.disabled` + 内部 `SelectableText` 独立选择。

### 流式自动滚动接管

`NotificationListener<ScrollNotification>` 中**禁止**用 `direction == ScrollDirection.reverse` 判断（`reverse` 是手指向上滑看下方新内容，而非历史方向）——必须改为 `direction != ScrollDirection.idle`，覆盖手指上下两个方向（`forward` 是手指向下滑看历史，是更常见的接管意图）。`UserScrollNotification` 仅由真实用户手势触发（`jumpTo` / `animateTo` 不会发射），任何非 idle 方向均视为接管，立即 `setState(_autoScroll = false)`。

新增 `_lastUserScrollAt: DateTime?` 字段在 `UserScrollNotification` 与 `_onPointerSignal` 触发时刷新；`_checkReEnableAutoScroll` 增加 600ms 去抖（`_userScrollDebounce`）防止 trackpad/触控的惯性 settle 在用户刚接管后立即被 80px 近底部阈值误重启；正常的"用户主动滑回近底部并停留"路径不受影响（settle 600ms 后仍会 re-enable）。`_send` / `regenerateAssistantResponse` / 切换会话路径保持显式重置 `_autoScroll=true` 的强制 scroll-to-bottom 行为。

## 应用级通知系统（顶部 Toast）

所有面向用户的提示、警告、错误、成功反馈**必须**通过统一的应用级通知系统弹出，**禁止**使用 `ScaffoldMessenger.showSnackBar` 或任何形式的底部 SnackBar / BottomSheet 提示。

### 核心契约

- **单一入口**：基础设施集中在 [lib/core/notifications/](../lib/core/notifications/) 三个文件——`app_notification.dart`（不可变模型 `AppNotification` + `NotificationAction` + `NotificationSeverity` 枚举）、`app_notifier.dart`（Riverpod `Notifier<List<AppNotification>>` + 共享 `Timer.periodic` 自动过期 + 公共扩展 `AppNotifierRefX` / `AppNotifierWidgetRefX` 提供 `.notify` getter）、`app_notification_overlay.dart`（`ConsumerWidget` 渲染顶部 Material 卡片栈）。
- **挂载点**：`MaterialApp.router.builder` 通过 `Stack(children: [child, Positioned.fill(child: AppNotificationOverlay())])` 挂载（[lib/main.dart](../lib/main.dart)），确保所有页面均覆盖；空队列时 overlay 返回 `IgnorePointer(child: SizedBox.shrink())` 不阻挡命中测试。
- **公共 API**：`ref.notify.error(message, {title, details, action, duration})` / `.warning(...)` / `.success(...)` / `.info(...)`；返回通知 `id`，可后续 `ref.notify.dismiss(id)` 或 `dismissAll()`。**严禁**直接读 `appNotifierProvider.notifier`（除非身处无 `WidgetRef` / `Ref` 的静态方法或纯 `StatelessWidget` 中——此时**必须**用 `ProviderScope.containerOf(context).read(appNotifierProvider.notifier).<severity>(...)`，不得绕过 Riverpod）。
- **默认时长**：`error: 6s` / `warning: 5s` / `info: 4s` / `success: 3s`；`duration: Duration.zero` 表示常驻直到用户手动关闭。
- **交互**：水平 swipe 通过 `Dismissible` 直接关闭；按住卡片暂停计时（`Listener` 监听 `PointerDown` 暂停、`PointerUp` 调 `resumeTimer(id)` 重置 `createdAt`）；`hasDetails=true` 时显示"展开/收起"按钮（i18n key `notificationViewDetails` / `notificationCollapseDetails`），通过 `AnimatedCrossFade` 切换；可选 `NotificationAction(label, onPressed, dismissOnPressed=true)` 渲染右下角文本按钮。
- **样式**：`_SeverityStyle.resolve(context, severity)` 根据 `Theme.of(context).colorScheme` 派生背景色（error → `errorContainer`，warning → 自定义 amber，success → 自定义 green，info → `secondaryContainer`），左侧 4px accent bar 指示严重级；`maxWidth: 560` 在桌面与大屏 tablet 自适应。
- **可见上限**：`kMaxVisibleNotifications = 3`，超出由队列保留但不渲染——FIFO 自动晋升。

### 红线（不可妥协）

1. **`ScaffoldMessenger.of(context).showSnackBar(...)` / `SnackBar(...)` 禁止出现在 `lib/` 下任何文件**（除 `lib/core/notifications/` 自身的注释引用）。新增 PR 在 review 阶段必须通过 `grep -r "showSnackBar\|ScaffoldMessenger\.of" lib/ | grep -v 'core/notifications'` 0 命中验证。
2. **i18n 同步**：所有 toast 文案必须通过 `AppLocalizations.of(context)!.<key>` 取值；新增字符串必须**同步**写入 `app_zh.arb` + `app_en.arb`，缺一不可（与项目根 `AGENTS.md` 核心约束 #3 同源）。
3. **`NotificationAction.onPressed` 中的导航 / 业务回调禁止再次发起 `ref.notify` 同步循环**（避免无限重入）；如需后续提示请用 `Future.microtask(() => ref.notify.error(...))` 跳出当前通知 dispatch 帧。
4. **静态 / `StatelessWidget` 上下文**：在没有 `WidgetRef` / `Ref` 的位置（如 `_AttachmentPickerSheet` 这类 `StatelessWidget`、静态工厂方法、`onPressed` 闭包跨 widget 边界传递）一律使用 `ProviderScope.containerOf(context).read(appNotifierProvider.notifier).<severity>(message)`；**禁止**为方便而把 widget 改写成 `ConsumerWidget`——这会污染 widget 树语义。
5. **新增严重级或时长配置必须改 `_defaultDurations` 与 `NotificationSeverity` 同步**，禁止业务侧硬编码 `Duration(seconds: X)` 覆盖默认值——除非该提示天然需要常驻或显著长于默认（如 SavedNeedsActivation 的 10s 倒计时配 `NotificationAction`，作为业务级 deliberate exception）。

### 适用范围与未来扩展

- 当前覆盖：聊天页（语音 / 复制 / 模型更新 / 附件大小）、登录 / 注册 / 改密、API Config / Skills / MCP / WebSearch / Marketplace / Memory / Settings / Approval / Remote Devices / 系统提示词。
- **待接入的服务端事件**：SSE `context_pressure` 与 `interrupt_expired` 事件目前已在 [docs/SSE_AND_NETWORK.md](SSE_AND_NETWORK.md) 中定义但 Flutter 端尚未解析；后续接入时**必须**通过 `ref.notify.warning(...)` 配合 `NotificationAction`（`/compact` / `/clear` REST 调用）surface，不得新建独立的 banner 组件——保单一通知通道。




## Agent Workspace 状态传播与路径校验

> 约束 #18 的详细规范。Workspace 是用户在客户端定义的「项目级偏好集合」，在服务端约束 #47 之上对应客户端的实施细节。

### `WorkspaceRepository` 单点 CRUD 收口

[lib/features/workspace/data/workspace_repository.dart](../lib/features/workspace/data/workspace_repository.dart) 是 workspace 元数据的唯一 I/O 通道：

- 所有 CRUD（`create` / `update` / `delete` / `listAll` / `getById` / `setLastUsedId` / `touchLastUsed`）必须经此类
- 直接读写 `FlutterSecureStorage` 的 `workspace:*` 键是事故——绕过 `WorkspaceValidationError` 守卫意味着把脏数据持久化
- 测试通过 `FlutterSecureStorage.setMockInitialValues({})` 注入空 in-memory 后端

### 路径校验**必须**镜像 `DesktopToolExecutor` 系统目录黑名单

`_isInsideSystemDir` 的硬编码黑名单（macOS/Linux: `/etc /usr /sbin /bin /var /private /Library /System`；Windows: `C:\Windows C:\Program Files* C:\ProgramData ...`）必须**逐字镜像** [lib/core/services/desktop_tool_executor.dart](../lib/core/services/desktop_tool_executor.dart)::`_systemDirPrefixes`。任何 OS 沙盒边界更新必须**同步**两处。Defence-in-depth：即便用户绕过 UI 直接写 storage，per-call `_resolveAndValidatePath` 仍会拒绝，但 UI 端硬性拒绝能在更早环节提供清晰的错误反馈。

### `DesktopToolExecutor.setWorkspaceRoots` 只动白名单

```dart
static List<String> _workspaceRoots = const <String>[];
static List<String> get _allowedRoots {
  final defaults = _defaultRootsCache ??= _buildAllowedRoots();
  if (_workspaceRoots.isEmpty) return defaults;
  return [...defaults, ..._workspaceRoots];
}
static void setWorkspaceRoots(List<String> roots) {
  // HOME 展开 + p.canonicalize + dedup
  // 不修改 _systemDirPrefixes 黑名单
}
```

红线：

1. `setWorkspaceRoots` **只**追加白名单根，**永不**修改 `_systemDirPrefixes` 黑名单——per-call `_resolveAndValidatePath` 是终极守门
2. 空列表 `setWorkspaceRoots([])` 必须清空 workspace 贡献，等价于"无活跃 workspace"
3. `@visibleForTesting List<String> debugCurrentAllowedRoots()` 用于测试断言；生产代码不调

### `bindWorkspaceToConversation` 三件套

`ChatNotifier.bindWorkspaceToConversation(String? workspaceId)` 必须**同时**完成三件事：

1. **内存活跃 ID**：`ref.read(workspaceNotifierProvider.notifier).setActive(id)` → 副作用推 `DesktopToolExecutor.setWorkspaceRoots`
2. **持久化绑定**：`convRepo.save(conv.copyWith(workspaceId: id))` 写 `Conversation.workspaceId`
3. **聊天状态**：`state = state.copyWith(activeWorkspaceId: id, clearActiveWorkspace: id == null)`

遗漏任一即出现：
- 漏 (1)：切换会话桌面沙盒不变
- 漏 (2)：重启 app 后会话→workspace 绑定丢失
- 漏 (3)：`_WorkspaceBadge` UI 未更新

### `loadConversation` 反向恢复

```dart
final loadedWorkspaceId = conversation.workspaceId;
if (loadedWorkspaceId != null) {
  final ws = await ref.read(workspaceNotifierProvider.notifier).repo.getById(loadedWorkspaceId);
  if (ws != null) DesktopToolExecutor.setWorkspaceRoots(ws.rootPaths);
}
state = state.copyWith(activeWorkspaceId: loadedWorkspaceId, clearActiveWorkspace: loadedWorkspaceId == null);
```

注意 `clearActiveWorkspace` 是 freezed-style 显式 null 参数（因为 `activeWorkspaceId: null` 在 `copyWith` 里被解读为"不更新"）。

### 每次 SSE 请求重传

服务端 `app/agent/workspace.py` 的 `workspace` 字段不进入 `collect_ledger_writeback`（约束 #47-D），所以**不会**通过 LangGraph checkpoint 持久化跨 turn。客户端**必须**在每次 `chat/stream` / `chat/resume` 请求体中重传当前 active workspace：

```dart
final ws = ref.read(workspaceNotifierProvider).active;
final workspacePayload = ws?.toRequestPayload();
await _repo.streamChat(..., workspace: workspacePayload);
```

### 与服务端 `validate_workspace_payload` allow-list 同步

`WorkspaceX.toRequestPayload()` 输出字段集合：`{id, name, description, root_paths, image_source_path, output_path, notes, project_context, preferred_skills, preferred_model_provider, preferred_model}` 必须与 [ai-chat-agent/app/agent/workspace.py](../../ai-chat-agent/app/agent/workspace.py)::`validate_workspace_payload` allow-list **完全一致**。allow-list 之外字段服务端静默丢弃。新增字段必须三处同步：

1. `Workspace` freezed 模型新增字段 + `WorkspaceX.toRequestPayload()` map 加键
2. 服务端 `validate_workspace_payload` allow-list + 字段上限/嵌套 sanitizer
3. 服务端 `build_workspace_block` 或对应动态块（如 `build_project_context_block`）渲染顺序

### UI 文案 + 提示通道

- 所有用户可见文本走 `AppLocalizations`（与约束 #3 同源），`workspace*` 键已双语同步到 `app_zh.arb` / `app_en.arb`
- workspace 错误（如 `WorkspaceValidationError`）/ 切换提示走 `ref.notify.error(e.message)` / `ref.notify.success(...)`（与约束 #15 同源），**禁止** `ScaffoldMessenger.showSnackBar`

### 测试

- [test/features/workspace/workspace_repository_test.dart](../test/features/workspace/workspace_repository_test.dart) 9 个测试覆盖创建/重名拒绝/字段上限/系统目录拒绝/删除清理/lastUsedId 自动失效
- [test/core/services/desktop_tool_executor_workspace_test.dart](../test/core/services/desktop_tool_executor_workspace_test.dart) 4 个测试覆盖 `setWorkspaceRoots` 白名单合并/清空/dedup

## Admin System Settings 保存与 Agent 刷新

Java `system_settings` 表是 Admin UI 的持久化真源，但 Python Agent 运行时读取的是进程内 `Settings` overlay；只有 Python 执行 `POST /api/v1/system-settings/refresh` 或 request-boundary refresh 后，`non_plan_max_tool_rounds` 等 Tier-2 旋钮才会在 Agent 里生效。

### 保存链路

`SystemSettingsRepository.update(key, value)` 只负责写 Java。保存完所有 `_edits` 后，`AdminSettingsPage._saveAll()` 必须 `await repo.refreshAgentSettings()`，并根据返回值提示用户：

- `true` → `ref.notify.success(l10n.adminSettingsSaved)`
- `false` → `ref.notify.warning(l10n.adminSettingsSavedAgentRefreshFailed)`

禁止 fire-and-forget：历史实现 `void refreshAgentSettings() { _dio.post(...).ignore(); }` 让 UI 先显示“系统设置已保存”，但 Python 仍可能尚未刷新，用户紧接着发 chat 时 Agent 继续按旧默认值执行（生产 trace：chat 15:24:29 因 8 轮停止，Python 15:25:43 才刷新到 13）。

### 红线

- `refreshAgentSettings()` 必须返回 `Future<bool>`，调用方必须 await；新增任何 Admin runtime setting 保存入口必须复用该方法。
- `refreshAgentSettings()` 使用同一个 `Dio`，让 `AuthInterceptor` 注入 JWT；不要手写裸 `Dio` 或绕过 repository 边界。
- 用户提示必须走 `ref.notify.*`，文案必须双语同步到 `app_zh.arb` / `app_en.arb`，禁止 `ScaffoldMessenger.showSnackBar`。
- Python request-boundary refresh 是最终兜底，不是客户端恢复 fire-and-forget 的理由；客户端成功提示应尽量代表 Java 保存与 Python refresh 都完成。

## Agent Skill 目录包与脚本执行

本地/PC Skill package 是标准 Agent Skills 协议的一部分：一个目录内含 `SKILL.md`，可选 `scripts/`、`references/`、`assets/`。Flutter 只负责在用户机器上做沙盒 I/O 和进程执行，Skill 解析、命名规范化、frontmatter 语义、Java 持久化都在 Python/Java 侧完成。

`DesktopToolExecutor.packageSkillDirectory` 是目录打包唯一入口：调用前必须经过 `_resolveAndValidatePath`，目录必须存在 `SKILL.md`；递归扫描时 `followLinks:false`，跳过 symlink、`.git`、`node_modules`、build/dist/target、二进制/非 UTF-8 文件和超过 Python 传入 cap 的文件；返回 compact `{skill_markdown, files, skipped}`，禁止把完整包写入本地 conversation cache。新增 skip reason 或 cap 时必须同步 Python `SKILL_DIRECTORY_*` settings 与 `docs/SKILLS_AND_MCP.md` / `docs/TOOLS_SPEC.md`。

`DesktopToolExecutor.runSkillScript` 只能执行 Python 已解析的 `files` bundle，不接受任意 shell script 字符串。实现必须 materialize 到 `Directory.systemTemp.createTemp('agent_skill_')`，用 `_joinInsideTemp` 防 path traversal，设置 `CLAUDE_SKILL_DIR` / `SKILL_DIR`，通过 `Process.run(exe, [scriptFile.path, ...args])` 执行，`includeParentEnvironment:false` 且环境只基于 `_cleanEnvironment`；finally 必须递归删除临时目录。`interpreter=auto` 只按扩展选择 `python3` / `node` / `bash` / `sh`，新增解释器必须有生产场景和测试覆盖。移动端本机不执行脚本，只能通过 PC worker 复用该 executor；无 PC worker 时应降级为 `read_skill_file` 文本资源查看。

测试：

- [test/core/services/desktop_tool_executor_skill_test.dart](../test/core/services/desktop_tool_executor_skill_test.dart) 覆盖 Skill 目录打包与临时 `CLAUDE_SKILL_DIR` 脚本执行。
