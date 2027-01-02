import 'package:eigen_client/eigen_client.dart';
import 'package:material_ui/material_ui.dart';

/// UI helpers for [GameStatus]: color and icon mappings.
extension GameStatusUI on GameStatus {
  /// The status stays distinguishable by icon and label in every palette.
  CircleAvatar badge(ColorScheme colors) {
    final (background, foreground) = switch (this) {
      GameStatus.active => (colors.primaryContainer, colors.onPrimaryContainer),
      GameStatus.ready => (
        colors.tertiaryContainer,
        colors.onTertiaryContainer,
      ),
      GameStatus.waiting => (
        colors.secondaryContainer,
        colors.onSecondaryContainer,
      ),
      GameStatus.finished ||
      GameStatus.aborted ||
      GameStatus.unknownDefaultOpenApi => (
        colors.surfaceContainerHighest,
        colors.onSurface,
      ),
    };
    return CircleAvatar(
      radius: 24,
      backgroundColor: background,
      foregroundColor: foreground,
      child: Icon(icon),
    );
  }

  /// Returns the icon associated with this status.
  IconData get icon => switch (this) {
    GameStatus.waiting => Icons.hourglass_empty,
    GameStatus.ready => Icons.play_circle_outline,
    GameStatus.active => Icons.sports_esports,
    GameStatus.finished => Icons.emoji_events,
    GameStatus.aborted => Icons.cancel_outlined,
    GameStatus.unknownDefaultOpenApi => Icons.help_outline,
  };
}

/// UI helpers for [OutcomeResultEnum]: icon, color, and label mappings.
///
/// Defined on the nullable type so the null case (aborted game, no outcome
/// row written) can be handled uniformly alongside real results.
extension OutcomeResultUI on OutcomeResultEnum? {
  /// Returns the icon associated with this result.
  IconData get icon => switch (this) {
    OutcomeResultEnum.win => Icons.emoji_events,
    OutcomeResultEnum.loss => Icons.close,
    OutcomeResultEnum.draw => Icons.handshake_outlined,
    OutcomeResultEnum.eliminated => Icons.remove_circle_outline,
    OutcomeResultEnum.unknownDefaultOpenApi => Icons.help_outline,
    null => Icons.cancel_outlined,
  };

  /// Match results are ordinary game states, including a loss.
  CircleAvatar badge(ColorScheme colors) {
    final (background, foreground) = switch (this) {
      OutcomeResultEnum.win => (
        colors.primaryContainer,
        colors.onPrimaryContainer,
      ),
      OutcomeResultEnum.draw => (
        colors.secondaryContainer,
        colors.onSecondaryContainer,
      ),
      OutcomeResultEnum.loss ||
      OutcomeResultEnum.eliminated ||
      OutcomeResultEnum.unknownDefaultOpenApi ||
      null => (colors.surfaceContainerHighest, colors.onSurface),
    };
    return CircleAvatar(
      radius: 24,
      backgroundColor: background,
      foregroundColor: foreground,
      child: Icon(icon),
    );
  }

  /// Returns the short display label for this result.
  String get label => switch (this) {
    OutcomeResultEnum.win => 'Won',
    OutcomeResultEnum.loss => 'Lost',
    OutcomeResultEnum.draw => 'Draw',
    OutcomeResultEnum.eliminated => 'Eliminated',
    OutcomeResultEnum.unknownDefaultOpenApi => 'Unknown',
    null => 'Aborted',
  };
}
