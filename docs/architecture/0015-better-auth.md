# 0015. Authentication per game

Accepted. This supersedes Firebase identity assumptions in earlier records.
The early-development cutover assumes a fresh D1 database and clean test
devices. There is no compatibility layer, remote migration or shared identity service.

The Worker owns Better Auth, method enforcement and email delivery.
Google and email OTP each enable registered play. Guest sign-in always
requires an explicit player action. A verified address may identify an existing
account. Google addresses outside Gmail and verified Workspace require proof
by email. Public build settings select optional sign-in buttons. Guest-only
builds require no Google or email credentials. Browser credentials
stay in HttpOnly cookies. Android uses secure storage. Only short-lived tickets
enter socket URLs.

A unique binding in D1 maps authentication users to stable player IDs.
Verify a prospective registration separately from the guest session. On a
new identity atomically rebind the player, update the profile and retire
the guest. An existing player requires an explicit switch. Never combine
players. Preserve the account-scoped replica and all game authorization rules.
The same lifecycle handles account deletion and stale guests. Deleting an
authentication user revokes their sessions in the D1 purge.

A generated game must support the first guest move and email sign-in
locally with no external credentials. Use real local Workers, D1 and Durable
Objects. Capture codes only in a loopback development inbox. Keep Firebase
messaging and telemetry opt-in. The pure Dart client remains SDK-independent.
