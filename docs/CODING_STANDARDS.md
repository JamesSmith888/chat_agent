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

## 主题

- 亮/暗/跟随系统三档，通过 `core/theme/theme_provider.dart` 的 `themeProvider` 管理
- 用户选择持久化到 SecureStorage，key 为 `theme_mode`
- 主题样式定义在 `core/theme/app_theme.dart`，风格参考 Google Material3

## UI 与样式规范

- 页面风格要求现代化，避免使用过时的 `AlertDialog` 作为复杂表单的输入框
- 新增/编辑页（MCP配置、Skills配置、API Key配置等）统一使用满屏效果（`MaterialPageRoute(fullscreenDialog: true)`）
- **大屏及桌面端适配**：表单页面需使用 `Align(alignment: Alignment.topCenter)` + `ConstrainedBox(maxWidth: 600/800)` 限制最大显示宽度，防止在大屏下水平过度拉伸；对于通过鼠标点击交互的桌面端列表项或展开卡片，建议动态取消移动端的点击涟漪动画（`splashFactory: NoSplash.splashFactory, highlightColor: Colors.transparent`），使体验贴近原生桌面应用。列表呈现需改用 `SliverGridDelegateWithMaxCrossAxisExtent` 自适应调整列数及卡片高宽比。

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
