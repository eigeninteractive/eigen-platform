import 'package:eigen_flutter/src/features/auth/domain/auth_user.dart';

/// Outcome of Google or email sign-in. Failures throw.
enum AuthSignInResult {
  /// Signed in, including a guest who registered with the same player ID.
  signedIn,

  /// The identity belongs to another player. The guest remains signed in
  /// until the player confirms a switch.
  existingAccount,

  /// The player dismissed sign-in without changing the session.
  cancelled,
}

/// The provider's sign-in could not open its window: in a browser, a pop-up
/// blocker refused it.
///
/// Unlike a cancellation this is not the player's choice, and unlike most
/// failures they can fix it themselves, so it is its own type for the app to
/// explain.
final class AuthWindowBlockedException implements Exception {
  const AuthWindowBlockedException();

  @override
  String toString() => 'The sign-in window was blocked.';
}

/// Authentication required by the Flutter presentation package.
///
/// The adapter owns any pending switch credentials. On
/// [AuthSignInResult.existingAccount], ask the player to confirm, then call
/// [switchToExistingAccount] or [cancelExistingAccountSwitch].
abstract interface class AuthGateway {
  Future<void> sendCode(String email);
  Future<AuthSignInResult> verifyCode(String email, String code);
  Future<void> refreshSession();

  AuthUser? get currentUser;
  Stream<AuthStateChange> get authStateChanges;
  Future<AuthSignInResult> signInWithGoogle();
  Future<void> signInAnonymously();
  Future<void> switchToExistingAccount();
  void cancelExistingAccountSwitch();
  Future<void> signOut();
}

/// Authentication boundary used when an app has not installed an adapter.
///
/// It exposes a stable signed-out state so an embedding app can render before
/// choosing an identity provider. Operations that require identity fail with a
/// direct configuration error rather than a provider-specific exception.
final class UnavailableAuthGateway implements AuthGateway {
  const UnavailableAuthGateway();
  @override
  Future<void> sendCode(String email) async => _missing();
  @override
  Future<AuthSignInResult> verifyCode(String email, String code) async =>
      _missing();
  @override
  Future<void> refreshSession() async {}

  Never _missing() => throw UnsupportedError(
    'No AuthGateway is installed. Override authServiceProvider with an '
    'identity adapter.',
  );

  @override
  AuthUser? get currentUser => null;

  @override
  Stream<AuthStateChange> get authStateChanges => Stream.value(
    const AuthStateChange(event: AuthEvent.signedOut, user: null),
  );

  @override
  Future<AuthSignInResult> signInWithGoogle() async => _missing();

  @override
  Future<void> signInAnonymously() async => _missing();

  @override
  Future<void> switchToExistingAccount() async => _missing();

  @override
  void cancelExistingAccountSwitch() {}

  @override
  Future<void> signOut() async {}
}
