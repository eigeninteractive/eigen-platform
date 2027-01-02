---

sidebar_position: 5
title: Rendering the game
description: buildContent and everything it receives, the frame model that makes animation sound, and how to hide latency without lying, plus the server-side cues that feed it.
---

# Rendering the game

Return the match screen from `buildContent`. The shell owns navigation, the
lobby, synchronization and confirmations. Your widget gets the safe area
in live play and replay. It owns scrolling, gestures and the result display.

For the standard layout, wrap the board in `MatchScaffold`. It supplies Back,
the live clock, a match menu and the appropriate replay controls.

```dart
@override
Widget buildContent(RpsV1Context context) =>
    MatchScaffold(child: RpsBoard(context: context, rules: this));
```

Pass the rules to the board if it needs to check move legality.

## Custom match layout

For a custom screen, omit `MatchScaffold`. Place `MatchBackButton`,
`MatchMenuButton` and `ReplayControls` where they fit. The menu includes
How to play, gameplay settings and available actions. The timeline hides
itself outside replay.

Inside a widget's `build`, read `MatchControls.of(context)` with the Flutter
`BuildContext`. Place its optional `clock` or [build your own](./timing.md#rendering-a-clock).
Use `onWatchReplay` for the finished game's replay button. For a fully custom
toolbar, use the nullable callbacks and `replay` position directly. An absent
callback means the action is unavailable. For example, a custom forfeit
button still gets Eigen's confirmation and submission checks.

```dart
final controls = MatchControls.of(context);
return TextButton(
  onPressed: controls.onForfeit,
  child: const Text('Forfeit…'),
);
```

## `GameContentContext`

Use the generated context for your version. For example, `RpsV1Context`
gives the board an `RpsV1Config`, an `RpsV1Observation` on each frame and
an `onAction` method accepting `RpsV1Action`. The same types apply in
live play, offline play and replay.

| Member                   | Meaning                                                                                                                                |
| ------------------------ | -------------------------------------------------------------------------------------------------------------------------------------- |
| `config`                 | The parsed config, immutable for the whole game.                                                                                       |
| `frame`                  | The per-event snapshot: `observation`, `pendingPlayers`, `canReact`, `version`, `timing`.                                              |
| `transition`             | The step into `frame` (`from`, `to`), or **null when there is nothing to animate**.                                                    |
| `gameStatus`, `outcomes` | Lifecycle status; per-seat results (empty until finished).                                                                             |
| `canAct`                 | This player is eligible and input is enabled. Check move legality separately.                                                          |
| `actionPending`          | An action or resignation is in flight.                                                                                                 |
| `readOnly`               | The session is for viewing only, for example during replay or while disconnected from a live match.                                    |
| `onAction(action)`       | Submits a move; returns `Future<ActionSubmitResult>`. Never throws, because the engine has already surfaced any error.                 |
| `onInvalidAction()`      | Call when `isValidAction` rejects a tap. **The engine owns the haptic**, so never import `flutter/services.dart` to pick one yourself. |
| `playersContext`         | Resolved identities, keyed by seat; `mySeat` delegates to it.                                                                          |
| `isReplay`               | True when stepping a finished game frame by frame.                                                                                     |

Identity is resolved **before** the screen renders, so `playersContext[seat]` is
non-nullable: no loading states, no null checks. A participant whose account was
deleted arrives as a synthetic identity with `isDeleted` set; guard on that flag,
never on the synthetic id.

During replay `gameStatus` is `finished` for every frame and `outcomes` is
populated only on the final one, so a win banner appears at the end rather than
part-way through. A game never _needs_ `isReplay` to stay correct, since the
frame is a real observation and `onAction` is inert. It exists for replay-only
presentation.

Use `outcomes` to show game-specific results. The shell handles navigation.
Opening a game on the web updates its URL, so refreshing reopens that match.
Back leaves play without resigning. A direct link with no previous screen
returns to Home.

## Learn to play

Override `GameModule.tutorialPages` to offer a full-screen introduction.
The default empty list leaves the normal launch flow unchanged. Supply
non-scrolling Flutter widgets. The shell handles scrolling, Back, Next,
Finish and Skip. Pages can run before sign-in, so keep examples local.

```dart
@override
List<TutorialPage> get tutorialPages => [
  TutorialPage((context, _) => const Text('Connect two islands to win.')),
  TutorialPage(
    (context, complete) => FilledButton(
      onPressed: complete,
      child: const Text('Place your first bridge'),
    ),
    requiresCompletion: true,
  ),
];
```

For a real exercise, call `complete()` when the player succeeds. This enables
Next or Finish. Skip always works. Finishing or skipping dismisses automatic
onboarding on this device or browser. Opening an invite or a game takes
priority. Players can restart from empty Home or About alongside the rules.

## Player preferences

Put personal display choices on the TypeScript module alongside `versions`.
Use independent booleans, numbers, strings or string enums with constant defaults.

```ts
export default {
	preferences: z.object({ showHint: z.boolean().default(true) }),
	versions: { 1: rulesV1 },
} satisfies GameModule;
```

Regenerate the contract and Dart payloads. In your Flutter module, supply the
same controls for **Settings → Gameplay** and the match menu. Omit the
override to hide both entries.

```dart
@override
WidgetBuilder get settingsBuilder => (context) => RpsPreferences.store.build(
  (context, prefs, save) => SwitchListTile(
    title: const Text('Show the opening hint'),
    value: prefs.showHint,
    onChanged: save == null
        ? null
        : (enabled) => save(prefs.copyWith(showHint: enabled)),
  ),
);
```

Use the same `RpsPreferences.store.build` on the board or in replay. It
renders defaults until the account cache is ready, then supplies the saved
values and enables editing. Changes work offline and sync on reconnect.
Each field keeps the last value accepted by the Worker. Other devices pick
it up on account refresh. Missing or invalid fields fall back independently.

Preferences belong to one account in this app, including a guest account.
A new guest on another device has a different account. Theme and notification
settings remain separate. Use [game config](./creation-ui.md) for anything
that changes the match. Never send hidden information to implement a display
preference.

## The frame model

Animation is the presentation of **frame transitions**, and three guarantees make
that sound:

1. **You see every frame, in order.** Every move (yours, an opponent's, a bot's,
   a timeout resolution) arrives as its own frame, so "animate the change
   between the previous frame and this one" holds for _all_ transitions. The one
   exception is a cold load, where the stream starts at the latest frame with no
   predecessor.
2. **The observation tells you what happened, so do not diff frames.** Diffing
   cannot recover causality: a hidden move leaves no visible footprint, two
   different causes can leave the same one, and a composite resolution collapses
   into a single diff.
3. **Animate only when `transition` is non-null.** It is the step into the
   current frame, and it is null exactly when animating would be wrong: a cold
   load, a stale rejoin, or the opening frame, where the cue is history rather
   than an event. Show it statically then. You do not have to track the last
   rendered version yourself; the engine already knows whether the player saw the
   predecessor.

```dart
if (ctx.transition case final step?) {
  // The player watched this happen: animate from step.from to step.to.
} else {
  // Nothing to animate from. Render ctx.frame as the current position.
}
```

**Correctness never depends on animating.** The newest frame is always
sufficient on its own, so skipping intermediate frames is never wrong, only less
pretty. That matters in practice: a bot can commit faster than a 600ms deal
animation, the turn clock does not stop while a card is in flight, and a slow
device falls behind. Treat your animations as interruptible and jump to the end
state when a newer frame lands.

### Several beats in one frame

One version can hold more than one visual event: a round resolving may reveal
both commits, score them, and deal again. The frame is the atomic unit of
_truth_, but it is the **script** for several animation steps, so embed an
ordered `events` list in the observation and sequence it locally.

The rule that keeps this honest: **the list is presentation order, never a second
source of state.** The position after the last beat must equal what the rest of
the observation already says, so a client that skips the animation entirely is
still correct.

### The server side of a cue

Because diffing cannot recover causality, `computeObservation` receives a
**`cause`**: the action that produced the state being projected
(`{ kind: "game", data, playerIndex }`, a lifecycle event, or `null` for the
opening frame).

Embed whatever cues a seat is _permitted_ to see into that seat's `data`: a
`lastMove` field, an `events` list, RPS's `lastRound` reveal. Because the
embedding happens inside the projection, **visibility stays game-controlled**,
and replay frames carry the same cues, so one animation pipeline serves live play
and replay.

## Optimistic preview

A turn-based round trip is usually well under a second, so latency hiding is
**game-owned**: the transport never predicts game state, it only reports how a
submit resolved. Two layers, and most games want only the first.

### Feedback that does not depend on the outcome

Needs no bookkeeping at all. Lift the piece on tap, slide it, play the sound,
show the throw you chose, all in local widget state, resolved when the server
frame lands. `actionPending` already marks the in-flight window.

This is what RPS does, because it is all RPS _can_ do:

```dart
setState(() => _submitting = move);
final result = await ctx.onAction(action);
if (!mounted) return;
// A concurrent answer can land first. Clear the guess on any new frame,
// and on failure even if no frame arrives.
if (result != ActionSubmitResult.committed) {
  setState(() => _submitting = null);
}
```

### Predicting the resulting position

Pairs the Dart twin's `previewAction` with the `ActionSubmitResult` that
`onAction` returns. Compute the predicted observation locally, render it while
the request is in flight, and let the result tell you what the stream will do:

| Result        | What it guarantees                                                          | What to do                                                         |
| ------------- | --------------------------------------------------------------------------- | ------------------------------------------------------------------ |
| `committed`   | The move committed. Other responses can arrive before its frame.            | Reconcile with each frame. Use `context.canAct` to enable input.   |
| `rejected`    | The move did not commit and **no frame is coming**.                         | Revert. The engine has already surfaced the error.                 |
| `unconfirmed` | The request failed in transit; the server may or may not have committed it. | Revert. Reconcile with the refreshed session or next socket frame. |

Predict only the actor's own moves; opponents' moves always arrive as server
frames. And `previewAction` returning null is always correct: see
[Hidden information](./hidden-information.md#when-you-cannot-predict-say-so) for
why RPS returns null unconditionally.

## Rendering seats

Route every avatar through `PlayerAvatar` rather than building one yourself.
Avatar URLs may be relative to the API host, and that resolution lives in one
place; the widget also carries the bot badge and the deleted-account fallback.

```dart
PlayerAvatar(
  avatarUrl: player.info.avatarUrl,
  isBot: player.type == SeatTypeEnum.bot,
  showBorder: isMe,
)
```

Show identity uniformly for humans and bots, and do not branch on player type to
decide whether to render a name. Use the seat's `type` only where the game's own
rules must distinguish a bot seat. Per-game roles (host, team, dealer) are not an
engine concept at all: they live in your observation JSON.

## Testing the screen

For a single position, import `package:eigen_flutter/testing/game_preview.dart`
and pass your typed rules, config, seat-specific frame and players to
`previewMatch`. It uses default preferences and rejects actions by default.
For a guided move, pass a typed `onAction` callback, check the action locally,
and rebuild with the next frame. Return `ActionSubmitResult.committed` for a
successful move. Give the board a height or aspect ratio inside the
scrollable tutorial. No request goes to the Worker.
See [the screenshot script](../ship-it/branding.md#store-assets-and-screenshots)
for a complete example. Keep tutorial interactions in your own widgets.

`buildContent` receives a plain value object, so testing it needs no server, no
socket and no auth, just a `GameContentContext` built by hand. The RPS example's
`test/board_test.dart` is the worked version; the harness is about thirty lines
and is the piece worth copying.

The one framework wiring a widget test needs is a `ProviderScope` carrying an
`AppConfig`, because shared widgets like `PlayerAvatar` resolve avatar URLs
against the configured API host.
