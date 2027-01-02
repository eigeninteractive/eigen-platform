import 'dart:developer' as developer;

import 'package:eigen_shell/src/features/about/presentation/screens/tutorial_screen.dart';

import 'package:flutter/foundation.dart';
import 'package:eigen_shell/src/features/auth/data/better_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:eigen_flutter/shell_support.dart';
import 'package:eigen_shell/src/core/navigation/providers/navigation_providers.dart';
import 'package:eigen_shell/src/core/navigation/widgets/app_route_title.dart';
import 'package:eigen_shell/src/core/navigation/url_strategy.dart';
import 'package:eigen_shell/src/core/startup/app_startup.dart';
import 'package:eigen_shell/src/core/updates/update_notifier.dart';
import 'package:eigen_shell/src/core/theme/theme_provider.dart';

SemanticsHandle? _webSemanticsHandle;

/// Installs optional platform integrations before the Riverpod root exists.
///
/// An adapter initializes its SDK and returns only the provider overrides that
/// connect it to the provider-neutral Flutter package.
typedef EigenAdapterInitializer = Future<List<Override>> Function();

/// Optional services must not prevent gameplay or session restoration.
Future<List<Override>> initializeOptionalServices(
  EigenAdapterInitializer initialize,
) async {
  try {
    return await initialize();
  } catch (error, stack) {
    developer.log(
      'Optional services unavailable',
      name: 'eigen_shell',
      error: error,
      stackTrace: stack,
    );
    return const [];
  }
}

/// Boots a whitelabel game app on the engine.
///
/// This is the framework's "app as a library" entry point: each game app's
/// `main()` supplies its [module] and [config]. The app config selects
/// sign-in buttons. Session restoration begins when the shell subscribes.
/// [initializeAdapter] installs optional push and telemetry services.
Future<void> runEigenShell({
  required GameModule module,
  required AppConfig config,
  EigenAdapterInitializer? initializeAdapter,
}) async {
  config.engine.validate();

  final widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb) {
    // Flutter web otherwise waits for its invisible opt-in control before
    // exposing the semantics tree. Keep the handle alive for the application
    // lifetime so browser assistive technology works from the first frame.
    _webSemanticsHandle ??= SemanticsBinding.instance.ensureSemantics();
  }
  registerBundledFontLicenses();
  configureUrlStrategy();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);
  late final List<Override> adapterOverrides;
  try {
    final auth = BetterAuth(config.engine);
    adapterOverrides = [
      if (module.tutorialPages.isNotEmpty && await shouldShowTutorial())
        initialLocationProvider.overrideWithValue('/tutorial'),
      authServiceProvider.overrideWithValue(auth),
      engineAccessTokenProvider.overrideWithValue(auth.accessToken),
      if (initializeAdapter != null)
        ...await initializeOptionalServices(initializeAdapter),
    ];
  } catch (_) {
    // Do not leave a preserved native splash pinned over an initialization
    // failure. The zone/platform error surface can now report the real cause.
    FlutterNativeSplash.remove();
    rethrow;
  }

  runApp(
    EigenFlutterScope(
      module: module,
      config: config,
      adapterOverrides: [
        ...adapterOverrides,
        activeGameIdResolverProvider.overrideWith(
          (ref) => () {
            final uri = ref
                .read(goRouterProvider)
                .routerDelegate
                .currentConfiguration
                .uri;
            final segments = uri.pathSegments;
            return segments.length == 2 && segments.first == 'game'
                ? segments[1]
                : null;
          },
        ),
      ],
      child: const AppStartup(child: MyApp()),
    ),
  );
}

/// Root application widget shared by every game built on the engine.
///
/// Reads the active [Branding] from [appConfigProvider] so the title and theme
/// follow whichever app registered the config.
class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(goRouterProvider);
    final themeAsync = ref.watch(themeControllerProvider);
    final themeMode = themeAsync.value ?? ThemeMode.system;
    final branding = ref.watch(appConfigProvider).branding;

    return MaterialApp.router(
      title: branding.appName,
      theme: branding.themeFor(Brightness.light),
      darkTheme: branding.themeFor(Brightness.dark),
      highContrastTheme: branding.themeFor(
        Brightness.light,
        highContrast: true,
      ),
      highContrastDarkTheme: branding.themeFor(
        Brightness.dark,
        highContrast: true,
      ),
      themeMode: themeMode,
      routerConfig: router,
      builder: (context, child) => AppRouteTitle(
        router: router,
        appName: branding.appName,
        child: _ReplicaGate(child: child ?? const SizedBox.shrink()),
      ),
    );
  }
}

/// Says what the browser has done to the app's data, above whatever it renders.
///
/// Another tab of the app may hold the replica in a browser where sharing it
/// between tabs is unsafe, and this tab then opens nothing, says so, and opens
/// once that tab closes. A browser that keeps nothing across a reload runs the
/// app normally, minus local play, and says that too (decisions 0013 and 0014).
/// Native always persists, so this renders its child.
class _ReplicaGate extends ConsumerWidget {
  const _ReplicaGate({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final replica = ref.watch(replicaStorageProvider);
    final storage = replica.value;
    final colorScheme = Theme.of(context).colorScheme;
    if (storage == ReplicaStorage.heldElsewhere) {
      return const Scaffold(
        body: EmptyStateView(
          icon: Icons.tab_outlined,
          title: 'Open in another tab',
          message:
              'This browser can only use the app in one tab at a time. '
              'It opens here as soon as the other tab is closed.',
        ),
      );
    }
    // A browser can take the worker holding the database away without telling
    // the page, and then nothing this app reads or writes ever answers. Only
    // reopening recovers it, which is what a reload does (decision 0014).
    final answering = ref.watch(replicaAnsweringProvider).value ?? true;
    final failed =
        kIsWeb &&
        (replica.hasError || ref.watch(replicaDatabaseProvider).hasError);
    // Navigator obscures semantics painted before it. Paint the status
    // last so its retry button stays reachable by keyboard and screen reader.
    return Column(
      verticalDirection: VerticalDirection.up,
      children: [
        Expanded(child: child),
        if (failed)
          SafeArea(
            bottom: false,
            child: StatusBanner(
              leading: const Icon(Icons.storage_outlined, size: 16),
              label: 'Browser storage unavailable. Offline play is off.',
              backgroundColor: colorScheme.errorContainer,
              foregroundColor: colorScheme.onErrorContainer,
              trailing: TextButton(
                onPressed: () => ref.invalidate(replicaHostProvider),
                child: const Text('Retry storage'),
              ),
            ),
          )
        else if (!answering)
          SafeArea(
            bottom: false,
            child: StatusBanner(
              leading: Icon(
                Icons.sync_problem_outlined,
                size: 16,
                color: colorScheme.onErrorContainer,
              ),
              label: 'The app stopped responding',
              backgroundColor: colorScheme.errorContainer,
              foregroundColor: colorScheme.onErrorContainer,
              trailing: TextButton(
                onPressed: () => ref.read(appUpdateGatewayProvider).reloadWeb(),
                child: const Text('Reload'),
              ),
            ),
          ),
        if (storage == ReplicaStorage.ephemeral)
          SafeArea(
            bottom: false,
            child: StatusBanner(
              leading: Icon(
                Icons.info_outline,
                size: 16,
                color: colorScheme.onSurfaceVariant,
              ),
              label: "This browser isn't saving data, so offline play is off",
              backgroundColor: colorScheme.surfaceContainerHigh,
              foregroundColor: colorScheme.onSurfaceVariant,
            ),
          ),
      ],
    );
  }
}
