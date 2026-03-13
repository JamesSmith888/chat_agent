import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../constants/app_constants.dart';
import '../../../features/auth/data/auth_repository.dart';
import '../../../features/auth/presentation/pages/login_page.dart';
import '../../../features/auth/presentation/pages/register_page.dart';
import '../../../features/chat/presentation/pages/chat_page.dart';
import '../../../features/mcp/presentation/pages/mcp_settings_page.dart';
import '../../../features/skills/presentation/pages/skill_settings_page.dart';
import '../../../features/apiconfig/presentation/pages/apiconfig_settings_page.dart';
import '../../../features/settings/presentation/pages/settings_page.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppConstants.homePath,
    redirect: (context, state) async {
      final repo = ref.read(authRepositoryProvider);
      final hasToken = await repo.hasValidToken();

      // Auth pages are only accessible when NOT logged in
      final isAuthRoute = state.matchedLocation == AppConstants.loginPath ||
          state.matchedLocation == AppConstants.registerPath;

      if (hasToken && isAuthRoute) {
        return AppConstants.homePath;
      }
      // Home and other routes are always accessible (no login required)
      return null;
    },
    routes: [
      GoRoute(
        path: AppConstants.homePath,
        builder: (context, state) => const ChatPage(),
      ),
      GoRoute(
        path: AppConstants.loginPath,
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: AppConstants.registerPath,
        builder: (context, state) => const RegisterPage(),
      ),
      GoRoute(
        path: AppConstants.settingsPath,
        builder: (context, state) => const SettingsPage(),
      ),
      GoRoute(
        path: AppConstants.mcpSettingsPath,
        builder: (context, state) => const McpSettingsPage(),
      ),
      GoRoute(
        path: AppConstants.skillsSettingsPath,
        builder: (context, state) => const SkillSettingsPage(),
      ),
      GoRoute(
        path: AppConstants.apiconfigSettingsPath,
        builder: (context, state) => const ApiConfigSettingsPage(),
      ),
    ],
  );
});
