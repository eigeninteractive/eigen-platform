import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' show Provider;
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:eigen_shell/src/core/navigation/router/app_router.dart';
import 'package:eigen_shell/src/core/navigation/widgets/not_found_screen.dart';
import 'package:eigen_flutter/shell_support.dart';

part 'navigation_providers.g.dart';

/// GoRouter gives platform links precedence over the ordinary launch route.
final initialLocationProvider = Provider<String>((ref) => '/home');

/// Keep the navigation stack intact when the signed-in player changes.
@Riverpod(keepAlive: true)
GoRouter goRouter(Ref ref) {
  final router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: ref.read(initialLocationProvider),
    redirect: (context, state) {
      if (state.matchedLocation == '/tutorial') {
        return ref.read(currentGameModuleProvider).tutorialPages.isEmpty
            ? '/home'
            : null;
      }
      final user = ref.read(currentUserProvider);
      final isAuthenticated = user != null;
      final isGoingToLogin = state.matchedLocation == '/login';

      // Not authenticated → redirect to login, preserving the intended
      // destination so deep links survive the auth flow.
      if (!isAuthenticated && !isGoingToLogin) {
        return Uri(
          path: '/login',
          queryParameters: {'redirect': state.uri.toString()},
        ).toString();
      }

      // Authenticated and on the login page → go to the preserved destination
      // (e.g. a /join/:code deep link) or fall back to home.
      if (isAuthenticated && isGoingToLogin) {
        final target = Uri.tryParse(
          state.uri.queryParameters['redirect'] ?? '',
        );
        if (target != null &&
            !target.hasScheme &&
            !target.hasAuthority &&
            target.hasAbsolutePath &&
            target.path != '/login') {
          return target.toString();
        }
        return '/home';
      }

      // Social is registered-only. Bounce guests reaching it (deep link or
      // post-sign-out race) back home; the upgrade nudge lives in settings.
      final isGuest = user?.isAnonymous ?? false;
      if (isGuest && state.matchedLocation.startsWith('/social')) {
        return '/home';
      }

      return null;
    },
    errorBuilder: (context, state) =>
        NotFoundScreen(location: state.uri.toString()),
    routes: appRoutes,
    observers: ref.watch(navigationObserversProvider),
  );
  ref.listen(currentUserProvider, (_, _) => router.refresh());
  ref.onDispose(router.dispose);
  return router;
}
