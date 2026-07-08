// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'AI Assistant';

  @override
  String get loginTitle => 'Sign in';

  @override
  String get loginSubtitle => 'Welcome back';

  @override
  String get loginButton => 'Sign in';

  @override
  String get loginNoAccount => 'New here? ';

  @override
  String get loginCreateAccount => 'Create account';

  @override
  String get registerTitle => 'Create account';

  @override
  String get registerSubtitle => 'Join AI Assistant';

  @override
  String get registerButton => 'Create account';

  @override
  String get registerHasAccount => 'Already have an account? ';

  @override
  String get registerSignIn => 'Sign in';

  @override
  String get fieldUsername => 'Username';

  @override
  String get fieldUsernameHint => 'At least 3 characters';

  @override
  String get fieldEmail => 'Email';

  @override
  String get fieldPassword => 'Password';

  @override
  String get fieldPasswordHint => 'At least 8 characters';

  @override
  String get fieldConfirmPassword => 'Confirm password';

  @override
  String get validationUsernameRequired => 'Username is required';

  @override
  String get validationUsernameTooShort =>
      'Username must be at least 3 characters';

  @override
  String get validationUsernameTooLong =>
      'Username must be at most 50 characters';

  @override
  String get validationEmailRequired => 'Email is required';

  @override
  String get validationEmailInvalid => 'Enter a valid email address';

  @override
  String get validationPasswordRequired => 'Password is required';

  @override
  String get validationPasswordTooShort =>
      'Password must be at least 8 characters';

  @override
  String get validationConfirmPasswordRequired =>
      'Please confirm your password';

  @override
  String get validationPasswordMismatch => 'Passwords do not match';

  @override
  String get chatTitle => 'AI Assistant';

  @override
  String get chatInputHint => 'Type a message...';

  @override
  String get composerHintSupplement => 'Supplement the agent…';

  @override
  String get supplementSendTooltip => 'Send supplement (long-press for mode)';

  @override
  String get supplementMenuSteer => 'Inject into current turn';

  @override
  String get supplementMenuEnqueue => 'Queue, auto-send after this turn';

  @override
  String get supplementAckedSteered => 'Injected into current turn';

  @override
  String get supplementAckedEnqueued =>
      'Queued — will auto-send after this turn';

  @override
  String get supplementBubbleBadge => '↩ Supplement';

  @override
  String get supplementBubbleAcknowledged => '✓ Acknowledged';

  @override
  String get supplementBubbleAutoSent => '↩ Auto-sent';

  @override
  String get supplementRejectedQueueFull =>
      'Supplement queue is full; try again shortly';

  @override
  String get supplementRejectedRateLimited =>
      'Too many supplements; try again shortly';

  @override
  String get supplementRejectedTextTooLong => 'Supplement text is too long';

  @override
  String get agentLearnedUndo => 'Undo';

  @override
  String get agentLearnedUndoSuccess => 'Undone';

  @override
  String get agentLearnedUndoFailed => 'Undo failed';

  @override
  String get chatWelcomeTitle => 'Hi, I\'m your AI Agent';

  @override
  String get chatWelcomeSubtitle =>
      'I can plan multi-step tasks, search the web, generate text and images, run code, control your PC or phone, and remember what we\'ve learned.\nJust describe your goal — I\'ll pick the right Skills and tools.';

  @override
  String get chatErrorSend => 'Failed to send, please try again';

  @override
  String get chatLoginPrompt => 'Sign in to save your conversation history';

  @override
  String get chatLoginButton => 'Sign in / Register';

  @override
  String get chatAnonymousLimitTitle => 'Free limit reached';

  @override
  String get chatAnonymousLimitBody => 'Sign in for unlimited access';

  @override
  String get chatAnonymousLimitAction => 'Sign in';

  @override
  String chatAnonymousBannerRemaining(int count) {
    return '$count free messages left';
  }

  @override
  String get chatAnonymousBannerRegister => 'Create free account';

  @override
  String get chatNewConversation => 'New chat';

  @override
  String get chatHistory => 'History';

  @override
  String get chatHistoryEmpty => 'No conversations yet';

  @override
  String get chatDeleteConversation => 'Delete';

  @override
  String get chatDeleteConversationConfirm => 'Delete this conversation?';

  @override
  String get chatTimeJustNow => 'Just now';

  @override
  String chatTimeMinutesAgo(int count) {
    return '$count min ago';
  }

  @override
  String chatTimeHoursAgo(int count) {
    return '$count h ago';
  }

  @override
  String chatTimeDaysAgo(int count) {
    return '$count d ago';
  }

  @override
  String get chatMessageActions => 'Message actions';

  @override
  String get chatMessageCopy => 'Copy';

  @override
  String get chatMessageCopied => 'Copied to clipboard';

  @override
  String get chatMessageCopyPlainText => 'Copy plain text';

  @override
  String get chatMessageCopyMarkdown => 'Copy Markdown';

  @override
  String get chatMessageEdit => 'Edit and resend';

  @override
  String get chatMessageEditing => 'Editing message';

  @override
  String get chatMessageEditCancel => 'Cancel editing';

  @override
  String get chatMessageRegenerate => 'Regenerate';

  @override
  String get chatResumePlan => 'Resume';

  @override
  String get chatScrollToBottom => 'Scroll to bottom';

  @override
  String chatToolCallLabel(String toolName) {
    return 'Tool call: $toolName';
  }

  @override
  String get chatToolCallArgs => 'Arguments';

  @override
  String get chatToolCallResult => 'Result';

  @override
  String get chatToolCallRunning => 'Running...';

  @override
  String get chatToolCallTerminated => 'Terminated';

  @override
  String get chatSubagentProgressTitle => 'Sub-agent progress';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsTheme => 'Theme';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsThemeSystem => 'System';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsAccount => 'Account';

  @override
  String get settingsLogin => 'Sign in / Register';

  @override
  String get settingsLogout => 'Sign out';

  @override
  String get settingsLogoutConfirm => 'Sign out?';

  @override
  String get settingsLogoutConfirmYes => 'Sign out';

  @override
  String get settingsLogoutConfirmNo => 'Cancel';

  @override
  String get settingsUsername => 'Username';

  @override
  String get settingsEmail => 'Email';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonConfirm => 'Confirm';

  @override
  String get commonBack => 'Back';

  @override
  String get commonRetry => 'Retry';

  @override
  String get commonError => 'Operation failed, please try again';

  @override
  String get notificationViewDetails => 'View details';

  @override
  String get notificationCollapseDetails => 'Collapse';

  @override
  String get notificationDismiss => 'Dismiss';

  @override
  String get mcpSettingsTitle => 'MCP Tools';

  @override
  String get mcpAddServer => 'Add server';

  @override
  String get mcpServerName => 'Name';

  @override
  String get mcpServerNameHint => 'e.g. my-tool';

  @override
  String get mcpServerNameRequired => 'Please enter a server name';

  @override
  String get mcpServerUrl => 'Server URL';

  @override
  String get mcpServerUrlRequired => 'Please enter a server URL';

  @override
  String get mcpServerUrlInvalid => 'Please enter a valid URL';

  @override
  String get mcpDeleteServer => 'Delete';

  @override
  String get mcpDeleteConfirm => 'Delete server';

  @override
  String mcpDeleteConfirmBody(String name) {
    return 'Delete \"$name\"?';
  }

  @override
  String get mcpDeleteConfirmYes => 'Delete';

  @override
  String get mcpImportJson => 'Import JSON';

  @override
  String get mcpImportJsonHint =>
      'Paste standard mcpServers JSON. Remote servers (url field) are imported here. On desktop, local stdio servers (command field) are imported to the Local tab.';

  @override
  String get mcpImportPaste => 'Paste from clipboard';

  @override
  String get mcpImportConfirm => 'Import';

  @override
  String get mcpImportInvalidJson =>
      'Invalid JSON format, please check and try again';

  @override
  String mcpImportSuccess(int imported, int skipped) {
    return 'Imported $imported, skipped $skipped duplicates';
  }

  @override
  String mcpImportCommandSkipped(int count) {
    return '$count local command type(s) skipped (not supported on mobile)';
  }

  @override
  String get mcpEmptyTitle => 'No MCP tools yet';

  @override
  String get mcpEmptySubtitle =>
      'Add a remote MCP server to let the AI assistant use its tools';

  @override
  String get mcpManageTools => 'MCP';

  @override
  String mcpDetailTitle(String name) {
    return '$name Details';
  }

  @override
  String get mcpDetailLoading => 'Connecting to server...';

  @override
  String get mcpDetailErrorRetry => 'Connection failed, please retry';

  @override
  String get mcpDetailTools => 'Tools';

  @override
  String get mcpDetailResources => 'Resources';

  @override
  String get mcpDetailPrompts => 'Prompts';

  @override
  String get mcpDetailEmpty => 'None';

  @override
  String mcpDetailToolsCount(int count) {
    return '$count tools';
  }

  @override
  String mcpDetailResourcesCount(int count) {
    return '$count resources';
  }

  @override
  String mcpDetailPromptsCount(int count) {
    return '$count prompts';
  }

  @override
  String get mcpDetailNoDescription => 'No description';

  @override
  String get mcpDetailViewDetails => 'View details';

  @override
  String get settingsAbout => 'About';

  @override
  String get settingsVersion => 'Version';

  @override
  String get settingsCheckUpdate => 'Check for Updates';

  @override
  String settingsCheckUpdateNew(String version) {
    return 'New version $version available';
  }

  @override
  String get settingsUpdateAvailableTitle => 'Update Available';

  @override
  String settingsUpdateAvailableContent(String version) {
    return 'Version $version is now available.';
  }

  @override
  String get settingsUpdateViewRelease => 'View Release';

  @override
  String get settingsUpdateLater => 'Later';

  @override
  String get settingsCheckUpdateUpToDate => 'You\'re up to date';

  @override
  String get settingsCheckUpdateError => 'Check failed, please retry';

  @override
  String get settingsUpdateNow => 'Update Now';

  @override
  String settingsUpdateDownloading(int progress) {
    return 'Downloading... $progress%';
  }

  @override
  String get settingsUpdateReadyToInstall => 'Download complete';

  @override
  String get settingsUpdateInstallNow => 'Install Now';

  @override
  String get settingsUpdateInstallLater => 'Install Later';

  @override
  String get settingsUpdateCancelDownload => 'Cancel Download';

  @override
  String get settingsUpdateOpenDmg => 'Open Installer';

  @override
  String get settingsUpdateOpenDmgLater => 'Later';

  @override
  String get settingsUpdateMacOsReadyHint =>
      'Click \"Open Installer\", then drag the app to the Applications folder to complete the update.';

  @override
  String get skillsSettingsTitle => 'Agent Skills';

  @override
  String get skillsManageSkills => 'Agent Skills';

  @override
  String get skillsAddSkill => 'Add skill';

  @override
  String get skillsSkillName => 'Name';

  @override
  String get skillsSkillNameHint => 'e.g. code-review';

  @override
  String get skillsSkillNameRequired => 'Please enter a skill name';

  @override
  String get skillsSkillNameInvalid =>
      'Only lowercase letters, digits, and hyphens; must start with a letter';

  @override
  String get skillsSkillDescription => 'Description';

  @override
  String get skillsSkillDescriptionHint =>
      'Describe when and how to use this skill';

  @override
  String get skillsSkillDescriptionRequired => 'Please enter a description';

  @override
  String get skillsSkillBody => 'Instructions (Markdown)';

  @override
  String get skillsSkillBodyHint =>
      'Detailed Markdown instructions for this skill...';

  @override
  String get skillsSkillBodySourceMode => 'Source';

  @override
  String get skillsSkillBodyPreviewMode => 'Preview';

  @override
  String get skillsSkillBodyPreviewEmpty =>
      'No skill instructions to preview yet';

  @override
  String get skillsDeleteSkill => 'Delete';

  @override
  String get skillsDeleteConfirm => 'Delete skill';

  @override
  String skillsDeleteConfirmBody(String name) {
    return 'Delete \"$name\"?';
  }

  @override
  String get skillsDeleteConfirmYes => 'Delete';

  @override
  String get skillsEditSkill => 'Edit skill';

  @override
  String get skillsSave => 'Save';

  @override
  String get skillsEmptyTitle => 'No custom skills yet';

  @override
  String get skillsEmptySubtitle =>
      'Add skills to let the AI assistant load specialised instructions on demand';

  @override
  String get skillsImportSkillMd => 'Import SKILL.md';

  @override
  String get skillsImportSkillMdHint =>
      'Paste the contents of a SKILL.md file — name and description will be parsed automatically';

  @override
  String get skillsImportInvalidFormat =>
      'Invalid format: ensure the file contains valid YAML frontmatter with name and description fields';

  @override
  String get skillsFiles => 'Bundled Files (Tier 3)';

  @override
  String get skillsFilesHint =>
      'On-demand reference docs and scripts the Agent can read via the read_skill_file tool';

  @override
  String get skillsAddFile => 'Add File';

  @override
  String get skillsEditFile => 'Edit File';

  @override
  String get skillsFileName => 'File Path';

  @override
  String get skillsFileNameHint =>
      'e.g. references/api.md or scripts/extract.py';

  @override
  String get skillsFileNameRequired => 'File path is required';

  @override
  String get skillsFileNameInvalid =>
      'Path must not contain .. or start with /';

  @override
  String get skillsFileContent => 'File Content';

  @override
  String get skillsFileContentHint =>
      'Enter file content (any text format supported)';

  @override
  String get skillsFileContentRequired => 'File content is required';

  @override
  String get skillsFileDeleteConfirm => 'Delete this file?';

  @override
  String get skillsFileSaved => 'File saved';

  @override
  String get skillsOptionalFields => 'Optional fields (Agent Skills spec)';

  @override
  String get skillsLicense => 'License';

  @override
  String get skillsLicenseHint => 'e.g. MIT, Apache-2.0';

  @override
  String get skillsCompatibility => 'Requirements';

  @override
  String get skillsCompatibilityHint =>
      'e.g. Requires Python 3.14+, macOS only';

  @override
  String get skillsAllowedTools => 'Allowed Tools';

  @override
  String get skillsAllowedToolsHint =>
      'Comma-separated tool names, e.g. web_search, fetch_url';

  @override
  String get skillsMetadata => 'Runtime Config';

  @override
  String get skillsMetadataEmpty => 'No runtime config';

  @override
  String get skillsAllowedToolsBadge => 'Tools';

  @override
  String get skillsMetadataBadge => 'Config';

  @override
  String get skillsFileSaving => 'Saving files…';

  @override
  String get skillsScriptNotSupported =>
      'Skill instructions work fully; scripts/ execution is not yet implemented';

  @override
  String get apiconfigTitle => 'AI Model Config';

  @override
  String get apiconfigManage => 'AI Provider (API Key)';

  @override
  String get apiconfigAdd => 'Add config';

  @override
  String get apiconfigProvider => 'Provider';

  @override
  String get apiconfigApiKey => 'API Key';

  @override
  String get apiconfigApiKeyHint => 'Enter your API Key';

  @override
  String get apiconfigApiKeyRequired => 'Please enter an API Key';

  @override
  String get apiconfigPasteFromClipboard => 'Paste from clipboard';

  @override
  String get apiconfigBaseUrl => 'Custom API Base URL';

  @override
  String get apiconfigBaseUrlHint => 'e.g. https://api.example.com/v1';

  @override
  String get apiconfigBaseUrlRequired =>
      'Base URL is required for a custom gateway';

  @override
  String get apiconfigValidateAndFetch => 'Validate key & fetch models';

  @override
  String get apiconfigModel => 'Model';

  @override
  String get apiconfigModelHint => 'Select a model';

  @override
  String get apiconfigModelRequired => 'Please select a model';

  @override
  String get apiconfigSave => 'Save';

  @override
  String get apiconfigAdvancedOptions => 'Advanced options';

  @override
  String get apiconfigLabel => 'Label (optional)';

  @override
  String get apiconfigLabelHint => 'A name to distinguish this config';

  @override
  String get apiconfigSwitchKey => 'Switch Key';

  @override
  String get apiconfigActive => 'Active';

  @override
  String get apiconfigActivate => 'Use this config';

  @override
  String get apiconfigNeedsUpdate =>
      'API Key is invalid or expired — please update it';

  @override
  String get apiconfigDelete => 'Delete';

  @override
  String get apiconfigDeleteConfirm => 'Delete config';

  @override
  String apiconfigDeleteConfirmBody(String provider) {
    return 'Delete the \"$provider\" configuration?';
  }

  @override
  String get apiconfigDeleteConfirmYes => 'Delete';

  @override
  String get apiconfigDeactivate => 'Disable';

  @override
  String get apiconfigDeactivateConfirm => 'Disable this config';

  @override
  String get apiconfigDeactivateConfirmBody =>
      'Your API key will be deactivated. Future chats will use the platform default model. The config is kept and can be re-enabled anytime.';

  @override
  String get apiconfigSavedAndActivated => 'Config saved and activated';

  @override
  String get apiconfigSavedOfferUse => 'Config saved.';

  @override
  String get apiconfigUseNow => 'Use now';

  @override
  String get apiconfigEdit => 'Edit config';

  @override
  String get apiconfigCurrentKey => 'Current key';

  @override
  String get apiconfigKeepKeyHint =>
      'New API key (leave blank to keep existing)';

  @override
  String get apiconfigValidateWithNewKey => 'Validate & update model list';

  @override
  String chatApiConfigOwn(String provider) {
    return 'Own•$provider';
  }

  @override
  String get chatApiConfigDefault => 'Default';

  @override
  String get apiconfigSelectProvider => 'Select provider';

  @override
  String get apiconfigSelectModel => 'Select a model';

  @override
  String apiconfigShowMore(int count) {
    return 'Show $count more';
  }

  @override
  String get apiconfigSearchModel => 'Search model...';

  @override
  String get apiconfigNoMatchingModels => 'No matching models';

  @override
  String get apiconfigShowLess => 'Collapse';

  @override
  String get apiconfigCustomModelHint => 'Enter model name, e.g. gpt-4o';

  @override
  String get apiconfigCustomModelEmpty =>
      'This service does not provide a model list. Please enter the model name manually';

  @override
  String get apiconfigVisionModel => 'Vision Model';

  @override
  String get apiconfigVisionModelHint =>
      'Dedicated model for image analysis. Uses your chat model when not set';

  @override
  String get apiconfigVisionModelUseCurrent => 'Use Current Model';

  @override
  String get apiconfigVisionModelNotSet => 'Not set';

  @override
  String get apiconfigContextWindow => 'Context Window';

  @override
  String get apiconfigContextWindowHint =>
      'Maximum input tokens. Leave blank to auto-resolve from the provider response or built-in table.';

  @override
  String get apiconfigContextWindowEditHint => 'Tokens (e.g. 200000)';

  @override
  String get apiconfigContextWindowReset => 'Reset to auto';

  @override
  String get apiconfigContextWindowSourceApi => 'From provider';

  @override
  String get apiconfigContextWindowSourceInferred => 'Inferred';

  @override
  String get apiconfigContextWindowSourceManual => 'Manual';

  @override
  String get apiconfigContextWindowSourceUnknown => 'Unknown';

  @override
  String get apiconfigContextWindowInvalid =>
      'Enter a positive integer (max 2,000,000)';

  @override
  String get apiconfigEmptyTitle => 'No API key configured';

  @override
  String get apiconfigEmptySubtitle =>
      'Add your own API key to use a specific provider and model';

  @override
  String get mcpHelpTitle => 'What is MCP?';

  @override
  String get mcpHelpContent =>
      'MCP (Model Context Protocol) allows the AI to use external tools. For example, you can configure tools to read local files, search the web, or query databases, and the AI will automatically use them when needed to help you.';

  @override
  String get skillsHelpTitle => 'What are Agent Skills?';

  @override
  String get skillsHelpContent =>
      'Agent Skills are predefined workflows or specific abilities for the AI. Think of them as scripts for complex tasks you often ask the AI to do. Once configured, you can trigger a skill with a single sentence, and the AI will automatically follow the script step by step.';

  @override
  String get attachmentPickerTitle => 'Add attachment';

  @override
  String get attachmentPickerImage => 'Photo';

  @override
  String get attachmentPickerCamera => 'Camera';

  @override
  String get attachmentPickerDocument => 'Document';

  @override
  String get attachmentPickerAudio => 'Audio';

  @override
  String get attachmentSizeExceeded => 'File too large, skipped (max 7 MB)';

  @override
  String get attachmentCountExceeded => 'Attachment limit reached (max 10)';

  @override
  String get clipboardPasteUnsupportedFile =>
      'The clipboard file type is not supported. Use docx, xlsx, xls, txt, md, or csv documents.';

  @override
  String get clipboardPastePartialUnsupported =>
      'Some clipboard files were not added because of type or size limits.';

  @override
  String get settingsAiConfig => 'AI Configuration';

  @override
  String get settingsAppearance => 'Appearance';

  @override
  String get settingsDangerZone => 'Danger Zone';

  @override
  String get settingsPersonalization => 'Personalization';

  @override
  String get settingsGroupCapabilities => 'AI Capabilities';

  @override
  String get settingsGroupCapabilitiesHint =>
      'Tools and prompts the model can use';

  @override
  String get settingsGroupData => 'Data & Privacy';

  @override
  String get settingsGroupDataHint =>
      'Manage API keys, memory, and notifications';

  @override
  String get settingsGroupAdvanced => 'Advanced';

  @override
  String get settingsGroupAdvancedHint =>
      'Remote devices, tool permissions, platform features';

  @override
  String get languageZh => '中文';

  @override
  String get languageEn => 'English';

  @override
  String get systemPromptTitle => 'Custom System Prompt';

  @override
  String get systemPromptManage => 'Custom System Prompt';

  @override
  String get systemPromptHelpTitle => 'What is a custom system prompt?';

  @override
  String get systemPromptHelpContent =>
      'A custom system prompt is injected at the start of every conversation to shape the AI\'s tone, style, or persona. For example: \"Always reply concisely in English\" or \"You are a professional legal advisor\". Leave it blank to use the default behaviour.';

  @override
  String get systemPromptPageTitle => 'Custom System Prompt';

  @override
  String get systemPromptHint =>
      'e.g. Always reply concisely in English. Use Markdown formatting...';

  @override
  String get systemPromptPlaceholder => 'Not set — using default behaviour';

  @override
  String get systemPromptSave => 'Save';

  @override
  String get systemPromptClear => 'Clear';

  @override
  String get systemPromptSaved => 'Saved';

  @override
  String get systemPromptCleared => 'Cleared';

  @override
  String systemPromptCharCount(int count, int max) {
    return '$count / $max characters';
  }

  @override
  String get onboardingWelcomeTitle => 'Welcome to AI Assistant';

  @override
  String get onboardingAiDisclosureTitle => 'About AI-Generated Content';

  @override
  String get onboardingAiDisclosureBody =>
      'This app uses third-party AI services (e.g. DeepSeek, OpenAI) to generate responses. AI can make mistakes — do not rely on it for professional medical, legal, or financial decisions. Generated content does not represent the views of the developer.';

  @override
  String get onboardingAgeConfirm =>
      'I confirm that I am 18 years of age or older';

  @override
  String get onboardingTermsPrefix => 'I have read and agree to the ';

  @override
  String get onboardingPrivacyPolicy => 'Privacy Policy';

  @override
  String get onboardingTermsAnd => ' and ';

  @override
  String get onboardingTermsOfService => 'Terms of Service';

  @override
  String get onboardingGetStarted => 'Get Started';

  @override
  String get settingsLegal => 'Privacy & Legal';

  @override
  String get settingsPrivacyPolicy => 'Privacy Policy';

  @override
  String get settingsTermsOfService => 'Terms of Service';

  @override
  String get settingsDeleteAccount => 'Delete account';

  @override
  String get settingsDeleteAccountConfirmTitle => 'Delete account';

  @override
  String get settingsDeleteAccountConfirmBody =>
      'This will permanently delete your account and all associated data. This action cannot be undone. Enter your password to confirm:';

  @override
  String get settingsDeleteAccountPasswordHint => 'Enter your password';

  @override
  String get settingsDeleteAccountConfirmYes => 'Delete permanently';

  @override
  String get settingsDeleteAccountSuccess => 'Account deleted';

  @override
  String get interruptToolAuthTitle => 'Authorization Required';

  @override
  String get interruptApprove => 'Approve';

  @override
  String get interruptDeny => 'Deny';

  @override
  String get interruptRiskHigh => 'High Risk';

  @override
  String get interruptRiskMedium => 'Medium Risk';

  @override
  String get interruptRiskLow => 'Low Risk';

  @override
  String get interruptClarificationTitle => 'More Information Needed';

  @override
  String get interruptSubmit => 'Submit';

  @override
  String get interruptCancel => 'Cancel';

  @override
  String get interruptResuming => 'Resuming...';

  @override
  String get interruptCustomOptionHint => 'Please specify';

  @override
  String get interruptOtherOption => 'Other (specify)';

  @override
  String get interruptConfirmYes => 'Yes';

  @override
  String get interruptConfirmNo => 'No';

  @override
  String get mcpRequiresAuth => 'Requires Auth';

  @override
  String get mcpRequiresAuthHint =>
      'When enabled, the AI will request your approval before calling tools on this server';

  @override
  String get mcpHeaders => 'Custom Request Headers';

  @override
  String get mcpHeadersHint =>
      'HTTP headers for authentication, e.g. Authorization, X-API-Key';

  @override
  String get mcpAddHeader => 'Add Header';

  @override
  String get mcpEditHeader => 'Edit Header';

  @override
  String get mcpHeaderKey => 'Header Name';

  @override
  String get mcpHeaderKeyHint => 'e.g. Authorization, X-API-Key';

  @override
  String get mcpHeaderValue => 'Header Value';

  @override
  String get mcpHeaderValueHint => 'e.g. Bearer your-token-here';

  @override
  String get mcpHeaderKeyRequired => 'Header name is required';

  @override
  String get mcpHeaderValueRequired => 'Header value is required';

  @override
  String mcpHeadersCount(int count) {
    return '$count custom header(s)';
  }

  @override
  String get mcpEdit => 'Edit Server';

  @override
  String get mcpCommonHeaderBearerToken => 'Authorization: Bearer Token';

  @override
  String get mcpCommonHeaderApiKey => 'X-API-Key';

  @override
  String get mcpRemoteServersTab => 'Remote';

  @override
  String get mcpLocalServersTab => 'Local';

  @override
  String get mcpLocalAddServer => 'Add local server';

  @override
  String get mcpLocalEmptyTitle => 'No local MCP servers';

  @override
  String get mcpLocalEmptySubtitle =>
      'Add a local stdio MCP server (e.g. npx @modelcontextprotocol/server-filesystem) to let the AI use tools on your PC';

  @override
  String get mcpLocalServerCommand => 'Command';

  @override
  String get mcpLocalServerCommandHint =>
      'e.g. npx, uvx, python, /usr/local/bin/my-server';

  @override
  String get mcpLocalServerCommandRequired => 'Please enter a command';

  @override
  String get mcpLocalServerArgs => 'Arguments';

  @override
  String get mcpLocalServerArgsHint =>
      'e.g. -y @modelcontextprotocol/server-filesystem ~/Desktop';

  @override
  String get mcpLocalServerRunning => 'Running';

  @override
  String get mcpLocalServerStopped => 'Stopped';

  @override
  String get mcpLocalServerStarting => 'Starting';

  @override
  String get mcpLocalServerError => 'Error';

  @override
  String get mcpLocalServerStart => 'Start';

  @override
  String get mcpLocalServerStop => 'Stop';

  @override
  String get mcpLocalDeleteServer => 'Delete';

  @override
  String get mcpLocalDeleteConfirm => 'Delete server';

  @override
  String mcpLocalDeleteConfirmBody(String name) {
    return 'Delete \"$name\"?';
  }

  @override
  String get mcpLocalDeleteConfirmYes => 'Delete';

  @override
  String mcpLocalToolsCount(int count) {
    return '$count tool(s) available';
  }

  @override
  String get mcpImportJsonHintWithLocal =>
      'Paste standard mcpServers JSON. Remote servers (url field) and local stdio servers (command field) are supported.';

  @override
  String get memoryTitle => 'Memory Management';

  @override
  String get memoryManage => 'AI Memory';

  @override
  String get memoryEmptyTitle => 'No memories stored yet';

  @override
  String get memoryEmptySubtitle =>
      'The AI assistant will automatically learn and remember important information from your conversations';

  @override
  String get memoryDeleteError => 'Failed to delete, please try again';

  @override
  String get memoryClearAll => 'Clear All';

  @override
  String get memoryClearAllConfirm =>
      'Clear all memories? This action cannot be undone.';

  @override
  String get memoryClearAllSuccess => 'All memories cleared';

  @override
  String get memoryTypeAll => 'All';

  @override
  String get memoryTypeProfile => 'Profile';

  @override
  String get memoryTypeNote => 'Notes';

  @override
  String get memoryTypeEpisodic => 'Episodes';

  @override
  String get memoryTypeProcedural => 'Rules';

  @override
  String get memoryTypeSummary => 'Summaries';

  @override
  String get chatTokens => 'tokens';

  @override
  String get chatTokenUsageDetail => 'Token Usage';

  @override
  String get chatTokenInput => 'Input Tokens';

  @override
  String get chatTokenOutput => 'Output Tokens';

  @override
  String get chatTokenThinking => 'Thinking Tokens';

  @override
  String get chatTokenTotal => 'Total';

  @override
  String get chatContextWindow => 'Context Window';

  @override
  String get chatContextUsed => 'Used';

  @override
  String chatContextWindowUsage(String used, String total) {
    return '$used / $total';
  }

  @override
  String get chatContextWindowDetail => 'Context Window Usage';

  @override
  String get chatContextWindowSize => 'Model context limit';

  @override
  String chatContextWindowUsagePercent(String percent) {
    return '$percent% used';
  }

  @override
  String get chatContextWindowUnknown => 'Unknown model limit';

  @override
  String get chatTokenConversationTotal => 'Conversation Total';

  @override
  String chatTokenConversationTurns(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count turns',
      one: '$count turn',
    );
    return '$_temp0';
  }

  @override
  String chatStreamingContext(String percent) {
    return 'Context $percent';
  }

  @override
  String chatStreamingToolRound(int round) {
    return 'Tool round $round';
  }

  @override
  String get settingsChangePassword => 'Change password';

  @override
  String get changePasswordTitle => 'Change Password';

  @override
  String get changePasswordCurrentPassword => 'Current password';

  @override
  String get changePasswordNewPassword => 'New password';

  @override
  String get changePasswordConfirmPassword => 'Confirm new password';

  @override
  String get changePasswordSave => 'Save';

  @override
  String get changePasswordSuccess =>
      'Password updated. Other devices will be signed out on their next refresh.';

  @override
  String get changePasswordCurrentRequired =>
      'Please enter your current password';

  @override
  String get changePasswordNewRequired => 'Please enter a new password';

  @override
  String get changePasswordNewTooShort =>
      'New password must be at least 8 characters';

  @override
  String get changePasswordConfirmRequired =>
      'Please confirm your new password';

  @override
  String get changePasswordMismatch => 'Passwords do not match';

  @override
  String get retryButton => 'Retry';

  @override
  String get marketplaceTitle => 'Marketplace';

  @override
  String get marketplaceAll => 'All';

  @override
  String get marketplaceSkill => 'Skills';

  @override
  String get marketplaceSearch => 'Search extensions...';

  @override
  String get marketplaceCategories => 'Categories';

  @override
  String get marketplaceSortPopular => 'Most Popular';

  @override
  String get marketplaceSortNewest => 'Newest';

  @override
  String get marketplaceSortRating => 'Top Rated';

  @override
  String marketplaceTotal(int count) {
    return '$count items';
  }

  @override
  String get marketplaceInstall => 'Install';

  @override
  String get marketplaceInstalled => 'Installed';

  @override
  String get marketplaceBuiltin => 'Built-in';

  @override
  String get marketplaceUninstall => 'Remove';

  @override
  String get marketplaceInstallSuccess => 'Installed successfully';

  @override
  String get marketplaceManageSkills => 'Manage skills';

  @override
  String get marketplaceUninstallSuccess => 'Removed';

  @override
  String get marketplaceInstallFailed => 'Installation failed';

  @override
  String get marketplaceRating => 'Ratings';

  @override
  String get marketplaceRateThis => 'Rate this extension';

  @override
  String get marketplaceYourRating => 'Your rating';

  @override
  String get marketplaceFeatured => 'Featured';

  @override
  String get marketplaceExplore => 'All Extensions';

  @override
  String get marketplaceDescription => 'About';

  @override
  String get marketplaceServerUrl => 'Server URL';

  @override
  String get marketplaceRequiresAuth =>
      'Requires user authorization before use';

  @override
  String get marketplaceTags => 'Tags';

  @override
  String get marketplaceAuthor => 'Author';

  @override
  String get marketplaceNoItems => 'No items found';

  @override
  String get marketplaceEndOfList => 'You\'ve reached the end';

  @override
  String get marketplaceBrowseMarket => 'Browse Marketplace';

  @override
  String get marketplaceRegistriesTitle => 'Third-Party Registries';

  @override
  String get marketplaceRegistriesSubtitle =>
      'Community-maintained MCP and Skills registries where you can discover more great extensions.';

  @override
  String get marketplaceOpenInBrowser => 'Open in Browser';

  @override
  String get marketplaceOpenFailed => 'Cannot open link';

  @override
  String get marketplaceRegistryTypeBoth => 'MCP & Skills';

  @override
  String get websearchTitle => 'Web Search';

  @override
  String get websearchInfoTitle => 'About Web Search';

  @override
  String get websearchInfoBody =>
      'Add a paid Search API Key for better results. Without a key, DuckDuckGo is used automatically (free, no key required).';

  @override
  String get websearchAddKey => 'Add Search Key';

  @override
  String get websearchEditKey => 'Edit Search Key';

  @override
  String get websearchProviderLabel => 'Search Provider';

  @override
  String get websearchApiKeyLabel => 'API Key';

  @override
  String get websearchApiKeyHint => 'Enter API Key';

  @override
  String get websearchApiKeyRequired => 'Please enter an API Key';

  @override
  String get websearchActive => 'Active';

  @override
  String get websearchActivate => 'Activate';

  @override
  String get websearchDeactivate => 'Deactivate (use DuckDuckGo)';

  @override
  String get websearchSaveSuccess => 'Search config saved';

  @override
  String get websearchDeleteTitle => 'Delete Search Config';

  @override
  String websearchDeleteBody(String provider) {
    return 'Delete the $provider config?';
  }

  @override
  String get websearchEmpty =>
      'No search config. DuckDuckGo (free) is used by default.';

  @override
  String chatCitationsTitle(int count) {
    return 'Sources ($count)';
  }

  @override
  String get actionCancel => 'Cancel';

  @override
  String get actionDelete => 'Delete';

  @override
  String get actionSave => 'Save';

  @override
  String get actionEdit => 'Edit';

  @override
  String get actionRetry => 'Retry';

  @override
  String get genericError => 'Operation failed, please try again';

  @override
  String get subscriptionsTitle => 'Subscriptions';

  @override
  String get subscriptionsEmpty => 'No subscriptions yet';

  @override
  String get subscriptionsEmptyHint =>
      'Tap + to create one, or ask the AI in chat';

  @override
  String get newSubscription => 'New Subscription';

  @override
  String get subscriptionName => 'Name';

  @override
  String get subscriptionPrompt =>
      'Content prompt (tell AI what to search for)';

  @override
  String get daily => 'Daily';

  @override
  String get weekly => 'Weekly';

  @override
  String get dayOfWeek => 'Day of week';

  @override
  String get deliveryTime => 'Delivery time';

  @override
  String get deleteSubscriptionTitle => 'Delete Subscription';

  @override
  String deleteSubscriptionContent(String name) {
    return 'Delete subscription “$name”?';
  }

  @override
  String get inboxTitle => 'Notification Inbox';

  @override
  String get inboxEmpty => 'Inbox is empty';

  @override
  String get markAllRead => 'Mark all read';

  @override
  String get continueInChat => 'Continue in Chat';

  @override
  String get sources => 'Sources';

  @override
  String get aiSuggestionsEnabled => 'AI Personalised Suggestions';

  @override
  String get settingsTaskNotification => 'Task Completion Notifications';

  @override
  String get settingsTaskNotificationSubtitle =>
      'Send system notifications when Agent finishes tasks in the background';

  @override
  String get retry => 'Retry';

  @override
  String get requiredField => 'Please fill in all required fields';

  @override
  String get editSubscription => 'Edit Subscription';

  @override
  String get selectDayOfWeek => 'Please select a day of the week';

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get save => 'Save';

  @override
  String get voiceInputListening => 'Listening...';

  @override
  String get voiceInputNotAvailable =>
      'No speech recognition service found. Please enable Voice Input in system settings.';

  @override
  String get voiceInputPermissionDenied =>
      'Microphone permission is required for voice input';

  @override
  String get voiceInputError => 'Speech recognition failed, please try again';

  @override
  String get androidAgentControlTitle => 'Android Agent Control';

  @override
  String get androidAgentControlEnabled => 'Accessibility service enabled';

  @override
  String get androidAgentControlDisabled =>
      'Not enabled — tap to open system settings';

  @override
  String get androidAccessibilityHint =>
      'Agent needs Accessibility Service permission to control your phone';

  @override
  String get androidAccessibilityHintAction => 'Enable';

  @override
  String get pipAgentRunning => 'Agent running…';

  @override
  String get pipAgentDone => 'Done';

  @override
  String get overlayPermissionTitle => 'Overlay Permission';

  @override
  String get overlayPermissionEnabled =>
      'Agent can show a floating status window while running';

  @override
  String get overlayPermissionDisabled =>
      'Not granted — tap to open system settings';

  @override
  String get codeBlockCopy => 'Copy';

  @override
  String get codeBlockCopied => 'Copied!';

  @override
  String get mermaidDiagramLabel => 'Mermaid Diagram';

  @override
  String get thinkingLabel => 'Thinking';

  @override
  String get thinkingCollapse => 'Collapse';

  @override
  String get thinkingExpand => 'Expand';

  @override
  String get skillDetailSubtitle => 'Agent Skill';

  @override
  String get skillDetailInstructionsLabel => 'Instructions';

  @override
  String get skillDetailBuiltinNote =>
      'Built-in Agent skill, ready to use without extra configuration.';

  @override
  String get remoteDevicesTitle => 'Remote PC Devices';

  @override
  String get remoteDevicesRefresh => 'Refresh';

  @override
  String get remoteDevicesEmpty =>
      'No PC devices are currently online.\n\nLog in on a PC and Agent will connect automatically.';

  @override
  String remoteDevicesOnline(int count) {
    return '$count device(s) online';
  }

  @override
  String get remoteDevicesHint =>
      'Select a PC in the chat to remotely control its files and terminal via Agent.';

  @override
  String get remoteDevicesSelectTitle => 'Select Remote PC';

  @override
  String get remoteDevicesNone => 'No remote PC';

  @override
  String get remoteDevicesDisconnect => 'Disconnect';

  @override
  String get remoteDevicesDisconnectFailed => 'Disconnect failed';

  @override
  String get remoteDevicesNotConnected =>
      'This device is not connected to the Agent service';

  @override
  String get imageLoadError => 'Image failed to load';

  @override
  String get imageViewerClose => 'Close';

  @override
  String get imageLocalFile => 'Local file';

  @override
  String get capabilityVision => 'Vision';

  @override
  String get capabilityAudio => 'Audio';

  @override
  String get capabilityVideo => 'Video';

  @override
  String get capabilityImageGen => 'Image Gen';

  @override
  String get capabilityReasoning => 'Reasoning';

  @override
  String get capabilityTools => 'Tools';

  @override
  String imageGenAvailable(String provider, String model) {
    return 'Image generation available ($provider $model)';
  }

  @override
  String get imageGenChipLabel => 'AI Art';

  @override
  String get imageGenInfoTitle => 'AI Image Generation';

  @override
  String get imageGenInfoBody =>
      'Just tell the AI what image you want, for example:\n\n• \"Draw a cat running under the moonlight\"\n• \"Generate a sunset beach wallpaper, 16:9\"\n\nYou can specify style, composition, and aspect ratio.';

  @override
  String get imageGenInfoBodyI2I =>
      '\n\nYou can also upload a reference image for image-to-image generation.';

  @override
  String get imageGenInfoGotIt => 'Got it';

  @override
  String get imageGenSuggestion => '🎨 Try asking AI to draw';

  @override
  String get imageGenSuggestionPrompt => 'Draw me a picture of';

  @override
  String get imageGenConfigHint =>
      '✨ This config also supports AI image generation';

  @override
  String get imageGenConfigHintI2I =>
      '✨ This config supports AI image generation and image-to-image';

  @override
  String get imageGenCrossProviderHint =>
      '💡 Add an OpenAI or MiniMax config to enable AI image generation — AI will ask which model to use';

  @override
  String get relatedImagesTitle => 'Related Images';

  @override
  String get chatGeneratedImagesTitle => 'Generated images';

  @override
  String get chatGeneratedImageViewTooltip => 'View image';

  @override
  String get chatGeneratedImageSaveTooltip => 'Save image';

  @override
  String get chatGeneratedImageSaveDialogTitle => 'Save generated image';

  @override
  String get chatGeneratedImageCopyTooltip => 'Copy image link';

  @override
  String get chatGeneratedImageSaved => 'Image saved';

  @override
  String chatGeneratedImageSaveFailed(String error) {
    return 'Could not save image: $error';
  }

  @override
  String get chatGeneratedImageLinkCopied => 'Image link copied';

  @override
  String get chatGeneratedImageOpenFailed => 'This image cannot be opened';

  @override
  String get relatedVideosTitle => 'Recommended Videos';

  @override
  String get tapToView => 'Tap to view';

  @override
  String get workflowStepMemoryRetrieval => 'Memory retrieval';

  @override
  String get workflowStepModelCall => 'First token';

  @override
  String get workflowStepTotal => 'Total';

  @override
  String get memorySheetTitle => 'Memories retrieved this turn';

  @override
  String get memorySheetEmpty => 'No memories were retrieved this turn';

  @override
  String get memorySheetSourceVector => 'vector';

  @override
  String get memorySheetSourceKeyword => 'keyword';

  @override
  String get memorySheetSourceUnknown => 'unknown';

  @override
  String memorySheetItemCount(int count) {
    return '$count item(s)';
  }

  @override
  String get memoryGroupProfile => 'Profile';

  @override
  String get memoryGroupBehavioralRule => 'Behaviour rules';

  @override
  String get memoryGroupLesson => 'Lessons learned';

  @override
  String get memoryGroupSkillSuggestion => 'Skill suggestions';

  @override
  String get memoryGroupSummary => 'Conversation summary';

  @override
  String get memoryGroupNote => 'Notes';

  @override
  String get memoryGroupEpisodic => 'Recent events';

  @override
  String get memoryGroupOther => 'Other';

  @override
  String get memorySheetTapHint =>
      'Tap to view the memories retrieved this turn';

  @override
  String get remoteToolExecuting => 'PC executing';

  @override
  String get remoteToolCompleted => 'PC completed';

  @override
  String get remoteToolFailed => 'PC failed';

  @override
  String remoteToolAllCompleted(int count) {
    return 'PC completed $count operations';
  }

  @override
  String remoteToolProgress(int completed, int total) {
    return 'PC completed $completed/$total';
  }

  @override
  String get workerActivityTitle => 'Remote Activity';

  @override
  String get workerActivityEmpty => 'No remote activity';

  @override
  String get remoteObserverPanelTitle => 'Observing Agent Output';

  @override
  String get remoteObserverEmpty => 'No agent output yet';

  @override
  String get clearAll => 'Clear';

  @override
  String workerExecutingTask(String name) {
    return 'Executing remote task: $name';
  }

  @override
  String workerExecutingTasks(int count) {
    return 'Executing $count remote tasks';
  }

  @override
  String get approvalSettingsTitle => 'Auto-approval mode';

  @override
  String get approvalSettingsSubtitle => 'Tool-call authorization policy';

  @override
  String get outputCompressionTitle => 'Tool Output Compression';

  @override
  String get outputCompressionSubtitle =>
      'Strip noise from terminal output to reduce token usage';

  @override
  String get approvalSettingsHelpTitle => 'What is auto-approval?';

  @override
  String get approvalSettingsHelpContent =>
      'The agent needs your approval before calling sensitive tools (system commands, file writes, etc.). When auto-approval is on, static rules block dangerous operations first; an LLM judge then decides on the rest. Truly destructive actions always pause for explicit consent.';

  @override
  String get approvalModeManualTitle => 'Manual approval (default)';

  @override
  String get approvalModeManualSubtitle =>
      'Every tool call asks for confirmation';

  @override
  String get approvalModeConservativeTitle => 'Conservative auto-approval';

  @override
  String get approvalModeConservativeSubtitle =>
      'Only obviously safe operations are auto-approved';

  @override
  String get approvalModePermissiveTitle => 'Permissive auto-approval';

  @override
  String get approvalModePermissiveSubtitle =>
      'Routine read/write actions go through; high-risk ones still pause';

  @override
  String get approvalModeUpdated => 'Auto-approval mode updated';

  @override
  String get approvalModeUpdatedAgentCacheFailed =>
      'Approval mode saved, but agent cache refresh failed. May take a few minutes to take effect.';

  @override
  String approvalModeSaveFailed(String error) {
    return 'Save failed: $error';
  }

  @override
  String get approvalAutoApproved => 'Auto-approved';

  @override
  String get approvalAutoDenied => 'Auto-denied';

  @override
  String get approvalSourceRule => 'static rule';

  @override
  String get approvalSourceLlm => 'LLM judge';

  @override
  String get approvalSourceUserPref => 'user preference';

  @override
  String get approvalSourceFallback => 'safe fallback';

  @override
  String get commonEdit => 'Edit';

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonSave => 'Save';

  @override
  String get workspaceTitle => 'Workspaces';

  @override
  String get workspaceCreate => 'New workspace';

  @override
  String get workspaceEmptyTitle => 'No workspaces yet';

  @override
  String get workspaceEmptyHint =>
      'Workspaces let you grant the agent access to specific directories, output paths, preferred skills and models so it can work directly inside your project.';

  @override
  String get workspaceNoDescription => 'No description';

  @override
  String get workspaceDeleted => 'Workspace deleted';

  @override
  String get workspaceDeleteTitle => 'Delete workspace';

  @override
  String workspaceDeleteConfirm(String name) {
    return 'Delete \"$name\"? Conversations bound to it will be unbound.';
  }

  @override
  String get workspaceFormTitleNew => 'New workspace';

  @override
  String get workspaceFormTitleEdit => 'Edit workspace';

  @override
  String get workspaceFormName => 'Name';

  @override
  String get workspaceFormNameHint => 'e.g. My blog project';

  @override
  String get workspaceFormNameRequired => 'Name is required';

  @override
  String get workspaceFormDescription => 'Description (optional)';

  @override
  String get workspaceFormDescriptionHint =>
      'Tell the agent what this workspace is for in one sentence';

  @override
  String get workspaceFormRootPaths =>
      'Root paths (folders the agent may access, up to 8)';

  @override
  String get workspaceFormAddRoot => 'Choose folder';

  @override
  String get workspaceFormImageSourcePath => 'Image source folder (optional)';

  @override
  String get workspaceFormOutputPath => 'Output folder (optional)';

  @override
  String get workspaceFormNotes =>
      'Notes (injected into agent context, optional)';

  @override
  String get workspaceFormNotesHint =>
      'Surfaced as a <workspace> block in every turn';

  @override
  String get workspaceFormPreferredSkills => 'Preferred skills (optional)';

  @override
  String get workspaceFormPreferredModel => 'Preferred model (optional)';

  @override
  String get workspaceFormProvider => 'Provider';

  @override
  String get workspaceFormModel => 'Model name';

  @override
  String get workspaceFormSaved => 'Saved';

  @override
  String get workspacePickerTitle => 'Pick a workspace';

  @override
  String get workspacePickerNone => 'No workspace';

  @override
  String workspacePickerActive(String name) {
    return 'Currently bound: \"$name\"';
  }

  @override
  String get workspacePickerSwitchWarning =>
      'Switching workspaces changes the directories the agent can access and where it writes output. Only future turns are affected.';

  @override
  String workspaceBadgeTooltip(String name) {
    return 'Active workspace: $name';
  }

  @override
  String get workspaceNotFound => 'Workspace not found or deleted';

  @override
  String get workspacePlatformPc => 'PC';

  @override
  String get workspacePlatformAndroid => 'Android';

  @override
  String get workspaceStorageLocal => 'Local';

  @override
  String get workspaceStorageCloud => 'Cloud';

  @override
  String get workspaceDetailFilesSection => 'Files';

  @override
  String get workspaceDetailNoRoot => 'No root folder configured';

  @override
  String get workspaceDetailNoRootHint =>
      'Edit this workspace and choose a folder to browse files.';

  @override
  String get workspaceDetailBrowseUnsupported =>
      'This device cannot browse this workspace';

  @override
  String get workspaceDetailBrowseUnsupportedHint =>
      'This workspace belongs to a different platform type. Open it on the matching device.';

  @override
  String get workspaceFilesEmpty => 'This folder is empty';

  @override
  String workspaceFilesLoadError(String error) {
    return 'Failed to load: $error';
  }

  @override
  String get workspaceFileOpen => 'Open';

  @override
  String get workspaceFileNewFolder => 'New folder';

  @override
  String get workspaceFileUpload => 'Upload files';

  @override
  String get workspaceFileUploadHere => 'Upload here';

  @override
  String get workspaceFileRename => 'Rename';

  @override
  String get workspaceFileDelete => 'Delete';

  @override
  String get workspaceFileRefresh => 'Refresh';

  @override
  String get workspaceFileNewFolderTitle => 'New folder';

  @override
  String get workspaceFileNewFolderHint => 'Folder name';

  @override
  String get workspaceFileRenameTitle => 'Rename';

  @override
  String get workspaceFileRenameHint => 'New name';

  @override
  String workspaceFileDeleteConfirm(String name) {
    return 'Delete \"$name\"?';
  }

  @override
  String workspaceFileDeleteFolderConfirm(String name) {
    return 'Delete folder \"$name\" and all of its contents?';
  }

  @override
  String workspaceFileImported(int count) {
    return 'Imported $count file(s)';
  }

  @override
  String get workspaceFileCreated => 'Folder created';

  @override
  String get workspaceFileRenamed => 'Renamed';

  @override
  String get workspaceFileDeletedMsg => 'Deleted';

  @override
  String get workspacePickerEmptyForPlatform =>
      'No workspaces available on this device. Tap the button above to create one.';

  @override
  String get workspaceFormStorageLabel => 'Storage';

  @override
  String get workspaceFormStorageCloudComingSoon =>
      'Cloud workspace · coming soon';

  @override
  String get workspaceFormPlatformLabel => 'Platform';

  @override
  String get workspaceFormAdvanced => 'Advanced';

  @override
  String get workspaceFormAndroidRootInfo =>
      'Android workspaces use app-managed storage. Upload files from the Files tab.';

  @override
  String get chatToolRevertButton => 'Revert';

  @override
  String get chatToolReverted => 'Reverted';

  @override
  String get chatToolRevertSuccess => 'Edit reverted successfully';

  @override
  String get chatToolRevertFailed => 'Failed to revert edit';

  @override
  String get fileArtifactOpen => 'Open';

  @override
  String get fileArtifactCopyPath => 'Copy Path';

  @override
  String get fileArtifactRevealMac => 'Reveal in Finder';

  @override
  String get fileArtifactRevealOther => 'Open in File Manager';

  @override
  String get fileArtifactPathCopied => 'File path copied';

  @override
  String get adminSettingsSection => 'Administration';

  @override
  String get adminSettingsTitle => 'System Settings';

  @override
  String get adminSettingsSubtitle => 'Manage Agent runtime parameters';

  @override
  String get adminSettingsSaveButton => 'Save';

  @override
  String get adminSettingsSaved => 'System settings saved';

  @override
  String get adminSettingsSavedAgentRefreshFailed =>
      'System settings were saved, but Agent refresh failed; the next request will fetch the latest configuration again';

  @override
  String adminSettingsSaveFailed(String error) {
    return 'Save failed: $error';
  }

  @override
  String adminSettingsLoadError(String error) {
    return 'Failed to load system settings: $error';
  }

  @override
  String get adminCatAgentLoop => 'Agent Loop';

  @override
  String get adminCatTools => 'Tools';

  @override
  String get adminCatPlan => 'Plan';

  @override
  String get adminCatDraft => 'Draft';

  @override
  String get adminCatApproval => 'Approval';

  @override
  String get adminCatCheckpoint => 'Checkpoint';

  @override
  String get adminCatSubagent => 'Sub-Agent';

  @override
  String get adminCatContext => 'Context Window';

  @override
  String get adminKeyMaxToolRounds => 'Max Tool Rounds';

  @override
  String get adminDescMaxToolRounds =>
      'Base tool-call round limit per Agent.iter() (1-100)';

  @override
  String get adminKeyNonPlanMaxToolRounds => 'Non-Plan Tool Rounds';

  @override
  String get adminDescNonPlanMaxToolRounds =>
      'Non-plan-path tool budget (4-50)';

  @override
  String get adminKeyWebSearchMaxConcurrent => 'Search Concurrency';

  @override
  String get adminDescWebSearchMaxConcurrent =>
      'Per-turn concurrent web_search cap (1-10)';

  @override
  String get adminKeyToolDenyRules => 'Tool Deny Rules';

  @override
  String get adminDescToolDenyRules =>
      'Comma-separated tool name glob patterns to deny';

  @override
  String get adminKeySkillContextToolNarrowingEnabled => 'Skill Tool Narrowing';

  @override
  String get adminDescSkillContextToolNarrowingEnabled =>
      'Suppress irrelevant tool groups when a Skill declares allowedTools';

  @override
  String get adminKeyToolOutputCompressionEnabled => 'Output Compression';

  @override
  String get adminDescToolOutputCompressionEnabled =>
      'Terminal output compression master switch';

  @override
  String get adminKeyToolOutputCompressionLevel => 'Compression Level';

  @override
  String get adminDescToolOutputCompressionLevel => 'off | basic | aggressive';

  @override
  String get adminKeyPlanStepFailedAction => 'Step Failure Action';

  @override
  String get adminDescPlanStepFailedAction => 'abort | skip | retry_once';

  @override
  String get adminKeyPlanStepToolBudgetSimple => 'Simple Step Budget';

  @override
  String get adminDescPlanStepToolBudgetSimple =>
      'Simple step tool budget (2-50)';

  @override
  String get adminKeyPlanStepToolBudgetMedium => 'Medium Step Budget';

  @override
  String get adminDescPlanStepToolBudgetMedium =>
      'Medium step tool budget (4-50)';

  @override
  String get adminKeyPlanStepToolBudgetComplex => 'Complex Step Budget';

  @override
  String get adminDescPlanStepToolBudgetComplex =>
      'Complex step tool budget (8-50)';

  @override
  String get adminKeyPlanEndStateEvalEnabled => 'End-State Evaluation';

  @override
  String get adminDescPlanEndStateEvalEnabled =>
      'End-state plan LLM summariser master switch';

  @override
  String get adminKeyDraftMaxContinuations => 'Draft Max Continuations';

  @override
  String get adminDescDraftMaxContinuations =>
      'Max draft-continuation turns (1-50)';

  @override
  String get adminKeyDefaultApprovalMode => 'Default Approval Mode';

  @override
  String get adminDescDefaultApprovalMode =>
      'manual | conservative | permissive';

  @override
  String get adminKeyHitlPendingTtlSeconds => 'HITL Timeout';

  @override
  String get adminDescHitlPendingTtlSeconds =>
      'Outstanding HITL interrupt TTL seconds (60-86400)';

  @override
  String get adminKeyCheckpointTtlHours => 'Checkpoint TTL';

  @override
  String get adminDescCheckpointTtlHours =>
      'Checkpoint data retention hours (1-8760)';

  @override
  String get adminKeySubagentEnabled => 'Sub-Agent Enabled';

  @override
  String get adminDescSubagentEnabled => 'Research sub-agent master switch';

  @override
  String get adminKeySubagentMaxIterations => 'Sub-Agent Max Iterations';

  @override
  String get adminDescSubagentMaxIterations =>
      'Sub-agent tool-round budget (2-40)';

  @override
  String get adminKeySubagentTimeoutSeconds => 'Sub-Agent Timeout';

  @override
  String get adminDescSubagentTimeoutSeconds =>
      'Sub-agent wall-clock timeout seconds (30-600)';

  @override
  String get adminKeyContextWindowSlideThreshold => 'Slide Threshold';

  @override
  String get adminDescContextWindowSlideThreshold =>
      'Tail-sliding compaction trigger fraction (0.3-0.9)';

  @override
  String get adminKeyContextWindowCriticalThreshold => 'Critical Threshold';

  @override
  String get adminDescContextWindowCriticalThreshold =>
      'Mid-turn hard-break threshold (0.6-0.95)';

  @override
  String get adminHelpClose => 'Close';

  @override
  String get adminHelpMaxToolRounds =>
      'Maximum number of tool-call rounds per single Agent run.\n\nExample: Set to 25 means the Agent can call tools (search, read files, generate images, etc.) up to 25 times before it must stop. A simple task like checking the weather may only need 1-2 rounds, while writing a long article may use all 25.\n\nToo low cuts off complex tasks; too high wastes tokens.';

  @override
  String get adminHelpNonPlanMaxToolRounds =>
      'Tool-round cap for non-plan (simple chat) requests.\n\nExample: When a user asks a casual question that doesn\'t trigger a plan, the Agent gets at most 8 rounds. This prevents simple questions from consuming too many resources.\n\nIf complex non-plan tasks are frequently cut short, consider raising this.';

  @override
  String get adminHelpWebSearchMaxConcurrent =>
      'Maximum concurrent web searches per turn.\n\nExample: Set to 3 means the Agent can fire up to 3 search requests simultaneously — like opening 3 browser tabs at once.\n\nToo high may trigger search API rate limits; too low slows multi-topic research.';

  @override
  String get adminHelpToolDenyRules =>
      'Comma-separated glob patterns of tool names to block.\n\nExample: \"desktop__*\" blocks all desktop tools; \"generate_image,run_code\" blocks image generation and code execution. Leave empty to allow all tools.\n\nUseful for temporarily restricting Agent capabilities.';

  @override
  String get adminHelpSkillContextToolNarrowingEnabled =>
      'When a Skill declares an allowedTools list, automatically hide unrelated tools from the Agent.\n\nExample: After activating an \"HTTP Config Query\" Skill, the Agent won\'t see tools like \"generate_image\" or \"save_draft\" — only HTTP request and web search remain visible.\n\nDisabling this lets the Agent see all tools, but it may waste rounds calling irrelevant ones.';

  @override
  String get adminHelpToolOutputCompressionEnabled =>
      'Whether to compress long tool outputs before feeding them to the model.\n\nExample: A command returns 5,000 lines of logs — with compression enabled, only key info (errors, summaries) is kept, greatly reducing token usage.\n\nDisable for scenarios requiring exact raw output (e.g. debugging).';

  @override
  String get adminHelpToolOutputCompressionLevel =>
      'How aggressively tool outputs are compressed.\n\n• off: No compression, full raw text\n• basic: Remove blank lines and repetition\n• aggressive: Keep only key summaries and errors\n\nExample: A 1,000-line build log might shrink to 300 lines with basic, or 50 lines with aggressive.';

  @override
  String get adminHelpPlanStepFailedAction =>
      'What to do when a plan step fails.\n\n• abort: Stop the entire plan immediately\n• skip: Skip the failed step, continue with the next\n• retry_once: Retry once, then skip if still failing\n\nExample: Step 3 of a 5-step article plan (\"generate cover image\") fails — abort abandons the whole article; skip continues writing the remaining sections.';

  @override
  String get adminHelpPlanStepToolBudgetSimple =>
      'Tool-call budget for steps marked as simple.\n\nExample: \"Write an introduction paragraph\" — typically needs 1-2 searches plus 1 draft save, well within 8 rounds.\n\nToo low may prevent even simple steps from completing.';

  @override
  String get adminHelpPlanStepToolBudgetMedium =>
      'Tool-call budget for medium-complexity steps.\n\nExample: \"Research and write a product comparison\" needs multiple searches, parameter comparison, and draft writes — around 18 rounds.\n\nThis is the default tier for most regular plan steps.';

  @override
  String get adminHelpPlanStepToolBudgetComplex =>
      'Tool-call budget for complex steps.\n\nExample: \"Research 10 brands and write individual reviews\" requires extensive searching and multiple writes — up to 35 rounds.\n\nOnly used when a step is explicitly marked as complex.';

  @override
  String get adminHelpPlanEndStateEvalEnabled =>
      'After all plan steps finish, have an LLM judge the overall quality.\n\nExample: After writing a 5-step article, the evaluator checks whether all sections are complete and nothing the user requested is missing.\n\nDisabling skips the quality check. Plans with only 1-2 steps automatically skip evaluation to save cost.';

  @override
  String get adminHelpDraftMaxContinuations =>
      'Maximum continuation turns for drafts outside of a plan.\n\nExample: User says \"write me an article\" without triggering plan mode — the Agent can append/revise the draft for up to 10 rounds.\n\nToo low may cut long articles short.';

  @override
  String get adminHelpDefaultApprovalMode =>
      'Default tool-call approval policy.\n\n• manual: Every sensitive operation requires explicit user confirmation (safest)\n• conservative: Low-risk ops auto-approved; high-risk still requires confirmation\n• permissive: Most ops auto-approved; only extreme-risk asks for confirmation\n\nExample: In manual mode the Agent asks before every command; in permissive mode only dangerous operations like file deletion prompt you.';

  @override
  String get adminHelpHitlPendingTtlSeconds =>
      'How long the Agent waits for user confirmation (seconds).\n\nExample: The Agent asks to run a command and waits for your approval. If you don\'t respond within 1,800 seconds (30 minutes), the request expires.\n\nToo short means you might miss it; too long risks stale operations being accidentally approved.';

  @override
  String get adminHelpCheckpointTtlHours =>
      'How long conversation state snapshots are kept on the server (hours).\n\nExample: Set to 48 means your conversation state from 2 days ago is still available to resume. Older states are automatically cleaned up.\n\nToo short may prevent resuming a conversation the next day.';

  @override
  String get adminHelpSubagentEnabled =>
      'Whether the Agent can dispatch a sub-agent for research.\n\nExample: While writing an article, the main Agent sends a sub-agent to research a topic. The sub-agent searches and summarizes, then returns distilled findings — keeping the main Agent\'s context clean.\n\nDisabling forces all research to happen in the main Agent.';

  @override
  String get adminHelpSubagentMaxIterations =>
      'Maximum tool rounds a sub-agent can use.\n\nExample: A sub-agent researching \"latest AI frameworks\" can use up to 25 rounds of search + fetch.\n\nToo low may produce shallow research; too high slows overall response time.';

  @override
  String get adminHelpSubagentTimeoutSeconds =>
      'Maximum wall-clock time for a sub-agent (seconds).\n\nExample: Set to 120 means the sub-agent must finish within 2 minutes, even if it hasn\'t used all its tool rounds.\n\nThis prevents a stuck sub-agent from blocking the user indefinitely.';

  @override
  String get adminHelpContextWindowSlideThreshold =>
      'Context usage fraction that triggers sliding-window compression.\n\nExample: With a 128K token window and threshold 0.6, compression kicks in at ~77K tokens used — older messages are summarized to free up space.\n\nToo low compresses too aggressively (losing useful context); too high risks hitting the hard limit.';

  @override
  String get adminHelpContextWindowCriticalThreshold =>
      'Context usage fraction that triggers an emergency hard break.\n\nExample: At 0.85, when token usage exceeds 85% the Agent immediately stops its tool loop and returns what it has — preventing a request failure from hitting the model\'s hard token limit.\n\nThis is the last safety net and should always be above the slide threshold.';

  @override
  String get agentLearnedTitle => 'Agent Self-Learning';

  @override
  String get agentLearnedMemory => 'Memory updated';

  @override
  String get agentLearnedSkillPatch => 'Skill optimized';

  @override
  String get agentLearnedSkillSuggestion => 'Skill suggestion';

  @override
  String get agentLearnedExperienceLesson => 'Experience learned';

  @override
  String get agentLearnedFailureLesson => 'Correction learned';

  @override
  String get deviceAuthRequestTitle => 'Remote Control Request';

  @override
  String get deviceAuthRequestBody =>
      'A mobile device is requesting remote control of this computer.';

  @override
  String get deviceAuthRequestAllow => 'Allow';

  @override
  String get deviceAuthRequestDeny => 'Deny';

  @override
  String get deviceAuthRequestTimeout => 'Authorization request timed out';

  @override
  String get deviceAuthActiveIndicator => 'Remote Control Active';

  @override
  String get deviceAuthActiveIndicatorTooltip =>
      'A mobile device is remotely controlling this computer';

  @override
  String get deviceAuthTitle => 'Device Authorization';

  @override
  String get deviceAuthEmpty => 'No device authorization records';

  @override
  String get deviceAuthSectionControlled => 'Devices I Control';

  @override
  String get deviceAuthSectionOwned => 'Controlling My Devices';

  @override
  String get deviceAuthRevokeAction => 'Revoke';

  @override
  String get deviceAuthRevokeConfirmTitle => 'Revoke Authorization';

  @override
  String deviceAuthRevokeConfirmBody(String deviceName) {
    return 'Are you sure you want to revoke remote control authorization for $deviceName? You will need to re-authorize to continue controlling it.';
  }

  @override
  String get deviceAuthRevokeSuccess => 'Authorization revoked';

  @override
  String get deviceAuthRevokeFailed => 'Failed to revoke';

  @override
  String get deviceAuthPairingCodeGenerate => 'Generate Pairing Code';

  @override
  String get deviceAuthPairingCodeTitle => 'Device Pairing Code';

  @override
  String get deviceAuthPairingCodeInstructions =>
      'Enter this pairing code on another device to authorize remote control';

  @override
  String deviceAuthPairingCodeExpiry(String minutes, String seconds) {
    return 'Expires in $minutes:$seconds';
  }

  @override
  String get deviceAuthPairingCodeExpired => 'Pairing code expired';

  @override
  String get deviceAuthPairingCodeCopied => 'Pairing code copied to clipboard';

  @override
  String get deviceAuthPairingCodeError => 'Failed to generate pairing code';

  @override
  String get deviceAuthPairingCodeCopy => 'Copy';

  @override
  String get deviceAuthClaimTitle => 'Connect with Pairing Code';

  @override
  String get deviceAuthClaimHint => 'Enter 6-digit pairing code';

  @override
  String get deviceAuthClaimAction => 'Connect';

  @override
  String get deviceAuthClaimSuccess => 'Paired successfully, device authorized';

  @override
  String get deviceAuthClaimFailed => 'Pairing failed';

  @override
  String get deviceAuthClaimExpired =>
      'Pairing code expired, please generate a new one';

  @override
  String get deviceAuthClaimInvalid => 'Invalid pairing code';

  @override
  String get deviceAuthClaimOwnDevice =>
      'This pairing code belongs to your own device. Same-account devices don\'t need pairing — select the device directly from the list';

  @override
  String get remoteDevicesSectionOwn => 'My Devices';

  @override
  String get remoteDevicesSectionAuthorized => 'Authorized Devices';

  @override
  String get remoteDevicesConnectPairingCode => 'Connect with Pairing Code';

  @override
  String get close => 'Close';
}
