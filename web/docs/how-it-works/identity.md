---

sidebar_position: 8
title: Identity & the social graph
description: Player identities, Better Auth sessions, guest upgrades and social permissions.
---

# Identity & authentication

## Sign-in methods

Each game owns a Better Auth instance in its Worker and separate authentication
tables in D1. The [app build](../ship-it/configure.md#the-app) selects sign-in
buttons. `GET /api/auth/session` restores an existing session and reports any
pending account switch. Only **Play as guest** creates a guest.
Google sign-in uses a popup on web and a native ID token on Android.
Email sign-in verifies a six-digit code, valid for five minutes and consumed
on success. Requesting another code replaces the previous one. Each code
allows five attempts. Across resends, the Worker allows ten verification
attempts per address. A successful verification or 15 minutes without an
accepted attempt resets that limit. Requests for a new code are at least
30 seconds apart per address. IP limits also apply.
Matching verified addresses identify the same registered player.
Third-party Google addresses require proof by email.

The Worker exposes only the flows used by the shell. Send JSON to
`POST /api/auth/guest`, `/api/auth/google`, `/api/auth/send` (email),
`/api/auth/email` (email and otp), `/api/auth/switch`, `/api/auth/cancel`
or `/api/auth/sign-out`. The Google callback returns to
`/api/auth/callback/google`. Android sends `X-Eigen-Client: native` and keeps
the resulting bearer in secure storage. Web requests include the HttpOnly
session cookie. The Worker rejects requests mixing browser credentials or
browser headers with a native marker or bearer token. The shell sends `X-Eigen-Player` to detect an account
change in another tab. The Worker checks the session independently and
rejects mismatches. The shell refreshes the session without replaying a
failed action. Auth and player responses are private and uncached. The
[transport](./transport.md) exchanges sessions for game-specific socket tickets.

## Provisioning & guests

Sessions have a 90-day lifetime with renewal on use after a day. Android
keeps its bearer and offline player identity together in secure storage.
Browsers keep the credential in an HttpOnly cookie and cache only player
metadata and available methods. Google tokens are discarded after sign-in.

A unique D1 binding connects an authentication user to an Eigen player ID.
That player ID scopes the local replica, game seats, history and purchases.
Guests can play unrated games and bots. Registered status is required
for rated games, friends-only games, social actions and purchases.

When a guest verifies a new identity, one D1 batch replaces the binding,
updates the profile and retires the guest credentials. The username and
player ID stay the same. If the verified account already owns a player,
the shell asks before switching. Confirmation expires after five minutes.
Cancelling keeps the guest. Confirming switches accounts without
transferring guest progress.

See [account lifecycle](./account-lifecycle.md) for expiry and deletion and
[configuration](../ship-it/configure.md) to enable sign-in methods.

## The social graph

D1 stores friendships and blocks across matches in a single deployment.
Social actions and search run entirely in D1. The `relationships` table stores one row per unordered
pair in canonical order (`user_id_1 < user_id_2`) with a `status`
(`pending` / `accepted` / `blocked`) and an `initiated_by` actor, so a single
shared row encodes the relationship and the direction of a request or block is
recovered from `initiated_by`.

- **Requests.** `POST /friends/requests {targetUserId}` inserts a `pending`
  row, unless the target already has a pending request out to the caller, in
  which case it **auto-accepts** (sending back is accepting). `accept`
  transitions the request the _other_ party initiated. `DELETE /friends/{id}`
  is the single idempotent unfriend / withdraw / decline. All writes require a
  **registered** caller, and a friend target must be registered too (a guest is a
  throwaway identity).
- **Blocking.** `POST /friends/{id}/block` overwrites any pending/accepted row
  (or creates one) as `blocked`, recording the blocker in `initiated_by`. A block
  in _either_ direction refuses new requests; only the blocker can `unblock`.
- **Search.** `GET /users/search?q=` is a case-insensitive substring match on
  username or display name, excluding the caller, guests, and anyone in a blocked
  relationship with the caller, ranked exact → prefix → substring. `LIKE` today,
  D1 FTS5 later; the `%` wildcard is stripped so a caller can't force a scan.
- **Discovery.** `GET /friends/games` lists joinable games created by the
  caller's accepted friends, the lobby that makes `friends`-access games
  reachable.

Friend-event pushes (`friend_request`, `friend_accepted`) fire from the route
through FCM when push is enabled. Because these
run in a **stateless Worker** (not the always-alive DO), they ride
`executionCtx.waitUntil` so a slow FCM call never delays the response, the one
place the engine uses `waitUntil` deliberately.
