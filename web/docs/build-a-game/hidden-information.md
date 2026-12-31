---

sidebar_position: 4
title: Hidden information
description: Project hidden moves and pending seats for each viewer and handle concurrent responses safely.
---

# Hidden information

Fog costs less than you expect, in both halves. On the server it is what you
_omit_ from `computeObservation`. On the client it is a codec that accepts more
than one shape, and an honest answer to "can I predict what happens next?"

What it buys is more than secrecy: what you reveal also decides, silently,
which concurrent submissions the engine accepts.

## The same-view rule

Every accepted action advances the version. An older submission can still
land when other players have answered the same collection and the submitter
still owes a response. The engine compares their projected data and visible
required seats at both versions, then checks legality against current state.
Missing frames, changed views and new decisions require a resync.
Races and optional reactions require a current version.

Work through Rock–Paper–Scissors. Both players commit "simultaneously":

- Player 0 commits. The state changes and the version bumps, but because
  `computeObservation` **hides player 0's commit and masks player 0's pending
  status**, _player 1's projected view is unchanged_. So player 1's in-flight
  commit, computed against the older version, still lands. Order does not matter.
- When the _second_ commit resolves the round, the reveal (`lastRound`, the new
  `wins`) changes _every_ seat's view, so any submission still computed against
  the pre-resolution round is correctly rejected.

Return `continueWith` only while the remaining answers have the same meaning.
A new offer needs a new decision, even if a player sees the same board.

## The client half

### The secret is not on the device

There is no client-side masking to write, because the hidden data never arrives.
`computeObservation` runs on the server; what it omits is absent from the bytes.
The only client-side consequence is that the observation shape can differ by
audience (RPS carries `yourMove` live and `commits` in replay) so the codec
accepts both. That is covered in
[Payload types](./schemas.md#modelling-the-observation).

### Masking pending changes what "my turn" means

`pendingPlayers` is projected too. In RPS a seat sees at most **its own** seat
in `frame.pendingPlayers`, never the opponent's. So:

- `frame.pendingPlayers.contains(mySeat)` tells you whether you owe a response.
- `frame.canReact` tells you whether responding is optional.
- `context.canAct` covers both. Game summaries include only the caller's
  required status. Use the live frame to decide which inputs to enable.

Masking hides choices and responder lists. Activity can still be inferred from
updates, timing, versions and bank balances. Avoid rendering a definitive
opponent status when your projection omits it.

### When you cannot predict, say so

Leave `previewAction` at its default of `null` when you cannot predict the
next observation. In RPS a throw could record your move or reveal the entire
round, depending on the opponent's hidden commitment. The board can still
show the move you tapped immediately. See [Rendering](./rendering.md#optimistic-preview).

## Where to look next

[The RPS walkthrough](../getting-started/your-first-game.md) is the code this
page describes, in both languages.
