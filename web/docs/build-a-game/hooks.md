---

sidebar_position: 3
title: The hooks
description: What each TypeScript rule receives and how it affects the client.
---

# The hooks

The three state-changing hooks return an [envelope](../reference/envelope.md).
The other hooks project a view or answer a specific question.

## `initialState({ config, rng, playerCount }) → Envelope`

The starting position. Draw any setup randomness (shuffle, first player) from
`rng`. Return the opening decision, for example `{ state, next: turn(0) }`.

_On the client:_ the first frame of the game, projected through
`computeObservation` with `cause: null`. There is no predecessor, so a game
should render it as a static opening position rather than animating into it.

## `applyAction({ state, pending, data, playerIndex, config, rng }) → Envelope`

The engine checks seat eligibility, version and clock. `pending` lists required
actors. An eligible actor outside that list is responding optionally. Validate move _legality_ only;
if it fails, `throw new IllegalMoveError("…")` and the engine renders it as the
caller's error. Any _other_ throw is treated as a game bug (a server 500). Return
the updated state with a new decision, a continuation or the final outcome.

_On the client:_ the legality check you write here is transcribed into the Dart
`isValidAction`, which greys out the illegal tap before it is ever sent. The two
are compared by [twin fixtures](./testing.md). The acting seat also gets an
`ActionSubmitResult` telling it whether a confirming frame is coming; see
[Rendering](./rendering.md).

## `applyLifecycle({ state, pending, data, config, rng }) → Envelope` \{#applylifecycle}

Resolve an out-of-rules event. Unlike `applyAction` it can never be "illegal";
it always resolves. Switch on `data.type` to identify the trigger.

- On **timeout**, `pending` contains all outstanding seats. Use `data.expired`
  for the subset that ran out. An empty list closes an optional window.
  The [timing guide](./timing.md) shows how to keep other banks running.
- **`forfeit`**: a voluntary resign; the seat is in `data.playerIndex`.
- **`autoForfeit`**: the engine-driven variant (an account was deleted). Same
  shape as forfeit; you _may_ choose a gentler consequence (a draw rather than a
  loss) since the seat did not choose to quit.

_On the client:_ an ordinary frame, arriving unprompted. Nothing in the game
screen needs to know it came from a lifecycle event. Only a terminal
outcome sets `gameStatus` to `finished`.

## `computeObservation({ state, pending, playerIndex, cause, isReplay, … }) → ObservationSlice`

Project the state into **one seat's view**. This is where hidden information
lives, and it is the hook with the most leverage in the whole contract. Return
`{ data, pendingPlayers }`:

- `data` is exactly what this seat may see. Strip anything hidden (opponents'
  hands, face-down cards, un-revealed simultaneous commits).
- `pendingPlayers` may be _narrowed_ from the true set to avoid leaking
  information, for example hiding that an opponent has secretly moved, but it
  must stay truthful about the seat _itself_, and the engine enforces that.
- `playerIndex` is `null` for a public viewer (only ever with `isReplay: true`,
  a finished public game), where you can reveal everything.
- `cause` tells the seat _what just happened_; `isReplay` is true only for
  finished-game replay.

For a **perfect-information game**, use the shipped `passthroughObservation`
helper, where every seat sees the full state and the true pending set.

_On the client:_ this hook's return value is the only game data that exists.
`parseObservation` consumes it, `buildContent` draws it, and anything you did not
project simply is not on the device. Note that the shape may differ between live
play and replay; see [Payload types](./schemas.md#modelling-the-observation).

A continued collection can accept concurrent answers only when the submitter's
view is unchanged. See [Hidden information](./hidden-information.md).

## Creation settings

For each of the following four settings, supply a value if it stays fixed.
The generator copies it into Dart. Use the function signature shown below
when the answer depends on the inputs. See [Creation UI](./creation-ui.md).

### `playerLimits({ config }) → { minPlayers, maxPlayers }`

How many seats these rules can play with this config. A fixed-size game returns
the same number twice.

This is the authority, not a hint. `initialState` receives `playerCount` seats and
every hook addresses seats by index, so a game whose state is a fixed shape — a
pair of hands, a two-element score array — **must** bound it here. Creation
refuses a range reaching outside what you return, so a third seat in a two-player
game is a rejected create rather than a corrupt game.

Read `config` when the count is a creation choice: a game offering 4 or 6 players
puts the choice in config and returns `{ minPlayers: n, maxPlayers: n }` for the
chosen `n`, so joining flips the game to `ready` at exactly the right threshold.

_On the client:_ the Dart twin `GameModule.playersForConfig` sizes the create
dialog's player control. A caller may **narrow** the range for one lobby (opening
a 2-6 game as 3-6) and may omit it entirely, in which case the game gets exactly
what this returns. A wider range is a **422**, like a drifted `rated` assertion.

### `timingOptions({ config }) → readonly TimingOption[]`

Return the timing modes and bounds allowed for this configuration. The Worker
checks game creation against these options. Offer matching choices in the
[creation UI](./creation-ui.md). Individual [decisions](./timing.md) can
override the clock during play.

### `ratingPool({ access, turnSeconds, budgetSeconds, config, … }) → string | null`

Decide whether, and in which pool, a game with these settings is rated. Return
a pool name (`"standard"`, `"rapid"`, …) or `null` for unrated. The engine
computes `canBeRated = pool !== null && !guest` and validates the client's
concrete `rated` flag against it.

_On the client:_ the Dart twin of this function decides whether the create
dialog shows a Rated toggle at all. It is display-only, but the client sends a
concrete `rated` value and **the server rejects a mismatch with a 422** rather
than coercing, so a drifted twin is a visible bug, not a silent one. See
[Creation UI](./creation-ui.md).

### `botSeatable({ gameConfig, botConfig }) → boolean`

Whether a bot's declared capabilities support this game config. Return `true` to
allow the seating.

_On the client:_ the Dart twin filters the bot picker locally, with no network
call. Also display-only; the server enforces the same rule before seating. See
[Bots](./bots.md).
