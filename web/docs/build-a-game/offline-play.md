---

sidebar_position: 8
title: Offline play
description: Ship a Dart twin of your four authoritative hooks and a device can play your game against on-device bots with no network, then sync it in as an ordinary game.
---

# Offline play

A **local game** is private, unrated, untimed, one human seat plus bots only,
played entirely on the device with no network. It is created with a
client-generated id and synchronized to the server lazily, in the background,
as an ordinary game whose `origin` is `local` rather than `online`. Once
imported it behaves exactly like any other game: it shows up in history, it
replays, and it can never be rated.

On the device it is stored in the same tables as every other game (architecture
decision 0013), plus its log and its human's frames, which is why the lists,
history and replay show it beside online games with nothing merging the two.

This is opt-in, per `schemaVersion`. A version that ships no Dart local unit
simply offers no on-device bots for that version; nothing else about the game
changes. There is nothing to write on the TypeScript side — those hooks are
already authoritative, and import runs them unchanged. Import ignores online
decision timers. A response window needs an explicit way to close on-device,
such as a pass action.

## Opt in: the local unit

Return a `LocalGameRules` implementation from your version unit's
`GameRules.local` getter, which is `null` by default:

```dart
class RpsRulesV1 extends RpsV1RulesBase {
  const RpsRulesV1();

  // ...isValidAction, previewAction, buildContent, ratingPool, botSeatable...

  @override
  LocalGameRules<Object?, RpsV1Observation, RpsV1Action, RpsV1Config>? get local =>
      const RpsLocalRulesV1();
}
```

`eigen_codegen` emits `RpsV1LocalRulesBase` alongside `RpsV1RulesBase`, from
the same contract. It already implements the seven payload codecs the local
kernel needs (`parseState`/`serializeState`, plus the config/action/observation
pair the wire base also has), so your subclass supplies only game behavior:
the same four hooks that are authoritative in TypeScript, transcribed
parameter for parameter, plus `botActions`. The [RPS local rules](https://github.com/eigeninteractive/eigen-platform/blob/main/flutter/example/lib/src/v1/local_rules.dart)
show a complete implementation. For example, this is the decision sequence
for a round.

```dart
// Start a round.
return Envelope(state: initial, next: const Decision.collect([0, 1]));

// After one player commits.
return Envelope(state: updated, next: Decision.continueWith([other]));

// At the end of the match.
return Envelope.finished(state: finalState, outcome: results);
```

Use `Decision.turn(seat)` for sequential moves and `Decision.open(seats)`
for open claims. Local games have no timeouts. If silence would stall a
reaction window, give every player an explicit act-or-pass choice in both
implementations. Local bot brains may decline an optional action by returning
`null`. Avoid a bot that immediately claims every new board.

`botActions` is keyed by the bot registry's `username`, exactly like the
TypeScript map on the same version unit. A username present in **both** maps
is one bot playable in a server game and in a local one; a username present
only here is a `local`-type registry row that can never be seated online. See
[Bots](./bots.md).

## Determinism: the same seed draws the same values

Import replays the device's actions through the TypeScript rules at the exact
version they committed as, so every random draw a hook makes on the device
must be the value the TypeScript rules would have drawn for the same seed. A
draw that is merely close is a draw that desynchronizes the very next one.

`EigenRng` is a bit-exact port of the kernel's stream, including its 32-bit
arithmetic on the web, where Dart's `int` is a JavaScript number.
`EigenRng.forTransition(seed, version)` matches the server's per-transition
stream and `EigenRng.forBot(seed, seat, version)` matches its per-seat bot
stream, so a Dart `rps-random` brain that draws once from `args.rng.next()`
gets the exact float the TypeScript `rps-random` would have — and therefore
the same index into the same three-move list, the same move.

This is proven by fixtures, not by inspection: the `rng` fixture kind records
raw draws off the real TypeScript kernel, and the Dart runner checks
`EigenRng` against them with exact equality. See
[Testing](./testing.md#the-four-kinds-for-offline-play).

## Which bots can play locally

A bot is seatable in a local game only when its registry row is type `local`
or `engine` **and** the version's local unit declares a `botActions` entry for
its username. An `external` bot can never be seated locally: there is no
webhook to call with the device offline, and the create-local route rejects
one with `notLocalBot`.

- **`engine`**: the same identity the server can also dispatch; a local game
  runs the Dart transcription of its brain instead of the TypeScript one.
- **`local`**: an identity-only registry row with no server-side brain at
  all — a bot that only ever plays on-device.

The solo picker filters to exactly this set, with no network call: whatever
username the local unit's `botActions` names, for a bot whose type is not
`external`. See [Bots](./bots.md) and [How bots work](../how-it-works/bots.md).

Commercial tiers do not narrow this set. A local game is outside commerce
entirely, so a `bot.use` tier is never checked here and an offline game
consumes no allowance. A brain that ships in the client bundle runs with no
network, so there is nothing for the server to refuse, which is also why a bot
listed here should stay in `standard`. See
[Offline play is not priced](./monetization.md#offline-play-is-not-priced).

## Sync: nothing to implement

Sync is engine-owned; there is no implementor hook for it. It is the upload
half of the device's one sync pass, which runs on app start, on resume, on
reconnecting, on pull-to-refresh, when a push arrives, and when a local game
finishes. The device registers the game once and then appends batches of its
transition log against the game's current version. The server does not trust the
device's moves: it replays each one through the same TypeScript rules a live
move takes, and a batch stops at the first rejection.

A rejection means the Dart local unit and the TypeScript unit disagreed about
the same transition. That is a twin bug, not a network failure: the record is
marked `diverged`, local play on it stops, and the player is shown the
server's copy rather than having it resolved silently in either direction.
Keeping the [twin fixtures](./testing.md) rich, especially the `transcript`
kind, is what catches this before a player does.

A refusal for a stale version is not by itself a disagreement. If the response
to an append is lost, the server ends up holding your own moves at a version
your device does not expect it to be at — which looks exactly like another
device having played different moves. The client settles it by comparing the
state the server holds at its own version with the state it committed there,
and only a difference in that state is a divergence. Nothing about this is
yours to implement; it matters because it is why a flaky connection does not
cost a player their game.

## Running a brain: what has to be sendable

A brain has unbounded cost, so the engine never runs one inline. On native it
runs in a short-lived isolate; on the web, where Flutter has no isolates, it
runs on the main thread. Both constraints follow from that:

- **Everything crossing into the brain must be sendable**: a `const` rules
  unit and plain JSON-like values. A brain that closes over a provider, a
  widget, or any other live object cannot be copied to an isolate and fails on
  native.
- **A brain that thinks for a while must yield cooperatively on the web**,
  since nothing else preempts it there. `LocalBotAction`'s `FutureOr` return
  exists for exactly this: an `async` brain that `await`s between plies gives
  the frame back between them. Something as fast as `rps-random` can simply
  return synchronously.

While a brain runs, the human's controls are already disabled through the
existing `actionPending` state; a game needs no "thinking" affordance of its
own.

## Playing on a second device

A local game is on one device until it synchronizes, and afterwards it is on
any of its owner's. Opening one from another of their devices brings it there:
the app reads the record the server kept, re-derives every seat's frame through
its own copy of your rules, and plays on from the version the first device
reached. Nothing is implemented for this either.

It is declined, and the game stays readable rather than playable, when the
second device cannot actually run it: an older build with no local unit for the
game's version, or one that ships no brain for a bot on its roster. That second
case is the realistic one, because a bot added in a later release is a bot an
older install has never heard of.

Two devices playing the same game at once is resolved the way any divergence
is. Each device appends against the version it believes the server is at, so
the second one to append is refused, keeps only what the server accepted, and
is marked `diverged`. Opening that game again pulls the server's record in its
place, so the game carries on from what the server holds rather than becoming
one the player can never reopen.

## What is not supported

A local game is deliberately narrow: one human, only bots, untimed, and never
rated. There is no local multiplayer, no local timer, and no way to make a
local game public — all of those need a network, so play them online instead.
