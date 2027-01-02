# Example Game

Run `{{PACKAGE_MANAGER}} run dev` from this directory. Choose **Play as guest**
and start a **New Solo Game** with the practice bot. Flutter owns the terminal. Press `r` to reload or `q` to quit.
For email sign-in, use any test address and read its verification code at
[the local inbox](http://127.0.0.1:8788/). No external credentials are needed.

| Command                               | Purpose                                    |
| ------------------------------------- | ------------------------------------------ |
| `{{PACKAGE_MANAGER}} run dev:android` | Run against a started Android emulator     |
| `{{PACKAGE_MANAGER}} run dev:server`  | Start the Worker and inbox without Flutter |
| `{{PACKAGE_MANAGER}} run doctor`      | Check tooling and generated files          |
| `{{PACKAGE_MANAGER}} run check`       | Validate the Worker, app and contract      |
| `{{PACKAGE_MANAGER}} run dev:reset`   | Confirm removal of local Wrangler state    |

The launcher creates ignored secrets in `server/.dev.vars` and applies local
D1 migrations. Accounts and games survive a restart. A reset leaves device
storage intact. Clear the test profile if you also want a fresh device.

Edit the authoritative rules in `server/src/module/v1.ts` and the Flutter
presentation in `app/lib/game/v1/rules.dart`. Update `local_rules.dart` for
offline behaviour and keep both halves aligned with shared fixtures.
Module changes regenerate the contract during `dev` and `dev:android`. Press
`r` after generation or run `{{PACKAGE_MANAGER}} run contract` outside the launcher.

Release builds offer guest play by default. See [configuration](https://eigeninteractive.com/docs/ship-it/configure)
for Google and email sign-in. The optional
`{{PACKAGE_MANAGER}} run firebase:configure` command installs the adapter.
Choose [push, Analytics and Crashlytics](https://eigeninteractive.com/docs/ship-it/push) independently. All start off.

## Shipping

Edit `branding.json` and the images in `app/assets/icon/`. Run
`{{PACKAGE_MANAGER}} run assets generate` and commit the result. See
[branding and screenshots](https://eigeninteractive.com/docs/ship-it/branding)
for custom themes, the public site and store artwork.
Run `{{PACKAGE_MANAGER}} run deploy` after [configuring the Worker](https://eigeninteractive.com/docs/ship-it/deploy-the-worker).

Run `npx create-eigen-game add workflows` to add pull request checks.
To upload to Play internal testing on every main push, add `npx create-eigen-game add play-release` separately.
Follow [store release](https://eigeninteractive.com/docs/ship-it/store-release)
to configure signing and Play uploads before pushing to `main`.
