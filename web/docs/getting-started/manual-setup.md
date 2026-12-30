---

sidebar_position: 4
title: Set up without the scaffolder
description: Create the Worker and Flutter halves by hand, in one repository or two, using only the published EigenInteractive packages and game-contract.json.
---

# Set up without the scaffolder

`create-eigen-game` is a convenience, not a framework requirement. A game is
valid when its Worker and app satisfy the two public package contracts and
share one generated `game-contract.json`; the directories may live together or
in separate repositories.

Use this path when you are adding EigenInteractive to an existing app, need
independent Worker and app release cycles, or want to own the project layout yourself.

## Create the Worker

Start a TypeScript Cloudflare Worker and add the runtime, rules contract, schema
library, and test tooling:

```bash
mkdir server && cd server
npm init -y
npm install @eigeninteractive/server @eigeninteractive/rules zod
npm install --save-dev @eigeninteractive/testkit wrangler typescript vitest @types/node
```

pnpm works equally well. Keep `@eigeninteractive/rules` as a direct dependency:
`server` and `testkit` consume it as a peer so the process has one rules
contract instance.

Use this minimum application-owned layout:

```text
server/
├── src/
│   ├── index.ts
│   └── module/
│       ├── index.ts              # default export: GameModule
│       ├── v1.ts                 # one GameRules unit
│       └── fixtures/v1/*.json
├── test/twin.spec.ts
├── package.json
├── tsconfig.json
├── vitest.config.mts
└── wrangler.jsonc
```

`vitest.config.mts` exists for one option. The fixture runner reads its JSON with
`readFileSync`, so those files are not in Vite's module graph, and `test:watch`
would otherwise ignore a fixture-only edit:

```ts
import { configDefaults, defineConfig } from "vitest/config";

export default defineConfig({
	test: {
		forceRerunTriggers: [
			...configDefaults.forceRerunTriggers,
			"**/src/module/fixtures/**/*.json",
		],
	},
});
```

Spread the defaults rather than replacing them; that merge is shallow.

Default-export the module from `src/module/index.ts`:

```ts
import type { GameModule } from "@eigeninteractive/rules";
import { rulesV1 } from "./v1.js";

export default { versions: { 1: rulesV1 } } satisfies GameModule;
```

The Worker entry point only composes your module with engine-owned runtime:

```ts
import { BaseGameDO, createEngine } from "@eigeninteractive/server";
import gameModule from "./module/index.js";

export class GameDO extends BaseGameDO<Env> {
	protected readonly gameModule = gameModule;
	protected d1(env: Env) {
		return env.GAME_DB;
	}
}

export default createEngine({
	gameModule,
	appName: "My Game",
	d1: (env: Env) => env.GAME_DB,
	gameDO: (env: Env) => env.GAME_DO,
});
```

Add the game name and contract commands to `package.json`:

```json
{
	"type": "module",
	"eigen": { "game": "My Game" },
	"scripts": {
		"contract": "eigen-contract",
		"contract:check": "eigen-contract --check",
		"dev": "wrangler dev",
		"test": "vitest run",
		"test:watch": "vitest",
		"cf-typegen": "wrangler types --env-file .dev.vars.example",
		"typecheck": "npm run cf-typegen && tsc --noEmit"
	}
}
```

Create `.dev.vars.example` in the Worker directory with one `NAME=` line
per local binding. Commit the example and ignore `.dev.vars`, which holds
the actual values. This keeps type generation reproducible across machines.

The `eigen.game` value is the source of generated Dart type names. See
[The contract](../build-a-game/the-contract.md) for the rules unit and
[Deploy the Worker](../ship-it/deploy-the-worker.md) for the required D1,
Durable Object, cron, and migration configuration.

## Create the Flutter app

```bash
flutter create --platforms android,web app
cd app
flutter pub add eigen_flutter eigen_shell
```

Call `runEigenShell` with your game module and `AppConfig`. Supply the
Worker origin in `EngineConfig.apiBaseUrl`. Better Auth runs in the Worker.
Set `EngineConfig.googleClientId` and `EngineConfig.emailOtpEnabled` to offer
Google and email sign-in. The default is guest-only. For local Chrome
development use `http://localhost:8787` as the API and trust
`http://localhost:7357` as `WEB_APP_ORIGIN`.

See [configuration](../ship-it/configure.md) for the Worker settings.
If integrating [optional messaging](../ship-it/push.md), add
`eigen_firebase` and `firebase_core` and configure the Android and web
notification handlers.

## Connect the halves

Emit the contract from the Worker:

```bash
cd server
npm run contract
```

Transfer that exact `game-contract.json` to the app repository, then generate
the Dart payloads and copied fixtures:

```bash
cd app
flutter pub add --dev eigen_codegen
dart run eigen_codegen:generate_payloads \
  --contract path/to/game-contract.json \
  --output lib/game/generated/payloads.dart \
  --fixtures-output test/fixtures
flutter test
```

Commit both generated outputs. In CI, run `npm run contract:check` in the
Worker and the Dart generator with `--check` in the app.

For separate repositories, promote the contract as an immutable build artifact
and pin it by checksum. The app does not need Worker source, and the Worker does
not need Flutter source. See
[The cross-repository contract](../reference/cross-repo.md).
