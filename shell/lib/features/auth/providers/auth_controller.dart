import 'dart:async';
import 'dart:developer' as developer;

import 'package:eigen_flutter/shell_support.dart';
import 'package:eigen_shell/core/storage/account_data.dart';
import 'package:eigen_shell/features/profile/providers/profile_providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'auth_controller.g.dart';

/// Manages first-party account actions and their operation state.
@Riverpod(keepAlive: true)
class AuthController extends _$AuthController {
  bool _hasPendingExistingAccount = false;

  @override
  AsyncValue<void> build() => const AsyncData(null);

  /// Signs in with Google. Dismissing Google's sign-in is not an error: the
  /// state simply settles back.
  Future<void> signInWithGoogle() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(authServiceProvider).signInWithGoogle(),
    );
  }

  /// Starts an anonymous (guest) session.
  Future<void> signInAnonymously() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(authServiceProvider).signInAnonymously(),
    );
  }

  /// Upgrades the current guest session to a permanent Google account.
  ///
  /// A successful link preserves the player ID and games. If
  /// the Google identity already belongs to an account, no session is changed;
  /// the UI must obtain confirmation before calling [switchToExisting].
  Future<AuthUpgradeResult> upgradeToGoogle() =>
      _upgrade((service) => service.upgradeWithGoogle());

  /// Verify an email for either the login screen or the guest upgrade flow.
  Future<AuthUpgradeResult> verifyCode(String email, String code) async {
    if (ref.read(authServiceProvider).currentUser?.isAnonymous == true) {
      return _upgrade((service) => service.verifyCode(email, code));
    }
    return ref.read(authServiceProvider).verifyCode(email, code);
  }

  Future<AuthUpgradeResult> _upgrade(
    Future<AuthUpgradeResult> Function(AuthGateway) perform,
  ) async {
    state = const AsyncLoading();
    _hasPendingExistingAccount = false;
    try {
      final result = await perform(ref.read(authServiceProvider));
      _hasPendingExistingAccount = result == AuthUpgradeResult.existingAccount;
      if (result == AuthUpgradeResult.linked) {
        // The player ID stays the same, so refresh its existing replica.
        unawaited(ref.read(syncCoordinatorProvider.notifier).run());
        final analytics = ref.read(analyticsServiceProvider);
        unawaited(analytics.guestUpgraded());
        unawaited(analytics.setAccountType(isGuest: false));
      }
      state = const AsyncData(null);
      return result;
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
      rethrow;
    }
  }

  /// Switches only after the player confirms that guest progress cannot transfer.

  Future<bool> switchToExisting() async {
    if (!_hasPendingExistingAccount) {
      throw StateError('No existing account switch is pending.');
    }

    state = const AsyncLoading();
    final guestId = ref.read(currentUserProvider)?.id;
    try {
      final result = await ref
          .read(authServiceProvider)
          .switchToExistingAccount();
      if (result == AuthSignInResult.cancelled) {
        state = const AsyncData(null);
        return false;
      }
      if (guestId != null) {
        try {
          await forgetAbandonedGuest(ref, guestId);
        } catch (error, stackTrace) {
          developer.log(
            'Guest replica cleanup after account switch failed (ignored)',
            name: 'auth.controller',
            error: error,
            stackTrace: stackTrace,
          );
        }
      }
      state = const AsyncData(null);
      return true;
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
      rethrow;
    } finally {
      _hasPendingExistingAccount = false;
    }
  }

  /// Keeps the current guest session after the user declines an account switch.
  void cancelExistingAccountSwitch() {
    ref.read(authServiceProvider).cancelExistingAccountSwitch();
    _hasPendingExistingAccount = false;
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
