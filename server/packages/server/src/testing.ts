/**
 * `@eigeninteractive/server/testing`: the test-auth recipe, for the engine's own
 * suite and for implementor test workers alike:
 *
 * ```ts
 * const engine = createTestEngine(engineConfig);
 * export class GameDO extends engine.GameDO {}
 * export default engine.worker;
 * // a spec:
 * import { exports } from "cloudflare:workers";
 * await exports.default.fetch(url, { headers: await testBearer({ uid: "alice" }) });
 * ```
 *
 * (`exports.default` is the loopback binding to the test worker's default
 * export, the supported replacement for the deprecated `SELF` fetcher. It
 * needs `Cloudflare.GlobalProps` to declare `mainModule`; see the engine's
 * own `test/env.d.ts` for the hand-rolled version, or use `wrangler types`.)
 *
 * These tokens are exclusively for test workers. The RS256 keypair below is a public fixture (checked in,
 * shipped in the package); it protects nothing and must never reach a
 * production config: use `createTestEngine` only in test workers.
 *
 * @module @eigeninteractive/server/testing
 */

import { createLocalJWKSet, importJWK, type JWK, jwtVerify, SignJWT } from "jose";
import { type AuthClaims, AuthError, type TokenVerifier } from "./auth/identity.js";
import { ProviderRefusal } from "./commerce/provider-kit.js";
import type { CommerceProduct, CommerceProvider, CommerceTransactionState, VerifiedCommerceEvent, VerifiedCommerceTransaction } from "./commerce/types.js";
import { orm } from "./d1/orm.js";
import { users } from "./d1/schema.js";
import type { EngineConfig } from "./engine.js";
import type { FirebaseAdminEffects } from "./firebase/admin-effects.js";
import { buildEngine, type Engine } from "./worker.js";

export const TEST_PROJECT_ID = "eigen-test";
const TEST_ISSUER = `https://test.invalid/${TEST_PROJECT_ID}`;
const KID = "eigen-test-key";

const publicJwk: JWK = {
  kty: "RSA",
  n: "wuuh7PQoV2Y2pVM1gWE4oNIAm74TqLyGKlTcX58ol7hM0UcS5MKgu0Dh0bDfmqOtGkPRPJet494SjVf1gPLOVb6e2yODckvszBTJryZc32YPIw0ky9cqCpDtClgKj7C9PKoKDfalRdRn_eQbs0bM2_-74oOcQwZgvzrBdC9L8xhRHX3dppx51pVDaDCAIcUNZsC-pOJrW_66t5ja7kOAqspMoJN2Nbvk2G6waLXvfKyYtTxlzi3U9chv_tG16cft6CnpO2p_qAgJTGFLTUH4Z5n7yJbYbGeYIzBZECet7dRcBn1jnAoYXGzSQBwFFM_Bm25NCGPC32eEQ8HFf3V4Uw",
  e: "AQAB",
  kid: KID,
  alg: "RS256",
  use: "sig",
};

const privateJwk: JWK = {
  ...publicJwk,
  d: "WTqm4KMQiJno8Bu8RaLs2mnoD2Oe-kJ7JIu-aiOg4Htk5vSjSId0LuRPu789TTwaNQjQku1YlBSH555Za5M7M3NUozqJpNvu5amqffyQzU-aJFCTBKFVxIp9iJuvEgI1Tr0EZ0n-dI38oPQ4XgROKXPTXakj8mbMCR5rirVQDlLIKaK2pvIyJAOmUUp71gUfGbMM_fke_VqHsHEELYIAi1i_giciO5s48WSWFT6g18IqKBhvCxX2J7nkLcqXamRn3SWoYxpP_z3AMg7pKu2QhTtsLHocTmyAjIMvn47bo6X0idEfoOBBXZY_1HUwPRkHQseys91UE4NRBVedGQXZuQ",
  p: "_k3Q0w8ES9f0tONxzkCBl-uFr8JFLbgSMTXOUWK3oo-Hp8vkPdLJMhWM7QH1vXyqd_i503wVbMv5JQp7Q_su93O0Qp0BhVdPU1YToBpi7jVEabyRnEQUCcn5mnMNJWovVvvTTLUlMyxRiJKJkJMIXoOAfkS2B7EnF5KjDw-isqc",
  q: "xDhtv9HpHWnC6p3ByGCV4xti3hFDcHWIrKwD5CLRlzgvU4dca7k69_EkwI-x3hmMM61xtYYLZFWrUXn1afq3SXfeS6zz9GfdhMVOQ54OoiNIToI8IUPshQweuQ-UNE5IShoATbfellgJOEO6XeRVUqBWruoK_3amttaklXoL3nU",
  dp: "F71f7zQJrKLeXzyUVTLEZlBATKYQGzKB0EI7nnFevzgy68Em73aL_bbxTvbN4ACRUV3QyyNcRKnN-l0-IJyER-lvPIC3saDy8M6qSlnsPlyOpGhMF5BrZnaKbJas9X8yKCaeFR0b-ej7O4qiePKg52HTTvZPH-yzv4ma2z8UayU",
  dq: "B-hCO_WokD_f0_aRhZKm16UV4d8OOazy2gqAiaQBkDd6aMJOriSjxLQaCAyCXXHoHXkC2Q7SzLNLGRhyFFg_JJ3I_oG0vwekfKI62iy3aD9Fvawv4iNLl7z6S_jdvxHchefwVTFwrdxUWskX7Iq0CYVemOPjl5HffATAUym86rU",
  qi: "-t4zj-6GUbBv3JAVeLL4JXK0kNlkvp23F-dg4i40THOtlAbuCc5rq7WYDivw7eDq-Z9lbbjOcjspo8rk49GsKFblgYUVCfmdl8hRYyouNs_eg-yqJtCEakGA5hf_kGaIh_9-rIHooZl-XxV7edRFRf6c7Z0V5ehXMpYinl-ZmZo",
};

/** No-op Firebase Admin effects for test workers and test Durable Objects. */
export const testFirebaseAdmin: FirebaseAdminEffects = {
  notifyUser: () => Promise.resolve(),
};

/** Build a local test Worker and game objects with test tokens and no push delivery. */
export function createTestEngine<TEnv extends object>(config: EngineConfig<TEnv>): Engine<TEnv> {
  return buildEngine(config, { auth: testVerifier(), firebaseAdmin: () => testFirebaseAdmin });
}

/** Verify the local test tokens issued by this package. */
export function testVerifier(): TokenVerifier {
  const keys = createLocalJWKSet({ keys: [publicJwk] });
  const issuer = TEST_ISSUER;
  return {
    async verify(token: string): Promise<AuthClaims> {
      let payload: Awaited<ReturnType<typeof jwtVerify>>["payload"];
      try {
        ({ payload } = await jwtVerify(token, keys, { issuer, audience: TEST_PROJECT_ID, algorithms: ["RS256"] }));
      } catch {
        // Deliberately unspecific: signature, expiry, issuer, and audience
        // failures all read the same to a client (re-authenticate).
        throw new AuthError("Invalid or expired token");
      }
      const uid = payload.sub;
      if (typeof uid !== "string" || uid.length === 0) {
        throw new AuthError("Token carries no subject");
      }

      return {
        uid,
        isAnonymous: payload.anonymous === true,
        email: typeof payload.email === "string" ? payload.email : null,
        name: typeof payload.name === "string" ? payload.name : null,
        picture: typeof payload.picture === "string" ? payload.picture : null,
      };
    },
  };
}

export interface TestTokenOptions {
  uid: string;
  anonymous?: boolean;
  email?: string;
  name?: string;
  picture?: string;
  /** Override any registered claim (e.g. an expired `exp`, a wrong `aud`). */
  claims?: Record<string, unknown>;
}

export async function mintTestToken(opts: TestTokenOptions): Promise<string> {
  const key = await importJWK(privateJwk, "RS256");
  const jwt = new SignJWT({
    anonymous: opts.anonymous === true,
    ...(opts.email !== undefined ? { email: opts.email } : {}),
    ...(opts.name !== undefined ? { name: opts.name } : {}),
    ...(opts.picture !== undefined ? { picture: opts.picture } : {}),
    ...opts.claims,
  })
    .setProtectedHeader({ alg: "RS256", kid: KID })
    .setSubject(opts.uid)
    .setIssuer((opts.claims?.iss as string) ?? TEST_ISSUER)
    .setAudience((opts.claims?.aud as string) ?? TEST_PROJECT_ID)
    .setIssuedAt()
    .setExpirationTime((opts.claims?.exp as number) ?? "1h");
  return await jwt.sign(key);
}

/** Authorization header for a minted token. */
export async function testBearer(opts: TestTokenOptions): Promise<Record<string, string>> {
  return { authorization: `Bearer ${await mintTestToken(opts)}` };
}

/**
 * Headers for an authenticated JSON mutation.
 */
export async function testMutationHeaders(opts: TestTokenOptions): Promise<Record<string, string>> {
  return {
    ...(await testBearer(opts)),
    "content-type": "application/json",
  };
}

export interface FakeCommerceEvidence {
  transactionId: string;
  providerReference: string;
  accountId: string;
  state?: CommerceTransactionState;
  purchasedAt?: number;
  validFrom?: number;
  validUntil?: number;
  kind?: "oneTime" | "subscription";
  requiresAcknowledgement?: boolean;
  sealedProviderState?: string;
  /** The transaction this one replaced, as Play's `linkedPurchaseToken`. */
  replaces?: string;
  /** Answer as a provider that read the purchase and will never accept it. */
  refusal?: string;
}

/**
 * A fake provider with the controls a lifecycle test needs.
 *
 * Reconciliation and acknowledgement are the two places where the engine
 * depends on a provider doing something later, so a fake that cannot fail,
 * stall, or refuse to answer cannot prove either of them works.
 */
export interface FakeCommerceProvider extends CommerceProvider<unknown> {
  /** Current provider truth per transaction, returned by the next refresh.
   * A transaction absent from here is one the provider will not answer for. */
  readonly transactions: Map<string, Partial<VerifiedCommerceTransaction>>;
  /** Every transaction this provider was asked to acknowledge, in order. */
  readonly acknowledged: string[];
  /** Requested transaction identities in order. */
  readonly refreshes: string[];
  /** Make the next `refresh` call throw, as a provider outage does. */
  failNextRefresh(message?: string): void;
  /** Make every `acknowledge` throw until cleared. */
  failAcknowledgement(message?: string): void;
  clearFailures(): void;
  /** One entry per checkout session the provider actually opened. A replayed
   * operation identity must not add one. */
  readonly checkouts: { accountId: string; providerReference: string; operationId: string; url: string }[];
  /** Report this provider customer on the next checkout instead of the
   * account's usual one, as a provider confusing two customers would. */
  reportProviderAccount(providerAccountId: string): void;
}

/** Deterministic provider for commerce lifecycle and implementor conformance tests. */
export function fakeCommerceProvider(
  products: readonly (CommerceProduct & { kind?: "oneTime" | "subscription" })[],
  now: () => number = Date.now,
  /** The provider key. Give a sweep test its own, so the reconciliation queue
   * it reasons about holds only the rows that test seeded. */
  key = "fake",
): FakeCommerceProvider {
  const registered = new Map(products.map((product) => [product.providerReference, product] as const));
  const events = new Map<string, VerifiedCommerceEvent>();
  const transactions = new Map<string, Partial<VerifiedCommerceTransaction>>();
  const acknowledged: string[] = [];
  const refreshes: string[] = [];
  const checkouts: { accountId: string; providerReference: string; operationId: string; url: string }[] = [];
  let refreshFailure: string | null = null;
  let acknowledgementFailure: string | null = null;
  let providerAccountOverride: string | null = null;
  // The evidence names what was bought, as a Play token does, and the claim's
  // offer does not get a say: a store SDK may not know it.
  const verified = (evidence: Partial<FakeCommerceEvidence>, withLifecycle: boolean): VerifiedCommerceTransaction => {
    if (typeof evidence.refusal === "string") throw new ProviderRefusal(evidence.refusal);
    if (typeof evidence.providerReference !== "string" || !registered.has(evidence.providerReference)) throw new Error("fake commerce evidence has an unknown product");
    if (typeof evidence.transactionId !== "string" || evidence.transactionId.length === 0) throw new Error("fake commerce evidence needs a transactionId");
    const instant = now();
    return {
      providerTransactionId: evidence.transactionId,
      providerReference: evidence.providerReference,
      kind: evidence.kind ?? registered.get(evidence.providerReference)?.kind ?? "oneTime",
      state: evidence.state ?? "active",
      purchasedAt: evidence.purchasedAt ?? instant,
      validFrom: evidence.validFrom ?? instant,
      ...(evidence.validUntil === undefined ? {} : { validUntil: evidence.validUntil }),
      ...(evidence.replaces === undefined ? {} : { replacesProviderTransactionId: evidence.replaces }),
      ...(withLifecycle && evidence.requiresAcknowledgement !== undefined ? { requiresAcknowledgement: evidence.requiresAcknowledgement } : {}),
      ...(withLifecycle && evidence.sealedProviderState !== undefined ? { sealedProviderState: evidence.sealedProviderState } : {}),
    };
  };
  return {
    key,
    transactions,
    acknowledged,
    refreshes,
    failNextRefresh(message = "fake provider is unavailable") {
      refreshFailure = message;
    },
    failAcknowledgement(message = "fake provider refused the acknowledgement") {
      acknowledgementFailure = message;
    },
    clearFailures() {
      refreshFailure = null;
      acknowledgementFailure = null;
    },
    checkouts,
    reportProviderAccount(providerAccountId: string) {
      providerAccountOverride = providerAccountId;
    },
    refresh: async (_env, reference) => {
      refreshes.push(reference.providerTransactionId);
      if (refreshFailure !== null) {
        const message = refreshFailure;
        refreshFailure = null;
        throw new Error(message);
      }
      const current = transactions.get(reference.providerTransactionId);
      if (!current) throw new Error("Unknown purchase");
      const instant = now();
      return {
        providerTransactionId: reference.providerTransactionId,
        providerReference: current.providerReference ?? reference.providerReference,
        kind: current.kind ?? reference.kind,
        state: current.state ?? "active",
        purchasedAt: current.purchasedAt ?? instant,
        validFrom: current.validFrom ?? instant,
        ...(current.validUntil === undefined ? {} : { validUntil: current.validUntil }),
        ...(current.requiresAcknowledgement === undefined ? {} : { requiresAcknowledgement: current.requiresAcknowledgement }),
        ...(current.sealedProviderState === undefined ? {} : { sealedProviderState: current.sealedProviderState }),
      };
    },
    acknowledge: async (_env, transaction): Promise<void> => {
      if (acknowledgementFailure !== null) throw new Error(acknowledgementFailure);
      acknowledged.push(transaction.providerTransactionId);
    },
    products: async (_env, providerReferences) => providerReferences.flatMap((id) => (registered.get(id) === undefined ? [] : [registered.get(id) as CommerceProduct])),
    verifyClaim: async (_env, input): Promise<VerifiedCommerceTransaction> => {
      const evidence = input.evidence as Partial<FakeCommerceEvidence> | null;
      if (evidence === null || typeof evidence !== "object") throw new Error("fake commerce evidence must be an object");
      if (evidence.accountId !== input.accountId) throw new Error("fake commerce evidence belongs to another account");
      return verified(evidence, true);
    },
    /** The body is the evidence plus an `eventId`. `accountId` may be left
     * out, as Play leaves it out of a resubscription made in the Play Store,
     * and `ignore: true` is a notification about no purchase at all. */
    verifyWebhook: async (_env, request) => {
      const body = (await request.json()) as Partial<FakeCommerceEvidence> & { eventId?: string; ignore?: boolean };
      if (typeof body.eventId !== "string" || body.eventId.length === 0) {
        throw new Error("fake commerce webhook needs an eventId");
      }
      if (body.ignore === true) return null;
      const transaction = verified(body, false);
      events.set(body.eventId, { ...(typeof body.accountId === "string" ? { accountId: body.accountId } : {}), transaction });
      return { providerEventId: body.eventId, kind: "fake", reference: body.eventId };
    },
    resolveNotification: async (_env, notice) => events.get(notice.reference) ?? null,
    createCheckout: async (_env, input) => {
      // A real storefront opens a NEW session per call. Keeping that true here
      // is what lets a test tell a replayed operation identity from a second
      // session that merely happens to address the same offer.
      const url = `https://checkout.example/session/${crypto.randomUUID()}?account=${encodeURIComponent(input.accountId)}&product=${encodeURIComponent(input.providerReference)}&return=${encodeURIComponent(input.returnUrl)}`;
      checkouts.push({ accountId: input.accountId, providerReference: input.providerReference, operationId: input.operationId, url });
      const providerAccountId = providerAccountOverride ?? input.providerAccountId ?? `fake:${input.accountId}`;
      providerAccountOverride = null;
      return { url, providerAccountId, expiresAt: input.expiresAt };
    },
    management: async (_env, accountId, providerAccountId, returnUrl) => ({
      url: `https://checkout.example/manage?account=${encodeURIComponent(accountId)}&customer=${encodeURIComponent(providerAccountId)}&return=${encodeURIComponent(returnUrl)}`,
    }),
  };
}

/**
 * Adds a fresh `creationId` to a game-creation body that does not already
 * carry one.
 *
 * Game creation is operation-specifically idempotent: `POST /games` and
 * `POST /games/solo` bind the caller, this identity, and a fingerprint of the
 * creation inputs, so a retry returns the original game instead of creating --
 * or commercially counting -- a second one. A test that is not about that
 * binding still has to send an identity, and wants a different one each time.
 *
 * `POST /games/local` is deliberately absent: an imported game carries the
 * device's own `gameId` as its whole identity and takes no `creationId`.
 */
/**
 * Provision the account a commerce test is about.
 *
 * The ledger refuses to write for an account that does not exist, because a
 * provider notification names an account from its own metadata and that
 * metadata outlives an erasure. Anything reaching the ledger through the API
 * has already been provisioned by the auth middleware; a test calling the
 * ledger directly has to say so itself.
 */
export async function testAccount(d1: D1Database, userId: string, now = Date.now()): Promise<string> {
  await orm(d1)
    .insert(users)
    .values({
      id: userId,
      username: userId,
      email: null,
      displayName: userId,
      avatarUrl: null,
      isAnonymous: false,
      createdAt: now,
      updatedAt: now,
    })
    .onConflictDoNothing();
  return userId;
}

export function withCreationId(method: string, path: string, body: unknown): unknown {
  if (method !== "POST" || (path !== "/games" && path !== "/games/solo")) return body;
  if (body === null || typeof body !== "object" || "creationId" in body) return body;
  return { creationId: crypto.randomUUID(), ...body };
}
