import 'package:flutter/foundation.dart' show nonVirtual;
import 'package:material_ui/material_ui.dart';
import 'package:eigen_client/eigen_client.dart';

/// How a submitted action resolved, reported to the game through the future
/// returned by [GameContentContext.onAction].
///
/// The three values carry exactly the distinction an optimistic game needs:
/// whether a confirming frame is coming ([committed]), definitely not coming
/// ([rejected]), or unknown ([unconfirmed]). A game with no optimistic
/// rendering can ignore the result entirely.
enum ActionSubmitResult {
  /// The action committed. In a simultaneous collection other accepted
  /// responses may appear in the frame stream before this one.
  committed,

  /// The action definitively did not commit: the server rejected it, or it
  /// was never sent (another submit was already in flight). Infra has
  /// already surfaced any error to the player; revert optimistic rendering,
  /// no frame will arrive for this action.
  rejected,

  /// The submission failed in transit and the outcome is unknown: the
  /// server may still have committed it. Revert optimistic rendering; if the
  /// action did commit, its frame arrives through the session refresh or socket.
  unconfirmed,
}

/// Everything [GameRules.buildContent] needs, bundled into one object.
///
/// Passing a single context (instead of a long parameter list) means adding a
/// new piece of infra data later does not change the [GameRules.buildContent]
/// signature, and therefore does not force every game to update. Redundant
/// values ([mySeat], [timing]) are exposed as getters that delegate to
/// the authoritative source so there is only ever one of each.
///
/// The selected rules version supplies all three payload types. Use its
/// generated context alias for the board and any child widgets.
class GameContentContext<TObs, TAction, TConfig> {
  const GameContentContext({
    required this.config,
    required this.frame,
    required this.transition,
    required this.gameStatus,
    required this.outcomes,
    required this.actionPending,
    this.readOnly = false,
    required this._onAction,
    required this.onInvalidAction,
    required this.playersContext,
    this.isReplay = false,
  });

  final Future<ActionSubmitResult> Function(TAction) _onAction;

  /// The game's parsed config ([GameRules.parseConfig] of `games.config`),
  /// immutable for the whole game.
  final TConfig config;

  /// The current observation snapshot: parsed observation, version, pending
  /// players and timing. Rebuilt on every observation event.
  final GameFrame<TObs> frame;

  /// The step from the frame the player last saw to [frame], or null when there
  /// is none to animate.
  ///
  /// Animate when this is non-null; render statically when it is null, which is
  /// a cold load, a rejoin, or the opening frame. Read what happened from
  /// [GameTransition.to]'s observation rather than diffing the two frames: the
  /// cues are embedded there by `computeObservation`, and a diff cannot recover
  /// causality.
  final GameTransition<TObs>? transition;

  /// Current lifecycle status of the game.
  final GameStatus gameStatus;

  /// Per-participant outcomes. Empty while the game is active; populated once
  /// it finishes.
  final List<Outcome> outcomes;

  /// True while a submitted action awaits its confirming observation. Disable
  /// input on this to prevent double-submission.
  final bool actionPending;

  /// True when the live session is available for inspection only, such as
  /// an online game opened from the offline cache. No submission is implied.
  final bool readOnly;

  /// Submits a typed action through the selected version’s codec.
  /// Rejects input locally when [canAct] is false. The game decides legality.
  ///
  /// The returned future resolves with how the submit ended (see
  /// [ActionSubmitResult] for what each value guarantees about the frame
  /// stream); it never throws, and infra has already surfaced any error to
  /// the player before it resolves. Games that render purely from server
  /// frames may ignore the result; fire-and-forget remains the simplest
  /// correct usage.
  Future<ActionSubmitResult> onAction(TAction action) =>
      canAct ? _onAction(action) : Future.value(ActionSubmitResult.rejected);

  /// Call when the engine rejects a move client-side. Infra owns the haptic.
  final VoidCallback onInvalidAction;

  /// Resolved player identities, keyed by seat index.
  final PlayersContext playersContext;

  /// True when the frame is being shown in replay (a finished game stepped
  /// through frame by frame), false during live play.
  ///
  /// During replay [onAction] is inert and [canAct] is false. When [mySeat]
  /// is a [Viewer] the current user did not play in the game (a public replay
  /// opened by a non-participant), which only happens in replay.
  final bool isReplay;

  /// The current user's place in the game: [Seated] at an index, or a [Viewer]
  /// (no seat, only when replaying a public game they did not play in).
  MySeat get mySeat => playersContext.mySeat;

  /// Whether the viewer may submit now. Check move legality separately.
  bool get canAct {
    final seat = mySeat.indexOrNull;
    return seat != null &&
        !isReplay &&
        gameStatus == GameStatus.active &&
        !readOnly &&
        !actionPending &&
        (frame.canReact || frame.pendingPlayers.contains(seat));
  }

  /// Timing metadata for the current turn (mirrors [GameFrame.timing]).
  TimingContext get timing => frame.timing;
}

/// The chosen game settings, passed to [GameRules.ratingPool].
///
/// Field-for-field twin of the TS `RatingPoolArgs` interface, with the same
/// names and types, so the Dart and TS `ratingPool` implementations read
/// identically and stay trivially diffable.
typedef RatingPoolArgs<TConfig> = ({
  GameAccess access,
  int? turnSeconds,
  int? budgetSeconds,
  int? incrementSeconds,
  int minPlayers,
  int maxPlayers,
  TConfig config,
});

/// The seats one config may be played with, returned by
/// [GameRules.playerLimits].
///
/// Mirrors the TS `PlayerLimits` field for field. A fixed-size game returns the
/// same number twice.
class PlayerLimits {
  const PlayerLimits({required this.minPlayers, required this.maxPlayers});

  /// Fewest seats this config can be played with.
  final int minPlayers;

  /// Most seats this config can be played with.
  final int maxPlayers;

  @override
  bool operator ==(Object other) =>
      other is PlayerLimits &&
      other.minPlayers == minPlayers &&
      other.maxPlayers == maxPlayers;

  @override
  int get hashCode => Object.hash(minPlayers, maxPlayers);

  @override
  String toString() => 'PlayerLimits($minPlayers-$maxPlayers)';
}

/// A candidate bot seating, passed to [GameRules.botSeatable].
///
/// Field-for-field twin of the TS `BotSeatableArgs` interface. `gameConfig`
/// is the game's creation config; `botConfig` is the bot's declared
/// capabilities (`bots.config`): game-owned but unversioned, so it stays an
/// opaque map.
typedef BotSeatableArgs<TConfig> = ({
  TConfig gameConfig,
  Map<String, dynamic> botConfig,
});

/// The client-side surface of one `schemaVersion` of the game: the Dart
/// twin of the same-named TS `GameRules` unit.
///
/// A version unit is self-contained: it parses and renders exactly one
/// generation of payload shapes, so nothing in it ever branches on version.
/// When rules or shapes change incompatibly, ship a new subclass under the
/// next key in [GameModule.versions] (reusing unchanged widgets/logic by
/// import) instead of branching inside this one. Games created under an old
/// version keep loading through their own unit until they drain.
///
/// The TS unit owns the authoritative hooks (`initialState`, `applyAction`,
/// `applyLifecycle`, `computeObservation`) plus the Zod `schemas`; this side
/// owns the client half, member for member:
///
/// - the generated payload parsing and serialization ([parseConfig] /
///   [parseObservation] / [parseAction] / [serializeAction]), emitted from
///   the TS schemas;
/// - [isValidAction]: the legality half of the TS `applyAction`, transcribed;
/// - [previewAction]: the game's own optimistic projection of `applyAction`
///   (a standardized contract; infra never calls it);
/// - rendering ([buildContent]);
/// - [playerLimits]: the versioned twin of the seat authority;
/// - display-only twins of the two predicates ([ratingPool] / [botSeatable]).
///
/// Keep the twins in sync with the TS unit for the same version; the server
/// recomputes everything authoritative, so drift only degrades UX, never
/// stored data.
///
/// The type parameters are this version's payload types. Infra holds units
/// erased (`Map<int, GameRules>` on the module) and calls through the erased
/// type; your own code (widgets, bots) works against the concrete subclass.
///
/// `eigen_codegen:generate_payloads` emits a typed abstract base class that
/// implements the four JSON methods below. Game implementations extend that
/// generated base and only supply game behavior.
abstract class GameRules<TObs, TAction, TConfig> {
  const GameRules();

  /// Parses the raw `games.config` JSON into this version's config type.
  ///
  /// Called once per game by infra (the parsed value is cached and handed to
  /// [buildContent] via [GameContentContext.config]).
  TConfig parseConfig(Map<String, dynamic> json);

  /// Parses a raw observation JSON map into this version's observation type.
  ///
  /// Called once per network event, never on frame rebuild.
  TObs parseObservation(Map<String, dynamic> json);

  /// Parses a raw action JSON map into this version's action type: the input
  /// mirror of [serializeAction] (the TS twin's `schemas.action` covers both
  /// directions). Infra uses it to re-type a logged action (e.g. for replay
  /// cues).
  TAction parseAction(Map<String, dynamic> json);

  /// Serialises a typed action into the JSON map submitted to the server.
  ///
  /// Infra holds rules units erased and cannot call a concrete `toJson`, so
  /// the unit owns this serialization step. The returned map is the action
  /// `data` the TS `applyAction` hook consumes, identical whether the move
  /// came from a human tap, a local bot, or a server bot, because every
  /// producer routes through this one seam.
  Map<String, dynamic> serializeAction(TAction action);

  /// Validates local legality of an action for client-side UX feedback.
  ///
  /// The authoritative check runs server-side in the TS `applyAction` hook;
  /// this is for disabling illegal taps and similar: essentially the
  /// legality half of that hook, transcribed. The parameter names
  /// deliberately match the TS `ApplyActionArgs` fields (`pending`, `data`,
  /// `playerIndex`, `config`) so the two read side by side. All parameters
  /// are passed to every game so the contract stays uniform across turn
  /// styles; simple games can ignore whatever they don't need.
  ///
  /// - [obs]: the current typed game payload (board, hand, fog, ...).
  /// - [pending]: visible required seats. Check [GameContentContext.canAct]
  ///   first. An eligible player outside this list is reacting optionally.
  /// - [data]: the candidate action payload.
  /// - [playerIndex]: the 0-based index of the player attempting [data].
  ///   For games where piece ownership matters (Chess, only your color),
  ///   this identifies the actor; sequential games that don't care can
  ///   ignore it.
  /// - [config]: this game's parsed config.
  bool isValidAction({
    required TObs obs,
    required List<int> pending,
    required TAction data,
    required int playerIndex,
    required TConfig config,
  });

  /// Optional display-only prediction of the actor's next observation.
  /// The default waits for the authoritative frame. Override only when the
  /// result is predictable from visible information. Shared fixtures check
  /// non-null predictions against the server projection.
  TObs? previewAction({
    required TObs obs,
    required List<int> pending,
    required TAction data,
    required int playerIndex,
    required TConfig config,
  }) => null;

  /// Parse a frame inside its version, preserving the observation type even
  /// when the shell looks up rules through the heterogeneous registry.
  @nonVirtual
  GameFrame<TObs> decodeFrame(
    Frame frame,
    ServerClock clock, {
    bool replay = false,
  }) => GameFrame<TObs>(
    observation: parseObservation(frame.data as Map<String, dynamic>),
    pendingPlayers: frame.pendingPlayers,
    canReact: frame.canReact,
    version: frame.version,
    timing: replay
        ? TimingContext(clock: clock)
        : TimingContext(
            clock: clock,
            playerTimes: frame.playerTimes,
            turnStartedAt: frame.turnStartedAt,
            deadline: frame.deadline,
          ),
  );

  /// Bridge the shell's version-independent inputs to [buildContent].
  /// The current and previous frames must have been decoded by this unit.
  @nonVirtual
  Widget render({
    required TConfig config,
    required GameFrame<TObs> frame,
    required GameFrame<TObs>? previous,
    required GameStatus gameStatus,
    required List<Outcome> outcomes,
    required PlayersContext playersContext,
    required bool actionPending,
    bool readOnly = false,
    required Future<ActionSubmitResult> Function(Map<String, dynamic>) submit,
    required VoidCallback onInvalidAction,
    bool isReplay = false,
  }) => buildContent(
    GameContentContext<TObs, TAction, TConfig>(
      config: config,
      frame: frame,
      transition: previous != null && previous.version + 1 == frame.version
          ? GameTransition<TObs>(from: previous, to: frame)
          : null,
      gameStatus: gameStatus,
      outcomes: outcomes,
      playersContext: playersContext,
      actionPending: actionPending,
      readOnly: readOnly,
      onAction: (action) => submit(serializeAction(action)),
      onInvalidAction: onInvalidAction,
      isReplay: isReplay,
    ),
  );

  /// Build the live and replay screen using the version's typed context.
  /// Wrap the board in `MatchScaffold` for the standard controls or use
  /// `MatchControls.of(context)` inside a widget for a custom layout.
  Widget buildContent(GameContentContext<TObs, TAction, TConfig> context);

  /// The seats a game with this config may be played with: the twin of the TS
  /// `GameRules.playerLimits`, which is the **authority**.
  ///
  /// Unlike the two predicates below this is not display-only. The create dialog
  /// sizes its player control from this, and creation sends the chosen range as an
  /// assertion; the server refuses a range reaching outside what its rules can
  /// seat, so a twin that reports a wider range than the server's produces a
  /// failed create rather than a wrong pixel. Narrowing is allowed.
  PlayerLimits playerLimits(TConfig config);

  /// Timing bands in display order, keyed by their labels. The first is
  /// selected by default. Match the Worker’s bounds for this config.
  Map<String, TimingModeConfig> timingOptions(TConfig config);

  /// The rating pool a game with these settings would fall into, or `null` if
  /// it is unrated (casual). Drives the create dialog: the Rated toggle is
  /// shown only when this returns non-null. **Display only**; the server
  /// recomputes the authoritative pool (the TS `GameRules.ratingPool` twin) at
  /// creation and a guest is always forced unrated, so a wrong value here only
  /// affects the UI, never the stored rating.
  String? ratingPool(RatingPoolArgs<TConfig> args);

  /// Whether a bot whose declared capabilities are `botConfig`
  /// can play a game with `gameConfig`. Used to filter the bot
  /// pickers locally (no network call). **UX only**; the server enforces the
  /// same rule (the TS `GameRules.botSeatable` twin) before seating.
  bool botSeatable(BotSeatableArgs<TConfig> args);

  /// This version's offline half, or null when the version cannot be played
  /// locally.
  ///
  /// Null is the honest default: offline play needs the four authoritative TS
  /// hooks transcribed into Dart, and a game that has not done that work simply
  /// shows no local bots in the solo picker (architecture decision 0012). A
  /// version unit that ships local play overrides this with its generated
  /// `<Game>V<N>LocalRulesBase` subclass, which supplies the seven payload
  /// codecs so the unit itself only states game behavior.
  ///
  /// The state type is erased here because [GameRules] never sees raw state:
  /// the local kernel owns it, and every value crossing back into this unit is
  /// re-typed by the unit itself.
  LocalGameRules<Object?, TObs, TAction, TConfig>? get local => null;
}

/// One screen of game-owned instruction. The shell provides scrolling and
/// navigation. Call `complete` after a successful exercise on a gated page.
class TutorialPage {
  const TutorialPage(this.builder, {this.requiresCompletion = false});

  final Widget Function(BuildContext context, VoidCallback complete) builder;
  final bool requiresCompletion;
}

/// Contract every game implementor provides.
///
/// **Extend** (don't implement) this in the game package's `game_module.dart`
/// (e.g. `games/tic_tac_toe/lib/game_module.dart`), the single file to
/// edit when swapping games, and extending inherits the default
/// [playersForConfig]. Register the implementation via
/// `currentGameModuleProvider.overrideWithValue(...)` in the app's `main.dart`.
///
/// The module is a thin container: the same-named twin of the TS
/// `GameModule`: the version registry ([versions], one [GameRules] unit per
/// `schemaVersion`) plus the creation/about UI, which is version-independent
/// because creation always targets [latestSchemaVersion]. All version
/// dispatch is owned by infra, and game code never branches on version.
abstract class GameModule {
  const GameModule();

  /// The [GameRules] units keyed by `schemaVersion`: exactly the versions
  /// this build ships, mirroring the keys of the TS `GameModule.versions`.
  ///
  /// Versions form a contiguous prefix beginning at 1. Loading a retained game
  /// requires keeping its rules entry, while new games use the highest key
  /// ([latestSchemaVersion]). A brand-new game starts at `{1: ...}`.
  ///
  /// Bump when shipping a breaking rules/schema change and never change or
  /// remove an older entry while a retained game can still reference it.
  Map<int, GameRules> get versions;

  /// The highest key of [versions]: the newest rules this build ships, and the
  /// version new games are created at.
  ///
  /// The server creates only at its highest version, so a create from a build
  /// behind the server is refused with `clientUpdateRequired`. Joining an older
  /// game is normal because this value describes the retained prefix too.
  int get latestSchemaVersion {
    final shipped = versions.keys.toList()..sort();
    if (shipped.isEmpty) {
      throw StateError('GameModule.versions must contain schema version 1');
    }
    for (var index = 0; index < shipped.length; index += 1) {
      final expected = index + 1;
      if (shipped[index] != expected) {
        throw StateError(
          'GameModule.versions must be contiguous from 1; '
          'expected $expected, found ${shipped[index]}',
        );
      }
    }
    return shipped.length;
  }

  /// The rules unit new games use ([versions] at [latestSchemaVersion]).
  GameRules get latestRules => versions[latestSchemaVersion]!;

  /// Whether this build can load a game created at [version]. Retained versions
  /// are exactly the positive integer prefix through [latestSchemaVersion].
  bool supportsSchema(int version) =>
      version > 0 && version <= latestSchemaVersion;

  /// Initial wire config for the creation dialog.
  Map<String, dynamic> get defaultConfig => const {};

  /// Resolve the latest version's timing choices for the current settings.
  Map<String, TimingModeConfig> timingForConfig(Map<String, dynamic> config) {
    final rules = latestRules;
    return rules.timingOptions(rules.parseConfig(config));
  }

  /// Returns the `(minPlayers, maxPlayers)` pair for the given game config.
  ///
  /// This is the twin of the server's `playerLimits`, which is the authority:
  /// creation sends this range as an assertion and the server refuses one
  /// reaching outside what its rules can seat. Narrowing is allowed, so this may
  /// return a tighter range than the rules permit, but a wider one is a create
  /// that fails rather than a bigger game.
  ///
  /// The default delegates to [latestRules] — creation always targets that
  /// version, and the versioned unit is where the twin actually lives — so most
  /// modules never override this. Override to narrow the range the create dialog
  /// offers, not to widen it.
  (int min, int max) playersForConfig(Map<String, dynamic> config) {
    final rules = latestRules;
    final limits = rules.playerLimits(rules.parseConfig(config));
    return (limits.minPlayers, limits.maxPlayers);
  }

  /// Optional widget for game-specific creation config (board size, variants…).
  ///
  /// Override to expose game-specific options. Pass the full config to
  /// [onChanged] so the dialog can refresh seat counts and timing options.
  Widget? buildCreationConfig({
    required ValueChanged<Map<String, dynamic>> onChanged,
  }) => null;

  /// Optional account settings content. The shell supplies the section,
  /// card and scrolling. Reuse this widget for in-game shortcuts.
  WidgetBuilder? get settingsBuilder => null;

  /// Optional introduction, available before sign-in and from How to Play.
  /// Use local examples that work without a session or a network connection.
  List<TutorialPage> get tutorialPages => const [];

  /// Game-supplied rules / how-to-play content for the About page.
  ///
  /// Return plain, non-scrolling content (e.g. a [Column] of sections); the
  /// About page provides the scroll container, padding and app-level chrome.
  /// Free to be interactive (animated board examples) and to read [Theme.of].
  Widget buildRules(BuildContext context);
}

/// Thrown when a game's `games.schema_version` has no entry in
/// [GameModule.versions]. It was created by a newer app version and can't be
/// loaded until the user updates.
class UnsupportedGameSchemaException implements Exception {
  const UnsupportedGameSchemaException({
    required this.gameSchema,
    required this.supportedSchema,
  });

  /// The game's `schemaVersion` (from the server).
  final int gameSchema;

  /// The latest schema this build supports ([GameModule.latestSchemaVersion]).
  final int supportedSchema;

  @override
  String toString() =>
      'UnsupportedGameSchemaException: no rules for game schema $gameSchema '
      '(latest supported: $supportedSchema). The app must be updated.';
}
