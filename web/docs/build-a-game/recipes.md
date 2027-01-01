---

sidebar_position: 13
title: Recipes for common game shapes
description: Turns, simultaneous choices, races and reactions with the same rules contract.
---

# Recipes for common game shapes

Use the [decision helpers](../reference/envelope.md) to tell Eigen who can
act and when. Keep game phases, priorities and legal actions in your rules.

The [executable scenarios](https://github.com/eigeninteractive/eigen-platform/tree/main/server/packages/testkit/test/games)
cover a pawn race, hidden deployment, poker, partnership play and competing
claims. Each uses the public rules and testkit APIs.

## Sequential (perfect information)

```ts
const updated = applyMove(state, playerIndex, data);
if (updated.won) return { state: updated, outcome: win(playerIndex) };
return { state: updated, next: turn((playerIndex + 1) % playerCount) };
```

A multi-step capture can be one action containing a path. If a separate
submission is necessary, use `continueWith([playerIndex])` between steps to
preserve the original clock and award a single increment on completion.
Use `turn(playerIndex)` for a genuinely new turn by the same player.

## Simultaneous (hidden commitment)

Start with `collect([0, 1])`. Store each answer privately and return
`continueWith([other])` after the first answer. Resolve and reveal after the
second. Start a fresh collection even when the next round looks identical.

Hide other players' answers and pending status in `computeObservation` to let
concurrent responses land in either order. See [hidden information](./hidden-information.md).

## Races

For a shared tableau, return `open(activeSeats)`. The first legal claim in
server commit order can reserve the selection with `turn(playerIndex)`.
An invalid claim need not reserve anything. Rules define penalties and how to
replace an unplayable tableau. There is no latency ranking.

When priority depends on the answers, use `collect` with a pass action and
a deadline. Store each answer privately, narrow with `continueWith`, then
resolve by the game's priority rule once everyone responds or time expires.
Use `open` when the first valid claim should win.

## Optional reactions

Store the unresolved effect in game state and return
`open(activeSeats, { seconds: 5 })`. On timeout, apply the effect. A counter
can replace it and open a fresh window. Offer every eligible seat the same
window to avoid revealing which player holds a counter.

For an optional response during someone else's turn, use
`turn(owner, { optional: others })`. If a side action leaves that turn intact,
return `continueWith([owner], others)`. Only the owner spends a bank.
For untimed play, use a collection with an explicit pass when everyone needs
a guaranteed opportunity to respond.

## Team games

Set `teamIndex` on outcome entries to the team, not the seat, so OpenSkill rates
teammates together. `placement` is the team's finish.

If a player controls a teammate's exposed hand, give the decision to the
player choosing the card. Track which hand supplies the card in game state.
The engine charges the decision maker's clock.

## Elimination / multiplayer

Exclude eliminated players from future decisions. Keep their placements in
game state until the final outcome ranks everyone, including eliminated seats.

## Reveal for animation

Carry a "what just happened" field (RPS's `lastRound`) in the projected `data` so
clients can animate the transition. Decide per seat what that reveal shows using
`cause` and `playerIndex`; see [Rendering](./rendering.md).

## Phased turns / variable clocks

A setup phase can use `collect(seats, { seconds: 90 })`, followed by
`turn(firstPlayer)` to start the normal bank clock. See [Timing](./timing.md).
