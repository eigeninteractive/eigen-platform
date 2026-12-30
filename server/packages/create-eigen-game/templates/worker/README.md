# Example Game Worker

The authoritative game rules and Cloudflare Worker for an EigenInteractive game.

From the game root, run `{{PACKAGE_MANAGER}} run dev:server` to start the
Worker and local inbox. In this directory, use `{{PACKAGE_MANAGER}} run test:watch`
while editing `src/module/`.

Run `{{PACKAGE_MANAGER}} run cf-typegen` here after changing bindings.
Keep private values in `.dev.vars`. Type generation reads `.dev.vars.example`,
where you can add binding names with empty values.

See [bots](https://eigeninteractive.com/docs/build-a-game/bots) for the
sample opponent and [deployment](https://eigeninteractive.com/docs/ship-it/deploy-the-worker)
for production setup.
