---

sidebar_position: 6
title: Timing & the deadline alarm
description: Three timing modes, the deadline precedence chain, and why one grace constant replaces a timeout-sweep cron.
---

# Timing & the deadline alarm

The game configuration supplies a fixed window (`turnSeconds`), individual
banks (`budgetSeconds` with optional `incrementSeconds`), or no clock.
The rules can override a fresh decision with `seconds`. See the
[timing guide](../build-a-game/timing.md) for examples.

## The deadline computation

All instants are injected server epoch milliseconds. The kernel settles the
previous decision before computing the next expiry.

- **Shared deadline.** A fixed window ends at its opening time plus its
  duration. A partial response preserves that absolute time.
- **Individual banks.** Each required seat begins at `turnStartedAt`.
  Its expiry is that instant plus its own balance. The Durable Object arms
  one alarm for the earliest expiry plus grace. After an answer or timeout,
  outstanding banks retain their original start time. The alarm moves to the
  earliest remaining expiry.
- **No clock.** An untimed decision or a finished game has no deadline.

When a seat stops thinking, charge elapsed time once, flooring the remaining
balance at zero. Add the Fischer increment only for a completed answer.
An optional action, resignation or expiry earns no increment. A shared
override never drains a personal bank. Only running bank decisions send
`playerTimes` and `turnStartedAt` to the client.

## Grace, and why it's a single constant

The enforcement mechanism is the **DO's durable alarm**, and this is a key
simplification over a database-backed engine. Server time is measured when the
request _arrives_, not when the player tapped, so a move made on time can land
just past the deadline through pure network latency. One grace constant in the
kernel (`DEADLINE_GRACE_MS = 750ms`) compensates, applies to every expiry comparison. In particular,
the kernel accepts an action while `now ≤ deadline + grace`, and the DO arms its
alarm one millisecond later, at the first instant for which expiry is true.
This avoids an equality-boundary alarm abstaining and disappearing. Whichever
arrives first, the latent action or the alarm, commits; the loser sees
already-advanced state and no-ops. When the alarm fires it commits a `timeout`
lifecycle, which needs no stored receipt to be safe: the kernel abstains once the
state the timeout was derived from has moved on, so a double fire, a platform
retry, and a real move that arrived first all resolve the same way.

The grace forgives **acceptance, not time charged**: in budget mode the elapsed
deduction still runs, so flag-fall is honoured: a player whose bank hits 0 can
overrun by at most the grace and still have that final move counted (bounded and
self-limiting). This replaced an older three-place race symmetry with one
constant.

:::tip[There is no timeout-sweep cron]

Because the alarm is a durable, per-game, platform-retried timer, the periodic
scan for overdue turns that a database-backed engine needs simply evaporates.
The database has no per-row timer, but the DO alarm _is_ that timer.

`reconcileAlarm` is the **only** code that writes the DO's alarm. A stray
`setAlarm` elsewhere would silently disarm a turn deadline.

:::

## The alarm is derived, not tracked

There is no desired-alarm column and no generation counter. An active game's
committed deadline **is** the desired alarm, so the engine re-derives it from
storage and writes only when the armed alarm differs.

That matters because the deadline and the alarm are separate storage writes. An
object that stops between them would otherwise hold a committed deadline nothing
is armed for, and a deadline is exactly the case where no player is going to act
and trigger a repair. Since re-deriving is idempotent and cheap, every command
does it on the way out, whether it committed a transition, replayed a receipt, or
was refused. Recovery is not a separate mechanism from the normal path.

Untimed decisions have no alarm. Their only backstop is the abandoned-game
reap, described in [Account lifecycle & the cron](./account-lifecycle.md).
