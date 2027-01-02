import 'package:eigen_client/eigen_client.dart';
import 'package:material_ui/material_ui.dart';

/// Display helpers for [Rating].
extension RatingUi on Rating {
  /// The pool name capitalised for display, e.g. `rapid` becomes `Rapid`.
  String get poolLabel =>
      pool.isEmpty ? pool : pool[0].toUpperCase() + pool.substring(1);
}

/// Display helpers for a change in a player's rating.
extension RatingDeltaUi on RatingDelta {
  /// The signed value carries the direction even without color.
  Color color(ColorScheme colors) =>
      displayChange > 0 ? colors.primary : colors.onSurfaceVariant;
}
