import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('zh'),
  ];

  /// No description provided for @appName.
  ///
  /// In zh, this message translates to:
  /// **'AI 助手'**
  String get appName;

  /// No description provided for @loginTitle.
  ///
  /// In zh, this message translates to:
  /// **'登录'**
  String get loginTitle;

  /// No description provided for @loginSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'欢迎回来'**
  String get loginSubtitle;

  /// No description provided for @loginButton.
  ///
  /// In zh, this message translates to:
  /// **'登录'**
  String get loginButton;

  /// No description provided for @loginNoAccount.
  ///
  /// In zh, this message translates to:
  /// **'还没有账号？'**
  String get loginNoAccount;

  /// No description provided for @loginCreateAccount.
  ///
  /// In zh, this message translates to:
  /// **'立即注册'**
  String get loginCreateAccount;

  /// No description provided for @registerTitle.
  ///
  /// In zh, this message translates to:
  /// **'创建账号'**
  String get registerTitle;

  /// No description provided for @registerSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'加入 AI 助手'**
  String get registerSubtitle;

  /// No description provided for @registerButton.
  ///
  /// In zh, this message translates to:
  /// **'注册'**
  String get registerButton;

  /// No description provided for @registerHasAccount.
  ///
  /// In zh, this message translates to:
  /// **'已有账号？'**
  String get registerHasAccount;

  /// No description provided for @registerSignIn.
  ///
  /// In zh, this message translates to:
  /// **'去登录'**
  String get registerSignIn;

  /// No description provided for @fieldUsername.
  ///
  /// In zh, this message translates to:
  /// **'用户名'**
  String get fieldUsername;

  /// No description provided for @fieldUsernameHint.
  ///
  /// In zh, this message translates to:
  /// **'至少 3 个字符'**
  String get fieldUsernameHint;

  /// No description provided for @fieldEmail.
  ///
  /// In zh, this message translates to:
  /// **'邮箱'**
  String get fieldEmail;

  /// No description provided for @fieldPassword.
  ///
  /// In zh, this message translates to:
  /// **'密码'**
  String get fieldPassword;

  /// No description provided for @fieldPasswordHint.
  ///
  /// In zh, this message translates to:
  /// **'至少 8 个字符'**
  String get fieldPasswordHint;

  /// No description provided for @fieldConfirmPassword.
  ///
  /// In zh, this message translates to:
  /// **'确认密码'**
  String get fieldConfirmPassword;

  /// No description provided for @validationUsernameRequired.
  ///
  /// In zh, this message translates to:
  /// **'请输入用户名'**
  String get validationUsernameRequired;

  /// No description provided for @validationUsernameTooShort.
  ///
  /// In zh, this message translates to:
  /// **'用户名至少需要 3 个字符'**
  String get validationUsernameTooShort;

  /// No description provided for @validationUsernameTooLong.
  ///
  /// In zh, this message translates to:
  /// **'用户名最多 50 个字符'**
  String get validationUsernameTooLong;

  /// No description provided for @validationEmailRequired.
  ///
  /// In zh, this message translates to:
  /// **'请输入邮箱'**
  String get validationEmailRequired;

  /// No description provided for @validationEmailInvalid.
  ///
  /// In zh, this message translates to:
  /// **'请输入有效的邮箱地址'**
  String get validationEmailInvalid;

  /// No description provided for @validationPasswordRequired.
  ///
  /// In zh, this message translates to:
  /// **'请输入密码'**
  String get validationPasswordRequired;

  /// No description provided for @validationPasswordTooShort.
  ///
  /// In zh, this message translates to:
  /// **'密码至少需要 8 个字符'**
  String get validationPasswordTooShort;

  /// No description provided for @validationConfirmPasswordRequired.
  ///
  /// In zh, this message translates to:
  /// **'请再次输入密码'**
  String get validationConfirmPasswordRequired;

  /// No description provided for @validationPasswordMismatch.
  ///
  /// In zh, this message translates to:
  /// **'两次输入的密码不一致'**
  String get validationPasswordMismatch;

  /// No description provided for @chatTitle.
  ///
  /// In zh, this message translates to:
  /// **'AI 助手'**
  String get chatTitle;

  /// No description provided for @chatInputHint.
  ///
  /// In zh, this message translates to:
  /// **'输入消息...'**
  String get chatInputHint;

  /// No description provided for @composerHintSupplement.
  ///
  /// In zh, this message translates to:
  /// **'继续补充给 Agent…'**
  String get composerHintSupplement;

  /// No description provided for @supplementSendTooltip.
  ///
  /// In zh, this message translates to:
  /// **'发送补充（长按选择模式）'**
  String get supplementSendTooltip;

  /// No description provided for @supplementMenuSteer.
  ///
  /// In zh, this message translates to:
  /// **'立即注入到当前回合'**
  String get supplementMenuSteer;

  /// No description provided for @supplementMenuEnqueue.
  ///
  /// In zh, this message translates to:
  /// **'排队，结束后自动续发'**
  String get supplementMenuEnqueue;

  /// No description provided for @supplementAckedSteered.
  ///
  /// In zh, this message translates to:
  /// **'已注入当前回合'**
  String get supplementAckedSteered;

  /// No description provided for @supplementAckedEnqueued.
  ///
  /// In zh, this message translates to:
  /// **'已排队，结束后自动发送'**
  String get supplementAckedEnqueued;

  /// No description provided for @supplementBubbleBadge.
  ///
  /// In zh, this message translates to:
  /// **'↩ 补充'**
  String get supplementBubbleBadge;

  /// No description provided for @supplementBubbleAcknowledged.
  ///
  /// In zh, this message translates to:
  /// **'✓ 已采纳'**
  String get supplementBubbleAcknowledged;

  /// No description provided for @supplementBubbleAutoSent.
  ///
  /// In zh, this message translates to:
  /// **'↩ 自动续发'**
  String get supplementBubbleAutoSent;

  /// No description provided for @supplementRejectedQueueFull.
  ///
  /// In zh, this message translates to:
  /// **'补充队列已满，请稍后再试'**
  String get supplementRejectedQueueFull;

  /// No description provided for @supplementRejectedRateLimited.
  ///
  /// In zh, this message translates to:
  /// **'补充请求过于频繁，请稍后再试'**
  String get supplementRejectedRateLimited;

  /// No description provided for @supplementRejectedTextTooLong.
  ///
  /// In zh, this message translates to:
  /// **'补充内容过长'**
  String get supplementRejectedTextTooLong;

  /// No description provided for @agentLearnedUndo.
  ///
  /// In zh, this message translates to:
  /// **'撤销'**
  String get agentLearnedUndo;

  /// No description provided for @agentLearnedUndoSuccess.
  ///
  /// In zh, this message translates to:
  /// **'已撤销'**
  String get agentLearnedUndoSuccess;

  /// No description provided for @agentLearnedUndoFailed.
  ///
  /// In zh, this message translates to:
  /// **'撤销失败'**
  String get agentLearnedUndoFailed;

  /// No description provided for @chatWelcomeTitle.
  ///
  /// In zh, this message translates to:
  /// **'你好，我是你的 AI Agent'**
  String get chatWelcomeTitle;

  /// No description provided for @chatWelcomeSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'我可以帮你规划任务、检索资料、生成图文、运行代码、操控你的电脑或手机，并把经验沉淀为长期记忆。\n直接说出你的目标，我会自己挑选合适的技能与工具。'**
  String get chatWelcomeSubtitle;

  /// No description provided for @chatErrorSend.
  ///
  /// In zh, this message translates to:
  /// **'发送失败，请重试'**
  String get chatErrorSend;

  /// No description provided for @chatLoginPrompt.
  ///
  /// In zh, this message translates to:
  /// **'登录后可保存对话历史'**
  String get chatLoginPrompt;

  /// No description provided for @chatLoginButton.
  ///
  /// In zh, this message translates to:
  /// **'登录 / 注册'**
  String get chatLoginButton;

  /// No description provided for @chatAnonymousLimitTitle.
  ///
  /// In zh, this message translates to:
  /// **'免费次数已用完'**
  String get chatAnonymousLimitTitle;

  /// No description provided for @chatAnonymousLimitBody.
  ///
  /// In zh, this message translates to:
  /// **'登录后即可无限使用'**
  String get chatAnonymousLimitBody;

  /// No description provided for @chatAnonymousLimitAction.
  ///
  /// In zh, this message translates to:
  /// **'立即登录'**
  String get chatAnonymousLimitAction;

  /// No description provided for @chatAnonymousBannerRemaining.
  ///
  /// In zh, this message translates to:
  /// **'免费剩余 {count} 次'**
  String chatAnonymousBannerRemaining(int count);

  /// No description provided for @chatAnonymousBannerRegister.
  ///
  /// In zh, this message translates to:
  /// **'注册免费账号'**
  String get chatAnonymousBannerRegister;

  /// No description provided for @chatNewConversation.
  ///
  /// In zh, this message translates to:
  /// **'新对话'**
  String get chatNewConversation;

  /// No description provided for @chatHistory.
  ///
  /// In zh, this message translates to:
  /// **'历史对话'**
  String get chatHistory;

  /// No description provided for @chatHistoryEmpty.
  ///
  /// In zh, this message translates to:
  /// **'暂无历史对话'**
  String get chatHistoryEmpty;

  /// No description provided for @chatDeleteConversation.
  ///
  /// In zh, this message translates to:
  /// **'删除'**
  String get chatDeleteConversation;

  /// No description provided for @chatDeleteConversationConfirm.
  ///
  /// In zh, this message translates to:
  /// **'确认删除这条对话？'**
  String get chatDeleteConversationConfirm;

  /// No description provided for @chatTimeJustNow.
  ///
  /// In zh, this message translates to:
  /// **'刚刚'**
  String get chatTimeJustNow;

  /// No description provided for @chatTimeMinutesAgo.
  ///
  /// In zh, this message translates to:
  /// **'{count} 分钟前'**
  String chatTimeMinutesAgo(int count);

  /// No description provided for @chatTimeHoursAgo.
  ///
  /// In zh, this message translates to:
  /// **'{count} 小时前'**
  String chatTimeHoursAgo(int count);

  /// No description provided for @chatTimeDaysAgo.
  ///
  /// In zh, this message translates to:
  /// **'{count} 天前'**
  String chatTimeDaysAgo(int count);

  /// No description provided for @chatMessageActions.
  ///
  /// In zh, this message translates to:
  /// **'消息操作'**
  String get chatMessageActions;

  /// No description provided for @chatMessageCopy.
  ///
  /// In zh, this message translates to:
  /// **'复制'**
  String get chatMessageCopy;

  /// No description provided for @chatMessageCopied.
  ///
  /// In zh, this message translates to:
  /// **'已复制到剪贴板'**
  String get chatMessageCopied;

  /// No description provided for @chatMessageCopyPlainText.
  ///
  /// In zh, this message translates to:
  /// **'复制纯文本'**
  String get chatMessageCopyPlainText;

  /// No description provided for @chatMessageCopyMarkdown.
  ///
  /// In zh, this message translates to:
  /// **'复制 Markdown'**
  String get chatMessageCopyMarkdown;

  /// No description provided for @chatMessageEdit.
  ///
  /// In zh, this message translates to:
  /// **'编辑并重发'**
  String get chatMessageEdit;

  /// No description provided for @chatMessageEditing.
  ///
  /// In zh, this message translates to:
  /// **'正在编辑消息'**
  String get chatMessageEditing;

  /// No description provided for @chatMessageEditCancel.
  ///
  /// In zh, this message translates to:
  /// **'取消编辑'**
  String get chatMessageEditCancel;

  /// No description provided for @chatMessageRegenerate.
  ///
  /// In zh, this message translates to:
  /// **'重新生成'**
  String get chatMessageRegenerate;

  /// No description provided for @chatResumePlan.
  ///
  /// In zh, this message translates to:
  /// **'继续执行'**
  String get chatResumePlan;

  /// No description provided for @chatScrollToBottom.
  ///
  /// In zh, this message translates to:
  /// **'回到底部'**
  String get chatScrollToBottom;

  /// No description provided for @chatToolCallLabel.
  ///
  /// In zh, this message translates to:
  /// **'调用工具：{toolName}'**
  String chatToolCallLabel(String toolName);

  /// No description provided for @chatToolCallArgs.
  ///
  /// In zh, this message translates to:
  /// **'参数'**
  String get chatToolCallArgs;

  /// No description provided for @chatToolCallResult.
  ///
  /// In zh, this message translates to:
  /// **'结果'**
  String get chatToolCallResult;

  /// No description provided for @chatToolCallRunning.
  ///
  /// In zh, this message translates to:
  /// **'执行中...'**
  String get chatToolCallRunning;

  /// No description provided for @chatToolCallTerminated.
  ///
  /// In zh, this message translates to:
  /// **'已终止'**
  String get chatToolCallTerminated;

  /// No description provided for @chatSubagentProgressTitle.
  ///
  /// In zh, this message translates to:
  /// **'子 Agent 进度'**
  String get chatSubagentProgressTitle;

  /// No description provided for @settingsTitle.
  ///
  /// In zh, this message translates to:
  /// **'设置'**
  String get settingsTitle;

  /// No description provided for @settingsTheme.
  ///
  /// In zh, this message translates to:
  /// **'主题'**
  String get settingsTheme;

  /// No description provided for @settingsThemeLight.
  ///
  /// In zh, this message translates to:
  /// **'浅色'**
  String get settingsThemeLight;

  /// No description provided for @settingsThemeDark.
  ///
  /// In zh, this message translates to:
  /// **'深色'**
  String get settingsThemeDark;

  /// No description provided for @settingsThemeSystem.
  ///
  /// In zh, this message translates to:
  /// **'跟随系统'**
  String get settingsThemeSystem;

  /// No description provided for @settingsLanguage.
  ///
  /// In zh, this message translates to:
  /// **'语言'**
  String get settingsLanguage;

  /// No description provided for @settingsAccount.
  ///
  /// In zh, this message translates to:
  /// **'账号'**
  String get settingsAccount;

  /// No description provided for @settingsLogin.
  ///
  /// In zh, this message translates to:
  /// **'登录 / 注册'**
  String get settingsLogin;

  /// No description provided for @settingsLogout.
  ///
  /// In zh, this message translates to:
  /// **'退出登录'**
  String get settingsLogout;

  /// No description provided for @settingsLogoutConfirm.
  ///
  /// In zh, this message translates to:
  /// **'确认退出？'**
  String get settingsLogoutConfirm;

  /// No description provided for @settingsLogoutConfirmYes.
  ///
  /// In zh, this message translates to:
  /// **'退出'**
  String get settingsLogoutConfirmYes;

  /// No description provided for @settingsLogoutConfirmNo.
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get settingsLogoutConfirmNo;

  /// No description provided for @settingsUsername.
  ///
  /// In zh, this message translates to:
  /// **'用户名'**
  String get settingsUsername;

  /// No description provided for @settingsEmail.
  ///
  /// In zh, this message translates to:
  /// **'邮箱'**
  String get settingsEmail;

  /// No description provided for @commonCancel.
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get commonCancel;

  /// No description provided for @commonConfirm.
  ///
  /// In zh, this message translates to:
  /// **'确认'**
  String get commonConfirm;

  /// No description provided for @commonBack.
  ///
  /// In zh, this message translates to:
  /// **'返回'**
  String get commonBack;

  /// No description provided for @commonRetry.
  ///
  /// In zh, this message translates to:
  /// **'重试'**
  String get commonRetry;

  /// No description provided for @commonError.
  ///
  /// In zh, this message translates to:
  /// **'操作失败，请重试'**
  String get commonError;

  /// No description provided for @notificationViewDetails.
  ///
  /// In zh, this message translates to:
  /// **'查看详情'**
  String get notificationViewDetails;

  /// No description provided for @notificationCollapseDetails.
  ///
  /// In zh, this message translates to:
  /// **'收起详情'**
  String get notificationCollapseDetails;

  /// No description provided for @notificationDismiss.
  ///
  /// In zh, this message translates to:
  /// **'关闭'**
  String get notificationDismiss;

  /// No description provided for @mcpSettingsTitle.
  ///
  /// In zh, this message translates to:
  /// **'MCP 工具管理'**
  String get mcpSettingsTitle;

  /// No description provided for @mcpAddServer.
  ///
  /// In zh, this message translates to:
  /// **'添加服务器'**
  String get mcpAddServer;

  /// No description provided for @mcpServerName.
  ///
  /// In zh, this message translates to:
  /// **'名称'**
  String get mcpServerName;

  /// No description provided for @mcpServerNameHint.
  ///
  /// In zh, this message translates to:
  /// **'如：my-tool'**
  String get mcpServerNameHint;

  /// No description provided for @mcpServerNameRequired.
  ///
  /// In zh, this message translates to:
  /// **'请输入服务器名称'**
  String get mcpServerNameRequired;

  /// No description provided for @mcpServerUrl.
  ///
  /// In zh, this message translates to:
  /// **'服务器地址 (URL)'**
  String get mcpServerUrl;

  /// No description provided for @mcpServerUrlRequired.
  ///
  /// In zh, this message translates to:
  /// **'请输入服务器地址'**
  String get mcpServerUrlRequired;

  /// No description provided for @mcpServerUrlInvalid.
  ///
  /// In zh, this message translates to:
  /// **'请输入有效的 URL'**
  String get mcpServerUrlInvalid;

  /// No description provided for @mcpDeleteServer.
  ///
  /// In zh, this message translates to:
  /// **'删除'**
  String get mcpDeleteServer;

  /// No description provided for @mcpDeleteConfirm.
  ///
  /// In zh, this message translates to:
  /// **'删除服务器'**
  String get mcpDeleteConfirm;

  /// No description provided for @mcpDeleteConfirmBody.
  ///
  /// In zh, this message translates to:
  /// **'确认删除 \"{name}\"？'**
  String mcpDeleteConfirmBody(String name);

  /// No description provided for @mcpDeleteConfirmYes.
  ///
  /// In zh, this message translates to:
  /// **'删除'**
  String get mcpDeleteConfirmYes;

  /// No description provided for @mcpImportJson.
  ///
  /// In zh, this message translates to:
  /// **'导入 JSON'**
  String get mcpImportJson;

  /// No description provided for @mcpImportJsonHint.
  ///
  /// In zh, this message translates to:
  /// **'粘贴标准 mcpServers JSON 格式。远程服务器（url 字段）导入到此处；桌面端本地 stdio 服务器（command 字段）导入到「本地」标签页。'**
  String get mcpImportJsonHint;

  /// No description provided for @mcpImportPaste.
  ///
  /// In zh, this message translates to:
  /// **'从剪贴板粘贴'**
  String get mcpImportPaste;

  /// No description provided for @mcpImportConfirm.
  ///
  /// In zh, this message translates to:
  /// **'导入'**
  String get mcpImportConfirm;

  /// No description provided for @mcpImportInvalidJson.
  ///
  /// In zh, this message translates to:
  /// **'JSON 格式不正确，请检查后重试'**
  String get mcpImportInvalidJson;

  /// No description provided for @mcpImportSuccess.
  ///
  /// In zh, this message translates to:
  /// **'成功导入 {imported} 个，跳过 {skipped} 个已存在'**
  String mcpImportSuccess(int imported, int skipped);

  /// No description provided for @mcpImportCommandSkipped.
  ///
  /// In zh, this message translates to:
  /// **'另有 {count} 个本地命令类型不支持移动端已跳过'**
  String mcpImportCommandSkipped(int count);

  /// No description provided for @mcpEmptyTitle.
  ///
  /// In zh, this message translates to:
  /// **'尚未添加 MCP 工具'**
  String get mcpEmptyTitle;

  /// No description provided for @mcpEmptySubtitle.
  ///
  /// In zh, this message translates to:
  /// **'添加远程 MCP 服务器后，AI 助手即可使用其提供的工具'**
  String get mcpEmptySubtitle;

  /// No description provided for @mcpManageTools.
  ///
  /// In zh, this message translates to:
  /// **'MCP'**
  String get mcpManageTools;

  /// No description provided for @mcpDetailTitle.
  ///
  /// In zh, this message translates to:
  /// **'{name} 详情'**
  String mcpDetailTitle(String name);

  /// No description provided for @mcpDetailLoading.
  ///
  /// In zh, this message translates to:
  /// **'正在连接服务器...'**
  String get mcpDetailLoading;

  /// No description provided for @mcpDetailErrorRetry.
  ///
  /// In zh, this message translates to:
  /// **'连接失败，请重试'**
  String get mcpDetailErrorRetry;

  /// No description provided for @mcpDetailTools.
  ///
  /// In zh, this message translates to:
  /// **'工具 (Tools)'**
  String get mcpDetailTools;

  /// No description provided for @mcpDetailResources.
  ///
  /// In zh, this message translates to:
  /// **'资源 (Resources)'**
  String get mcpDetailResources;

  /// No description provided for @mcpDetailPrompts.
  ///
  /// In zh, this message translates to:
  /// **'提示词 (Prompts)'**
  String get mcpDetailPrompts;

  /// No description provided for @mcpDetailEmpty.
  ///
  /// In zh, this message translates to:
  /// **'无'**
  String get mcpDetailEmpty;

  /// No description provided for @mcpDetailToolsCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 个工具'**
  String mcpDetailToolsCount(int count);

  /// No description provided for @mcpDetailResourcesCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 个资源'**
  String mcpDetailResourcesCount(int count);

  /// No description provided for @mcpDetailPromptsCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 个提示词'**
  String mcpDetailPromptsCount(int count);

  /// No description provided for @mcpDetailNoDescription.
  ///
  /// In zh, this message translates to:
  /// **'暂无描述'**
  String get mcpDetailNoDescription;

  /// No description provided for @mcpDetailViewDetails.
  ///
  /// In zh, this message translates to:
  /// **'查看详情'**
  String get mcpDetailViewDetails;

  /// No description provided for @settingsAbout.
  ///
  /// In zh, this message translates to:
  /// **'关于'**
  String get settingsAbout;

  /// No description provided for @settingsVersion.
  ///
  /// In zh, this message translates to:
  /// **'版本'**
  String get settingsVersion;

  /// No description provided for @settingsCheckUpdate.
  ///
  /// In zh, this message translates to:
  /// **'检查更新'**
  String get settingsCheckUpdate;

  /// No description provided for @settingsCheckUpdateNew.
  ///
  /// In zh, this message translates to:
  /// **'发现新版本 {version}'**
  String settingsCheckUpdateNew(String version);

  /// No description provided for @settingsUpdateAvailableTitle.
  ///
  /// In zh, this message translates to:
  /// **'发现新版本'**
  String get settingsUpdateAvailableTitle;

  /// No description provided for @settingsUpdateAvailableContent.
  ///
  /// In zh, this message translates to:
  /// **'新版本 {version} 已发布。'**
  String settingsUpdateAvailableContent(String version);

  /// No description provided for @settingsUpdateViewRelease.
  ///
  /// In zh, this message translates to:
  /// **'查看更新'**
  String get settingsUpdateViewRelease;

  /// No description provided for @settingsUpdateLater.
  ///
  /// In zh, this message translates to:
  /// **'稍后'**
  String get settingsUpdateLater;

  /// No description provided for @settingsCheckUpdateUpToDate.
  ///
  /// In zh, this message translates to:
  /// **'已是最新版本'**
  String get settingsCheckUpdateUpToDate;

  /// No description provided for @settingsCheckUpdateError.
  ///
  /// In zh, this message translates to:
  /// **'检查失败，请重试'**
  String get settingsCheckUpdateError;

  /// No description provided for @settingsUpdateNow.
  ///
  /// In zh, this message translates to:
  /// **'立即更新'**
  String get settingsUpdateNow;

  /// No description provided for @settingsUpdateDownloading.
  ///
  /// In zh, this message translates to:
  /// **'正在下载... {progress}%'**
  String settingsUpdateDownloading(int progress);

  /// No description provided for @settingsUpdateReadyToInstall.
  ///
  /// In zh, this message translates to:
  /// **'下载完成，可以安装'**
  String get settingsUpdateReadyToInstall;

  /// No description provided for @settingsUpdateInstallNow.
  ///
  /// In zh, this message translates to:
  /// **'立即安装'**
  String get settingsUpdateInstallNow;

  /// No description provided for @settingsUpdateInstallLater.
  ///
  /// In zh, this message translates to:
  /// **'稍后安装'**
  String get settingsUpdateInstallLater;

  /// No description provided for @settingsUpdateCancelDownload.
  ///
  /// In zh, this message translates to:
  /// **'取消下载'**
  String get settingsUpdateCancelDownload;

  /// No description provided for @settingsUpdateOpenDmg.
  ///
  /// In zh, this message translates to:
  /// **'打开安装包'**
  String get settingsUpdateOpenDmg;

  /// No description provided for @settingsUpdateOpenDmgLater.
  ///
  /// In zh, this message translates to:
  /// **'稍后安装'**
  String get settingsUpdateOpenDmgLater;

  /// No description provided for @settingsUpdateMacOsReadyHint.
  ///
  /// In zh, this message translates to:
  /// **'点击「打开安装包」后，将应用拖入 Applications 文件夹即可完成安装。'**
  String get settingsUpdateMacOsReadyHint;

  /// No description provided for @skillsSettingsTitle.
  ///
  /// In zh, this message translates to:
  /// **'Agent 技能管理'**
  String get skillsSettingsTitle;

  /// No description provided for @skillsManageSkills.
  ///
  /// In zh, this message translates to:
  /// **'Agent Skills/技能'**
  String get skillsManageSkills;

  /// No description provided for @skillsAddSkill.
  ///
  /// In zh, this message translates to:
  /// **'添加技能'**
  String get skillsAddSkill;

  /// No description provided for @skillsSkillName.
  ///
  /// In zh, this message translates to:
  /// **'名称'**
  String get skillsSkillName;

  /// No description provided for @skillsSkillNameHint.
  ///
  /// In zh, this message translates to:
  /// **'如：code-review'**
  String get skillsSkillNameHint;

  /// No description provided for @skillsSkillNameRequired.
  ///
  /// In zh, this message translates to:
  /// **'请输入技能名称'**
  String get skillsSkillNameRequired;

  /// No description provided for @skillsSkillNameInvalid.
  ///
  /// In zh, this message translates to:
  /// **'只能包含小写字母、数字和连字符，且须以字母开头'**
  String get skillsSkillNameInvalid;

  /// No description provided for @skillsSkillDescription.
  ///
  /// In zh, this message translates to:
  /// **'描述'**
  String get skillsSkillDescription;

  /// No description provided for @skillsSkillDescriptionHint.
  ///
  /// In zh, this message translates to:
  /// **'说明这个技能的用途和适用场景'**
  String get skillsSkillDescriptionHint;

  /// No description provided for @skillsSkillDescriptionRequired.
  ///
  /// In zh, this message translates to:
  /// **'请输入技能描述'**
  String get skillsSkillDescriptionRequired;

  /// No description provided for @skillsSkillBody.
  ///
  /// In zh, this message translates to:
  /// **'技能指令（Markdown）'**
  String get skillsSkillBody;

  /// No description provided for @skillsSkillBodyHint.
  ///
  /// In zh, this message translates to:
  /// **'使用 Markdown 格式描述技能的详细指令...'**
  String get skillsSkillBodyHint;

  /// No description provided for @skillsSkillBodySourceMode.
  ///
  /// In zh, this message translates to:
  /// **'原文'**
  String get skillsSkillBodySourceMode;

  /// No description provided for @skillsSkillBodyPreviewMode.
  ///
  /// In zh, this message translates to:
  /// **'预览'**
  String get skillsSkillBodyPreviewMode;

  /// No description provided for @skillsSkillBodyPreviewEmpty.
  ///
  /// In zh, this message translates to:
  /// **'暂无技能指令可预览'**
  String get skillsSkillBodyPreviewEmpty;

  /// No description provided for @skillsDeleteSkill.
  ///
  /// In zh, this message translates to:
  /// **'删除'**
  String get skillsDeleteSkill;

  /// No description provided for @skillsDeleteConfirm.
  ///
  /// In zh, this message translates to:
  /// **'删除技能'**
  String get skillsDeleteConfirm;

  /// No description provided for @skillsDeleteConfirmBody.
  ///
  /// In zh, this message translates to:
  /// **'确认删除 \"{name}\"？'**
  String skillsDeleteConfirmBody(String name);

  /// No description provided for @skillsDeleteConfirmYes.
  ///
  /// In zh, this message translates to:
  /// **'删除'**
  String get skillsDeleteConfirmYes;

  /// No description provided for @skillsEditSkill.
  ///
  /// In zh, this message translates to:
  /// **'编辑技能'**
  String get skillsEditSkill;

  /// No description provided for @skillsSave.
  ///
  /// In zh, this message translates to:
  /// **'保存'**
  String get skillsSave;

  /// No description provided for @skillsEmptyTitle.
  ///
  /// In zh, this message translates to:
  /// **'尚未添加自定义技能'**
  String get skillsEmptyTitle;

  /// No description provided for @skillsEmptySubtitle.
  ///
  /// In zh, this message translates to:
  /// **'添加技能后，AI 助手可以按需加载专属指令，更精准地执行特定任务'**
  String get skillsEmptySubtitle;

  /// No description provided for @skillsImportSkillMd.
  ///
  /// In zh, this message translates to:
  /// **'导入 SKILL.md'**
  String get skillsImportSkillMd;

  /// No description provided for @skillsImportSkillMdHint.
  ///
  /// In zh, this message translates to:
  /// **'粘贴 SKILL.md 文件内容，系统将自动解析名称和描述'**
  String get skillsImportSkillMdHint;

  /// No description provided for @skillsImportInvalidFormat.
  ///
  /// In zh, this message translates to:
  /// **'格式不正确，请确保包含有效的 YAML frontmatter（name 和 description 字段）'**
  String get skillsImportInvalidFormat;

  /// No description provided for @skillsFiles.
  ///
  /// In zh, this message translates to:
  /// **'附属文件（Tier 3）'**
  String get skillsFiles;

  /// No description provided for @skillsFilesHint.
  ///
  /// In zh, this message translates to:
  /// **'按需加载的参考文档、脚本等，Agent 可通过 read_skill_file 工具读取'**
  String get skillsFilesHint;

  /// No description provided for @skillsAddFile.
  ///
  /// In zh, this message translates to:
  /// **'添加文件'**
  String get skillsAddFile;

  /// No description provided for @skillsEditFile.
  ///
  /// In zh, this message translates to:
  /// **'编辑文件'**
  String get skillsEditFile;

  /// No description provided for @skillsFileName.
  ///
  /// In zh, this message translates to:
  /// **'文件路径'**
  String get skillsFileName;

  /// No description provided for @skillsFileNameHint.
  ///
  /// In zh, this message translates to:
  /// **'如：references/api.md 或 scripts/extract.py'**
  String get skillsFileNameHint;

  /// No description provided for @skillsFileNameRequired.
  ///
  /// In zh, this message translates to:
  /// **'请输入文件路径'**
  String get skillsFileNameRequired;

  /// No description provided for @skillsFileNameInvalid.
  ///
  /// In zh, this message translates to:
  /// **'路径不能包含 .. 或以 / 开头'**
  String get skillsFileNameInvalid;

  /// No description provided for @skillsFileContent.
  ///
  /// In zh, this message translates to:
  /// **'文件内容'**
  String get skillsFileContent;

  /// No description provided for @skillsFileContentHint.
  ///
  /// In zh, this message translates to:
  /// **'输入文件内容（支持任意文本格式）'**
  String get skillsFileContentHint;

  /// No description provided for @skillsFileContentRequired.
  ///
  /// In zh, this message translates to:
  /// **'请输入文件内容'**
  String get skillsFileContentRequired;

  /// No description provided for @skillsFileDeleteConfirm.
  ///
  /// In zh, this message translates to:
  /// **'确认删除该文件？'**
  String get skillsFileDeleteConfirm;

  /// No description provided for @skillsFileSaved.
  ///
  /// In zh, this message translates to:
  /// **'文件已保存'**
  String get skillsFileSaved;

  /// No description provided for @skillsOptionalFields.
  ///
  /// In zh, this message translates to:
  /// **'可选字段（遵循 Agent Skills 规范）'**
  String get skillsOptionalFields;

  /// No description provided for @skillsLicense.
  ///
  /// In zh, this message translates to:
  /// **'许可证'**
  String get skillsLicense;

  /// No description provided for @skillsLicenseHint.
  ///
  /// In zh, this message translates to:
  /// **'如：MIT、Apache-2.0'**
  String get skillsLicenseHint;

  /// No description provided for @skillsCompatibility.
  ///
  /// In zh, this message translates to:
  /// **'环境要求'**
  String get skillsCompatibility;

  /// No description provided for @skillsCompatibilityHint.
  ///
  /// In zh, this message translates to:
  /// **'如：需要 Python 3.14+、macOS only'**
  String get skillsCompatibilityHint;

  /// No description provided for @skillsAllowedTools.
  ///
  /// In zh, this message translates to:
  /// **'允许的工具'**
  String get skillsAllowedTools;

  /// No description provided for @skillsAllowedToolsHint.
  ///
  /// In zh, this message translates to:
  /// **'逗号分隔的工具名，如：web_search, fetch_url'**
  String get skillsAllowedToolsHint;

  /// No description provided for @skillsMetadata.
  ///
  /// In zh, this message translates to:
  /// **'运行时配置'**
  String get skillsMetadata;

  /// No description provided for @skillsMetadataEmpty.
  ///
  /// In zh, this message translates to:
  /// **'无运行时配置'**
  String get skillsMetadataEmpty;

  /// No description provided for @skillsAllowedToolsBadge.
  ///
  /// In zh, this message translates to:
  /// **'限工具'**
  String get skillsAllowedToolsBadge;

  /// No description provided for @skillsMetadataBadge.
  ///
  /// In zh, this message translates to:
  /// **'配置'**
  String get skillsMetadataBadge;

  /// No description provided for @skillsFileSaving.
  ///
  /// In zh, this message translates to:
  /// **'正在保存文件…'**
  String get skillsFileSaving;

  /// No description provided for @skillsScriptNotSupported.
  ///
  /// In zh, this message translates to:
  /// **'技能指令可正常使用；scripts/ 脚本执行功能暂未实现'**
  String get skillsScriptNotSupported;

  /// No description provided for @apiconfigTitle.
  ///
  /// In zh, this message translates to:
  /// **'AI 模型配置'**
  String get apiconfigTitle;

  /// No description provided for @apiconfigManage.
  ///
  /// In zh, this message translates to:
  /// **'大模型服务商(API Key)'**
  String get apiconfigManage;

  /// No description provided for @apiconfigAdd.
  ///
  /// In zh, this message translates to:
  /// **'添加配置'**
  String get apiconfigAdd;

  /// No description provided for @apiconfigProvider.
  ///
  /// In zh, this message translates to:
  /// **'供应商'**
  String get apiconfigProvider;

  /// No description provided for @apiconfigApiKey.
  ///
  /// In zh, this message translates to:
  /// **'API Key'**
  String get apiconfigApiKey;

  /// No description provided for @apiconfigApiKeyHint.
  ///
  /// In zh, this message translates to:
  /// **'输入你的 API Key'**
  String get apiconfigApiKeyHint;

  /// No description provided for @apiconfigApiKeyRequired.
  ///
  /// In zh, this message translates to:
  /// **'请输入 API Key'**
  String get apiconfigApiKeyRequired;

  /// No description provided for @apiconfigPasteFromClipboard.
  ///
  /// In zh, this message translates to:
  /// **'从剪贴板粘贴'**
  String get apiconfigPasteFromClipboard;

  /// No description provided for @apiconfigBaseUrl.
  ///
  /// In zh, this message translates to:
  /// **'自定义 API 地址 (Base URL)'**
  String get apiconfigBaseUrl;

  /// No description provided for @apiconfigBaseUrlHint.
  ///
  /// In zh, this message translates to:
  /// **'如：https://api.example.com/v1'**
  String get apiconfigBaseUrlHint;

  /// No description provided for @apiconfigBaseUrlRequired.
  ///
  /// In zh, this message translates to:
  /// **'自定义网关需要填写 API 地址'**
  String get apiconfigBaseUrlRequired;

  /// No description provided for @apiconfigValidateAndFetch.
  ///
  /// In zh, this message translates to:
  /// **'验证密钥并获取模型列表'**
  String get apiconfigValidateAndFetch;

  /// No description provided for @apiconfigModel.
  ///
  /// In zh, this message translates to:
  /// **'模型'**
  String get apiconfigModel;

  /// No description provided for @apiconfigModelHint.
  ///
  /// In zh, this message translates to:
  /// **'选择模型'**
  String get apiconfigModelHint;

  /// No description provided for @apiconfigModelRequired.
  ///
  /// In zh, this message translates to:
  /// **'请选择模型'**
  String get apiconfigModelRequired;

  /// No description provided for @apiconfigSave.
  ///
  /// In zh, this message translates to:
  /// **'保存'**
  String get apiconfigSave;

  /// No description provided for @apiconfigAdvancedOptions.
  ///
  /// In zh, this message translates to:
  /// **'高级选项'**
  String get apiconfigAdvancedOptions;

  /// No description provided for @apiconfigLabel.
  ///
  /// In zh, this message translates to:
  /// **'备注名称'**
  String get apiconfigLabel;

  /// No description provided for @apiconfigLabelHint.
  ///
  /// In zh, this message translates to:
  /// **'可选，便于区分该配置'**
  String get apiconfigLabelHint;

  /// No description provided for @apiconfigSwitchKey.
  ///
  /// In zh, this message translates to:
  /// **'切换 Key'**
  String get apiconfigSwitchKey;

  /// No description provided for @apiconfigActive.
  ///
  /// In zh, this message translates to:
  /// **'使用中'**
  String get apiconfigActive;

  /// No description provided for @apiconfigActivate.
  ///
  /// In zh, this message translates to:
  /// **'使用此配置'**
  String get apiconfigActivate;

  /// No description provided for @apiconfigNeedsUpdate.
  ///
  /// In zh, this message translates to:
  /// **'API Key 已失效，请更新'**
  String get apiconfigNeedsUpdate;

  /// No description provided for @apiconfigDelete.
  ///
  /// In zh, this message translates to:
  /// **'删除'**
  String get apiconfigDelete;

  /// No description provided for @apiconfigDeleteConfirm.
  ///
  /// In zh, this message translates to:
  /// **'删除配置'**
  String get apiconfigDeleteConfirm;

  /// No description provided for @apiconfigDeleteConfirmBody.
  ///
  /// In zh, this message translates to:
  /// **'确认删除 \"{provider}\" 的配置？'**
  String apiconfigDeleteConfirmBody(String provider);

  /// No description provided for @apiconfigDeleteConfirmYes.
  ///
  /// In zh, this message translates to:
  /// **'删除'**
  String get apiconfigDeleteConfirmYes;

  /// No description provided for @apiconfigDeactivate.
  ///
  /// In zh, this message translates to:
  /// **'停用'**
  String get apiconfigDeactivate;

  /// No description provided for @apiconfigDeactivateConfirm.
  ///
  /// In zh, this message translates to:
  /// **'停用此配置'**
  String get apiconfigDeactivateConfirm;

  /// No description provided for @apiconfigDeactivateConfirmBody.
  ///
  /// In zh, this message translates to:
  /// **'将停用自有 Key，后续对话恢复使用平台默认模型。配置会保留，可随时重新启用。'**
  String get apiconfigDeactivateConfirmBody;

  /// No description provided for @apiconfigSavedAndActivated.
  ///
  /// In zh, this message translates to:
  /// **'配置已保存并启用'**
  String get apiconfigSavedAndActivated;

  /// No description provided for @apiconfigSavedOfferUse.
  ///
  /// In zh, this message translates to:
  /// **'配置已保存。'**
  String get apiconfigSavedOfferUse;

  /// No description provided for @apiconfigUseNow.
  ///
  /// In zh, this message translates to:
  /// **'立即使用'**
  String get apiconfigUseNow;

  /// No description provided for @apiconfigEdit.
  ///
  /// In zh, this message translates to:
  /// **'编辑配置'**
  String get apiconfigEdit;

  /// No description provided for @apiconfigCurrentKey.
  ///
  /// In zh, this message translates to:
  /// **'当前密钥'**
  String get apiconfigCurrentKey;

  /// No description provided for @apiconfigKeepKeyHint.
  ///
  /// In zh, this message translates to:
  /// **'新密钥（留空则保持原密钥不变）'**
  String get apiconfigKeepKeyHint;

  /// No description provided for @apiconfigValidateWithNewKey.
  ///
  /// In zh, this message translates to:
  /// **'验证并更新模型列表'**
  String get apiconfigValidateWithNewKey;

  /// No description provided for @chatApiConfigOwn.
  ///
  /// In zh, this message translates to:
  /// **'自有•{provider}'**
  String chatApiConfigOwn(String provider);

  /// No description provided for @chatApiConfigDefault.
  ///
  /// In zh, this message translates to:
  /// **'默认'**
  String get chatApiConfigDefault;

  /// No description provided for @apiconfigSelectProvider.
  ///
  /// In zh, this message translates to:
  /// **'选择供应商'**
  String get apiconfigSelectProvider;

  /// No description provided for @apiconfigSelectModel.
  ///
  /// In zh, this message translates to:
  /// **'选择模型'**
  String get apiconfigSelectModel;

  /// No description provided for @apiconfigShowMore.
  ///
  /// In zh, this message translates to:
  /// **'展开更多 {count} 个'**
  String apiconfigShowMore(int count);

  /// No description provided for @apiconfigSearchModel.
  ///
  /// In zh, this message translates to:
  /// **'搜索模型...'**
  String get apiconfigSearchModel;

  /// No description provided for @apiconfigNoMatchingModels.
  ///
  /// In zh, this message translates to:
  /// **'无匹配模型'**
  String get apiconfigNoMatchingModels;

  /// No description provided for @apiconfigShowLess.
  ///
  /// In zh, this message translates to:
  /// **'收起'**
  String get apiconfigShowLess;

  /// No description provided for @apiconfigCustomModelHint.
  ///
  /// In zh, this message translates to:
  /// **'输入模型名称，如 gpt-4o'**
  String get apiconfigCustomModelHint;

  /// No description provided for @apiconfigCustomModelEmpty.
  ///
  /// In zh, this message translates to:
  /// **'该服务未提供模型列表，请手动输入模型名称'**
  String get apiconfigCustomModelEmpty;

  /// No description provided for @apiconfigVisionModel.
  ///
  /// In zh, this message translates to:
  /// **'视觉模型'**
  String get apiconfigVisionModel;

  /// No description provided for @apiconfigVisionModelHint.
  ///
  /// In zh, this message translates to:
  /// **'用于图片内容分析的专用模型，未设置则使用对话模型'**
  String get apiconfigVisionModelHint;

  /// No description provided for @apiconfigVisionModelUseCurrent.
  ///
  /// In zh, this message translates to:
  /// **'一键使用当前模型'**
  String get apiconfigVisionModelUseCurrent;

  /// No description provided for @apiconfigVisionModelNotSet.
  ///
  /// In zh, this message translates to:
  /// **'未设置'**
  String get apiconfigVisionModelNotSet;

  /// No description provided for @apiconfigContextWindow.
  ///
  /// In zh, this message translates to:
  /// **'上下文窗口'**
  String get apiconfigContextWindow;

  /// No description provided for @apiconfigContextWindowHint.
  ///
  /// In zh, this message translates to:
  /// **'模型最大输入 token 数。留空则由系统根据厂商接口返回或内置识别表自动推断。'**
  String get apiconfigContextWindowHint;

  /// No description provided for @apiconfigContextWindowEditHint.
  ///
  /// In zh, this message translates to:
  /// **'Token 数（例如 200000）'**
  String get apiconfigContextWindowEditHint;

  /// No description provided for @apiconfigContextWindowReset.
  ///
  /// In zh, this message translates to:
  /// **'恢复为自动'**
  String get apiconfigContextWindowReset;

  /// No description provided for @apiconfigContextWindowSourceApi.
  ///
  /// In zh, this message translates to:
  /// **'来自厂商'**
  String get apiconfigContextWindowSourceApi;

  /// No description provided for @apiconfigContextWindowSourceInferred.
  ///
  /// In zh, this message translates to:
  /// **'推断值'**
  String get apiconfigContextWindowSourceInferred;

  /// No description provided for @apiconfigContextWindowSourceManual.
  ///
  /// In zh, this message translates to:
  /// **'手动设置'**
  String get apiconfigContextWindowSourceManual;

  /// No description provided for @apiconfigContextWindowSourceUnknown.
  ///
  /// In zh, this message translates to:
  /// **'未知'**
  String get apiconfigContextWindowSourceUnknown;

  /// No description provided for @apiconfigContextWindowInvalid.
  ///
  /// In zh, this message translates to:
  /// **'请输入正整数（最大 2,000,000）'**
  String get apiconfigContextWindowInvalid;

  /// No description provided for @apiconfigEmptyTitle.
  ///
  /// In zh, this message translates to:
  /// **'尚未添加 API Key 配置'**
  String get apiconfigEmptyTitle;

  /// No description provided for @apiconfigEmptySubtitle.
  ///
  /// In zh, this message translates to:
  /// **'添加你自己的 API Key，使用指定供应商和模型与 AI 对话'**
  String get apiconfigEmptySubtitle;

  /// No description provided for @mcpHelpTitle.
  ///
  /// In zh, this message translates to:
  /// **'什么是 MCP？'**
  String get mcpHelpTitle;

  /// No description provided for @mcpHelpContent.
  ///
  /// In zh, this message translates to:
  /// **'MCP (Model Context Protocol) 是一种让 AI 能够使用外部工具的协议。比如你可以配置一个能够读取本地文件、搜索网页或者查询数据库的工具，AI 在需要的时候就会自动使用它们来帮助你完成任务。'**
  String get mcpHelpContent;

  /// No description provided for @skillsHelpTitle.
  ///
  /// In zh, this message translates to:
  /// **'什么是 Agent Skills？'**
  String get skillsHelpTitle;

  /// No description provided for @skillsHelpContent.
  ///
  /// In zh, this message translates to:
  /// **'Agent Skills 是给 AI 预先设定的特有技能或工作流程。通俗地说，你可以把一些你经常让 AI 做的复杂任务写成一个「剧本」，之后只需要一句话触发，AI 就会按照剧本自动思考并一步步执行。'**
  String get skillsHelpContent;

  /// No description provided for @attachmentPickerTitle.
  ///
  /// In zh, this message translates to:
  /// **'添加附件'**
  String get attachmentPickerTitle;

  /// No description provided for @attachmentPickerImage.
  ///
  /// In zh, this message translates to:
  /// **'图片'**
  String get attachmentPickerImage;

  /// No description provided for @attachmentPickerCamera.
  ///
  /// In zh, this message translates to:
  /// **'拍照'**
  String get attachmentPickerCamera;

  /// No description provided for @attachmentPickerDocument.
  ///
  /// In zh, this message translates to:
  /// **'文档'**
  String get attachmentPickerDocument;

  /// No description provided for @attachmentPickerAudio.
  ///
  /// In zh, this message translates to:
  /// **'音频'**
  String get attachmentPickerAudio;

  /// No description provided for @attachmentSizeExceeded.
  ///
  /// In zh, this message translates to:
  /// **'文件过大，已跳过（最大 7 MB）'**
  String get attachmentSizeExceeded;

  /// No description provided for @attachmentCountExceeded.
  ///
  /// In zh, this message translates to:
  /// **'附件数量已达上限（最多 10 个）'**
  String get attachmentCountExceeded;

  /// No description provided for @clipboardPasteUnsupportedFile.
  ///
  /// In zh, this message translates to:
  /// **'剪贴板中的文件暂不支持，请选择 docx、xlsx、xls、txt、md 或 csv 文档。'**
  String get clipboardPasteUnsupportedFile;

  /// No description provided for @clipboardPastePartialUnsupported.
  ///
  /// In zh, this message translates to:
  /// **'部分剪贴板文件因格式或大小限制未添加。'**
  String get clipboardPastePartialUnsupported;

  /// No description provided for @settingsAiConfig.
  ///
  /// In zh, this message translates to:
  /// **'AI 配置'**
  String get settingsAiConfig;

  /// No description provided for @settingsAppearance.
  ///
  /// In zh, this message translates to:
  /// **'外观'**
  String get settingsAppearance;

  /// No description provided for @settingsDangerZone.
  ///
  /// In zh, this message translates to:
  /// **'危险区域'**
  String get settingsDangerZone;

  /// No description provided for @settingsPersonalization.
  ///
  /// In zh, this message translates to:
  /// **'个性化'**
  String get settingsPersonalization;

  /// No description provided for @settingsGroupCapabilities.
  ///
  /// In zh, this message translates to:
  /// **'AI 能力'**
  String get settingsGroupCapabilities;

  /// No description provided for @settingsGroupCapabilitiesHint.
  ///
  /// In zh, this message translates to:
  /// **'扩展模型能用的工具与提示词'**
  String get settingsGroupCapabilitiesHint;

  /// No description provided for @settingsGroupData.
  ///
  /// In zh, this message translates to:
  /// **'数据与隐私'**
  String get settingsGroupData;

  /// No description provided for @settingsGroupDataHint.
  ///
  /// In zh, this message translates to:
  /// **'管理你的密钥、记忆与通知'**
  String get settingsGroupDataHint;

  /// No description provided for @settingsGroupAdvanced.
  ///
  /// In zh, this message translates to:
  /// **'高级'**
  String get settingsGroupAdvanced;

  /// No description provided for @settingsGroupAdvancedHint.
  ///
  /// In zh, this message translates to:
  /// **'远程设备、工具授权与平台特性'**
  String get settingsGroupAdvancedHint;

  /// No description provided for @languageZh.
  ///
  /// In zh, this message translates to:
  /// **'中文'**
  String get languageZh;

  /// No description provided for @languageEn.
  ///
  /// In zh, this message translates to:
  /// **'EN'**
  String get languageEn;

  /// No description provided for @systemPromptTitle.
  ///
  /// In zh, this message translates to:
  /// **'自定义提示词'**
  String get systemPromptTitle;

  /// No description provided for @systemPromptManage.
  ///
  /// In zh, this message translates to:
  /// **'自定义提示词'**
  String get systemPromptManage;

  /// No description provided for @systemPromptHelpTitle.
  ///
  /// In zh, this message translates to:
  /// **'什么是自定义提示词？'**
  String get systemPromptHelpTitle;

  /// No description provided for @systemPromptHelpContent.
  ///
  /// In zh, this message translates to:
  /// **'自定义提示词会在每次对话开始前自动注入，用于调整 AI 的回复风格、语气或设定特定角色。例如：请始终用简洁的中文回答，或你是一个专业的法律顾问。留空则使用默认行为。'**
  String get systemPromptHelpContent;

  /// No description provided for @systemPromptPageTitle.
  ///
  /// In zh, this message translates to:
  /// **'自定义提示词'**
  String get systemPromptPageTitle;

  /// No description provided for @systemPromptHint.
  ///
  /// In zh, this message translates to:
  /// **'例如：请始终用简洁的中文回答，回复时使用 Markdown 格式...'**
  String get systemPromptHint;

  /// No description provided for @systemPromptPlaceholder.
  ///
  /// In zh, this message translates to:
  /// **'未设置，使用默认行为'**
  String get systemPromptPlaceholder;

  /// No description provided for @systemPromptSave.
  ///
  /// In zh, this message translates to:
  /// **'保存'**
  String get systemPromptSave;

  /// No description provided for @systemPromptClear.
  ///
  /// In zh, this message translates to:
  /// **'清除'**
  String get systemPromptClear;

  /// No description provided for @systemPromptSaved.
  ///
  /// In zh, this message translates to:
  /// **'已保存'**
  String get systemPromptSaved;

  /// No description provided for @systemPromptCleared.
  ///
  /// In zh, this message translates to:
  /// **'已清除'**
  String get systemPromptCleared;

  /// No description provided for @systemPromptCharCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} / {max} 字符'**
  String systemPromptCharCount(int count, int max);

  /// No description provided for @onboardingWelcomeTitle.
  ///
  /// In zh, this message translates to:
  /// **'欢迎使用 AI 助手'**
  String get onboardingWelcomeTitle;

  /// No description provided for @onboardingAiDisclosureTitle.
  ///
  /// In zh, this message translates to:
  /// **'AI 内容说明'**
  String get onboardingAiDisclosureTitle;

  /// No description provided for @onboardingAiDisclosureBody.
  ///
  /// In zh, this message translates to:
  /// **'本应用通过第三方 AI 服务（如 DeepSeek、OpenAI 等）生成回复。AI 生成的内容可能不准确，请勿将其用于专业医疗、法律或金融决策。内容不代表开发者立场。'**
  String get onboardingAiDisclosureBody;

  /// No description provided for @onboardingAgeConfirm.
  ///
  /// In zh, this message translates to:
  /// **'我确认我已年满 18 周岁'**
  String get onboardingAgeConfirm;

  /// No description provided for @onboardingTermsPrefix.
  ///
  /// In zh, this message translates to:
  /// **'我已阅读并同意'**
  String get onboardingTermsPrefix;

  /// No description provided for @onboardingPrivacyPolicy.
  ///
  /// In zh, this message translates to:
  /// **'隐私政策'**
  String get onboardingPrivacyPolicy;

  /// No description provided for @onboardingTermsAnd.
  ///
  /// In zh, this message translates to:
  /// **'和'**
  String get onboardingTermsAnd;

  /// No description provided for @onboardingTermsOfService.
  ///
  /// In zh, this message translates to:
  /// **'服务条款'**
  String get onboardingTermsOfService;

  /// No description provided for @onboardingGetStarted.
  ///
  /// In zh, this message translates to:
  /// **'开始使用'**
  String get onboardingGetStarted;

  /// No description provided for @settingsLegal.
  ///
  /// In zh, this message translates to:
  /// **'隐私与法律'**
  String get settingsLegal;

  /// No description provided for @settingsPrivacyPolicy.
  ///
  /// In zh, this message translates to:
  /// **'隐私政策'**
  String get settingsPrivacyPolicy;

  /// No description provided for @settingsTermsOfService.
  ///
  /// In zh, this message translates to:
  /// **'服务条款'**
  String get settingsTermsOfService;

  /// No description provided for @settingsDeleteAccount.
  ///
  /// In zh, this message translates to:
  /// **'删除账号'**
  String get settingsDeleteAccount;

  /// No description provided for @settingsDeleteAccountConfirmTitle.
  ///
  /// In zh, this message translates to:
  /// **'确认删除账号'**
  String get settingsDeleteAccountConfirmTitle;

  /// No description provided for @settingsDeleteAccountConfirmBody.
  ///
  /// In zh, this message translates to:
  /// **'此操作将永久删除你的账号及所有相关数据，且无法撤销。请输入密码以确认：'**
  String get settingsDeleteAccountConfirmBody;

  /// No description provided for @settingsDeleteAccountPasswordHint.
  ///
  /// In zh, this message translates to:
  /// **'输入密码'**
  String get settingsDeleteAccountPasswordHint;

  /// No description provided for @settingsDeleteAccountConfirmYes.
  ///
  /// In zh, this message translates to:
  /// **'永久删除'**
  String get settingsDeleteAccountConfirmYes;

  /// No description provided for @settingsDeleteAccountSuccess.
  ///
  /// In zh, this message translates to:
  /// **'账号已删除'**
  String get settingsDeleteAccountSuccess;

  /// No description provided for @interruptToolAuthTitle.
  ///
  /// In zh, this message translates to:
  /// **'操作授权申请'**
  String get interruptToolAuthTitle;

  /// No description provided for @interruptApprove.
  ///
  /// In zh, this message translates to:
  /// **'授权'**
  String get interruptApprove;

  /// No description provided for @interruptDeny.
  ///
  /// In zh, this message translates to:
  /// **'拒绝'**
  String get interruptDeny;

  /// No description provided for @interruptRiskHigh.
  ///
  /// In zh, this message translates to:
  /// **'高风险'**
  String get interruptRiskHigh;

  /// No description provided for @interruptRiskMedium.
  ///
  /// In zh, this message translates to:
  /// **'中风险'**
  String get interruptRiskMedium;

  /// No description provided for @interruptRiskLow.
  ///
  /// In zh, this message translates to:
  /// **'低风险'**
  String get interruptRiskLow;

  /// No description provided for @interruptClarificationTitle.
  ///
  /// In zh, this message translates to:
  /// **'需要更多信息'**
  String get interruptClarificationTitle;

  /// No description provided for @interruptSubmit.
  ///
  /// In zh, this message translates to:
  /// **'提交'**
  String get interruptSubmit;

  /// No description provided for @interruptCancel.
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get interruptCancel;

  /// No description provided for @interruptResuming.
  ///
  /// In zh, this message translates to:
  /// **'正在继续...'**
  String get interruptResuming;

  /// No description provided for @interruptCustomOptionHint.
  ///
  /// In zh, this message translates to:
  /// **'请填写自定义内容'**
  String get interruptCustomOptionHint;

  /// No description provided for @interruptOtherOption.
  ///
  /// In zh, this message translates to:
  /// **'其他（请说明）'**
  String get interruptOtherOption;

  /// No description provided for @interruptConfirmYes.
  ///
  /// In zh, this message translates to:
  /// **'是'**
  String get interruptConfirmYes;

  /// No description provided for @interruptConfirmNo.
  ///
  /// In zh, this message translates to:
  /// **'否'**
  String get interruptConfirmNo;

  /// No description provided for @mcpRequiresAuth.
  ///
  /// In zh, this message translates to:
  /// **'需要授权'**
  String get mcpRequiresAuth;

  /// No description provided for @mcpRequiresAuthHint.
  ///
  /// In zh, this message translates to:
  /// **'启用后，AI 调用此服务器的工具前会先请求用户授权'**
  String get mcpRequiresAuthHint;

  /// No description provided for @mcpHeaders.
  ///
  /// In zh, this message translates to:
  /// **'自定义请求头'**
  String get mcpHeaders;

  /// No description provided for @mcpHeadersHint.
  ///
  /// In zh, this message translates to:
  /// **'用于身份认证的 HTTP 头，如 Authorization、X-API-Key 等'**
  String get mcpHeadersHint;

  /// No description provided for @mcpAddHeader.
  ///
  /// In zh, this message translates to:
  /// **'添加请求头'**
  String get mcpAddHeader;

  /// No description provided for @mcpEditHeader.
  ///
  /// In zh, this message translates to:
  /// **'编辑请求头'**
  String get mcpEditHeader;

  /// No description provided for @mcpHeaderKey.
  ///
  /// In zh, this message translates to:
  /// **'Header 名称'**
  String get mcpHeaderKey;

  /// No description provided for @mcpHeaderKeyHint.
  ///
  /// In zh, this message translates to:
  /// **'如：Authorization、X-API-Key'**
  String get mcpHeaderKeyHint;

  /// No description provided for @mcpHeaderValue.
  ///
  /// In zh, this message translates to:
  /// **'Header 值'**
  String get mcpHeaderValue;

  /// No description provided for @mcpHeaderValueHint.
  ///
  /// In zh, this message translates to:
  /// **'如：Bearer your-token-here'**
  String get mcpHeaderValueHint;

  /// No description provided for @mcpHeaderKeyRequired.
  ///
  /// In zh, this message translates to:
  /// **'请输入 Header 名称'**
  String get mcpHeaderKeyRequired;

  /// No description provided for @mcpHeaderValueRequired.
  ///
  /// In zh, this message translates to:
  /// **'请输入 Header 值'**
  String get mcpHeaderValueRequired;

  /// No description provided for @mcpHeadersCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 个自定义请求头'**
  String mcpHeadersCount(int count);

  /// No description provided for @mcpEdit.
  ///
  /// In zh, this message translates to:
  /// **'编辑服务器'**
  String get mcpEdit;

  /// No description provided for @mcpCommonHeaderBearerToken.
  ///
  /// In zh, this message translates to:
  /// **'Authorization: Bearer Token'**
  String get mcpCommonHeaderBearerToken;

  /// No description provided for @mcpCommonHeaderApiKey.
  ///
  /// In zh, this message translates to:
  /// **'X-API-Key'**
  String get mcpCommonHeaderApiKey;

  /// No description provided for @mcpRemoteServersTab.
  ///
  /// In zh, this message translates to:
  /// **'远程'**
  String get mcpRemoteServersTab;

  /// No description provided for @mcpLocalServersTab.
  ///
  /// In zh, this message translates to:
  /// **'本地'**
  String get mcpLocalServersTab;

  /// No description provided for @mcpLocalAddServer.
  ///
  /// In zh, this message translates to:
  /// **'添加本地服务器'**
  String get mcpLocalAddServer;

  /// No description provided for @mcpLocalEmptyTitle.
  ///
  /// In zh, this message translates to:
  /// **'暂无本地 MCP 服务器'**
  String get mcpLocalEmptyTitle;

  /// No description provided for @mcpLocalEmptySubtitle.
  ///
  /// In zh, this message translates to:
  /// **'添加本地 stdio MCP 服务器（如 npx @modelcontextprotocol/server-filesystem），让 AI 在您的 PC 上使用工具'**
  String get mcpLocalEmptySubtitle;

  /// No description provided for @mcpLocalServerCommand.
  ///
  /// In zh, this message translates to:
  /// **'命令'**
  String get mcpLocalServerCommand;

  /// No description provided for @mcpLocalServerCommandHint.
  ///
  /// In zh, this message translates to:
  /// **'如 npx、uvx、python 或绝对路径'**
  String get mcpLocalServerCommandHint;

  /// No description provided for @mcpLocalServerCommandRequired.
  ///
  /// In zh, this message translates to:
  /// **'请输入命令'**
  String get mcpLocalServerCommandRequired;

  /// No description provided for @mcpLocalServerArgs.
  ///
  /// In zh, this message translates to:
  /// **'参数'**
  String get mcpLocalServerArgs;

  /// No description provided for @mcpLocalServerArgsHint.
  ///
  /// In zh, this message translates to:
  /// **'如 -y @modelcontextprotocol/server-filesystem ~/Desktop'**
  String get mcpLocalServerArgsHint;

  /// No description provided for @mcpLocalServerRunning.
  ///
  /// In zh, this message translates to:
  /// **'运行中'**
  String get mcpLocalServerRunning;

  /// No description provided for @mcpLocalServerStopped.
  ///
  /// In zh, this message translates to:
  /// **'已停止'**
  String get mcpLocalServerStopped;

  /// No description provided for @mcpLocalServerStarting.
  ///
  /// In zh, this message translates to:
  /// **'启动中'**
  String get mcpLocalServerStarting;

  /// No description provided for @mcpLocalServerError.
  ///
  /// In zh, this message translates to:
  /// **'错误'**
  String get mcpLocalServerError;

  /// No description provided for @mcpLocalServerStart.
  ///
  /// In zh, this message translates to:
  /// **'启动'**
  String get mcpLocalServerStart;

  /// No description provided for @mcpLocalServerStop.
  ///
  /// In zh, this message translates to:
  /// **'停止'**
  String get mcpLocalServerStop;

  /// No description provided for @mcpLocalDeleteServer.
  ///
  /// In zh, this message translates to:
  /// **'删除'**
  String get mcpLocalDeleteServer;

  /// No description provided for @mcpLocalDeleteConfirm.
  ///
  /// In zh, this message translates to:
  /// **'删除服务器'**
  String get mcpLocalDeleteConfirm;

  /// No description provided for @mcpLocalDeleteConfirmBody.
  ///
  /// In zh, this message translates to:
  /// **'删除 \"{name}\"？'**
  String mcpLocalDeleteConfirmBody(String name);

  /// No description provided for @mcpLocalDeleteConfirmYes.
  ///
  /// In zh, this message translates to:
  /// **'删除'**
  String get mcpLocalDeleteConfirmYes;

  /// No description provided for @mcpLocalToolsCount.
  ///
  /// In zh, this message translates to:
  /// **'已就绪 {count} 个工具'**
  String mcpLocalToolsCount(int count);

  /// No description provided for @mcpImportJsonHintWithLocal.
  ///
  /// In zh, this message translates to:
  /// **'粘贴标准 mcpServers JSON。支持远程服务器（url 字段）和本地 stdio 服务器（command 字段）。'**
  String get mcpImportJsonHintWithLocal;

  /// No description provided for @memoryTitle.
  ///
  /// In zh, this message translates to:
  /// **'记忆管理'**
  String get memoryTitle;

  /// No description provided for @memoryManage.
  ///
  /// In zh, this message translates to:
  /// **'AI 记忆'**
  String get memoryManage;

  /// No description provided for @memoryEmptyTitle.
  ///
  /// In zh, this message translates to:
  /// **'还没有存储任何记忆'**
  String get memoryEmptyTitle;

  /// No description provided for @memoryEmptySubtitle.
  ///
  /// In zh, this message translates to:
  /// **'AI 助手会在对话中自动学习并记住重要信息'**
  String get memoryEmptySubtitle;

  /// No description provided for @memoryDeleteError.
  ///
  /// In zh, this message translates to:
  /// **'删除失败，请重试'**
  String get memoryDeleteError;

  /// No description provided for @memoryClearAll.
  ///
  /// In zh, this message translates to:
  /// **'清除全部'**
  String get memoryClearAll;

  /// No description provided for @memoryClearAllConfirm.
  ///
  /// In zh, this message translates to:
  /// **'确认清除所有记忆？此操作无法撤销。'**
  String get memoryClearAllConfirm;

  /// No description provided for @memoryClearAllSuccess.
  ///
  /// In zh, this message translates to:
  /// **'全部记忆已清除'**
  String get memoryClearAllSuccess;

  /// No description provided for @memoryTypeAll.
  ///
  /// In zh, this message translates to:
  /// **'全部'**
  String get memoryTypeAll;

  /// No description provided for @memoryTypeProfile.
  ///
  /// In zh, this message translates to:
  /// **'个人信息'**
  String get memoryTypeProfile;

  /// No description provided for @memoryTypeNote.
  ///
  /// In zh, this message translates to:
  /// **'备注'**
  String get memoryTypeNote;

  /// No description provided for @memoryTypeEpisodic.
  ///
  /// In zh, this message translates to:
  /// **'历史事件'**
  String get memoryTypeEpisodic;

  /// No description provided for @memoryTypeProcedural.
  ///
  /// In zh, this message translates to:
  /// **'行为规则'**
  String get memoryTypeProcedural;

  /// No description provided for @memoryTypeSummary.
  ///
  /// In zh, this message translates to:
  /// **'对话摘要'**
  String get memoryTypeSummary;

  /// No description provided for @chatTokens.
  ///
  /// In zh, this message translates to:
  /// **'tokens'**
  String get chatTokens;

  /// No description provided for @chatTokenUsageDetail.
  ///
  /// In zh, this message translates to:
  /// **'Token 用量'**
  String get chatTokenUsageDetail;

  /// No description provided for @chatTokenInput.
  ///
  /// In zh, this message translates to:
  /// **'输入 Tokens'**
  String get chatTokenInput;

  /// No description provided for @chatTokenOutput.
  ///
  /// In zh, this message translates to:
  /// **'输出 Tokens'**
  String get chatTokenOutput;

  /// No description provided for @chatTokenThinking.
  ///
  /// In zh, this message translates to:
  /// **'思考 Tokens'**
  String get chatTokenThinking;

  /// No description provided for @chatTokenTotal.
  ///
  /// In zh, this message translates to:
  /// **'合计'**
  String get chatTokenTotal;

  /// No description provided for @chatContextWindow.
  ///
  /// In zh, this message translates to:
  /// **'上下文窗口'**
  String get chatContextWindow;

  /// No description provided for @chatContextUsed.
  ///
  /// In zh, this message translates to:
  /// **'已使用'**
  String get chatContextUsed;

  /// No description provided for @chatContextWindowUsage.
  ///
  /// In zh, this message translates to:
  /// **'{used} / {total}'**
  String chatContextWindowUsage(String used, String total);

  /// No description provided for @chatContextWindowDetail.
  ///
  /// In zh, this message translates to:
  /// **'上下文窗口使用情况'**
  String get chatContextWindowDetail;

  /// No description provided for @chatContextWindowSize.
  ///
  /// In zh, this message translates to:
  /// **'模型上下文大小'**
  String get chatContextWindowSize;

  /// No description provided for @chatContextWindowUsagePercent.
  ///
  /// In zh, this message translates to:
  /// **'已使用 {percent}%'**
  String chatContextWindowUsagePercent(String percent);

  /// No description provided for @chatContextWindowUnknown.
  ///
  /// In zh, this message translates to:
  /// **'未知模型上限'**
  String get chatContextWindowUnknown;

  /// No description provided for @chatTokenConversationTotal.
  ///
  /// In zh, this message translates to:
  /// **'对话累计'**
  String get chatTokenConversationTotal;

  /// No description provided for @chatTokenConversationTurns.
  ///
  /// In zh, this message translates to:
  /// **'{count}轮'**
  String chatTokenConversationTurns(int count);

  /// No description provided for @chatStreamingContext.
  ///
  /// In zh, this message translates to:
  /// **'上下文 {percent}'**
  String chatStreamingContext(String percent);

  /// No description provided for @chatStreamingToolRound.
  ///
  /// In zh, this message translates to:
  /// **'工具轮次 {round}'**
  String chatStreamingToolRound(int round);

  /// No description provided for @settingsChangePassword.
  ///
  /// In zh, this message translates to:
  /// **'修改密码'**
  String get settingsChangePassword;

  /// No description provided for @changePasswordTitle.
  ///
  /// In zh, this message translates to:
  /// **'修改密码'**
  String get changePasswordTitle;

  /// No description provided for @changePasswordCurrentPassword.
  ///
  /// In zh, this message translates to:
  /// **'当前密码'**
  String get changePasswordCurrentPassword;

  /// No description provided for @changePasswordNewPassword.
  ///
  /// In zh, this message translates to:
  /// **'新密码'**
  String get changePasswordNewPassword;

  /// No description provided for @changePasswordConfirmPassword.
  ///
  /// In zh, this message translates to:
  /// **'确认新密码'**
  String get changePasswordConfirmPassword;

  /// No description provided for @changePasswordSave.
  ///
  /// In zh, this message translates to:
  /// **'保存'**
  String get changePasswordSave;

  /// No description provided for @changePasswordSuccess.
  ///
  /// In zh, this message translates to:
  /// **'密码已修改，其他设备将在下次刷新时自动退出'**
  String get changePasswordSuccess;

  /// No description provided for @changePasswordCurrentRequired.
  ///
  /// In zh, this message translates to:
  /// **'请输入当前密码'**
  String get changePasswordCurrentRequired;

  /// No description provided for @changePasswordNewRequired.
  ///
  /// In zh, this message translates to:
  /// **'请输入新密码'**
  String get changePasswordNewRequired;

  /// No description provided for @changePasswordNewTooShort.
  ///
  /// In zh, this message translates to:
  /// **'新密码至少需要 8 个字符'**
  String get changePasswordNewTooShort;

  /// No description provided for @changePasswordConfirmRequired.
  ///
  /// In zh, this message translates to:
  /// **'请再次输入新密码'**
  String get changePasswordConfirmRequired;

  /// No description provided for @changePasswordMismatch.
  ///
  /// In zh, this message translates to:
  /// **'两次输入的密码不一致'**
  String get changePasswordMismatch;

  /// No description provided for @retryButton.
  ///
  /// In zh, this message translates to:
  /// **'重试'**
  String get retryButton;

  /// No description provided for @marketplaceTitle.
  ///
  /// In zh, this message translates to:
  /// **'扩展市场'**
  String get marketplaceTitle;

  /// No description provided for @marketplaceAll.
  ///
  /// In zh, this message translates to:
  /// **'全部'**
  String get marketplaceAll;

  /// No description provided for @marketplaceSkill.
  ///
  /// In zh, this message translates to:
  /// **'Skills'**
  String get marketplaceSkill;

  /// No description provided for @marketplaceSearch.
  ///
  /// In zh, this message translates to:
  /// **'搜索扩展...'**
  String get marketplaceSearch;

  /// No description provided for @marketplaceCategories.
  ///
  /// In zh, this message translates to:
  /// **'分类'**
  String get marketplaceCategories;

  /// No description provided for @marketplaceSortPopular.
  ///
  /// In zh, this message translates to:
  /// **'最热门'**
  String get marketplaceSortPopular;

  /// No description provided for @marketplaceSortNewest.
  ///
  /// In zh, this message translates to:
  /// **'最新'**
  String get marketplaceSortNewest;

  /// No description provided for @marketplaceSortRating.
  ///
  /// In zh, this message translates to:
  /// **'评分最高'**
  String get marketplaceSortRating;

  /// No description provided for @marketplaceTotal.
  ///
  /// In zh, this message translates to:
  /// **'共 {count} 个'**
  String marketplaceTotal(int count);

  /// No description provided for @marketplaceInstall.
  ///
  /// In zh, this message translates to:
  /// **'安装'**
  String get marketplaceInstall;

  /// No description provided for @marketplaceInstalled.
  ///
  /// In zh, this message translates to:
  /// **'已安装'**
  String get marketplaceInstalled;

  /// No description provided for @marketplaceBuiltin.
  ///
  /// In zh, this message translates to:
  /// **'内置'**
  String get marketplaceBuiltin;

  /// No description provided for @marketplaceUninstall.
  ///
  /// In zh, this message translates to:
  /// **'移除'**
  String get marketplaceUninstall;

  /// No description provided for @marketplaceInstallSuccess.
  ///
  /// In zh, this message translates to:
  /// **'安装成功'**
  String get marketplaceInstallSuccess;

  /// No description provided for @marketplaceManageSkills.
  ///
  /// In zh, this message translates to:
  /// **'管理技能'**
  String get marketplaceManageSkills;

  /// No description provided for @marketplaceUninstallSuccess.
  ///
  /// In zh, this message translates to:
  /// **'已移除'**
  String get marketplaceUninstallSuccess;

  /// No description provided for @marketplaceInstallFailed.
  ///
  /// In zh, this message translates to:
  /// **'安装失败'**
  String get marketplaceInstallFailed;

  /// No description provided for @marketplaceRating.
  ///
  /// In zh, this message translates to:
  /// **'用户评分'**
  String get marketplaceRating;

  /// No description provided for @marketplaceRateThis.
  ///
  /// In zh, this message translates to:
  /// **'为这个扩展评分'**
  String get marketplaceRateThis;

  /// No description provided for @marketplaceYourRating.
  ///
  /// In zh, this message translates to:
  /// **'您的评分'**
  String get marketplaceYourRating;

  /// No description provided for @marketplaceFeatured.
  ///
  /// In zh, this message translates to:
  /// **'精选推荐'**
  String get marketplaceFeatured;

  /// No description provided for @marketplaceExplore.
  ///
  /// In zh, this message translates to:
  /// **'全部扩展'**
  String get marketplaceExplore;

  /// No description provided for @marketplaceDescription.
  ///
  /// In zh, this message translates to:
  /// **'简介'**
  String get marketplaceDescription;

  /// No description provided for @marketplaceServerUrl.
  ///
  /// In zh, this message translates to:
  /// **'服务器 URL'**
  String get marketplaceServerUrl;

  /// No description provided for @marketplaceRequiresAuth.
  ///
  /// In zh, this message translates to:
  /// **'需要用户授权后方可使用'**
  String get marketplaceRequiresAuth;

  /// No description provided for @marketplaceTags.
  ///
  /// In zh, this message translates to:
  /// **'标签'**
  String get marketplaceTags;

  /// No description provided for @marketplaceAuthor.
  ///
  /// In zh, this message translates to:
  /// **'作者'**
  String get marketplaceAuthor;

  /// No description provided for @marketplaceNoItems.
  ///
  /// In zh, this message translates to:
  /// **'暂无内容'**
  String get marketplaceNoItems;

  /// No description provided for @marketplaceEndOfList.
  ///
  /// In zh, this message translates to:
  /// **'已加载全部'**
  String get marketplaceEndOfList;

  /// No description provided for @marketplaceBrowseMarket.
  ///
  /// In zh, this message translates to:
  /// **'浏览市场'**
  String get marketplaceBrowseMarket;

  /// No description provided for @marketplaceRegistriesTitle.
  ///
  /// In zh, this message translates to:
  /// **'第三方市场'**
  String get marketplaceRegistriesTitle;

  /// No description provided for @marketplaceRegistriesSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'以下是社区维护的 MCP 与 Skills 第三方扩展市场，您可以在其中发现更多优质扩展。'**
  String get marketplaceRegistriesSubtitle;

  /// No description provided for @marketplaceOpenInBrowser.
  ///
  /// In zh, this message translates to:
  /// **'在浏览器中打开'**
  String get marketplaceOpenInBrowser;

  /// No description provided for @marketplaceOpenFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法打开链接'**
  String get marketplaceOpenFailed;

  /// No description provided for @marketplaceRegistryTypeBoth.
  ///
  /// In zh, this message translates to:
  /// **'MCP & Skills'**
  String get marketplaceRegistryTypeBoth;

  /// No description provided for @websearchTitle.
  ///
  /// In zh, this message translates to:
  /// **'网络搜索'**
  String get websearchTitle;

  /// No description provided for @websearchInfoTitle.
  ///
  /// In zh, this message translates to:
  /// **'关于网络搜索'**
  String get websearchInfoTitle;

  /// No description provided for @websearchInfoBody.
  ///
  /// In zh, this message translates to:
  /// **'配置付费搜索 API Key 可获得更好的搜索质量。未配置时自动使用 DuckDuckGo（免费，无需 API Key）。'**
  String get websearchInfoBody;

  /// No description provided for @websearchAddKey.
  ///
  /// In zh, this message translates to:
  /// **'添加搜索 Key'**
  String get websearchAddKey;

  /// No description provided for @websearchEditKey.
  ///
  /// In zh, this message translates to:
  /// **'编辑搜索 Key'**
  String get websearchEditKey;

  /// No description provided for @websearchProviderLabel.
  ///
  /// In zh, this message translates to:
  /// **'搜索供应商'**
  String get websearchProviderLabel;

  /// No description provided for @websearchApiKeyLabel.
  ///
  /// In zh, this message translates to:
  /// **'API Key'**
  String get websearchApiKeyLabel;

  /// No description provided for @websearchApiKeyHint.
  ///
  /// In zh, this message translates to:
  /// **'输入 API Key'**
  String get websearchApiKeyHint;

  /// No description provided for @websearchApiKeyRequired.
  ///
  /// In zh, this message translates to:
  /// **'请输入 API Key'**
  String get websearchApiKeyRequired;

  /// No description provided for @websearchActive.
  ///
  /// In zh, this message translates to:
  /// **'当前使用'**
  String get websearchActive;

  /// No description provided for @websearchActivate.
  ///
  /// In zh, this message translates to:
  /// **'启用'**
  String get websearchActivate;

  /// No description provided for @websearchDeactivate.
  ///
  /// In zh, this message translates to:
  /// **'停用（改用 DuckDuckGo）'**
  String get websearchDeactivate;

  /// No description provided for @websearchSaveSuccess.
  ///
  /// In zh, this message translates to:
  /// **'搜索配置已保存'**
  String get websearchSaveSuccess;

  /// No description provided for @websearchDeleteTitle.
  ///
  /// In zh, this message translates to:
  /// **'删除搜索配置'**
  String get websearchDeleteTitle;

  /// No description provided for @websearchDeleteBody.
  ///
  /// In zh, this message translates to:
  /// **'确认删除 {provider} 的配置？'**
  String websearchDeleteBody(String provider);

  /// No description provided for @websearchEmpty.
  ///
  /// In zh, this message translates to:
  /// **'暂无搜索配置，默认使用 DuckDuckGo 免费搜索'**
  String get websearchEmpty;

  /// No description provided for @chatCitationsTitle.
  ///
  /// In zh, this message translates to:
  /// **'参考来源 ({count})'**
  String chatCitationsTitle(int count);

  /// No description provided for @actionCancel.
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get actionCancel;

  /// No description provided for @actionDelete.
  ///
  /// In zh, this message translates to:
  /// **'删除'**
  String get actionDelete;

  /// No description provided for @actionSave.
  ///
  /// In zh, this message translates to:
  /// **'保存'**
  String get actionSave;

  /// No description provided for @actionEdit.
  ///
  /// In zh, this message translates to:
  /// **'编辑'**
  String get actionEdit;

  /// No description provided for @actionRetry.
  ///
  /// In zh, this message translates to:
  /// **'重试'**
  String get actionRetry;

  /// No description provided for @genericError.
  ///
  /// In zh, this message translates to:
  /// **'操作失败，请重试'**
  String get genericError;

  /// No description provided for @subscriptionsTitle.
  ///
  /// In zh, this message translates to:
  /// **'订阅推送'**
  String get subscriptionsTitle;

  /// No description provided for @subscriptionsEmpty.
  ///
  /// In zh, this message translates to:
  /// **'还没有订阅'**
  String get subscriptionsEmpty;

  /// No description provided for @subscriptionsEmptyHint.
  ///
  /// In zh, this message translates to:
  /// **'点击右下角 + 新建，或在聊天中对话 AI 创建'**
  String get subscriptionsEmptyHint;

  /// No description provided for @newSubscription.
  ///
  /// In zh, this message translates to:
  /// **'新建订阅'**
  String get newSubscription;

  /// No description provided for @subscriptionName.
  ///
  /// In zh, this message translates to:
  /// **'名称'**
  String get subscriptionName;

  /// No description provided for @subscriptionPrompt.
  ///
  /// In zh, this message translates to:
  /// **'内容指令（告诉 AI 要搜索什么）'**
  String get subscriptionPrompt;

  /// No description provided for @daily.
  ///
  /// In zh, this message translates to:
  /// **'每天'**
  String get daily;

  /// No description provided for @weekly.
  ///
  /// In zh, this message translates to:
  /// **'每周'**
  String get weekly;

  /// No description provided for @dayOfWeek.
  ///
  /// In zh, this message translates to:
  /// **'推送星期'**
  String get dayOfWeek;

  /// No description provided for @deliveryTime.
  ///
  /// In zh, this message translates to:
  /// **'推送时间'**
  String get deliveryTime;

  /// No description provided for @deleteSubscriptionTitle.
  ///
  /// In zh, this message translates to:
  /// **'删除订阅'**
  String get deleteSubscriptionTitle;

  /// No description provided for @deleteSubscriptionContent.
  ///
  /// In zh, this message translates to:
  /// **'确定删除订阅「{name}」吗？'**
  String deleteSubscriptionContent(String name);

  /// No description provided for @inboxTitle.
  ///
  /// In zh, this message translates to:
  /// **'消息收件箱'**
  String get inboxTitle;

  /// No description provided for @inboxEmpty.
  ///
  /// In zh, this message translates to:
  /// **'收件箱为空'**
  String get inboxEmpty;

  /// No description provided for @markAllRead.
  ///
  /// In zh, this message translates to:
  /// **'全部已读'**
  String get markAllRead;

  /// No description provided for @continueInChat.
  ///
  /// In zh, this message translates to:
  /// **'在对话中继续'**
  String get continueInChat;

  /// No description provided for @sources.
  ///
  /// In zh, this message translates to:
  /// **'参考来源'**
  String get sources;

  /// No description provided for @aiSuggestionsEnabled.
  ///
  /// In zh, this message translates to:
  /// **'AI 个性化建议'**
  String get aiSuggestionsEnabled;

  /// No description provided for @settingsTaskNotification.
  ///
  /// In zh, this message translates to:
  /// **'任务完成通知'**
  String get settingsTaskNotification;

  /// No description provided for @settingsTaskNotificationSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'App 在后台时，Agent 完成任务发送系统通知'**
  String get settingsTaskNotificationSubtitle;

  /// No description provided for @retry.
  ///
  /// In zh, this message translates to:
  /// **'重试'**
  String get retry;

  /// No description provided for @requiredField.
  ///
  /// In zh, this message translates to:
  /// **'请填写必填项'**
  String get requiredField;

  /// No description provided for @editSubscription.
  ///
  /// In zh, this message translates to:
  /// **'编辑订阅'**
  String get editSubscription;

  /// No description provided for @selectDayOfWeek.
  ///
  /// In zh, this message translates to:
  /// **'请选择推送星期'**
  String get selectDayOfWeek;

  /// No description provided for @cancel.
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In zh, this message translates to:
  /// **'删除'**
  String get delete;

  /// No description provided for @save.
  ///
  /// In zh, this message translates to:
  /// **'保存'**
  String get save;

  /// No description provided for @voiceInputListening.
  ///
  /// In zh, this message translates to:
  /// **'正在聆听...'**
  String get voiceInputListening;

  /// No description provided for @voiceInputNotAvailable.
  ///
  /// In zh, this message translates to:
  /// **'设备未配置语音识别服务，请在系统设置中开启语音输入'**
  String get voiceInputNotAvailable;

  /// No description provided for @voiceInputPermissionDenied.
  ///
  /// In zh, this message translates to:
  /// **'需要麦克风权限才能使用语音输入'**
  String get voiceInputPermissionDenied;

  /// No description provided for @voiceInputError.
  ///
  /// In zh, this message translates to:
  /// **'语音识别出错，请重试'**
  String get voiceInputError;

  /// No description provided for @androidAgentControlTitle.
  ///
  /// In zh, this message translates to:
  /// **'Android Agent 控制'**
  String get androidAgentControlTitle;

  /// No description provided for @androidAgentControlEnabled.
  ///
  /// In zh, this message translates to:
  /// **'无障碍服务已启用'**
  String get androidAgentControlEnabled;

  /// No description provided for @androidAgentControlDisabled.
  ///
  /// In zh, this message translates to:
  /// **'未启用 — 点击前往系统设置开启'**
  String get androidAgentControlDisabled;

  /// No description provided for @androidAccessibilityHint.
  ///
  /// In zh, this message translates to:
  /// **'Agent 需要无障碍服务权限才能操作手机'**
  String get androidAccessibilityHint;

  /// No description provided for @androidAccessibilityHintAction.
  ///
  /// In zh, this message translates to:
  /// **'去开启'**
  String get androidAccessibilityHintAction;

  /// No description provided for @pipAgentRunning.
  ///
  /// In zh, this message translates to:
  /// **'Agent 执行中…'**
  String get pipAgentRunning;

  /// No description provided for @pipAgentDone.
  ///
  /// In zh, this message translates to:
  /// **'执行完成'**
  String get pipAgentDone;

  /// No description provided for @overlayPermissionTitle.
  ///
  /// In zh, this message translates to:
  /// **'悬浮窗权限'**
  String get overlayPermissionTitle;

  /// No description provided for @overlayPermissionEnabled.
  ///
  /// In zh, this message translates to:
  /// **'Agent 执行时可显示悬浮状态窗口'**
  String get overlayPermissionEnabled;

  /// No description provided for @overlayPermissionDisabled.
  ///
  /// In zh, this message translates to:
  /// **'未授权 — 点击前往系统设置开启'**
  String get overlayPermissionDisabled;

  /// No description provided for @codeBlockCopy.
  ///
  /// In zh, this message translates to:
  /// **'复制'**
  String get codeBlockCopy;

  /// No description provided for @codeBlockCopied.
  ///
  /// In zh, this message translates to:
  /// **'已复制'**
  String get codeBlockCopied;

  /// No description provided for @mermaidDiagramLabel.
  ///
  /// In zh, this message translates to:
  /// **'Mermaid 流程图'**
  String get mermaidDiagramLabel;

  /// No description provided for @thinkingLabel.
  ///
  /// In zh, this message translates to:
  /// **'思考过程'**
  String get thinkingLabel;

  /// No description provided for @thinkingCollapse.
  ///
  /// In zh, this message translates to:
  /// **'收起'**
  String get thinkingCollapse;

  /// No description provided for @thinkingExpand.
  ///
  /// In zh, this message translates to:
  /// **'展开'**
  String get thinkingExpand;

  /// No description provided for @skillDetailSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'Agent 技能'**
  String get skillDetailSubtitle;

  /// No description provided for @skillDetailInstructionsLabel.
  ///
  /// In zh, this message translates to:
  /// **'技能指令'**
  String get skillDetailInstructionsLabel;

  /// No description provided for @skillDetailBuiltinNote.
  ///
  /// In zh, this message translates to:
  /// **'Agent 内置技能，无需额外配置即可使用。'**
  String get skillDetailBuiltinNote;

  /// No description provided for @remoteDevicesTitle.
  ///
  /// In zh, this message translates to:
  /// **'远程 PC 设备'**
  String get remoteDevicesTitle;

  /// No description provided for @remoteDevicesRefresh.
  ///
  /// In zh, this message translates to:
  /// **'刷新'**
  String get remoteDevicesRefresh;

  /// No description provided for @remoteDevicesEmpty.
  ///
  /// In zh, this message translates to:
  /// **'当前没有在线的 PC 设备\n\n在 PC 端登录账号后，Agent 将自动连接并显示在此。'**
  String get remoteDevicesEmpty;

  /// No description provided for @remoteDevicesOnline.
  ///
  /// In zh, this message translates to:
  /// **'当前在线：{count} 台'**
  String remoteDevicesOnline(int count);

  /// No description provided for @remoteDevicesHint.
  ///
  /// In zh, this message translates to:
  /// **'在聊天界面选择一台 PC，即可通过 Agent 远程控制该电脑的文件和终端。'**
  String get remoteDevicesHint;

  /// No description provided for @remoteDevicesSelectTitle.
  ///
  /// In zh, this message translates to:
  /// **'选择远程 PC'**
  String get remoteDevicesSelectTitle;

  /// No description provided for @remoteDevicesNone.
  ///
  /// In zh, this message translates to:
  /// **'不使用远程 PC'**
  String get remoteDevicesNone;

  /// No description provided for @remoteDevicesDisconnect.
  ///
  /// In zh, this message translates to:
  /// **'断开连接'**
  String get remoteDevicesDisconnect;

  /// No description provided for @remoteDevicesDisconnectFailed.
  ///
  /// In zh, this message translates to:
  /// **'断开失败'**
  String get remoteDevicesDisconnectFailed;

  /// No description provided for @remoteDevicesNotConnected.
  ///
  /// In zh, this message translates to:
  /// **'此设备尚未连接到 Agent 服务'**
  String get remoteDevicesNotConnected;

  /// No description provided for @imageLoadError.
  ///
  /// In zh, this message translates to:
  /// **'图片加载失败'**
  String get imageLoadError;

  /// No description provided for @imageViewerClose.
  ///
  /// In zh, this message translates to:
  /// **'关闭'**
  String get imageViewerClose;

  /// No description provided for @imageLocalFile.
  ///
  /// In zh, this message translates to:
  /// **'本地文件'**
  String get imageLocalFile;

  /// No description provided for @capabilityVision.
  ///
  /// In zh, this message translates to:
  /// **'视觉'**
  String get capabilityVision;

  /// No description provided for @capabilityAudio.
  ///
  /// In zh, this message translates to:
  /// **'音频'**
  String get capabilityAudio;

  /// No description provided for @capabilityVideo.
  ///
  /// In zh, this message translates to:
  /// **'视频'**
  String get capabilityVideo;

  /// No description provided for @capabilityImageGen.
  ///
  /// In zh, this message translates to:
  /// **'绘图'**
  String get capabilityImageGen;

  /// No description provided for @capabilityReasoning.
  ///
  /// In zh, this message translates to:
  /// **'推理'**
  String get capabilityReasoning;

  /// No description provided for @capabilityTools.
  ///
  /// In zh, this message translates to:
  /// **'工具'**
  String get capabilityTools;

  /// No description provided for @imageGenAvailable.
  ///
  /// In zh, this message translates to:
  /// **'可生成图片（{provider} {model}）'**
  String imageGenAvailable(String provider, String model);

  /// No description provided for @imageGenChipLabel.
  ///
  /// In zh, this message translates to:
  /// **'AI 画图'**
  String get imageGenChipLabel;

  /// No description provided for @imageGenInfoTitle.
  ///
  /// In zh, this message translates to:
  /// **'AI 图片生成'**
  String get imageGenInfoTitle;

  /// No description provided for @imageGenInfoBody.
  ///
  /// In zh, this message translates to:
  /// **'直接告诉 AI 你想要什么图片，例如：\n\n• \"帮我画一只在月光下奔跑的猫\"\n• \"生成一张日落海滩的壁纸，16:9\"\n\n支持指定风格、构图和画面比例。'**
  String get imageGenInfoBody;

  /// No description provided for @imageGenInfoBodyI2I.
  ///
  /// In zh, this message translates to:
  /// **'\n\n你还可以上传参考图片，让 AI 基于参考图进行创作（图生图）。'**
  String get imageGenInfoBodyI2I;

  /// No description provided for @imageGenInfoGotIt.
  ///
  /// In zh, this message translates to:
  /// **'知道了'**
  String get imageGenInfoGotIt;

  /// No description provided for @imageGenSuggestion.
  ///
  /// In zh, this message translates to:
  /// **'🎨 试试让 AI 画一张图'**
  String get imageGenSuggestion;

  /// No description provided for @imageGenSuggestionPrompt.
  ///
  /// In zh, this message translates to:
  /// **'帮我画一张'**
  String get imageGenSuggestionPrompt;

  /// No description provided for @imageGenConfigHint.
  ///
  /// In zh, this message translates to:
  /// **'✨ 此配置同时支持 AI 图片生成'**
  String get imageGenConfigHint;

  /// No description provided for @imageGenConfigHintI2I.
  ///
  /// In zh, this message translates to:
  /// **'✨ 此配置支持 AI 图片生成和图生图'**
  String get imageGenConfigHintI2I;

  /// No description provided for @imageGenCrossProviderHint.
  ///
  /// In zh, this message translates to:
  /// **'💡 添加一个 OpenAI 或 MiniMax 配置即可同时使用 AI 绘图功能，AI 会自动询问你选择哪个绘图模型'**
  String get imageGenCrossProviderHint;

  /// No description provided for @relatedImagesTitle.
  ///
  /// In zh, this message translates to:
  /// **'相关图片'**
  String get relatedImagesTitle;

  /// No description provided for @chatGeneratedImagesTitle.
  ///
  /// In zh, this message translates to:
  /// **'已生成的图片'**
  String get chatGeneratedImagesTitle;

  /// No description provided for @chatGeneratedImageViewTooltip.
  ///
  /// In zh, this message translates to:
  /// **'查看大图'**
  String get chatGeneratedImageViewTooltip;

  /// No description provided for @chatGeneratedImageSaveTooltip.
  ///
  /// In zh, this message translates to:
  /// **'保存图片'**
  String get chatGeneratedImageSaveTooltip;

  /// No description provided for @chatGeneratedImageSaveDialogTitle.
  ///
  /// In zh, this message translates to:
  /// **'保存生成的图片'**
  String get chatGeneratedImageSaveDialogTitle;

  /// No description provided for @chatGeneratedImageCopyTooltip.
  ///
  /// In zh, this message translates to:
  /// **'复制图片链接'**
  String get chatGeneratedImageCopyTooltip;

  /// No description provided for @chatGeneratedImageSaved.
  ///
  /// In zh, this message translates to:
  /// **'图片已保存'**
  String get chatGeneratedImageSaved;

  /// No description provided for @chatGeneratedImageSaveFailed.
  ///
  /// In zh, this message translates to:
  /// **'保存图片失败：{error}'**
  String chatGeneratedImageSaveFailed(String error);

  /// No description provided for @chatGeneratedImageLinkCopied.
  ///
  /// In zh, this message translates to:
  /// **'图片链接已复制'**
  String get chatGeneratedImageLinkCopied;

  /// No description provided for @chatGeneratedImageOpenFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法打开这张图片'**
  String get chatGeneratedImageOpenFailed;

  /// No description provided for @relatedVideosTitle.
  ///
  /// In zh, this message translates to:
  /// **'推荐视频'**
  String get relatedVideosTitle;

  /// No description provided for @tapToView.
  ///
  /// In zh, this message translates to:
  /// **'点击查看'**
  String get tapToView;

  /// No description provided for @workflowStepMemoryRetrieval.
  ///
  /// In zh, this message translates to:
  /// **'记忆检索'**
  String get workflowStepMemoryRetrieval;

  /// No description provided for @workflowStepModelCall.
  ///
  /// In zh, this message translates to:
  /// **'首字响应'**
  String get workflowStepModelCall;

  /// No description provided for @workflowStepTotal.
  ///
  /// In zh, this message translates to:
  /// **'总耗时'**
  String get workflowStepTotal;

  /// No description provided for @memorySheetTitle.
  ///
  /// In zh, this message translates to:
  /// **'本次检索到的记忆'**
  String get memorySheetTitle;

  /// No description provided for @memorySheetEmpty.
  ///
  /// In zh, this message translates to:
  /// **'本轮没有检索到任何记忆'**
  String get memorySheetEmpty;

  /// No description provided for @memorySheetSourceVector.
  ///
  /// In zh, this message translates to:
  /// **'向量'**
  String get memorySheetSourceVector;

  /// No description provided for @memorySheetSourceKeyword.
  ///
  /// In zh, this message translates to:
  /// **'关键词'**
  String get memorySheetSourceKeyword;

  /// No description provided for @memorySheetSourceUnknown.
  ///
  /// In zh, this message translates to:
  /// **'未知'**
  String get memorySheetSourceUnknown;

  /// No description provided for @memorySheetItemCount.
  ///
  /// In zh, this message translates to:
  /// **'共 {count} 条'**
  String memorySheetItemCount(int count);

  /// No description provided for @memoryGroupProfile.
  ///
  /// In zh, this message translates to:
  /// **'用户画像'**
  String get memoryGroupProfile;

  /// No description provided for @memoryGroupBehavioralRule.
  ///
  /// In zh, this message translates to:
  /// **'行为规则'**
  String get memoryGroupBehavioralRule;

  /// No description provided for @memoryGroupLesson.
  ///
  /// In zh, this message translates to:
  /// **'经验教训'**
  String get memoryGroupLesson;

  /// No description provided for @memoryGroupSkillSuggestion.
  ///
  /// In zh, this message translates to:
  /// **'技能建议'**
  String get memoryGroupSkillSuggestion;

  /// No description provided for @memoryGroupSummary.
  ///
  /// In zh, this message translates to:
  /// **'对话摘要'**
  String get memoryGroupSummary;

  /// No description provided for @memoryGroupNote.
  ///
  /// In zh, this message translates to:
  /// **'事实笔记'**
  String get memoryGroupNote;

  /// No description provided for @memoryGroupEpisodic.
  ///
  /// In zh, this message translates to:
  /// **'历史事件'**
  String get memoryGroupEpisodic;

  /// No description provided for @memoryGroupOther.
  ///
  /// In zh, this message translates to:
  /// **'其他'**
  String get memoryGroupOther;

  /// No description provided for @memorySheetTapHint.
  ///
  /// In zh, this message translates to:
  /// **'点击查看本次检索到的记忆条目'**
  String get memorySheetTapHint;

  /// No description provided for @remoteToolExecuting.
  ///
  /// In zh, this message translates to:
  /// **'PC 正在执行'**
  String get remoteToolExecuting;

  /// No description provided for @remoteToolCompleted.
  ///
  /// In zh, this message translates to:
  /// **'PC 执行完成'**
  String get remoteToolCompleted;

  /// No description provided for @remoteToolFailed.
  ///
  /// In zh, this message translates to:
  /// **'PC 执行失败'**
  String get remoteToolFailed;

  /// No description provided for @remoteToolAllCompleted.
  ///
  /// In zh, this message translates to:
  /// **'PC 已完成 {count} 项操作'**
  String remoteToolAllCompleted(int count);

  /// No description provided for @remoteToolProgress.
  ///
  /// In zh, this message translates to:
  /// **'PC 已完成 {completed}/{total} 项'**
  String remoteToolProgress(int completed, int total);

  /// No description provided for @workerActivityTitle.
  ///
  /// In zh, this message translates to:
  /// **'远程活动'**
  String get workerActivityTitle;

  /// No description provided for @workerActivityEmpty.
  ///
  /// In zh, this message translates to:
  /// **'暂无远程活动'**
  String get workerActivityEmpty;

  /// No description provided for @remoteObserverPanelTitle.
  ///
  /// In zh, this message translates to:
  /// **'正在观察 Agent 输出'**
  String get remoteObserverPanelTitle;

  /// No description provided for @remoteObserverEmpty.
  ///
  /// In zh, this message translates to:
  /// **'暂无 Agent 输出'**
  String get remoteObserverEmpty;

  /// No description provided for @clearAll.
  ///
  /// In zh, this message translates to:
  /// **'清除'**
  String get clearAll;

  /// No description provided for @workerExecutingTask.
  ///
  /// In zh, this message translates to:
  /// **'正在执行远程任务: {name}'**
  String workerExecutingTask(String name);

  /// No description provided for @workerExecutingTasks.
  ///
  /// In zh, this message translates to:
  /// **'正在执行 {count} 个远程任务'**
  String workerExecutingTasks(int count);

  /// No description provided for @approvalSettingsTitle.
  ///
  /// In zh, this message translates to:
  /// **'自动审批模式'**
  String get approvalSettingsTitle;

  /// No description provided for @approvalSettingsSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'工具调用授权策略'**
  String get approvalSettingsSubtitle;

  /// No description provided for @outputCompressionTitle.
  ///
  /// In zh, this message translates to:
  /// **'终端输出压缩'**
  String get outputCompressionTitle;

  /// No description provided for @outputCompressionSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'智能去除命令输出中的噪音，减少 Token 消耗'**
  String get outputCompressionSubtitle;

  /// No description provided for @approvalSettingsHelpTitle.
  ///
  /// In zh, this message translates to:
  /// **'什么是自动审批？'**
  String get approvalSettingsHelpTitle;

  /// No description provided for @approvalSettingsHelpContent.
  ///
  /// In zh, this message translates to:
  /// **'Agent 调用敏感工具（如执行系统命令、写入文件）时需要授权。开启自动审批后，Agent 会先用静态规则拦截高危操作，再由 LLM 评估剩余请求；危险操作永远会停下来征询您的同意。'**
  String get approvalSettingsHelpContent;

  /// No description provided for @approvalModeManualTitle.
  ///
  /// In zh, this message translates to:
  /// **'手动审批（默认）'**
  String get approvalModeManualTitle;

  /// No description provided for @approvalModeManualSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'所有工具调用都弹出授权窗'**
  String get approvalModeManualSubtitle;

  /// No description provided for @approvalModeConservativeTitle.
  ///
  /// In zh, this message translates to:
  /// **'保守自动审批'**
  String get approvalModeConservativeTitle;

  /// No description provided for @approvalModeConservativeSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'仅自动批准明显安全的操作'**
  String get approvalModeConservativeSubtitle;

  /// No description provided for @approvalModePermissiveTitle.
  ///
  /// In zh, this message translates to:
  /// **'宽松自动审批'**
  String get approvalModePermissiveTitle;

  /// No description provided for @approvalModePermissiveSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'对常规读写操作放行，仅高危请求弹窗'**
  String get approvalModePermissiveSubtitle;

  /// No description provided for @approvalModeUpdated.
  ///
  /// In zh, this message translates to:
  /// **'自动审批模式已更新'**
  String get approvalModeUpdated;

  /// No description provided for @approvalModeUpdatedAgentCacheFailed.
  ///
  /// In zh, this message translates to:
  /// **'审批模式已保存，但Agent缓存刷新失败，可能需要等待几分钟生效'**
  String get approvalModeUpdatedAgentCacheFailed;

  /// No description provided for @approvalModeSaveFailed.
  ///
  /// In zh, this message translates to:
  /// **'保存失败：{error}'**
  String approvalModeSaveFailed(String error);

  /// No description provided for @approvalAutoApproved.
  ///
  /// In zh, this message translates to:
  /// **'已自动批准'**
  String get approvalAutoApproved;

  /// No description provided for @approvalAutoDenied.
  ///
  /// In zh, this message translates to:
  /// **'已自动拒绝'**
  String get approvalAutoDenied;

  /// No description provided for @approvalSourceRule.
  ///
  /// In zh, this message translates to:
  /// **'静态规则'**
  String get approvalSourceRule;

  /// No description provided for @approvalSourceLlm.
  ///
  /// In zh, this message translates to:
  /// **'LLM 判定'**
  String get approvalSourceLlm;

  /// No description provided for @approvalSourceUserPref.
  ///
  /// In zh, this message translates to:
  /// **'用户偏好'**
  String get approvalSourceUserPref;

  /// No description provided for @approvalSourceFallback.
  ///
  /// In zh, this message translates to:
  /// **'安全降级'**
  String get approvalSourceFallback;

  /// No description provided for @commonEdit.
  ///
  /// In zh, this message translates to:
  /// **'编辑'**
  String get commonEdit;

  /// No description provided for @commonDelete.
  ///
  /// In zh, this message translates to:
  /// **'删除'**
  String get commonDelete;

  /// No description provided for @commonSave.
  ///
  /// In zh, this message translates to:
  /// **'保存'**
  String get commonSave;

  /// No description provided for @workspaceTitle.
  ///
  /// In zh, this message translates to:
  /// **'工作空间'**
  String get workspaceTitle;

  /// No description provided for @workspaceCreate.
  ///
  /// In zh, this message translates to:
  /// **'新建工作空间'**
  String get workspaceCreate;

  /// No description provided for @workspaceEmptyTitle.
  ///
  /// In zh, this message translates to:
  /// **'还没有工作空间'**
  String get workspaceEmptyTitle;

  /// No description provided for @workspaceEmptyHint.
  ///
  /// In zh, this message translates to:
  /// **'创建工作空间可以给 Agent 指定根目录、输出目录、偏好技能等，让 Agent 直接在你的项目内工作。'**
  String get workspaceEmptyHint;

  /// No description provided for @workspaceNoDescription.
  ///
  /// In zh, this message translates to:
  /// **'暂无描述'**
  String get workspaceNoDescription;

  /// No description provided for @workspaceDeleted.
  ///
  /// In zh, this message translates to:
  /// **'工作空间已删除'**
  String get workspaceDeleted;

  /// No description provided for @workspaceDeleteTitle.
  ///
  /// In zh, this message translates to:
  /// **'删除工作空间'**
  String get workspaceDeleteTitle;

  /// No description provided for @workspaceDeleteConfirm.
  ///
  /// In zh, this message translates to:
  /// **'确认删除 \"{name}\"？已绑定的会话将自动解绑。'**
  String workspaceDeleteConfirm(String name);

  /// No description provided for @workspaceFormTitleNew.
  ///
  /// In zh, this message translates to:
  /// **'新建工作空间'**
  String get workspaceFormTitleNew;

  /// No description provided for @workspaceFormTitleEdit.
  ///
  /// In zh, this message translates to:
  /// **'编辑工作空间'**
  String get workspaceFormTitleEdit;

  /// No description provided for @workspaceFormName.
  ///
  /// In zh, this message translates to:
  /// **'名称'**
  String get workspaceFormName;

  /// No description provided for @workspaceFormNameHint.
  ///
  /// In zh, this message translates to:
  /// **'如：我的博客项目'**
  String get workspaceFormNameHint;

  /// No description provided for @workspaceFormNameRequired.
  ///
  /// In zh, this message translates to:
  /// **'请输入名称'**
  String get workspaceFormNameRequired;

  /// No description provided for @workspaceFormDescription.
  ///
  /// In zh, this message translates to:
  /// **'描述（可选）'**
  String get workspaceFormDescription;

  /// No description provided for @workspaceFormDescriptionHint.
  ///
  /// In zh, this message translates to:
  /// **'用一句话告诉 Agent 这个工作空间的用途'**
  String get workspaceFormDescriptionHint;

  /// No description provided for @workspaceFormRootPaths.
  ///
  /// In zh, this message translates to:
  /// **'根目录（可访问的文件夹，最多 8 个）'**
  String get workspaceFormRootPaths;

  /// No description provided for @workspaceFormAddRoot.
  ///
  /// In zh, this message translates to:
  /// **'选择文件夹'**
  String get workspaceFormAddRoot;

  /// No description provided for @workspaceFormImageSourcePath.
  ///
  /// In zh, this message translates to:
  /// **'图片来源目录（可选）'**
  String get workspaceFormImageSourcePath;

  /// No description provided for @workspaceFormOutputPath.
  ///
  /// In zh, this message translates to:
  /// **'输出目录（可选）'**
  String get workspaceFormOutputPath;

  /// No description provided for @workspaceFormNotes.
  ///
  /// In zh, this message translates to:
  /// **'备注（注入 Agent 上下文，可选）'**
  String get workspaceFormNotes;

  /// No description provided for @workspaceFormNotesHint.
  ///
  /// In zh, this message translates to:
  /// **'会作为 <workspace> 上下文注入到每次对话'**
  String get workspaceFormNotesHint;

  /// No description provided for @workspaceFormPreferredSkills.
  ///
  /// In zh, this message translates to:
  /// **'偏好技能（可选）'**
  String get workspaceFormPreferredSkills;

  /// No description provided for @workspaceFormPreferredModel.
  ///
  /// In zh, this message translates to:
  /// **'偏好模型（可选）'**
  String get workspaceFormPreferredModel;

  /// No description provided for @workspaceFormProvider.
  ///
  /// In zh, this message translates to:
  /// **'模型提供商'**
  String get workspaceFormProvider;

  /// No description provided for @workspaceFormModel.
  ///
  /// In zh, this message translates to:
  /// **'模型名称'**
  String get workspaceFormModel;

  /// No description provided for @workspaceFormSaved.
  ///
  /// In zh, this message translates to:
  /// **'已保存'**
  String get workspaceFormSaved;

  /// No description provided for @workspacePickerTitle.
  ///
  /// In zh, this message translates to:
  /// **'选择工作空间'**
  String get workspacePickerTitle;

  /// No description provided for @workspacePickerNone.
  ///
  /// In zh, this message translates to:
  /// **'不使用工作空间'**
  String get workspacePickerNone;

  /// No description provided for @workspacePickerActive.
  ///
  /// In zh, this message translates to:
  /// **'当前会话已绑定 \"{name}\"'**
  String workspacePickerActive(String name);

  /// No description provided for @workspacePickerSwitchWarning.
  ///
  /// In zh, this message translates to:
  /// **'切换工作空间会改变 Agent 可访问的目录与输出位置，仅会影响后续轮次。'**
  String get workspacePickerSwitchWarning;

  /// No description provided for @workspaceBadgeTooltip.
  ///
  /// In zh, this message translates to:
  /// **'当前工作空间：{name}'**
  String workspaceBadgeTooltip(String name);

  /// No description provided for @workspaceNotFound.
  ///
  /// In zh, this message translates to:
  /// **'工作空间不存在或已删除'**
  String get workspaceNotFound;

  /// No description provided for @workspacePlatformPc.
  ///
  /// In zh, this message translates to:
  /// **'电脑'**
  String get workspacePlatformPc;

  /// No description provided for @workspacePlatformAndroid.
  ///
  /// In zh, this message translates to:
  /// **'安卓'**
  String get workspacePlatformAndroid;

  /// No description provided for @workspaceStorageLocal.
  ///
  /// In zh, this message translates to:
  /// **'本地'**
  String get workspaceStorageLocal;

  /// No description provided for @workspaceStorageCloud.
  ///
  /// In zh, this message translates to:
  /// **'云端'**
  String get workspaceStorageCloud;

  /// No description provided for @workspaceDetailFilesSection.
  ///
  /// In zh, this message translates to:
  /// **'文件'**
  String get workspaceDetailFilesSection;

  /// No description provided for @workspaceDetailNoRoot.
  ///
  /// In zh, this message translates to:
  /// **'未配置根目录'**
  String get workspaceDetailNoRoot;

  /// No description provided for @workspaceDetailNoRootHint.
  ///
  /// In zh, this message translates to:
  /// **'编辑工作空间并选择一个文件夹后即可浏览文件。'**
  String get workspaceDetailNoRootHint;

  /// No description provided for @workspaceDetailBrowseUnsupported.
  ///
  /// In zh, this message translates to:
  /// **'当前设备无法浏览此工作空间'**
  String get workspaceDetailBrowseUnsupported;

  /// No description provided for @workspaceDetailBrowseUnsupportedHint.
  ///
  /// In zh, this message translates to:
  /// **'该工作空间属于其他平台类型，请在对应设备上打开。'**
  String get workspaceDetailBrowseUnsupportedHint;

  /// No description provided for @workspaceFilesEmpty.
  ///
  /// In zh, this message translates to:
  /// **'此目录为空'**
  String get workspaceFilesEmpty;

  /// No description provided for @workspaceFilesLoadError.
  ///
  /// In zh, this message translates to:
  /// **'加载失败：{error}'**
  String workspaceFilesLoadError(String error);

  /// No description provided for @workspaceFileOpen.
  ///
  /// In zh, this message translates to:
  /// **'打开'**
  String get workspaceFileOpen;

  /// No description provided for @workspaceFileNewFolder.
  ///
  /// In zh, this message translates to:
  /// **'新建文件夹'**
  String get workspaceFileNewFolder;

  /// No description provided for @workspaceFileUpload.
  ///
  /// In zh, this message translates to:
  /// **'上传文件'**
  String get workspaceFileUpload;

  /// No description provided for @workspaceFileUploadHere.
  ///
  /// In zh, this message translates to:
  /// **'上传到此处'**
  String get workspaceFileUploadHere;

  /// No description provided for @workspaceFileRename.
  ///
  /// In zh, this message translates to:
  /// **'重命名'**
  String get workspaceFileRename;

  /// No description provided for @workspaceFileDelete.
  ///
  /// In zh, this message translates to:
  /// **'删除'**
  String get workspaceFileDelete;

  /// No description provided for @workspaceFileRefresh.
  ///
  /// In zh, this message translates to:
  /// **'刷新'**
  String get workspaceFileRefresh;

  /// No description provided for @workspaceFileNewFolderTitle.
  ///
  /// In zh, this message translates to:
  /// **'新建文件夹'**
  String get workspaceFileNewFolderTitle;

  /// No description provided for @workspaceFileNewFolderHint.
  ///
  /// In zh, this message translates to:
  /// **'文件夹名称'**
  String get workspaceFileNewFolderHint;

  /// No description provided for @workspaceFileRenameTitle.
  ///
  /// In zh, this message translates to:
  /// **'重命名'**
  String get workspaceFileRenameTitle;

  /// No description provided for @workspaceFileRenameHint.
  ///
  /// In zh, this message translates to:
  /// **'新名称'**
  String get workspaceFileRenameHint;

  /// No description provided for @workspaceFileDeleteConfirm.
  ///
  /// In zh, this message translates to:
  /// **'确认删除 \"{name}\"？'**
  String workspaceFileDeleteConfirm(String name);

  /// No description provided for @workspaceFileDeleteFolderConfirm.
  ///
  /// In zh, this message translates to:
  /// **'确认删除文件夹 \"{name}\" 及其全部内容？'**
  String workspaceFileDeleteFolderConfirm(String name);

  /// No description provided for @workspaceFileImported.
  ///
  /// In zh, this message translates to:
  /// **'已导入 {count} 个文件'**
  String workspaceFileImported(int count);

  /// No description provided for @workspaceFileCreated.
  ///
  /// In zh, this message translates to:
  /// **'已创建文件夹'**
  String get workspaceFileCreated;

  /// No description provided for @workspaceFileRenamed.
  ///
  /// In zh, this message translates to:
  /// **'已重命名'**
  String get workspaceFileRenamed;

  /// No description provided for @workspaceFileDeletedMsg.
  ///
  /// In zh, this message translates to:
  /// **'已删除'**
  String get workspaceFileDeletedMsg;

  /// No description provided for @workspacePickerEmptyForPlatform.
  ///
  /// In zh, this message translates to:
  /// **'当前设备暂无可用的工作空间，点击右上角创建。'**
  String get workspacePickerEmptyForPlatform;

  /// No description provided for @workspaceFormStorageLabel.
  ///
  /// In zh, this message translates to:
  /// **'存储位置'**
  String get workspaceFormStorageLabel;

  /// No description provided for @workspaceFormStorageCloudComingSoon.
  ///
  /// In zh, this message translates to:
  /// **'云端工作空间 · 即将推出'**
  String get workspaceFormStorageCloudComingSoon;

  /// No description provided for @workspaceFormPlatformLabel.
  ///
  /// In zh, this message translates to:
  /// **'平台'**
  String get workspaceFormPlatformLabel;

  /// No description provided for @workspaceFormAdvanced.
  ///
  /// In zh, this message translates to:
  /// **'高级选项'**
  String get workspaceFormAdvanced;

  /// No description provided for @workspaceFormAndroidRootInfo.
  ///
  /// In zh, this message translates to:
  /// **'安卓工作空间使用应用专属目录，可直接在文件页上传文件。'**
  String get workspaceFormAndroidRootInfo;

  /// No description provided for @chatToolRevertButton.
  ///
  /// In zh, this message translates to:
  /// **'撤销编辑'**
  String get chatToolRevertButton;

  /// No description provided for @chatToolReverted.
  ///
  /// In zh, this message translates to:
  /// **'已撤销'**
  String get chatToolReverted;

  /// No description provided for @chatToolRevertSuccess.
  ///
  /// In zh, this message translates to:
  /// **'已成功撤销编辑'**
  String get chatToolRevertSuccess;

  /// No description provided for @chatToolRevertFailed.
  ///
  /// In zh, this message translates to:
  /// **'撤销编辑失败'**
  String get chatToolRevertFailed;

  /// No description provided for @fileArtifactOpen.
  ///
  /// In zh, this message translates to:
  /// **'打开'**
  String get fileArtifactOpen;

  /// No description provided for @fileArtifactCopyPath.
  ///
  /// In zh, this message translates to:
  /// **'复制路径'**
  String get fileArtifactCopyPath;

  /// No description provided for @fileArtifactRevealMac.
  ///
  /// In zh, this message translates to:
  /// **'在访达中显示'**
  String get fileArtifactRevealMac;

  /// No description provided for @fileArtifactRevealOther.
  ///
  /// In zh, this message translates to:
  /// **'在文件管理器中打开'**
  String get fileArtifactRevealOther;

  /// No description provided for @fileArtifactPathCopied.
  ///
  /// In zh, this message translates to:
  /// **'文件路径已复制'**
  String get fileArtifactPathCopied;

  /// No description provided for @adminSettingsSection.
  ///
  /// In zh, this message translates to:
  /// **'管理'**
  String get adminSettingsSection;

  /// No description provided for @adminSettingsTitle.
  ///
  /// In zh, this message translates to:
  /// **'系统设置'**
  String get adminSettingsTitle;

  /// No description provided for @adminSettingsSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'管理 Agent 运行时参数'**
  String get adminSettingsSubtitle;

  /// No description provided for @adminSettingsSaveButton.
  ///
  /// In zh, this message translates to:
  /// **'保存'**
  String get adminSettingsSaveButton;

  /// No description provided for @adminSettingsSaved.
  ///
  /// In zh, this message translates to:
  /// **'系统设置已保存'**
  String get adminSettingsSaved;

  /// No description provided for @adminSettingsSavedAgentRefreshFailed.
  ///
  /// In zh, this message translates to:
  /// **'系统设置已保存，但 Agent 刷新失败；下一次请求会重新拉取配置'**
  String get adminSettingsSavedAgentRefreshFailed;

  /// No description provided for @adminSettingsSaveFailed.
  ///
  /// In zh, this message translates to:
  /// **'保存失败：{error}'**
  String adminSettingsSaveFailed(String error);

  /// No description provided for @adminSettingsLoadError.
  ///
  /// In zh, this message translates to:
  /// **'加载系统设置失败：{error}'**
  String adminSettingsLoadError(String error);

  /// No description provided for @adminCatAgentLoop.
  ///
  /// In zh, this message translates to:
  /// **'Agent 循环'**
  String get adminCatAgentLoop;

  /// No description provided for @adminCatTools.
  ///
  /// In zh, this message translates to:
  /// **'工具'**
  String get adminCatTools;

  /// No description provided for @adminCatPlan.
  ///
  /// In zh, this message translates to:
  /// **'计划'**
  String get adminCatPlan;

  /// No description provided for @adminCatDraft.
  ///
  /// In zh, this message translates to:
  /// **'草稿'**
  String get adminCatDraft;

  /// No description provided for @adminCatApproval.
  ///
  /// In zh, this message translates to:
  /// **'审批'**
  String get adminCatApproval;

  /// No description provided for @adminCatCheckpoint.
  ///
  /// In zh, this message translates to:
  /// **'检查点'**
  String get adminCatCheckpoint;

  /// No description provided for @adminCatSubagent.
  ///
  /// In zh, this message translates to:
  /// **'子 Agent'**
  String get adminCatSubagent;

  /// No description provided for @adminCatContext.
  ///
  /// In zh, this message translates to:
  /// **'上下文窗口'**
  String get adminCatContext;

  /// No description provided for @adminKeyMaxToolRounds.
  ///
  /// In zh, this message translates to:
  /// **'最大工具轮次'**
  String get adminKeyMaxToolRounds;

  /// No description provided for @adminDescMaxToolRounds.
  ///
  /// In zh, this message translates to:
  /// **'单次 Agent.iter() 最大工具调用轮数（1-100）'**
  String get adminDescMaxToolRounds;

  /// No description provided for @adminKeyNonPlanMaxToolRounds.
  ///
  /// In zh, this message translates to:
  /// **'非计划工具轮次'**
  String get adminKeyNonPlanMaxToolRounds;

  /// No description provided for @adminDescNonPlanMaxToolRounds.
  ///
  /// In zh, this message translates to:
  /// **'非计划路径的工具预算（4-50）'**
  String get adminDescNonPlanMaxToolRounds;

  /// No description provided for @adminKeyWebSearchMaxConcurrent.
  ///
  /// In zh, this message translates to:
  /// **'搜索并发数'**
  String get adminKeyWebSearchMaxConcurrent;

  /// No description provided for @adminDescWebSearchMaxConcurrent.
  ///
  /// In zh, this message translates to:
  /// **'单轮最大并发网络搜索数（1-10）'**
  String get adminDescWebSearchMaxConcurrent;

  /// No description provided for @adminKeyToolDenyRules.
  ///
  /// In zh, this message translates to:
  /// **'工具拒绝规则'**
  String get adminKeyToolDenyRules;

  /// No description provided for @adminDescToolDenyRules.
  ///
  /// In zh, this message translates to:
  /// **'逗号分隔的工具名 glob 匹配模式'**
  String get adminDescToolDenyRules;

  /// No description provided for @adminKeySkillContextToolNarrowingEnabled.
  ///
  /// In zh, this message translates to:
  /// **'Skill 工具收窄'**
  String get adminKeySkillContextToolNarrowingEnabled;

  /// No description provided for @adminDescSkillContextToolNarrowingEnabled.
  ///
  /// In zh, this message translates to:
  /// **'当 Skill 声明 allowedTools 时隐藏无关工具组'**
  String get adminDescSkillContextToolNarrowingEnabled;

  /// No description provided for @adminKeyToolOutputCompressionEnabled.
  ///
  /// In zh, this message translates to:
  /// **'输出压缩开关'**
  String get adminKeyToolOutputCompressionEnabled;

  /// No description provided for @adminDescToolOutputCompressionEnabled.
  ///
  /// In zh, this message translates to:
  /// **'终端工具输出压缩总开关'**
  String get adminDescToolOutputCompressionEnabled;

  /// No description provided for @adminKeyToolOutputCompressionLevel.
  ///
  /// In zh, this message translates to:
  /// **'输出压缩级别'**
  String get adminKeyToolOutputCompressionLevel;

  /// No description provided for @adminDescToolOutputCompressionLevel.
  ///
  /// In zh, this message translates to:
  /// **'off | basic | aggressive'**
  String get adminDescToolOutputCompressionLevel;

  /// No description provided for @adminKeyPlanStepFailedAction.
  ///
  /// In zh, this message translates to:
  /// **'步骤失败处理'**
  String get adminKeyPlanStepFailedAction;

  /// No description provided for @adminDescPlanStepFailedAction.
  ///
  /// In zh, this message translates to:
  /// **'abort | skip | retry_once'**
  String get adminDescPlanStepFailedAction;

  /// No description provided for @adminKeyPlanStepToolBudgetSimple.
  ///
  /// In zh, this message translates to:
  /// **'简单步骤预算'**
  String get adminKeyPlanStepToolBudgetSimple;

  /// No description provided for @adminDescPlanStepToolBudgetSimple.
  ///
  /// In zh, this message translates to:
  /// **'简单步骤工具调用预算（2-50）'**
  String get adminDescPlanStepToolBudgetSimple;

  /// No description provided for @adminKeyPlanStepToolBudgetMedium.
  ///
  /// In zh, this message translates to:
  /// **'中等步骤预算'**
  String get adminKeyPlanStepToolBudgetMedium;

  /// No description provided for @adminDescPlanStepToolBudgetMedium.
  ///
  /// In zh, this message translates to:
  /// **'中等步骤工具调用预算（4-50）'**
  String get adminDescPlanStepToolBudgetMedium;

  /// No description provided for @adminKeyPlanStepToolBudgetComplex.
  ///
  /// In zh, this message translates to:
  /// **'复杂步骤预算'**
  String get adminKeyPlanStepToolBudgetComplex;

  /// No description provided for @adminDescPlanStepToolBudgetComplex.
  ///
  /// In zh, this message translates to:
  /// **'复杂步骤工具调用预算（8-50）'**
  String get adminDescPlanStepToolBudgetComplex;

  /// No description provided for @adminKeyPlanEndStateEvalEnabled.
  ///
  /// In zh, this message translates to:
  /// **'终态评估开关'**
  String get adminKeyPlanEndStateEvalEnabled;

  /// No description provided for @adminDescPlanEndStateEvalEnabled.
  ///
  /// In zh, this message translates to:
  /// **'计划完成后 LLM 终态评估开关'**
  String get adminDescPlanEndStateEvalEnabled;

  /// No description provided for @adminKeyDraftMaxContinuations.
  ///
  /// In zh, this message translates to:
  /// **'草稿最大续写轮次'**
  String get adminKeyDraftMaxContinuations;

  /// No description provided for @adminDescDraftMaxContinuations.
  ///
  /// In zh, this message translates to:
  /// **'非计划路径最大 continuation 轮次（1-50）'**
  String get adminDescDraftMaxContinuations;

  /// No description provided for @adminKeyDefaultApprovalMode.
  ///
  /// In zh, this message translates to:
  /// **'默认审批模式'**
  String get adminKeyDefaultApprovalMode;

  /// No description provided for @adminDescDefaultApprovalMode.
  ///
  /// In zh, this message translates to:
  /// **'manual | conservative | permissive'**
  String get adminDescDefaultApprovalMode;

  /// No description provided for @adminKeyHitlPendingTtlSeconds.
  ///
  /// In zh, this message translates to:
  /// **'HITL 超时时间'**
  String get adminKeyHitlPendingTtlSeconds;

  /// No description provided for @adminDescHitlPendingTtlSeconds.
  ///
  /// In zh, this message translates to:
  /// **'未响应中断服务端 TTL 秒数（60-86400）'**
  String get adminDescHitlPendingTtlSeconds;

  /// No description provided for @adminKeyCheckpointTtlHours.
  ///
  /// In zh, this message translates to:
  /// **'检查点保留时长'**
  String get adminKeyCheckpointTtlHours;

  /// No description provided for @adminDescCheckpointTtlHours.
  ///
  /// In zh, this message translates to:
  /// **'检查点数据保留小时数（1-8760）'**
  String get adminDescCheckpointTtlHours;

  /// No description provided for @adminKeySubagentEnabled.
  ///
  /// In zh, this message translates to:
  /// **'子 Agent 开关'**
  String get adminKeySubagentEnabled;

  /// No description provided for @adminDescSubagentEnabled.
  ///
  /// In zh, this message translates to:
  /// **'研究子 Agent 总开关'**
  String get adminDescSubagentEnabled;

  /// No description provided for @adminKeySubagentMaxIterations.
  ///
  /// In zh, this message translates to:
  /// **'子 Agent 最大迭代'**
  String get adminKeySubagentMaxIterations;

  /// No description provided for @adminDescSubagentMaxIterations.
  ///
  /// In zh, this message translates to:
  /// **'子 Agent 工具轮次预算（2-40）'**
  String get adminDescSubagentMaxIterations;

  /// No description provided for @adminKeySubagentTimeoutSeconds.
  ///
  /// In zh, this message translates to:
  /// **'子 Agent 超时'**
  String get adminKeySubagentTimeoutSeconds;

  /// No description provided for @adminDescSubagentTimeoutSeconds.
  ///
  /// In zh, this message translates to:
  /// **'子 Agent 硬超时秒数（30-600）'**
  String get adminDescSubagentTimeoutSeconds;

  /// No description provided for @adminKeyContextWindowSlideThreshold.
  ///
  /// In zh, this message translates to:
  /// **'滑窗压缩阈值'**
  String get adminKeyContextWindowSlideThreshold;

  /// No description provided for @adminDescContextWindowSlideThreshold.
  ///
  /// In zh, this message translates to:
  /// **'滑窗压缩触发比例（0.3-0.9）'**
  String get adminDescContextWindowSlideThreshold;

  /// No description provided for @adminKeyContextWindowCriticalThreshold.
  ///
  /// In zh, this message translates to:
  /// **'临界熔断阈值'**
  String get adminKeyContextWindowCriticalThreshold;

  /// No description provided for @adminDescContextWindowCriticalThreshold.
  ///
  /// In zh, this message translates to:
  /// **'中途硬熔断触发阈值（0.6-0.95）'**
  String get adminDescContextWindowCriticalThreshold;

  /// No description provided for @adminHelpClose.
  ///
  /// In zh, this message translates to:
  /// **'关闭'**
  String get adminHelpClose;

  /// No description provided for @adminHelpMaxToolRounds.
  ///
  /// In zh, this message translates to:
  /// **'Agent 单次运行中可调用工具的最大轮次。\n\n例如：设为 25 表示 Agent 最多调用 25 次工具（搜索、读文件、生成图片等）后必须停止。如果任务很简单（如问天气），可能只用 1-2 轮；如果写长文章则可能用满 25 轮。\n\n设得太低会导致复杂任务被中途截断，设得太高则可能浪费 Token。'**
  String get adminHelpMaxToolRounds;

  /// No description provided for @adminHelpNonPlanMaxToolRounds.
  ///
  /// In zh, this message translates to:
  /// **'非计划模式下的工具轮次上限。\n\n例如：用户随口问一个问题（不触发计划），Agent 最多用 8 轮工具就必须回答。这避免了简单问题消耗太多资源。\n\n如果用户问「帮我查下明天天气」，8 轮绰绰有余；但如果经常有复杂的非计划任务被截断，可以适当调高。'**
  String get adminHelpNonPlanMaxToolRounds;

  /// No description provided for @adminHelpWebSearchMaxConcurrent.
  ///
  /// In zh, this message translates to:
  /// **'单轮对话中同时进行的网络搜索数量上限。\n\n例如：设为 3 表示 Agent 同时最多发起 3 个搜索请求。就像你同时打开 3 个浏览器标签页搜索不同关键词。\n\n设得太高可能导致搜索 API 限流，设得太低则影响多主题调研效率。'**
  String get adminHelpWebSearchMaxConcurrent;

  /// No description provided for @adminHelpToolDenyRules.
  ///
  /// In zh, this message translates to:
  /// **'禁止 Agent 使用的工具名称模式，用逗号分隔。\n\n例如：填写 \"desktop__*\" 会禁用所有桌面工具；填写 \"generate_image,run_code\" 会禁用图片生成和代码执行。留空表示不禁止任何工具。\n\n适用于想临时限制 Agent 能力的场景。'**
  String get adminHelpToolDenyRules;

  /// No description provided for @adminHelpSkillContextToolNarrowingEnabled.
  ///
  /// In zh, this message translates to:
  /// **'当 Skill 声明了允许使用的工具列表时，自动隐藏无关工具。\n\n例如：激活了「HTTP 配置查询」Skill 后，Agent 就看不到「生成图片」「编辑草稿」等无关工具了，只保留 HTTP 请求、网络搜索等相关工具。\n\n关闭后 Agent 能看到所有工具，但可能调用不相关的工具浪费轮次。'**
  String get adminHelpSkillContextToolNarrowingEnabled;

  /// No description provided for @adminHelpToolOutputCompressionEnabled.
  ///
  /// In zh, this message translates to:
  /// **'是否压缩终端工具返回的长输出。\n\n例如：Agent 执行了一条命令返回了 5000 行日志，开启压缩后只保留关键信息（如错误行和摘要），大幅减少 Token 消耗。\n\n关闭后所有原始输出都会完整传给模型，适合需要精确调试的场景。'**
  String get adminHelpToolOutputCompressionEnabled;

  /// No description provided for @adminHelpToolOutputCompressionLevel.
  ///
  /// In zh, this message translates to:
  /// **'输出压缩的强度级别。\n\n• off：不压缩，保留全部原文\n• basic：移除空行和重复内容\n• aggressive：只保留关键摘要和错误信息\n\n例如：一段 1000 行的编译日志，basic 可能缩减到 300 行，aggressive 可能只保留 50 行关键错误。'**
  String get adminHelpToolOutputCompressionLevel;

  /// No description provided for @adminHelpPlanStepFailedAction.
  ///
  /// In zh, this message translates to:
  /// **'计划中某一步执行失败时的处理方式。\n\n• abort：整个计划立即终止\n• skip：跳过失败步骤，继续下一步\n• retry_once：重试一次，仍失败则跳过\n\n例如：5 步写文章计划的第 3 步「生成配图」失败了——abort 会放弃整篇文章，skip 会跳过配图继续写后面内容。'**
  String get adminHelpPlanStepFailedAction;

  /// No description provided for @adminHelpPlanStepToolBudgetSimple.
  ///
  /// In zh, this message translates to:
  /// **'简单步骤的工具调用预算。\n\n例如：「写一段引言」这种简单步骤最多用 8 次工具调用。通常搜索 1-2 次资料 + 保存 1 次草稿就够了。\n\n设得太低可能导致简单步骤也完成不了。'**
  String get adminHelpPlanStepToolBudgetSimple;

  /// No description provided for @adminHelpPlanStepToolBudgetMedium.
  ///
  /// In zh, this message translates to:
  /// **'中等复杂度步骤的工具调用预算。\n\n例如：「调研并撰写产品对比分析」这种步骤需要搜索多个产品、对比参数、写入草稿，可能需要 18 次工具调用。\n\n这是大多数常规步骤的预算档位。'**
  String get adminHelpPlanStepToolBudgetMedium;

  /// No description provided for @adminHelpPlanStepToolBudgetComplex.
  ///
  /// In zh, this message translates to:
  /// **'复杂步骤的工具调用预算。\n\n例如：「调研 10 个品牌并逐一撰写评测」这种步骤需要大量搜索、多次写入，可能需要 35 次工具调用。\n\n只有步骤被标记为「复杂」时才会使用此预算。'**
  String get adminHelpPlanStepToolBudgetComplex;

  /// No description provided for @adminHelpPlanEndStateEvalEnabled.
  ///
  /// In zh, this message translates to:
  /// **'计划全部步骤完成后，是否让 LLM 做一次整体质量评估。\n\n例如：写完一篇 5 步的长文章后，评估器会检查「所有章节是否完整、是否遗漏了用户要求的内容」。\n\n关闭后计划完成即结束，不做额外质检。对于简短计划（1-2 步）会自动跳过评估以节省成本。'**
  String get adminHelpPlanEndStateEvalEnabled;

  /// No description provided for @adminHelpDraftMaxContinuations.
  ///
  /// In zh, this message translates to:
  /// **'非计划路径下草稿续写的最大轮次。\n\n例如：用户说「帮我写一篇文章」但没有触发计划模式，Agent 最多续写 10 轮。每轮可以追加、修改或完善草稿内容。\n\n设得太低可能导致长文写到一半被截断。'**
  String get adminHelpDraftMaxContinuations;

  /// No description provided for @adminHelpDefaultApprovalMode.
  ///
  /// In zh, this message translates to:
  /// **'工具调用的默认审批策略。\n\n• manual：所有敏感操作都需用户手动确认（最安全）\n• conservative：低风险操作自动通过，高风险仍需确认\n• permissive：大部分操作自动通过，仅极高风险需确认\n\n例如：manual 模式下 Agent 每次要执行命令都会弹窗问你；permissive 模式下只有删除文件等危险操作才会问。'**
  String get adminHelpDefaultApprovalMode;

  /// No description provided for @adminHelpHitlPendingTtlSeconds.
  ///
  /// In zh, this message translates to:
  /// **'Agent 等待用户确认操作的超时时间（秒）。\n\n例如：Agent 请求执行一个命令并等待你确认，如果你 1800 秒（30 分钟）内没有回应，这个请求就会过期失效。\n\n设得太短可能导致你还没看到就已超时，设得太长则可能让过时的操作被意外执行。'**
  String get adminHelpHitlPendingTtlSeconds;

  /// No description provided for @adminHelpCheckpointTtlHours.
  ///
  /// In zh, this message translates to:
  /// **'对话状态快照（检查点）在服务器上保留的时间（小时）。\n\n例如：设为 48 表示你 2 天前的对话状态仍然可用，可以从中断处继续。超过 48 小时的旧状态会被自动清理。\n\n设得太短可能导致隔天打开对话发现无法恢复上下文。'**
  String get adminHelpCheckpointTtlHours;

  /// No description provided for @adminHelpSubagentEnabled.
  ///
  /// In zh, this message translates to:
  /// **'是否允许 Agent 派遣子 Agent 做研究。\n\n例如：主 Agent 在写文章时需要调研某个话题，可以派一个子 Agent 专门去搜索和整理资料，完成后把精炼结果交回主 Agent。这样主 Agent 的上下文不会被大量中间搜索结果污染。\n\n关闭后所有调研都在主 Agent 内完成。'**
  String get adminHelpSubagentEnabled;

  /// No description provided for @adminHelpSubagentMaxIterations.
  ///
  /// In zh, this message translates to:
  /// **'子 Agent 可使用的最大工具轮次。\n\n例如：子 Agent 被派去调研「最新 AI 框架对比」，最多用 25 轮工具（搜索 + 抓取网页等）来收集信息。\n\n设得太低可能导致调研不充分，设得太高则拖慢整体响应。'**
  String get adminHelpSubagentMaxIterations;

  /// No description provided for @adminHelpSubagentTimeoutSeconds.
  ///
  /// In zh, this message translates to:
  /// **'子 Agent 的最大执行时间（秒）。\n\n例如：设为 120 表示子 Agent 最多运行 2 分钟。即使还没用完工具预算，超时后也必须返回已有结果。\n\n这是为了防止子 Agent 卡住导致用户长时间等待。'**
  String get adminHelpSubagentTimeoutSeconds;

  /// No description provided for @adminHelpContextWindowSlideThreshold.
  ///
  /// In zh, this message translates to:
  /// **'触发上下文窗口滑动压缩的使用比例。\n\n例如：模型上下文窗口有 128K Token，设为 0.6 表示当已用 Token 超过 60%（约 77K）时，自动压缩历史消息以腾出空间。\n\n设得太低会频繁压缩（可能丢失有用上下文），设得太高则可能来不及压缩就撞满。'**
  String get adminHelpContextWindowSlideThreshold;

  /// No description provided for @adminHelpContextWindowCriticalThreshold.
  ///
  /// In zh, this message translates to:
  /// **'触发上下文窗口硬熔断的使用比例。\n\n例如：设为 0.85 表示当 Token 使用超过 85% 时，Agent 会立即停止当前工具循环并返回已有结果，防止撞上模型的硬限制导致请求失败。\n\n这是最后一道安全线，应始终高于滑动压缩阈值。'**
  String get adminHelpContextWindowCriticalThreshold;

  /// No description provided for @agentLearnedTitle.
  ///
  /// In zh, this message translates to:
  /// **'Agent 自我学习'**
  String get agentLearnedTitle;

  /// No description provided for @agentLearnedMemory.
  ///
  /// In zh, this message translates to:
  /// **'记忆更新'**
  String get agentLearnedMemory;

  /// No description provided for @agentLearnedSkillPatch.
  ///
  /// In zh, this message translates to:
  /// **'技能优化'**
  String get agentLearnedSkillPatch;

  /// No description provided for @agentLearnedSkillSuggestion.
  ///
  /// In zh, this message translates to:
  /// **'技能建议'**
  String get agentLearnedSkillSuggestion;

  /// No description provided for @agentLearnedExperienceLesson.
  ///
  /// In zh, this message translates to:
  /// **'经验学习'**
  String get agentLearnedExperienceLesson;

  /// No description provided for @agentLearnedFailureLesson.
  ///
  /// In zh, this message translates to:
  /// **'纠错学习'**
  String get agentLearnedFailureLesson;

  /// No description provided for @deviceAuthRequestTitle.
  ///
  /// In zh, this message translates to:
  /// **'远程控制请求'**
  String get deviceAuthRequestTitle;

  /// No description provided for @deviceAuthRequestBody.
  ///
  /// In zh, this message translates to:
  /// **'移动设备请求远程控制此电脑。'**
  String get deviceAuthRequestBody;

  /// No description provided for @deviceAuthRequestAllow.
  ///
  /// In zh, this message translates to:
  /// **'允许'**
  String get deviceAuthRequestAllow;

  /// No description provided for @deviceAuthRequestDeny.
  ///
  /// In zh, this message translates to:
  /// **'拒绝'**
  String get deviceAuthRequestDeny;

  /// No description provided for @deviceAuthRequestTimeout.
  ///
  /// In zh, this message translates to:
  /// **'授权请求已超时'**
  String get deviceAuthRequestTimeout;

  /// No description provided for @deviceAuthActiveIndicator.
  ///
  /// In zh, this message translates to:
  /// **'远程控制中'**
  String get deviceAuthActiveIndicator;

  /// No description provided for @deviceAuthActiveIndicatorTooltip.
  ///
  /// In zh, this message translates to:
  /// **'移动设备正在远程控制此电脑'**
  String get deviceAuthActiveIndicatorTooltip;

  /// No description provided for @deviceAuthTitle.
  ///
  /// In zh, this message translates to:
  /// **'设备授权管理'**
  String get deviceAuthTitle;

  /// No description provided for @deviceAuthEmpty.
  ///
  /// In zh, this message translates to:
  /// **'暂无设备授权记录'**
  String get deviceAuthEmpty;

  /// No description provided for @deviceAuthSectionControlled.
  ///
  /// In zh, this message translates to:
  /// **'我控制的设备'**
  String get deviceAuthSectionControlled;

  /// No description provided for @deviceAuthSectionOwned.
  ///
  /// In zh, this message translates to:
  /// **'控制我设备的'**
  String get deviceAuthSectionOwned;

  /// No description provided for @deviceAuthRevokeAction.
  ///
  /// In zh, this message translates to:
  /// **'撤销授权'**
  String get deviceAuthRevokeAction;

  /// No description provided for @deviceAuthRevokeConfirmTitle.
  ///
  /// In zh, this message translates to:
  /// **'撤销授权'**
  String get deviceAuthRevokeConfirmTitle;

  /// No description provided for @deviceAuthRevokeConfirmBody.
  ///
  /// In zh, this message translates to:
  /// **'确定撤销对设备 {deviceName} 的远程控制授权？撤销后需重新授权才能继续控制。'**
  String deviceAuthRevokeConfirmBody(String deviceName);

  /// No description provided for @deviceAuthRevokeSuccess.
  ///
  /// In zh, this message translates to:
  /// **'已撤销授权'**
  String get deviceAuthRevokeSuccess;

  /// No description provided for @deviceAuthRevokeFailed.
  ///
  /// In zh, this message translates to:
  /// **'撤销失败'**
  String get deviceAuthRevokeFailed;

  /// No description provided for @deviceAuthPairingCodeGenerate.
  ///
  /// In zh, this message translates to:
  /// **'生成配对码'**
  String get deviceAuthPairingCodeGenerate;

  /// No description provided for @deviceAuthPairingCodeTitle.
  ///
  /// In zh, this message translates to:
  /// **'设备配对码'**
  String get deviceAuthPairingCodeTitle;

  /// No description provided for @deviceAuthPairingCodeInstructions.
  ///
  /// In zh, this message translates to:
  /// **'在另一台设备上输入此配对码以授权远程控制'**
  String get deviceAuthPairingCodeInstructions;

  /// No description provided for @deviceAuthPairingCodeExpiry.
  ///
  /// In zh, this message translates to:
  /// **'有效期剩余 {minutes}:{seconds}'**
  String deviceAuthPairingCodeExpiry(String minutes, String seconds);

  /// No description provided for @deviceAuthPairingCodeExpired.
  ///
  /// In zh, this message translates to:
  /// **'配对码已过期'**
  String get deviceAuthPairingCodeExpired;

  /// No description provided for @deviceAuthPairingCodeCopied.
  ///
  /// In zh, this message translates to:
  /// **'配对码已复制到剪贴板'**
  String get deviceAuthPairingCodeCopied;

  /// No description provided for @deviceAuthPairingCodeError.
  ///
  /// In zh, this message translates to:
  /// **'生成配对码失败'**
  String get deviceAuthPairingCodeError;

  /// No description provided for @deviceAuthPairingCodeCopy.
  ///
  /// In zh, this message translates to:
  /// **'复制'**
  String get deviceAuthPairingCodeCopy;

  /// No description provided for @deviceAuthClaimTitle.
  ///
  /// In zh, this message translates to:
  /// **'使用配对码连接'**
  String get deviceAuthClaimTitle;

  /// No description provided for @deviceAuthClaimHint.
  ///
  /// In zh, this message translates to:
  /// **'请输入6位配对码'**
  String get deviceAuthClaimHint;

  /// No description provided for @deviceAuthClaimAction.
  ///
  /// In zh, this message translates to:
  /// **'连接'**
  String get deviceAuthClaimAction;

  /// No description provided for @deviceAuthClaimSuccess.
  ///
  /// In zh, this message translates to:
  /// **'配对成功，设备已授权'**
  String get deviceAuthClaimSuccess;

  /// No description provided for @deviceAuthClaimFailed.
  ///
  /// In zh, this message translates to:
  /// **'配对失败'**
  String get deviceAuthClaimFailed;

  /// No description provided for @deviceAuthClaimExpired.
  ///
  /// In zh, this message translates to:
  /// **'配对码已过期，请重新生成'**
  String get deviceAuthClaimExpired;

  /// No description provided for @deviceAuthClaimInvalid.
  ///
  /// In zh, this message translates to:
  /// **'无效的配对码'**
  String get deviceAuthClaimInvalid;

  /// No description provided for @deviceAuthClaimOwnDevice.
  ///
  /// In zh, this message translates to:
  /// **'该配对码属于您自己的设备，同账号设备无需额外配对，可直接从设备列表中选择使用'**
  String get deviceAuthClaimOwnDevice;

  /// No description provided for @remoteDevicesSectionOwn.
  ///
  /// In zh, this message translates to:
  /// **'我的设备'**
  String get remoteDevicesSectionOwn;

  /// No description provided for @remoteDevicesSectionAuthorized.
  ///
  /// In zh, this message translates to:
  /// **'已授权控制的设备'**
  String get remoteDevicesSectionAuthorized;

  /// No description provided for @remoteDevicesConnectPairingCode.
  ///
  /// In zh, this message translates to:
  /// **'使用配对码连接'**
  String get remoteDevicesConnectPairingCode;

  /// No description provided for @close.
  ///
  /// In zh, this message translates to:
  /// **'关闭'**
  String get close;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
