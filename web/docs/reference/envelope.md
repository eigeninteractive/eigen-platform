---

sidebar_position: 3
title: The Envelope, determinism & errors
description: The return shape of every hook, the RNG contract, and what to throw.
---

# The Envelope, determinism, and errors

## The Envelope

`initialState`, `applyAction` and `applyLifecycle` return an `Envelope<State>`.
Return `{ state, next }` for ongoing play or `{ state, outcome }` to finish.
The engine validates the game payload and requires one result per roster seat,
including eliminated players.

Import the decision helpers from `@eigeninteractive/rules`.

| Decision                            | Who may act                                         | What advances the clock                                       |
| ----------------------------------- | --------------------------------------------------- | ------------------------------------------------------------- |
| `turn(i)`                           | One required actor                                  | A new decision starts a fresh clock.                          |
| `collect([a, b])`                   | Each named actor owes an answer                     | Players share one deadline or spend their own banks.          |
| `open(seats)`                       | Anyone listed may respond                           | No personal bank runs. A fixed deadline can close the window. |
| `continueWith(remaining, optional)` | Subsets of the previous required and optional seats | The existing deadline or running banks continue.              |

Every active decision needs at least one actor. Seats are zero-based, distinct
and occupied. `turn` and `collect` accept extra actors via `{ optional: [i] }`.
Optional actors can submit a legal action without owing one. Omit the second
argument of `continueWith` to retain no optional actors.

A fresh decision accepts `{ seconds: 5 }` for a shared deadline or
`{ seconds: null }` for an untimed decision. Omit `seconds` to use the game's
settings. See [game recipes](../build-a-game/recipes.md) and
[timing](../build-a-game/timing.md).

The generated types are in the [`@eigeninteractive/rules` reference](./typescript/rules.md).

## Determinism: the RNG contract

State must be a pure function of `(base seed, ordered action log)`. The engine
gives each transition a seeded `rng` (`rng.next()` → `[0, 1)`), derived from the
game's stored seed and the committing version, so replaying a transition
reproduces the identical sequence. The rules:

- **Draw only from `args.rng`**, never `Math.random()`, `Date.now()`,
  `crypto`, or any external read inside a hook.
- **Draw in deterministic code order**: the same number of draws in the same
  order every time, so a replay lines up.
- **Bot brains may be impure**. A bot's `rng` is deterministic too, but the
  _chosen move_ is what gets logged; replay reads the recorded action and never
  re-runs the brain, so a brain that peeks at the clock only affects live play.

## Errors: what to throw

- `throw new IllegalMoveError("…")` from `applyAction` for a move that breaks the
  rules (a mis-tap, a buggy client). The engine renders it as the **caller's**
  error (a 400 `illegalMove`). This is an _expected_ outcome, not a fault.
- **Any other throw** from a hook is treated as a **game bug** and surfaces as a
  server 500. Don't use exceptions for control flow; return the right envelope
  instead.
- You never validate turn order, versions, seat ownership, or timing. The engine
  has already enforced all of it before your hook runs. Validate only move
  _legality_.

For the HTTP-level error model, see
[The HTTP surface](./http-surface.md#the-error-model).
