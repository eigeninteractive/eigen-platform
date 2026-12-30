# Rock–Paper–Scissors

This app pairs with the [RPS Worker](../../server/examples/rps). Both run the
same fixtures to check that the client and server agree. Players commit
simultaneously, so the client must keep each throw hidden until both arrive.

## What's here

| File                        | What it is                                                       |
| --------------------------- | ---------------------------------------------------------------- |
| `lib/main.dart`             | The whole app: which game, what it's called, where the server is |
| `lib/src/rps_module.dart`   | The version registry, the create dialog, the rules page          |
| `lib/src/v1/models.dart`    | Handwritten helpers for the generated types in `payloads.dart`   |
| `lib/src/v1/rules.dart`     | The `GameRules` unit: legality, optimism, and what to render     |
| `lib/src/v1/board.dart`     | The board                                                        |
| `test/fixtures/v1/rps.json` | Behaviour recorded once, run by both languages                   |

The `eigen_shell` package supplies the surrounding app, including the lobby,
friends, profile, settings and replay. The shell uses the RPS Worker for Better Auth.

## The division of labour

The server decides; the client draws and proposes. Concretely, the TypeScript
unit owns `initialState`, `applyAction`, `applyLifecycle`, `computeObservation`
and the payload schemas. This side inherits generated payload parsing, then owns
the legality check behind a greyed-out button, the optimism contract, and the
widgets.

Where the two overlap (legality, `ratingPool`, `botSeatable`) they are
transcriptions of each other, and drifting apart is a bug the fixtures catch.

## Two things RPS teaches that a simpler game would not

**The observation is not the state.** `computeObservation` projects a different
payload per seat, and for RPS it emits two different _shapes_: live play carries
`yourMove` and simply omits the opponent's commit, while replay carries
`commits` for both seats because the match is over. The opponent's throw is not
hidden by the UI; it is not in the bytes. `RpsV1Observation.fromJson` handles
both shapes, and that is the entire cost of hidden information on the client.

**`previewAction` returns null, and that is the right answer.** The engine also
masks the opponent's _pending_ status, so after you throw you cannot tell
whether you are waiting or whether you just resolved the round. Predicting
either would be wrong half the time. The board still feels instant, because it
holds the tapped move in widget state and resolves it against the
`ActionSubmitResult` the submit returns: optimism about your own action, which
you can always know, rather than about the resulting position, which here you
cannot.

That same masking is what makes simultaneous play work at all: because a hidden
commit does not change your view, the engine's same-view rule lets both
submissions land in either order.

## Running it

After [setting up the platform](../../CONTRIBUTING.md#setup), run
`./tool/check.sh flutter` from the repository root to test the example and
build the web app with its offline service worker. To run just the example
tests, run `flutter test` from `flutter/example/`.

For interactive play, copy `server/examples/rps/.dev.vars.example` to
`.dev.vars` in the same directory. Run `pnpm dev` and `pnpm inbox` there
in separate terminals. From `flutter/example/` run the following command.

```bash
flutter run -d chrome --web-hostname localhost --web-port 7357 --dart-define-from-file=app-config.json
```

Choose **Play as guest** or use the [local inbox](http://127.0.0.1:8788/)
for email sign-in.

## The generated contract

The server example emits `game-contract.json` from its four schemas and
validated fixtures. `payloads.dart` and `test/fixtures/v1/rps.json` are generated
from that artifact, so they are not handwritten mirrors. Separate repositories
exchange the artifact by release/checksum rather than depending on one another's
checkout layout.

Note that a case's `pending` array is written from the server's point of view.
The client normally sees a masked projection of it, which for RPS is at most
your own seat. No case turns on the difference, but your game's might.
