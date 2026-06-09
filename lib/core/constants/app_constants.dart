import 'package:flutter/foundation.dart';

class AppConstants {
  AppConstants._();

  static const String baseUrl = String.fromEnvironment(
    'BASE_URL',
    defaultValue: 'http://localhost:8080',
  );
  static const String agentBaseUrl = String.fromEnvironment(
    'AGENT_BASE_URL',
    defaultValue: 'http://localhost:8001',
  );

  // On desktop, Android emulator loopback (10.0.2.2) is unreachable.
  // Normalize it to localhost to avoid accidental misconfiguration.
  static String get effectiveBaseUrl => _normalizeDesktopLoopback(baseUrl);

  static String get effectiveAgentBaseUrl =>
      _normalizeDesktopLoopback(agentBaseUrl);

  static String _normalizeDesktopLoopback(String url) {
    if (kIsWeb) return url;
    final isDesktop =
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.linux;
    if (!isDesktop) return url;
    return url.replaceAll('10.0.2.2', '127.0.0.1');
  }

  static const String apiPrefix = '/api/v1';

  static const String loginPath = '/login';
  static const String registerPath = '/register';
  static const String homePath = '/';
  static const String settingsPath = '/settings';
  static const String legalSettingsPath = '/settings-legal';
  static const String androidAgentSettingsPath = '/settings-android-agent';
  static const String changePasswordPath = '/change-password';
  static const String mcpSettingsPath = '/mcp-settings';
  static const String skillsSettingsPath = '/skills-settings';
  static const String workspaceSettingsPath = '/workspace-settings';
  static const String workspaceFormPath = '/workspace-form';
  static const String workspaceDetailPath = '/workspace-detail';
  static const String apiconfigSettingsPath = '/apiconfig-settings';
  static const String systemPromptSettingsPath = '/system-prompt-settings';

  /// Memory management page path.
  static const String memorySettingsPath = '/memory-settings';

  /// Web search API key configuration page path.
  static const String websearchSettingsPath = '/websearch-settings';

  // ── Marketplace routes ───────────────────────────────────────────────────
  static const String marketplacePath = '/marketplace';
  static const String marketplaceDetailPath = '/marketplace/detail';
  static const String marketplaceRegistriesPath = '/marketplace/registries';

  /// First-launch onboarding (age gate + AI disclosure).
  static const String onboardingPath = '/onboarding';

  // ── Subscription & inbox routes ──────────────────────────────────────────
  static const String subscriptionsPath = '/subscriptions';
  static const String notificationInboxPath = '/notification-inbox';

  /// Auto-approval mode picker (constraint #86 in ai-chat-agent).
  static const String approvalSettingsPath = '/approval-settings';

  /// Admin-only system settings page (Tier 2 runtime knobs).
  static const String adminSettingsPath = '/admin-settings';

  // ── Java REST endpoints: user preferences ────────────────────────────────
  static const String preferenceGetPath = '/api/v1/preferences/get';
  static const String preferenceSetPath = '/api/v1/preferences/set';
  static const String preferenceDeletePath = '/api/v1/preferences/delete';

  /// Preference key constants (server-side whitelist in
  /// ``UserPreferenceService.ALLOWED_VALUES_BY_KEY``).
  static const String prefKeyApprovalMode = 'approval_mode';
  static const String prefKeyOutputCompression = 'output_compression';

  // ── Agent API endpoints ──────────────────────────────────────────────────
  /// SSE chat stream: POST ${agentBaseUrl}${chatStreamPath}
  static const String chatStreamPath = '/api/v1/chat/stream';

  /// Resume a paused HITL thread: POST ${agentBaseUrl}${chatResumePath}
  static const String chatResumePath = '/api/v1/chat/resume';

  /// Personalised suggestion chips: POST ${agentBaseUrl}${chatSuggestionsPath}
  static const String chatSuggestionsPath = '/api/v1/chat/suggestions';

  /// Android tool result callback: POST ${agentBaseUrl}${clientToolResultPath}
  /// Called by Flutter after executing a client-side tool (android__ / desktop__).
  static const String clientToolResultPath = '/api/v1/chat/client-tool-result';

  /// In-flight user supplement endpoint (constraint #49):
  /// POST ${agentBaseUrl}/api/v1/chat/{thread_id}/supplement
  /// While the agent is streaming, the user can append clarifying text via
  /// this path instead of starting a fresh /stream POST (which would be
  /// rejected by the per-thread execution lock).  Returns 200+ok=true on
  /// queued, 200+ok=false (no_active_stream), 422 (text_empty/text_too_long),
  /// or 429 (rate_limited/queue_full).
  static const String chatSupplementPathTemplate =
      '/api/v1/chat/{thread_id}/supplement';

  /// Desktop worker SSE stream: GET ${agentBaseUrl}${desktopWorkerStreamPath}?device_id=<uuid>
  /// Flutter desktop app connects here to receive desktop_tool_request events.
  static const String desktopWorkerStreamPath = '/api/v1/desktop/worker/stream';

  /// List connected desktop devices: POST ${agentBaseUrl}${desktopDevicesPath}
  static const String desktopDevicesPath = '/api/v1/desktop/devices';

  /// Force-disconnect a desktop device: POST ${agentBaseUrl}${desktopDisconnectPath}
  static const String desktopDisconnectPath = '/api/v1/desktop/disconnect';

  // ── Java REST endpoints: memory ──────────────────────────────────────────
  static const String memoryListPath = '/api/v1/memory/list';
  static const String memoryDeletePath = '/api/v1/memory/delete';
  static const String memoryClearPath = '/api/v1/memory/clear';

  // ── Java REST endpoints: subscriptions ──────────────────────────────────
  static const String subscriptionsCreatePath = '/api/v1/subscriptions/create';
  static const String subscriptionsListPath = '/api/v1/subscriptions/list';
  static const String subscriptionsUpdatePath = '/api/v1/subscriptions/update';
  static const String subscriptionsDeletePath = '/api/v1/subscriptions/delete';
  static const String subscriptionsTogglePath = '/api/v1/subscriptions/toggle';

  // ── Java REST endpoints: notification inbox ──────────────────────────────
  static const String notificationInboxListPath =
      '/api/v1/notification/inbox/list';
  static const String notificationInboxDetailPath =
      '/api/v1/notification/inbox/detail';
  static const String notificationInboxReadPath =
      '/api/v1/notification/inbox/read';
  static const String notificationInboxReadAllPath =
      '/api/v1/notification/inbox/read-all';

  static const String accessTokenKey = 'access_token';
  static const String refreshTokenKey = 'refresh_token';
  static const String usernameKey = 'username';
  static const String emailKey = 'email';

  /// Secure-storage key for the per-device anonymous identifier (UUID).
  static const String deviceIdKey = 'device_id';

  /// SharedPreferences key — true once the user has accepted the onboarding
  /// screen (age gate + AI disclosure + Privacy Policy / ToS).
  static const String onboardingSeenKey = 'onboarding_seen';

  /// SharedPreferences key for the user's selected official (platform) model.
  static const String officialModelKey = 'official_model';

  /// SharedPreferences key storing whether the selected official model supports vision.
  static const String officialModelSupportsVisionKey =
      'official_model_supports_vision';

  /// SharedPreferences key for the user's custom system prompt.
  static const String customSystemPromptKey = 'custom_system_prompt';

  /// SharedPreferences key prefix for the per-device UUID of the desktop worker.
  /// Full key: ''desktop_worker_device_id''.
  static const String desktopWorkerDeviceIdKey = 'desktop_worker_device_id';

  /// Max allowed length (characters) for the custom system prompt.
  static const int systemPromptMaxLength = 4096;

  /// SharedPreferences key for cached suggestion chips (JSON: {date, items}).
  static const String suggestionsCacheKey = 'suggestions_cache';

  /// SharedPreferences key controlling whether AI suggestion chips are shown.
  static const String aiSuggestionsEnabledKey = 'ai_suggestions_enabled';

  /// SharedPreferences key controlling whether OS-level task completion
  /// notifications are shown when the app is in the background.
  static const String taskNotificationEnabledKey = 'task_notification_enabled';

  /// Max number of chat messages allowed for unauthenticated (anonymous) users.
  static const int anonymousMessageLimit = 5;

  // ── Remote Devices route ─────────────────────────────────────────────────
  static const String remoteDevicesPath = '/remote-devices';
  static const String deviceAuthPath = '/device-auth';

  // ── Legal in-app routes ──────────────────────────────────────────────────
  static const String privacyPolicyPath = '/privacy-policy';
  static const String termsOfServicePath = '/terms-of-service';

  // ── Legal URLs (needed for store listing Console submissions only) ───────
  // TODO: Replace with public URLs once the app is deployed (e.g. GitHub Pages).
  // These are NOT used for in-app navigation — the app opens the embedded pages instead.
  static const String privacyPolicyUrl =
      'https://your-domain.com/privacy-policy';
  static const String termsOfServiceUrl = 'https://your-domain.com/terms';

  // ── App update ──────────────────────────────────────────────────────────────
  // TODO: Replace with the actual Gitee / GitHub owner and repository name.
  // Gitee is used by default; GitHub is the fallback.

  static const String giteeOwner = 'orgYangxin';
  static const String giteeRepo = 'chat_agent';
  static const String githubOwner = 'your-github-owner';
  static const String githubRepo = 'chat-agent';
}
