import 'package:eigen_shell/src/core/updates/required_update_button.dart';
import 'package:eigen_client/eigen_client.dart';
import 'package:eigen_flutter/shell_support.dart';
import 'package:eigen_shell/src/features/store/providers/store_providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Offers an app update for obsolete builds or the store for missing access.
///
/// A server version mismatch cannot be fixed by the player. Only offer a
/// purchase when this build has a store and the error indicates missing access.
void showRefusal(BuildContext context, WidgetRef ref, Object error) {
  final code = error is EngineException ? error.code : null;
  final upgradeable =
      isUpgradeableRefusal(code) && ref.read(storeAvailableProvider);
  // Resolved now rather than on tap. The snack bar outlives whatever showed it
  // -- a picker the player closes, a join screen that has already gone home --
  // and a late tap would otherwise look the router up from an unmounted context.
  final router = GoRouter.maybeOf(context);
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: code == ErrorCode.clientUpdateRequired
          ? Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              children: [
                Text(humanize(error)),
                const RequiredUpdateButton(compact: true),
              ],
            )
          : Text(humanize(error)),
      action: upgradeable
          ? SnackBarAction(
              label: 'See options',
              onPressed: () =>
                  (router ?? GoRouter.of(context)).goNamed('store'),
            )
          : null,
    ),
  );
}
