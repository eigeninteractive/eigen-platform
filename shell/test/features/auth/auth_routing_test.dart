import 'dart:async';

import 'package:eigen_flutter/shell_support.dart';
import 'package:eigen_shell/src/core/navigation/providers/navigation_providers.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/container.dart';

void main() {
  testWidgets('routing follows the player without recreating the router', (
    tester,
  ) async {
    final events = StreamController<AuthStateChange>();
    addTearDown(events.close);
    final container = makeContainer(
      overrides: [
        authStateChangesProvider.overrideWith((ref) => events.stream),
      ],
    );
    final router = container.listen(goRouterProvider, (_, _) {}).read();
    var refreshes = 0;
    router.routeInformationProvider.addListener(() => refreshes++);

    const guest = AuthUser(id: 'one', isAnonymous: true);
    events.add(const AuthStateChange(event: AuthEvent.signedIn, user: guest));
    await tester.pump(Duration.zero);
    expect(container.read(currentUserProvider), guest);
    expect(refreshes, 1);
    events.add(
      const AuthStateChange(event: AuthEvent.userUpdated, user: guest),
    );
    await tester.pump(Duration.zero);
    expect(refreshes, 1);
    events.add(
      const AuthStateChange(
        event: AuthEvent.userUpdated,
        user: AuthUser(id: 'one', isAnonymous: false),
      ),
    );
    await tester.pump(Duration.zero);
    expect(refreshes, 2);
    expect(container.read(goRouterProvider), same(router));
  });
}
