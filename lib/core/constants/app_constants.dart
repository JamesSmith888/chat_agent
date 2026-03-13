class AppConstants {
  AppConstants._();

  static const String baseUrl = 'http://localhost:8080';
  static const String agentBaseUrl = 'http://localhost:8001';
  static const String apiPrefix = '/api/v1';

  static const String loginPath = '/login';
  static const String registerPath = '/register';
  static const String homePath = '/';
  static const String settingsPath = '/settings';
  static const String mcpSettingsPath = '/mcp-settings';
  static const String skillsSettingsPath = '/skills-settings';
  static const String apiconfigSettingsPath = '/apiconfig-settings';

  static const String accessTokenKey = 'access_token';
  static const String refreshTokenKey = 'refresh_token';
  static const String usernameKey = 'username';
  static const String emailKey = 'email';

  /// Secure-storage key for the per-device anonymous identifier (UUID).
  static const String deviceIdKey = 'device_id';

  /// Max number of chat messages allowed for unauthenticated (anonymous) users.
  static const int anonymousMessageLimit = 5;

  // ── App update ──────────────────────────────────────────────────────────────
  // TODO: Replace with the actual Gitee / GitHub owner and repository name.
  // Gitee is used by default; GitHub is the fallback.

  static const String giteeOwner = 'your-gitee-owner';
  static const String giteeRepo = 'chat-agent';
  static const String githubOwner = 'your-github-owner';
  static const String githubRepo = 'chat-agent';
}
