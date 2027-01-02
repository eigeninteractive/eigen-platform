import 'dart:async';

import 'package:eigen_client/runtime.dart';
import 'package:eigen_flutter/src/core/replica/replica_providers.dart';
import 'package:eigen_flutter/src/features/sync/providers/sync_providers.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final _values = StreamProvider.autoDispose
    .family<Map<String, dynamic>, AccountReplica>(
      (ref, replica) => replica.watchPreferences(),
    );

/// The generated preference type exposes one store for all its widgets.
/// Values come from the active account's replica, including offline edits.
/// No preference is part of game state or input to move validation.
final class GamePreferences<T> {
  const GamePreferences(this._decode, this._encode);

  final T Function(Map<String, dynamic>) _decode;
  final Map<String, dynamic> Function(T) _encode;

  /// Build a reactive board element or settings control. The save callback
  /// is unavailable until local storage is ready. Pass a modified copy of the
  /// displayed value. Only its changed fields are written.
  Widget build(
    Widget Function(BuildContext context, T value, ValueChanged<T>? save)
    builder,
  ) => Consumer(
    builder: (context, ref, _) {
      final account = ref.watch(accountReplicaProvider).asData?.value;
      final data = account == null
          ? null
          : ref.watch(_values(account)).asData?.value;
      final current = _decode(data ?? const {});
      if (account == null || data == null) {
        return builder(context, current, null);
      }
      return builder(context, current, (next) {
        if (!context.mounted ||
            ref.read(accountReplicaProvider).asData?.value != account) {
          return;
        }
        final before = _encode(current);
        final changes = _encode(next)
          ..removeWhere((key, value) => before[key] == value);
        if (changes.isEmpty) return;
        unawaited(
          ref
              .read(syncCoordinatorProvider.notifier)
              .savePreferences(account, changes),
        );
      });
    },
  );
}
