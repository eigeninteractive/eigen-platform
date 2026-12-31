---

sidebar_position: 6
title: Timing
description: Choose a decision clock, resolve expired seats and render each player's remaining time.
---

# Timing

A game can use a fixed window per decision, an individual bank per player
or no clock. [Creation UI](./creation-ui.md) sets the defaults.
The server enforces expiry. A client reaching zero waits for a server frame.

## Choosing a clock

- `turn(seat)` and `collect(seats)` use the configured clock.
- `collect(seats, { seconds: 90 })` gives everyone a shared setup deadline
  without touching their banks. Use `{ seconds: null }` for an untimed phase.
- `open(seats, { seconds: 5 })` closes after five seconds. No actor owes a
  response. Without an override, only a per-decision timer can close an open
  race. A bank clock needs a required actor.
- `continueWith(remaining)` keeps the original deadline. An answer at second
  29 of a 30-second round leaves one second for everyone else.

In a bank game, every required seat spends time simultaneously. Completing an
answer stops that player's clock and earns the configured Fischer increment
once. A continuation that keeps the same actor on the clock earns no extra
increment. Optional responders spend no time.

## Resolving expiry

In `applyLifecycle`, `pending` lists outstanding seats. For a timeout,
`data.expired` lists the subset that ran out. It contains all outstanding seats
for a shared deadline and can be empty for a reaction window.

```ts
if (data.type === "timeout") {
  const updated = handleExpiry(state, data.expired);
  const remaining = pending.filter((seat) => !data.expired.includes(seat));
  if (remaining.length) return { state: updated, next: continueWith(remaining) };
  return resolveRound(updated);
}
```

Here `handleExpiry` and `resolveRound` are game functions. Resolve an expired
shared window by starting a fresh decision or finishing the game. See
[deadline enforcement](../how-it-works/timing.md) for bank accounting and grace.

## The client side: display only

Read `frame.timing`. Its `deadline` is the viewer's own expiry while their bank
runs. Other viewers receive the next expiry. For a fixed window, everyone sees
the shared deadline. `deadline` is null when untimed.

Use `timing.bankFor(seat, pendingPlayers: frame.pendingPlayers)` for a visible
seat's balance. Each running clock expires at `turnStartedAt + playerTimes[seat]`
in server epoch milliseconds. Use `clock.deviceTimeFor` for device countdowns.
Balances are visible timing information, including in games with hidden moves.

Both clocks show the actual time remaining. `BudgetClock` also prompts the
player to submit near expiry. The game list omits the countdown when multiple
banked players are pending because the index only knows the earliest expiry.

### Rendering a clock

Two shells handle the common cases, and the game screen picks by timing mode:
`TurnCountdown` (per-action) and `BudgetClock` (a row of per-seat cells). Both
pause automatically when the device goes offline.

Two headless builders sit underneath, for a game that needs custom placement:
chess clocks beside captured pieces, or an N-player game showing only the active
seat:

| Builder              | What it owns                                                                                                                                                                  |
| -------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `TurnTimerBuilder`   | A 1 s ticker toward a deadline, self-cancelling at zero. Hands `Duration remaining` to a `builder`. Pass `isPaused` to freeze the display without losing wall-clock position. |
| `PlayerTimerBuilder` | One seat's bank: use the deadline for that seat. Hands `(int remainingMs, bool isActive)` to a `builder`.                                                                     |

:::note[Bot timing]

Online bots require a timed game at seating. Provide a deadline for any phase
where the game would otherwise wait indefinitely on a bot. On-device games
are untimed. Use explicit answers or passes for offline response rounds.

:::
