import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/auth/auth_lifecycle_observer.dart';
import 'core/di/dio_client.dart';
import 'core/locale/locale_provider.dart';
import 'core/notifications/app_notification_overlay.dart';
import 'core/services/desktop_worker_service.dart';
import 'core/services/shell_environment.dart';
import 'core/services/task_notification_service.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_provider.dart';
import 'core/router/app_router.dart';
import 'core/widgets/remote_control_indicator.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/chat/data/conversation_repository.dart';
import 'features/settings/presentation/widgets/device_authorization_dialog.dart';
import 'l10n/app_localizations.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Warm up the shell environment cache so that desktop tools can access
  // env vars exported in ~/.zshrc etc.  No-op on non-desktop platforms.
  ShellEnvironment.warmUp();

  final prefs = await SharedPreferences.getInstance();

  // Construct the ProviderContainer **manually** so we can complete the
  // auth cold-bootstrap **before** `runApp(...)`.  This is the root-cause
  // fix for the Windows release-build "user logged out but click-Login does
  // nothing" bug: bootstrap reconciles the in-memory token cache with
  // secure storage (clearing DPAPI-orphaned expired tokens) so the very
  // first frame the router renders already reflects the authoritative
  // signed-in / signed-out state.
  final container = ProviderContainer(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
  );
  await container.read(tokenRefreshManagerProvider).bootstrap();

  // Initialize OS-level task notification service (fail-open).
  await container.read(taskNotificationServiceProvider).initialize();

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const App(),
    ),
  );
}

class App extends ConsumerStatefulWidget {
  const App({super.key});

  @override
  ConsumerState<App> createState() => _AppState();
}

class _AppState extends ConsumerState<App> {
  late final AuthLifecycleObserver _lifecycleObserver;

  /// Subscription that drives [DesktopWorkerService] on auth-state changes.
  /// Closed in [dispose] to prevent leaks.
  ProviderSubscription<bool>? _workerSub;

  @override
  void initState() {
    super.initState();

    // Register lifecycle observer for proactive token refresh on resume.
    _lifecycleObserver = AuthLifecycleObserver(ref);
    WidgetsBinding.instance.addObserver(_lifecycleObserver);

    // Drive DesktopWorkerService lifecycle from authentication state.
    // Deferred to the first post-frame callback so that the full ProviderScope
    // tree is stable before we subscribe.  Using fireImmediately: true ensures
    // an already-logged-in user's session is picked up on cold start without
    // waiting for a subsequent state change.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _workerSub = ref.listenManual<bool>(
        authHasTokenProvider,
        (_, next) => _syncDesktopWorker(next),
        fireImmediately: true,
      );
    });
  }

  /// Starts or stops [DesktopWorkerService] in response to auth-state changes.
  ///
  /// `authHasTokenProvider` is now a synchronous `Provider<bool>` (driven by
  /// `TokenRefreshManager.tokenChangeStream`), so this method receives the
  /// authoritative value directly.  No loading/error state to disambiguate.
  ///
  /// On non-desktop platforms [DesktopWorkerService.start] is a no-op guarded
  /// by [DesktopToolExecutor.isSupported], so this method is safe to call on
  /// all platforms.
  void _syncDesktopWorker(bool hasToken) {
    final worker = ref.read(desktopWorkerServiceProvider);
    if (hasToken) {
      worker.start();
    } else {
      unawaited(worker.stop());
    }
  }

  @override
  void dispose() {
    _workerSub?.close();
    WidgetsBinding.instance.removeObserver(_lifecycleObserver);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeProvider);
    final router = ref.watch(routerProvider);
    final locale = ref.watch(localeProvider);

    return MaterialApp.router(
      title: 'AI Assistant',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      routerConfig: router,
      locale: locale,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('zh'), Locale('en')],
      // Mount the global notification overlay above every route so toast-style
      // feedback survives navigation, dialogs, and the keyboard.  All app
      // notifications flow through `appNotifierProvider`; direct calls to
      // `ScaffoldMessenger.showSnackBar` are forbidden outside the
      // `core/notifications/` package (see CODING_STANDARDS.md).
      builder: (context, child) {
        return DeviceAuthorizationDialog(
          child: RemoteControlIndicator(
            child: Stack(
              children: [
                child ?? const SizedBox.shrink(),
                const Positioned.fill(child: AppNotificationOverlay()),
              ],
            ),
          ),
        );
      },
    );
  }
}
