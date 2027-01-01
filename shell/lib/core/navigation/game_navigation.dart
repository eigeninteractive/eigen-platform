import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

/// A web game is a location that survives refresh. On mobile it is a page
/// pushed above the tab stack, so system Back restores that stack.
extension GameNavigation on GoRouter {
  Future<void> openGame(
    String id, {
    bool replay = false,
    bool replaceJoin = false,
  }) async {
    final name = replay ? 'replay' : 'game';
    final params = {'gameId': id};
    if (kIsWeb) {
      final current = routerDelegate.currentConfiguration;
      final from =
          current.uri.path.startsWith('/game/') ||
              current.uri.path.startsWith('/join/')
          ? current.extra
          : current.uri.toString();
      goNamed(name, pathParameters: params, extra: from);
    } else if (replaceJoin) {
      await pushReplacementNamed<void>(name, pathParameters: params);
    } else {
      await pushNamed<void>(name, pathParameters: params);
    }
  }

  /// Closing a game never resigns or cancels it.
  void closeGame() {
    if (canPop()) return pop();
    final from = routerDelegate.currentConfiguration.extra;
    final location = from is String ? Uri.tryParse(from) : null;
    go(
      location != null &&
              !location.hasAuthority &&
              !location.hasScheme &&
              location.hasAbsolutePath
          ? location.toString()
          : '/home',
    );
  }
}
