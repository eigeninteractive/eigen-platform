/**
 * The test worker: a minimal sequential game ("race to the target") wired
 * through a BaseGameDO subclass, exercising the full DO surface (turn
 * alternation, timing, finish, ratings) with none of a real game's noise.
 */

import type { GameModule, GameRules, JsonObject } from "@eigeninteractive/rules";
import { z } from "zod";
import { BaseGameDO } from "../src/do/game-do.js";
import { createWorker } from "../src/engine.js";
import type { FirebaseAdminEffects } from "../src/firebase/admin-effects.js";
import { fakeCommerceProvider, testVerifier } from "../src/testing.js";

/** The worker-side Env: the global namespace declared in env.d.ts. */
export type TestEnv = Cloudflare.Env;

/** Hand-rolled Standard Schema: sync validate via a predicate. */
function schemaOf<T>(check: (value: unknown) => value is T) {
  return {
    "~standard": {
      version: 1 as const,
      vendor: "eigen-test",
      validate: (value: unknown) => (check(value) ? { value } : { issues: [{ message: "invalid payload" }] }),
      jsonSchema: {
        input: () => ({}),
        output: () => ({}),
      },
    },
  };
}

type State = { count: number };
type Action = { add: number };
type Config = { target: number };

const isObject = (v: unknown): v is Record<string, unknown> => typeof v === "object" && v !== null;

/** Every argument object `contentForCreate` was called with. */
export const contentForCreateArguments: Record<string, unknown>[] = [];

const rules: GameRules = {
  schemas: {
    state: schemaOf((v): v is State => isObject(v) && typeof v.count === "number"),
    observation: schemaOf((v): v is State => isObject(v) && typeof v.count === "number"),
    action: schemaOf((v): v is Action => isObject(v) && (v.add === 1 || v.add === 2)),
    config: schemaOf((v): v is Config => isObject(v) && typeof v.target === "number"),
  },
  initialState: () => ({ state: { count: 0 }, next: { required: [0] } }),
  applyAction: ({ state, data, playerIndex, config }) => {
    const count = (state as State).count + (data as Action).add;
    const target = (config as Config).target;
    if (count >= target) {
      const other = 1 - playerIndex;
      return {
        state: { count },
        outcome: [
          { playerIndex: playerIndex, result: "win", placement: 1, teamIndex: playerIndex },
          { playerIndex: other, result: "loss", placement: 2, teamIndex: other },
        ],
      };
    }
    return { state: { count }, next: { required: [1 - playerIndex] } };
  },
  applyLifecycle: ({ state, data }) => {
    const loser = data.type === "timeout" ? data.expired[0] : data.playerIndex;
    const winner = 1 - loser;
    return {
      state: state as JsonObject,
      outcome: [
        { playerIndex: winner, result: "win", placement: 1, teamIndex: winner },
        { playerIndex: loser, result: "loss", placement: 2, teamIndex: loser },
      ],
    };
  },
  // Full-reveal observation: every seat (and viewers) sees the raw state.
  computeObservation: ({ state, pending }) => ({ data: state as JsonObject, pendingPlayers: pending }),
  // A deliberately RANGED game (most real ones are fixed): the tests need both
  // a narrowing that is allowed and a range that is refused.
  playerLimits: () => ({ minPlayers: 2, maxPlayers: 4 }),
  timingOptions: () => [{ mode: "untimed" }, { mode: "perAction", minSeconds: 30, maxSeconds: 3600 }, { mode: "budget", minBudgetSeconds: 120, maxBudgetSeconds: 86400, minIncrementSeconds: 0, maxIncrementSeconds: 60 }],
  ratingPool: () => "test-pool",
  botSeatable: () => true,
  contentForCreate: (input) => {
    // Captured so a spec can assert what this hook is ABLE to see. The rule it
    // guards is structural: authoritative game code must never be handed
    // entitlements, provider state, or storage, because a rule that can read a
    // purchase is a rule that can be bought.
    contentForCreateArguments.push(input as unknown as Record<string, unknown>);
    const { config } = input;
    const selected = config as Config & {
      premiumVariant?: boolean;
      participantTheme?: boolean;
      viewerTheme?: boolean;
    };
    return [
      ...(selected.premiumVariant === true
        ? [
            {
              collection: "test_variant",
              id: "supporter_mode",
              ownership: "creator" as const,
            },
          ]
        : []),
      ...(selected.participantTheme === true
        ? [
            {
              collection: "board_theme",
              id: "supporter_gold",
              ownership: "eachParticipant" as const,
            },
          ]
        : []),
      ...(selected.viewerTheme === true
        ? [
            {
              collection: "board_theme",
              id: "supporter_gold",
              ownership: "viewer" as const,
            },
          ]
        : []),
    ];
  },
  // In-DO brains, keyed by bot username: the `test-engine-bot` always
  // adds 1, so a human-vs-bot race advances two versions per human move.
  // Deterministic, so no rng needed.
  botActions: { "test-engine-bot": () => ({ add: 1 }) },
};

/** A second version with HIDDEN state (leak test): `secret` rides the raw
 * state through every transition but `computeObservation` never projects it,
 * not even in replay. `leak.spec.ts` asserts the sentinel escapes through no
 * response body or socket frame. */
export const LEAK_SENTINEL = "SUPER-SECRET-do-not-leak-42";
type HiddenState = { count: number; secret: string };

const hiddenRules: GameRules = {
  ...rules,
  schemas: {
    state: schemaOf((v): v is HiddenState => isObject(v) && typeof v.count === "number" && typeof v.secret === "string"),
    observation: schemaOf((v): v is JsonObject => isObject(v) && typeof v.count === "number"),
    action: schemaOf((v): v is Action => isObject(v) && (v.add === 1 || v.add === 2)),
    config: schemaOf((v): v is Config => isObject(v) && typeof v.target === "number"),
  },
  initialState: () => ({ state: { count: 0, secret: LEAK_SENTINEL }, next: { required: [0] } }),
  applyAction: ({ state, data, playerIndex, config }) => {
    const s = state as HiddenState;
    const count = s.count + (data as Action).add;
    if (count >= (config as Config).target) {
      const other = 1 - playerIndex;
      return {
        state: { count, secret: s.secret },
        outcome: [
          { playerIndex: playerIndex, result: "win", placement: 1, teamIndex: playerIndex },
          { playerIndex: other, result: "loss", placement: 2, teamIndex: other },
        ],
      };
    }
    return { state: { count, secret: s.secret }, next: { required: [1 - playerIndex] } };
  },
  applyLifecycle: ({ state, data }) => {
    const loser = data.type === "timeout" ? data.expired[0] : data.playerIndex;
    const winner = 1 - loser;
    return {
      state: state as JsonObject,
      outcome: [
        { playerIndex: winner, result: "win", placement: 1, teamIndex: winner },
        { playerIndex: loser, result: "loss", placement: 2, teamIndex: loser },
      ],
    };
  },
  // Hidden-info projection: only `count` is ever revealed; `secret` never is.
  computeObservation: ({ state, pending }) => ({ data: { count: (state as HiddenState).count }, pendingPlayers: pending }),
  playerLimits: () => ({ minPlayers: 2, maxPlayers: 4 }),
  timingOptions: () => [{ mode: "untimed" }, { mode: "perAction", minSeconds: 30, maxSeconds: 3600 }, { mode: "budget", minBudgetSeconds: 120, maxBudgetSeconds: 86400, minIncrementSeconds: 0, maxIncrementSeconds: 60 }],
  ratingPool: () => "test-pool",
  botSeatable: () => true,
};

export const testGame: GameModule = { preferences: z.object({ arrows: z.boolean().default(true), scale: z.int().min(1).max(3).default(1) }), versions: { 1: hiddenRules } };
export const upgradedGame: GameModule = {
  versions: { 1: hiddenRules, 2: { ...hiddenRules, initialState: () => ({ state: { count: 10, secret: LEAK_SENTINEL }, next: { required: [0] } }) } },
};

/**
 * Every push the engine attempted, newest last.
 *
 * `testFirebaseAdmin` swallows them, which is right for the suites that only
 * need pushes not to blow up. It cannot answer the opposite question — that a
 * path delivered NOTHING — which is what local play claims: no turn push, no
 * finish push, no bot wake, because the only human is the person holding the
 * device. Recording is the same no-op with a ledger. The spec and the Durable
 * Object share one workerd isolate, so a test reads this array directly.
 */
export const pushLog: { userId: string; category: unknown }[] = [];

const recordingFirebaseAdmin: FirebaseAdminEffects = {
  notifyUser: (_d1, userId, message) => {
    pushLog.push({ userId, category: message.data?.category });
    return Promise.resolve();
  },
};

export class GameDO extends BaseGameDO<TestEnv> {
  // Both simulated Worker revisions share this namespace. A v2 game
  // starts at ten so selecting the wrong unit is observable.
  constructor(ctx: DurableObjectState, env: TestEnv) {
    super(ctx, env, upgradedGame, env.DB, () => recordingFirebaseAdmin);
  }
}

/** The deployed shape, with the test auth seam: the same verifier
 * code path production uses, against the checked-in local JWKS. */
/** The suite's commerce provider, exported so a spec can drive its controls --
 * make a sweep fail, refuse an acknowledgement, or report a different provider
 * customer -- without rebuilding the whole worker. */
export const commerceProvider = fakeCommerceProvider([
  { providerReference: "supporter_once", displayPrice: "$4.99", currencyCode: "USD" },
  { providerReference: "pro_monthly", displayPrice: "$1.00", currencyCode: "USD", kind: "subscription" },
]);

/** A second registered storefront, so the suite can tell "every provider" from
 * "the one this caller asked for". `products` records who was consulted. */
export const secondCommerceProvider = fakeCommerceProvider([{ providerReference: "supporter_web", displayPrice: "$5.49", currencyCode: "USD" }], Date.now, "fake_web");

export const productLookups: string[] = [];

export default createWorker(
  {
    gameModule: testGame,
    appName: "Eigen Test",
    d1: (env: TestEnv) => env.DB,
    gameDO: (env: TestEnv) => env.GAME_DO,
    clientOrigins: ["https://app.example", "http://localhost:7357"],
    // deep linking + avatars, exercised by web.spec.ts. Avatars use
    // the simulated AVATARS bucket; publicBaseUrl is left unset (the worker-serve
    // default), so avatarUrl is the relative /avatars/{uid} route.
    deepLink: {
      android: { packageName: "com.eigen.test", sha256CertFingerprints: ["AA:BB:CC"], storeUrl: "https://play.google.com/store/apps/details?id=com.eigen.test" },
      apple: { appId: "TEAMID1234.com.eigen.test", storeUrl: "https://apps.apple.com/app/id000000000" },
    },
    avatars: { bucket: (env: TestEnv) => env.AVATARS, maxBytes: 4096 },
    commerce: {
      catalog: {
        free: {
          permissions: [
            { kind: "game.create", access: "public" },
            { kind: "game.create", access: "friends" },
            { kind: "game.create", access: "private" },
            { kind: "game.join", access: "public" },
            { kind: "game.join", access: "friends" },
            { kind: "game.join", access: "private" },
            { kind: "game.create.rated" },
            { kind: "bot.use", tier: "standard" },
            { kind: "replay.read" },
          ],
        },
        entitlements: [
          {
            key: "supporter",
            content: [
              { collection: "board_theme", id: "supporter_gold" },
              { collection: "test_variant", id: "supporter_mode" },
            ],
          },
          {
            key: "pro",
            permissions: [{ kind: "content.use", collection: "test_variant", id: "supporter_mode" }],
            limits: [{ metric: "bot.game.success", maximum: 100, period: { kind: "subscriptionPeriod" } }],
          },
        ],
        offers: [
          { key: "supporter", name: "Supporter", description: "Permanent supporter cosmetics.", kind: "oneTime", entitlements: ["supporter"], providerReferences: { fake: "supporter_once", fake_web: "supporter_web" } },
          { key: "pro_monthly", name: "Pro", description: "Monthly bot access.", kind: "subscription", entitlements: ["pro"], providerReferences: { fake: "pro_monthly" } },
        ],
        content: {
          board_theme: { supporter_gold: { classification: "cosmetic" } },
          test_variant: {
            supporter_mode: { classification: "sharedRuleset" },
          },
        },
      },
      // The catalog must only consult the storefront the caller can buy from.
      providers: [commerceProvider, secondCommerceProvider].map((provider): typeof commerceProvider => ({
        ...provider,
        async products(env, ids) {
          productLookups.push(provider.key);
          return (await provider.products?.(env, ids)) ?? [];
        },
      })),
    },
    // The public web surface, exercised by site.spec.ts. Legal documents are
    // left at the engine defaults so the tests assert the shipped prose and its
    // token substitution, not a fixture.
    site: {
      tagline: "Race an opponent to the target.",
      primaryColor: "#1a237e",
      // canonicalOrigin deliberately omitted: the suite exercises the inferred
      // origin (the single-custom-domain default), so absolute URLs read as the
      // request origin (`https://x`).
      screenshots: ["one.png", "two.png"],
      operator: { name: "Eigen Test & Co", jurisdiction: "Testland", contactEmail: "legal@test.example.com", effectiveDate: "1 January 2026" },
    },
  },
  {
    auth: testVerifier(),
    firebaseAdmin: () => recordingFirebaseAdmin,
  },
);
