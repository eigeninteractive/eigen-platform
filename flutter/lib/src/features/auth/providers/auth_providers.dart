import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:eigen_flutter/src/features/auth/domain/auth_gateway.dart';
import 'package:eigen_flutter/src/features/auth/domain/auth_user.dart';

part 'auth_providers.g.dart';

/// Application authentication boundary.
///
/// Production identity packages override this at the composition root. The
/// default keeps the embeddable Flutter package provider-neutral and signed
/// out.
@Riverpod(keepAlive: true)
AuthGateway authService(Ref ref) => const UnavailableAuthGateway();

/// The signed-in user's id, or null when signed out.
///
/// Derived from the auth state stream. Because the value is a [String],
/// Riverpod's `==` check means dependents only rebuild when the id actually
/// changes; token refreshes re-emit the same id and propagate no further.
@riverpod
String? currentUserId(Ref ref) => ref.watch(currentUserProvider)?.id;

/// Provider for current authenticated user.
///
/// Rebuilds when the signed-in user changes (sign-in, sign-out, account
/// switch) so user-scoped providers watching this re-key per account.
@riverpod
AuthUser? currentUser(Ref ref) {
  return ref.watch(authStateChangesProvider).value?.user;
}

/// Provider for authentication state stream
@riverpod
Stream<AuthStateChange> authStateChanges(Ref ref) {
  final authService = ref.watch(authServiceProvider);
  return authService.authStateChanges;
}

/// Whether the current session is an anonymous (guest) session.
///
/// A guest upgrade changes the anonymous flag while keeping the player ID.
@riverpod
bool isAnonymous(Ref ref) =>
    ref.watch(currentUserProvider)?.isAnonymous ?? false;
