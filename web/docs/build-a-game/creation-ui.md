---

sidebar_position: 9
title: The creation UI
description: Declaring valid player counts, timing modes and game-specific options, and why the rated flag is an assertion the server checks rather than a preference it trusts.
---

# The creation UI

The shell builds the lobby and bot dialogs from the newest rules version.
The Worker validates each request against the same version.

## Creation hooks

Implement `playerLimits`, `timingOptions`, `ratingPool` and `botSeatable` as
functions in both languages. The Worker enforces the rules. Flutter answers
immediately while the player edits the setup, including offline. Only the
payloads, codecs and typed board context are generated.

For example, a two-player game can ignore the config on both platforms.

```ts
playerLimits: () => ({ minPlayers: 2, maxPlayers: 2 }),
```

```dart
@override
PlayerLimits playerLimits(ExampleGameV1Config config) =>
    const PlayerLimits(minPlayers: 2, maxPlayers: 2);
```

When variants change the seat count, use the config in the same functions.
Check the results with [shared fixtures](./testing.md).

## Config and seat counts

Set `GameModule.defaultConfig` to a valid starting config. Override
`buildCreationConfig` only if your game needs additional controls.
Pass the complete config to `onChanged` on each edit. The dialogs update
the player range and timing choices. A lobby may narrow the range returned
by `playerLimits`. The Worker rejects any wider range.

## Timing choices

`GameRules.timingOptions(config)` returns a map in display order. Keys are
labels and the first entry is the default. Match the Worker’s timing
bounds and choose labels and quick picks in Dart.

```dart
@override
Map<String, TimingModeConfig> timingOptions(RpsV1Config config) => const {
  'Per round': PerActionConfig(maxSeconds: 300, presets: [30, 60, 120]),
  'Time bank': BudgetConfig(maxBudgetSeconds: 600),
  'Untimed': UntimedConfig(),
};
```

Use separate labels for disjoint ranges such as Blitz and Daily.
Equal bounds display a fixed value. When a config change alters the range,
the picker keeps the selection within the new bounds. Each required seat can
spend its own bank during a simultaneous decision. See [Timing](./timing.md).

## `buildRules`

Non-scrolling how-to-play content for the About page. The page supplies the
scroll container, padding and chrome. It is free to be interactive (an animated
board example) and to read `Theme.of`.

## Two constraints from elsewhere

### Server-seated bots imply a timed game

If a game can seat a **server**-dispatched bot, its creation UI must require a
turn or budget clock. Bot dispatch is single-attempt, so the turn deadline
firing the server's alarm is the only thing that resolves a bot which never
moves. The engine enforces this at seating; declaring an untimed-only game
that also allows server bots just produces a rejection later.

This does not apply to a **local** game: "untimed" in the creation UI's solo
picker is what routes a bot game to the device instead of the server. Nothing
dispatches a local game's bots, so there is no deadline to need. See
[Offline play](./offline-play.md).

### Rated games

The client offers rated play to registered users when `ratingPool` returns a
pool. The Worker checks the requested value and rejects an ineligible rated
game with HTTP 422. Guest games are always casual.
