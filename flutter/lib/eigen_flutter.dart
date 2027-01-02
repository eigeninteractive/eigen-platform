// Dartdoc selects supported package entry points by library name.
// ignore_for_file: unnecessary_library_name

/// Reusable Flutter integration for EigenInteractive game applications.
///
/// A game app depends on this package and implements a [GameModule]. It can
/// install [EigenFlutterScope] beneath its own application root or use the
/// opinionated `eigen_shell` package for the complete first-party product.
///
/// ```dart
/// import 'package:eigen_flutter/eigen_flutter.dart';
///
/// EigenFlutterScope(
///   module: const MyGameModule(),
///   config: appConfig,
///   child: const MaterialApp(home: MyHome()),
/// );
/// ```
///
/// This is the supported game-facing import. It exposes the embeddable scope,
/// configuration, game contract, wire vocabulary, and shared game UI without
/// taking ownership of routing or a root application widget.
///
/// Start with the
/// [EigenInteractive quickstart](https://eigeninteractive.com/docs/getting-started/quickstart)
/// and use the
/// [task guides](https://eigeninteractive.com/docs/build-a-game/the-contract)
/// for end-to-end TypeScript and Dart examples.
library eigen_flutter;

/// Domain types used by game rules, boards, timers and local bots.
export 'package:eigen_client/eigen_client.dart'
    show
        GameAccess,
        GameStatus,
        Outcome,
        OutcomeResultEnum,
        Player,
        Seat,
        SeatTypeEnum,
        GameFrame,
        GamePlayer,
        GameTransition,
        MySeat,
        Seated,
        Viewer,
        PlayersContext,
        ServerClock,
        TimingContext,
        TimingModeConfig,
        UntimedConfig,
        PerActionConfig,
        BudgetConfig,
        Rng,
        Decision,
        Envelope,
        ObservationSlice,
        LifecycleType,
        LifecycleAction,
        LifecycleTimeout,
        LifecycleForfeit,
        LifecycleAutoForfeit,
        TransitionCause,
        GameCause,
        LifecycleCause,
        NoCause,
        LocalBotActionArgs,
        LocalBotAction,
        IllegalMoveException,
        LocalGameBugError,
        LocalGameRules;

export 'src/game_preview.dart' show previewMatch;

export 'src/composition.dart' show EigenFlutterScope;

export 'src/core/config/app_config.dart'
    show AppConfig, Branding, EngineConfig, ReplicaConfig;
export 'src/core/game/game_module.dart';
export 'src/core/game/game_preferences.dart';
export 'src/features/game/presentation/widgets/match_controls.dart';
export 'src/features/game/presentation/widgets/timer_builders.dart'
    show PlayerTimerBuilder, TurnTimerBuilder;
export 'src/core/theme/app_theme.dart' show AppTheme;

/// Shared UI a game composes with. Seat rendering in particular belongs here:
/// avatar URLs may be relative to the API host, and routing every avatar
/// through this widget is what keeps that resolution in one place.
export 'src/shared/widgets/player_avatar.dart' show PlayerAvatar;
export 'src/shared/widgets/player_tags.dart';
