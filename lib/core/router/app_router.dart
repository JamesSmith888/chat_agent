import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../constants/app_constants.dart';
import '../di/dio_client.dart';
import '../../../features/auth/data/auth_repository.dart';
import '../../../features/auth/presentation/pages/login_page.dart';
import '../../../features/auth/presentation/pages/register_page.dart';
import '../../../features/auth/presentation/pages/change_password_page.dart';
import '../../../features/chat/data/conversation_repository.dart';
import '../../../features/chat/presentation/pages/chat_page.dart';
import '../../../features/legal/presentation/pages/legal_page.dart';
import '../../../features/mcp/presentation/pages/mcp_settings_page.dart';
import '../../../features/onboarding/presentation/pages/onboarding_page.dart';
import '../../../features/skills/presentation/pages/skill_settings_page.dart';
import '../../../features/workspace/presentation/pages/workspace_detail_page.dart';
import '../../../features/workspace/presentation/pages/workspace_form_page.dart';
import '../../../features/workspace/presentation/pages/workspace_list_page.dart';
import '../../../features/apiconfig/presentation/pages/apiconfig_settings_page.dart';
import '../../../features/memory/presentation/pages/memory_page.dart';
import '../../../features/websearch/presentation/pages/websearch_settings_page.dart';
import '../../../features/settings/presentation/pages/settings_page.dart';
import '../../../features/settings/presentation/pages/settings_legal_page.dart';
import '../../../features/settings/presentation/pages/settings_android_agent_page.dart';
import '../../../features/settings/presentation/pages/system_prompt_page.dart';
import '../../../features/settings/presentation/pages/approval_settings_page.dart';
import '../../../features/settings/presentation/pages/admin_settings_page.dart';
import '../../../features/marketplace/domain/marketplace_item.dart';
import '../../../features/marketplace/presentation/pages/marketplace_page.dart';
import '../../../features/marketplace/presentation/pages/marketplace_detail_page.dart';
import '../../../features/marketplace/presentation/pages/third_party_registries_page.dart';
import '../../../features/subscriptions/presentation/pages/subscription_page.dart';
import '../../../features/subscriptions/presentation/pages/notification_inbox_page.dart';
import '../../../features/remote_devices/presentation/pages/remote_devices_page.dart';
import '../../../features/remote_devices/presentation/pages/device_auth_page.dart';

/// Adapts a [Stream] into a [ChangeNotifier] for `GoRouter.refreshListenable`.
/// Replaces the removed `GoRouterRefreshStream` from go_router.
class _GoRouterRefreshStream extends ChangeNotifier {
  _GoRouterRefreshStream(Stream<dynamic> stream) {
    notifyListeners();
    _subscription = stream.asBroadcastStream().listen((_) => notifyListeners());
  }

  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

/// Adapts [TokenRefreshManager.tokenChangeStream] into a [Listenable] for
/// `GoRouter.refreshListenable`.  When the in-memory auth state flips
/// (cold bootstrap, login, register, logout, refresh-rejected), the router
/// re-runs `redirect` synchronously and any `/login`-bound `context.push`
/// completes instead of being silently bounced back to `/home`.
///
/// This is the root-cause fix for the Windows release-build bug where a
/// stale DPAPI-orphaned token in secure storage made the router believe the
/// user was still signed in, even though the in-memory cache had been
/// cleared by `TokenRefreshManager.clearTokens()`.
final tokenRefreshListenableProvider = Provider<Listenable>((ref) {
  final manager = ref.watch(tokenRefreshManagerProvider);
  final listenable = _GoRouterRefreshStream(manager.tokenChangeStream);
  ref.onDispose(listenable.dispose);
  return listenable;
});

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppConstants.homePath,
    refreshListenable: ref.watch(tokenRefreshListenableProvider),
    redirect: (context, state) {
      // Step 1: Require onboarding acceptance before any other screen.
      final prefs = ref.read(sharedPreferencesProvider);
      final onboardingDone =
          prefs.getBool(AppConstants.onboardingSeenKey) ?? false;

      if (!onboardingDone) {
        if (state.matchedLocation != AppConstants.onboardingPath) {
          return AppConstants.onboardingPath;
        }
        return null; // already on onboarding, stay there
      }

      // Step 2: Auth pages are only accessible when NOT logged in.
      //
      // Sync read of `authHasTokenProvider`: the provider is itself sync
      // (backed by `TokenRefreshManager.hasToken` in-memory cache, which
      // `main()` populates via `bootstrap()` **before** `runApp`).  Routing
      // therefore never observes a transient "loading" auth state.
      final hasToken = ref.read(authHasTokenProvider);

      final isAuthRoute =
          state.matchedLocation == AppConstants.loginPath ||
          state.matchedLocation == AppConstants.registerPath;

      if (hasToken && isAuthRoute) {
        return AppConstants.homePath;
      }

      // Redirect away from onboarding if already completed.
      if (state.matchedLocation == AppConstants.onboardingPath) {
        return AppConstants.homePath;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: AppConstants.onboardingPath,
        builder: (context, state) => const OnboardingPage(),
      ),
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
        path: AppConstants.changePasswordPath,
        builder: (context, state) => const ChangePasswordPage(),
      ),
      GoRoute(
        path: AppConstants.settingsPath,
        builder: (context, state) => const SettingsPage(),
      ),
      GoRoute(
        path: AppConstants.legalSettingsPath,
        builder: (context, state) => const SettingsLegalPage(),
      ),
      GoRoute(
        path: AppConstants.androidAgentSettingsPath,
        builder: (context, state) => const SettingsAndroidAgentPage(),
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
        path: AppConstants.workspaceSettingsPath,
        builder: (context, state) => const WorkspaceListPage(),
      ),
      GoRoute(
        path: AppConstants.workspaceFormPath,
        builder: (context, state) {
          final extra = state.extra;
          final id = extra is String ? extra : null;
          return WorkspaceFormPage(workspaceId: id);
        },
      ),
      GoRoute(
        path: AppConstants.workspaceDetailPath,
        builder: (context, state) {
          final extra = state.extra;
          final id = extra is String ? extra : '';
          return WorkspaceDetailPage(workspaceId: id);
        },
      ),
      GoRoute(
        path: AppConstants.apiconfigSettingsPath,
        builder: (context, state) => const ApiConfigSettingsPage(),
      ),
      GoRoute(
        path: AppConstants.memorySettingsPath,
        builder: (context, state) => const MemoryPage(),
      ),
      GoRoute(
        path: AppConstants.websearchSettingsPath,
        builder: (context, state) => const WebSearchSettingsPage(),
      ),
      GoRoute(
        path: AppConstants.systemPromptSettingsPath,
        builder: (context, state) => const SystemPromptPage(),
      ),
      GoRoute(
        path: AppConstants.marketplacePath,
        builder: (context, state) {
          final type = state.extra as String?;
          return MarketplacePage(initialType: type);
        },
      ),
      GoRoute(
        path: AppConstants.marketplaceDetailPath,
        builder: (context, state) {
          final summary = state.extra! as MarketplaceItemSummary;
          return MarketplaceDetailPage(summary: summary);
        },
      ),
      GoRoute(
        path: AppConstants.marketplaceRegistriesPath,
        builder: (context, state) => const ThirdPartyRegistriesPage(),
      ),
      GoRoute(
        path: AppConstants.privacyPolicyPath,
        builder: (context, state) => const LegalPage.privacyPolicy(),
      ),
      GoRoute(
        path: AppConstants.termsOfServicePath,
        builder: (context, state) => const LegalPage.termsOfService(),
      ),
      GoRoute(
        path: AppConstants.subscriptionsPath,
        builder: (context, state) => const SubscriptionPage(),
      ),
      GoRoute(
        path: AppConstants.notificationInboxPath,
        builder: (context, state) => const NotificationInboxPage(),
      ),
      GoRoute(
        path: AppConstants.remoteDevicesPath,
        builder: (context, state) => const RemoteDevicesPage(),
      ),
      GoRoute(
        path: AppConstants.deviceAuthPath,
        builder: (context, state) => const DeviceAuthPage(),
      ),
      GoRoute(
        path: AppConstants.approvalSettingsPath,
        builder: (context, state) => const ApprovalSettingsPage(),
      ),
      GoRoute(
        path: AppConstants.adminSettingsPath,
        builder: (context, state) => const AdminSettingsPage(),
      ),
    ],
  );
});
