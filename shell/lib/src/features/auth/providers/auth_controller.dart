import 'dart:developer' as developer;

import 'package:eigen_flutter/shell_support.dart';
import 'package:eigen_shell/src/core/storage/account_data.dart';
import 'package:eigen_shell/src/features/profile/providers/profile_providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'auth_controller.g.dart';

/// Manages first-party account actions and their operation state.
@Riverpod(keepAlive: true)
class AuthController extends _$AuthController {
  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<AsyncValue<AuthSignInResult>> signInWithGoogle() async {
    state = const AsyncLoading();
    final result = await AsyncValue.guard(
      ref.read(authServiceProvider).signInWithGoogle,
    );
    state = result;
    return result;
  }

  /// Starts an anonymous (guest) session.
  Future<void> signInAnonymously() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(authServiceProvider).signInAnonymously(),
    );
  }

  /// Called only after the player confirms that guest progress cannot transfer.
  Future<void> switchToExisting() async {
    final auth = ref.read(authServiceProvider);
    final guest = auth.currentUser;
    state = const AsyncLoading();
    try {
      await auth.switchToExistingAccount();
      if (guest != null && guest.isAnonymous) {
        try {
          await forgetAbandonedGuest(ref, guest.id);
        } catch (error, stackTrace) {
          developer.log(
            'Guest replica cleanup after account switch failed (ignored)',
            name: 'auth.controller',
            error: error,
            stackTrace: stackTrace,
          );
        }
      }
    } finally {
      state = const AsyncData(null);
    }
  }

  /// Permanently deletes the current user's account.
  ///
  /// The server-side deletion runs before local sign-out so it still has an
  /// authenticated token. Sign-out is best-effort after the identity is gone.
  Future<void> deleteAccount() async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      final userId = ref.read(currentUserProvider)?.id;
      await ref.read(accountRepositoryProvider).deleteAccount();
      // Unlike a sign-out, this is the end of the account, so everything the
      // device holds for it goes, the games it played here included.
      if (userId != null) await deleteAccountData(ref, userId);
      try {
        await ref.read(authServiceProvider).signOut();
      } catch (error) {
        developer.log(
          'Sign-out after account deletion failed (ignored)',
          name: 'auth.controller',
          error: error,
        );
      }
    });
  }

  /// Signs out the current user.
  ///
  /// The account's replica stays on the device, scoped to it, so signing back
  /// in is instant and works offline (decision 0013). No other account reads
  /// it.
  Future<void> signOut() async {
    state = const AsyncLoading();

    state = await AsyncValue.guard(() async {
      await ref.read(notificationServiceProvider).deleteCurrentInstallation();
      await ref.read(authServiceProvider).signOut();
    });
  }
}
