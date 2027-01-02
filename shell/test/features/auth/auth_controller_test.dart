import 'package:eigen_flutter/shell_support.dart';
import 'package:eigen_shell/src/features/auth/providers/auth_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/container.dart';
import '../../helpers/replica.dart';

final class _GoogleAuth extends Fake implements AuthGateway {
  _GoogleAuth(this.result);

  final AuthSignInResult result;
  bool switched = false;

  @override
  AuthUser get currentUser => const AuthUser(id: 'guest', isAnonymous: true);

  @override
  Future<AuthSignInResult> signInWithGoogle() async => result;

  @override
  Future<void> switchToExistingAccount() async => switched = true;
}

void main() {
  test('Google sign-in waits for confirmation before switching', () async {
    final auth = _GoogleAuth(AuthSignInResult.existingAccount);
    final container = makeContainer(
      overrides: [
        ...replicaTestOverrides(),
        authServiceProvider.overrideWithValue(auth),
      ],
    );
    final controller = container.read(authControllerProvider.notifier);

    final result = await controller.signInWithGoogle();
    expect(result.requireValue, AuthSignInResult.existingAccount);
    expect(auth.switched, isFalse);

    await controller.switchToExisting();
    expect(auth.switched, isTrue);
    expect(container.read(authControllerProvider).isLoading, isFalse);
  });

  test(
    'dismissing Google leaves the session unchanged without an error',
    () async {
      final auth = _GoogleAuth(AuthSignInResult.cancelled);
      final container = makeContainer(
        overrides: [authServiceProvider.overrideWithValue(auth)],
      );

      final result = await container
          .read(authControllerProvider.notifier)
          .signInWithGoogle();
      expect(result.requireValue, AuthSignInResult.cancelled);
      expect(auth.switched, isFalse);
      expect(container.read(authControllerProvider).hasError, isFalse);
    },
  );
}
