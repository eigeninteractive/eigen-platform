import { deliverCommerce } from "./deliver-commerce.js";
/**
 * The Google Play adapter against a scripted Play Developer API.
 *
 * The risks here are the ones Play's refund policy creates: an acknowledgement
 * that never happens loses the purchase after three days, and an
 * acknowledgement that happens before the grant is durable loses it the other
 * way. So the adapter must report `requiresAcknowledgement` honestly, carry the
 * purchase token forward so the engine can retry, and never put that token
 * anywhere a log would see it.
 */

import { base64url, exportJWK, generateKeyPair, SignJWT } from "jose";
import { afterEach, beforeAll, describe, expect, it, vi } from "vitest";
import { resolveCommerce } from "../src/commerce/catalog.js";
import { ProviderRefusal } from "../src/commerce/provider-kit.js";
import { googlePlayCommerceProvider, googlePlaySubscriptionReference } from "../src/commerce/providers/google-play.js";
import type { VerifiedCommerceTransaction } from "../src/commerce/types.js";

// A throwaway PKCS#8 RSA key, generated for this test and used nowhere else:
// the adapter signs a service-account assertion with it, so the test needs a
// real key to prove the OAuth exchange happens at all.
let cachedKey: string | null = null;
async function testPrivateKey(): Promise<string> {
  if (cachedKey !== null) return cachedKey;
  const pair = (await crypto.subtle.generateKey({ name: "RSASSA-PKCS1-v1_5", modulusLength: 2048, publicExponent: new Uint8Array([1, 0, 1]), hash: "SHA-256" }, true, ["sign", "verify"])) as CryptoKeyPair;
  const pkcs8 = new Uint8Array((await crypto.subtle.exportKey("pkcs8", pair.privateKey)) as ArrayBuffer);
  const base64 = btoa(String.fromCharCode(...pkcs8)).replace(/(.{64})/g, "$1\n");
  cachedKey = `-----BEGIN PRIVATE KEY-----\n${base64}\n-----END PRIVATE KEY-----`;
  return cachedKey;
}

const NOW = 1_700_000_000_000;
const TOKEN_KEY = base64url.encode(new Uint8Array(32).fill(7));
const digest = async (token: string) => base64url.encode(new Uint8Array(await crypto.subtle.digest("SHA-256", new TextEncoder().encode(token))));
const reference = (transaction: VerifiedCommerceTransaction) => ({ ...transaction, accountId: "alice", acknowledgementPending: transaction.requiresAcknowledgement === true });
const SERVICE_ACCOUNT = "svc@example.iam.gserviceaccount.com";
const RTDN_URL = "https://worker.example/api/commerce/google_play/webhook";

// Stands in for Google's push signer: the scripted certs endpoint serves its
// public half, and each notification carries a token it signed.
let googleSigner: CryptoKey;
let googleCerts: { keys: Record<string, unknown>[] };
let delivery: string;

/** A Pub/Sub push token, as Google mints one for a subscription delivering as
 * `email` to `audience`. */
async function pushToken(claims: Record<string, unknown> = {}, signer = googleSigner): Promise<string> {
  const issuedAt = Math.floor(NOW / 1000) - 60;
  return await new SignJWT({ iss: "https://accounts.google.com", aud: RTDN_URL, iat: issuedAt, exp: issuedAt + 3600, email: SERVICE_ACCOUNT, email_verified: true, ...claims }).setProtectedHeader({ alg: "RS256", kid: "google-1" }).sign(signer);
}

beforeAll(async () => {
  const pair = await generateKeyPair("RS256");
  googleSigner = pair.privateKey;
  googleCerts = { keys: [{ ...(await exportJWK(pair.publicKey)), kid: "google-1", alg: "RS256", use: "sig" }] };
  delivery = await pushToken();
});

function makeProviderSync() {
  return googlePlayCommerceProvider<unknown>({ packageName: () => "com.example.game", serviceAccountEmail: () => undefined, serviceAccountPrivateKey: () => undefined, purchaseTokenKey: () => TOKEN_KEY });
}

async function makeProvider() {
  return googlePlayCommerceProvider<unknown>({
    packageName: () => "com.example.game",
    serviceAccountEmail: () => SERVICE_ACCOUNT,
    serviceAccountPrivateKey: () => cachedKey as string,
    purchaseTokenKey: () => TOKEN_KEY,
    now: () => NOW,
  });
}

function scriptFetch(routes: Record<string, unknown>): { seen: string[]; tokenCalls: number } {
  const state = { seen: [] as string[], tokenCalls: 0 };
  vi.stubGlobal("fetch", async (input: Request | string | URL, init?: RequestInit) => {
    const request = input instanceof Request ? input : new Request(input, init);
    const url = new URL(request.url);
    if (url.href === "https://www.googleapis.com/oauth2/v3/certs") {
      return new Response(JSON.stringify(googleCerts), { headers: { "content-type": "application/json" } });
    }
    if (url.hostname === "oauth2.googleapis.com") {
      state.tokenCalls += 1;
      return new Response(JSON.stringify({ access_token: "ya29.test", expires_in: 3600 }), { headers: { "content-type": "application/json" } });
    }
    state.seen.push(`${request.method} ${url.pathname}`);
    const body = routes[url.pathname];
    if (body === undefined) return new Response("not found", { status: 404 });
    if (body === null) return new Response(null, { status: 204 });
    if (body instanceof Response) return body;
    return new Response(JSON.stringify(body), { headers: { "content-type": "application/json" } });
  });
  return state;
}

const PRODUCT_PATH = "/androidpublisher/v3/applications/com.example.game/purchases/productsv2/tokens/tok_1";
const PRODUCT_ACKNOWLEDGE_PATH = "/androidpublisher/v3/applications/com.example.game/purchases/products/supporter_once/tokens/tok_1:acknowledge";
const SUBSCRIPTION_PATH = "/androidpublisher/v3/applications/com.example.game/purchases/subscriptionsv2/tokens/tok_sub";

/** A `productsv2` purchase of one product. */
const productPurchase = (purchaseState: string, overrides: Record<string, unknown> = {}) => ({
  productLineItem: [{ productId: "supporter_once", productOfferDetails: { quantity: 1, refundableQuantity: 1 } }],
  purchaseStateContext: { purchaseState },
  acknowledgementState: "ACKNOWLEDGEMENT_STATE_ACKNOWLEDGED",
  purchaseCompletionTime: "2023-11-03T08:26:40Z",
  orderId: "GPA.1",
  obfuscatedExternalAccountId: "alice",
  ...overrides,
});

/** A notification as Pub/Sub pushes it, delivered with `token`. */
const notify = (notification: Record<string, unknown>, messageId = "msg-1", token: string | null = delivery) =>
  new Request(RTDN_URL, {
    method: "POST",
    headers: token === null ? {} : { authorization: `Bearer ${token}` },
    body: JSON.stringify({ message: { data: btoa(JSON.stringify({ packageName: "com.example.game", ...notification })), messageId } }),
  });

afterEach(() => vi.unstubAllGlobals());

describe("google play one-time purchases", () => {
  it("keeps the token out of the normalized transaction while retaining a handle for acknowledgement", async () => {
    await testPrivateKey();
    scriptFetch({ [PRODUCT_PATH]: productPurchase("PURCHASED", { acknowledgementState: "ACKNOWLEDGEMENT_STATE_PENDING" }) });
    const provider = await makeProvider();
    const verified = await provider.verifyClaim(null, { accountId: "alice", expectedProviderReference: "supporter_once", evidence: { purchaseToken: "tok_1" } });
    expect(verified).toMatchObject({ providerTransactionId: await digest("tok_1"), providerReference: "supporter_once", kind: "oneTime", state: "active", purchasedAt: Date.parse("2023-11-03T08:26:40Z"), requiresAcknowledgement: true });
    expect(JSON.stringify(verified)).not.toContain("tok_1");
    expect(verified.sealedProviderState?.split(".")).toHaveLength(5);
    const retried = await provider.verifyClaim(null, { accountId: "alice", expectedProviderReference: "supporter_once", evidence: { purchaseToken: "tok_1" } });
    expect(retried.providerTransactionId).toBe(verified.providerTransactionId);
    expect(retried.sealedProviderState).not.toBe(verified.sealedProviderState);
  });

  it.each([
    ["PURCHASED", "active"],
    ["PENDING", "pending"],
    ["CANCELLED", "revoked"],
  ])("maps %s onto %s", async (purchaseState, expected) => {
    await testPrivateKey();
    scriptFetch({ [PRODUCT_PATH]: productPurchase(purchaseState) });
    const verified = await (await makeProvider()).verifyClaim(null, { accountId: "alice", expectedProviderReference: "supporter_once", evidence: { purchaseToken: "tok_1" } });
    expect(verified.state).toBe(expected);
    expect(verified.requiresAcknowledgement).toBe(false);
  });

  it("preserves a goodwill refund without a revocation", async () => {
    await testPrivateKey();
    scriptFetch({ [PRODUCT_PATH]: productPurchase("PURCHASED") });
    const provider = await makeProvider();
    const purchase = await provider.verifyClaim(null, { accountId: "alice", expectedProviderReference: "supporter_once", evidence: { purchaseToken: "tok_1" } });
    scriptFetch({ [PRODUCT_PATH]: productPurchase("PURCHASED", { productLineItem: [{ productId: "supporter_once", productOfferDetails: { refundableQuantity: 0 } }] }) });
    expect(await provider.refresh?.(null, reference(purchase))).toMatchObject({ state: "active" });
  });

  it("reports the product Play says was bought, not the one the claim named", async () => {
    await testPrivateKey();
    scriptFetch({ [PRODUCT_PATH]: productPurchase("PURCHASED", { productLineItem: [{ productId: "supporter_plus" }] }) });
    const verified = await (await makeProvider()).verifyClaim(null, { accountId: "alice", expectedProviderReference: "supporter_once", evidence: { purchaseToken: "tok_1" } });
    expect(verified.providerReference).toBe("supporter_plus");
  });

  it("refuses a purchase of several products, which no one offer describes", async () => {
    await testPrivateKey();
    scriptFetch({ [PRODUCT_PATH]: productPurchase("PURCHASED", { productLineItem: [{ productId: "supporter_once" }, { productId: "supporter_plus" }] }) });
    await expect((await makeProvider()).verifyClaim(null, { accountId: "alice", expectedProviderReference: "supporter_once", evidence: { purchaseToken: "tok_1" } })).rejects.toThrow(ProviderRefusal);
  });

  it.each(["mallory", undefined])("refuses a token with account binding %s", async (owner) => {
    await testPrivateKey();
    scriptFetch({ [PRODUCT_PATH]: productPurchase("PURCHASED", { obfuscatedExternalAccountId: owner }) });
    const provider = await makeProvider();
    await expect(provider.verifyClaim(null, { accountId: "alice", expectedProviderReference: "supporter_once", evidence: { purchaseToken: "tok_1" } })).rejects.toThrow(ProviderRefusal);
  });

  it("acknowledges through the v1 product path and reuses one access token", async () => {
    await testPrivateKey();
    const state = scriptFetch({ [PRODUCT_ACKNOWLEDGE_PATH]: null, [PRODUCT_PATH]: productPurchase("PURCHASED", { acknowledgementState: "ACKNOWLEDGEMENT_STATE_PENDING" }) });
    const provider = await makeProvider();
    const verified = await provider.verifyClaim(null, { accountId: "alice", expectedProviderReference: "supporter_once", evidence: { purchaseToken: "tok_1" } });
    await expect(provider.acknowledge?.(null, { ...reference(verified), providerTransactionId: await digest("other") })).rejects.toThrow(/different transaction/);
    await provider.acknowledge?.(null, reference(verified));
    expect(state.seen).toContain(`POST ${PRODUCT_ACKNOWLEDGE_PATH}`);
    // Minting is an RS256 signature plus a round trip; once per isolate.
    expect(state.tokenCalls).toBe(1);
  });

  it("reports an empty acknowledgement error as retryable", async () => {
    await testPrivateKey();
    scriptFetch({ [PRODUCT_PATH]: productPurchase("PURCHASED"), [PRODUCT_ACKNOWLEDGE_PATH]: new Response(null, { status: 503, headers: { "content-length": "0" } }) });
    const provider = await makeProvider();
    const verified = await provider.verifyClaim(null, { accountId: "alice", expectedProviderReference: "supporter_once", evidence: { purchaseToken: "tok_1" } });
    await expect(provider.acknowledge?.(null, reference(verified))).rejects.toThrow(/503/);
  });
});

describe("google play subscriptions", () => {
  const purchase = (subscriptionState: string, acknowledgementState = "ACKNOWLEDGEMENT_STATE_ACKNOWLEDGED") => ({
    subscriptionState,
    acknowledgementState,
    startTime: "2026-09-01T00:00:00Z",
    externalAccountIdentifiers: { obfuscatedExternalAccountId: "alice" },
    lineItems: [{ productId: "pro", expiryTime: "2026-10-01T00:00:00Z", offerDetails: { basePlanId: "monthly" } }],
  });

  it.each([
    ["SUBSCRIPTION_STATE_ACTIVE", "active"],
    ["SUBSCRIPTION_STATE_IN_GRACE_PERIOD", "grace"],
    ["SUBSCRIPTION_STATE_PENDING", "pending"],
    ["SUBSCRIPTION_STATE_PENDING_PURCHASE_CANCELED", "expired"],
    // Play's CANCELED means "will not renew", and it keeps serving until
    // expiry. validUntil is what actually ends it.
    ["SUBSCRIPTION_STATE_CANCELED", "active"],
    ["SUBSCRIPTION_STATE_ON_HOLD", "suspended"],
    ["SUBSCRIPTION_STATE_PAUSED", "suspended"],
    ["SUBSCRIPTION_STATE_EXPIRED", "expired"],
  ])("maps %s onto %s", async (playState, expected) => {
    await testPrivateKey();
    scriptFetch({ [SUBSCRIPTION_PATH]: purchase(playState) });
    const provider = await makeProvider();
    const verified = await provider.verifyClaim(null, { accountId: "alice", expectedProviderReference: "pro:monthly", evidence: { purchaseToken: "tok_sub" } });
    expect(verified.state).toBe(expected);
    expect(verified.validUntil).toBe(Date.parse("2026-10-01T00:00:00Z"));
  });

  it("ends access immediately if a canceled subscription is past its paid period", async () => {
    await testPrivateKey();
    scriptFetch({
      [SUBSCRIPTION_PATH]: {
        ...purchase("SUBSCRIPTION_STATE_CANCELED"),
        startTime: "2023-10-01T00:00:00Z",
        lineItems: [{ productId: "pro", expiryTime: "2023-11-01T00:00:00Z", offerDetails: { basePlanId: "monthly" } }],
      },
    });
    const verified = await (await makeProvider()).verifyClaim(null, { accountId: "alice", expectedProviderReference: "pro:monthly", evidence: { purchaseToken: "tok_sub" } });
    expect(verified.state).toBe("expired");
  });

  it("names a subscription by product and base plan, never by offer", async () => {
    await testPrivateKey();
    scriptFetch({ [SUBSCRIPTION_PATH]: { ...purchase("SUBSCRIPTION_STATE_ACTIVE"), lineItems: [{ productId: "pro", expiryTime: "2026-10-01T00:00:00Z", offerDetails: { basePlanId: "monthly", offerId: "free-trial" } }] } });
    const provider = await makeProvider();
    const verified = await provider.verifyClaim(null, { accountId: "alice", expectedProviderReference: "pro:monthly", evidence: { purchaseToken: "tok_sub" } });
    // A free trial is a price on the monthly plan, not a different thing bought.
    expect(verified.providerReference).toBe("pro:monthly");
    expect(googlePlaySubscriptionReference("pro", "monthly")).toBe("pro:monthly");
  });

  it("reads a subscription by the reference's shape, and reports the plan Play says, not the one named", async () => {
    await testPrivateKey();
    const state = scriptFetch({ [SUBSCRIPTION_PATH]: { ...purchase("SUBSCRIPTION_STATE_ACTIVE"), lineItems: [{ productId: "pro", expiryTime: "2026-10-01T00:00:00Z", offerDetails: { basePlanId: "yearly" } }] } });
    // The device saw product `pro` and guessed monthly; the evidence carries no
    // kind, because the device need not know one.
    const verified = await (await makeProvider()).verifyClaim(null, { accountId: "alice", expectedProviderReference: "pro:monthly", evidence: { purchaseToken: "tok_sub" } });
    expect(state.seen).toEqual([`GET ${SUBSCRIPTION_PATH}`]);
    expect(verified).toMatchObject({ kind: "subscription", providerReference: "pro:yearly" });
  });

  describe("the token a deferred plan change issues, which swaps its line item at renewal", () => {
    // Play's documented shapes for the new token: before renewal the old item
    // still serves with a future expiry and names its replacement, and the new
    // item has no expiry; after renewal the old item's expiry is past and the
    // new one's is in the future. The test clock is 2023-11-14.
    const deferred = (lineItems: unknown[]) => ({ ...purchase("SUBSCRIPTION_STATE_ACTIVE"), lineItems });
    const monthly = { productId: "pro", offerDetails: { basePlanId: "monthly" } };
    const yearly = { productId: "pro", offerDetails: { basePlanId: "yearly" } };

    it("serves the old plan until renewal, in either item order", async () => {
      await testPrivateKey();
      const before = [{ ...monthly, expiryTime: "2026-10-01T00:00:00Z", deferredItemReplacement: { productId: "pro" } }, yearly];
      for (const lineItems of [before, [...before].reverse()]) {
        scriptFetch({ [SUBSCRIPTION_PATH]: deferred(lineItems) });
        const verified = await (await makeProvider()).verifyClaim(null, { accountId: "alice", expectedProviderReference: "pro:yearly", evidence: { purchaseToken: "tok_sub" } });
        expect(verified).toMatchObject({ providerReference: "pro:monthly", validUntil: Date.parse("2026-10-01T00:00:00Z") });
      }
    });

    it("still serves the old plan if Play has already dated the new item", async () => {
      // Play's docs disagree on when the new item gets its expiry; a waiting
      // replacement must not read as a second, add-on item either way.
      await testPrivateKey();
      scriptFetch({
        [SUBSCRIPTION_PATH]: deferred([
          { ...monthly, expiryTime: "2026-10-01T00:00:00Z", deferredItemReplacement: { productId: "pro" } },
          { ...yearly, expiryTime: "2027-10-01T00:00:00Z" },
        ]),
      });
      const verified = await (await makeProvider()).verifyClaim(null, { accountId: "alice", expectedProviderReference: "pro:yearly", evidence: { purchaseToken: "tok_sub" } });
      expect(verified).toMatchObject({ providerReference: "pro:monthly", validUntil: Date.parse("2026-10-01T00:00:00Z") });
    });

    it("serves the new plan once the replacement has taken effect", async () => {
      await testPrivateKey();
      scriptFetch({
        [SUBSCRIPTION_PATH]: deferred([
          { ...monthly, expiryTime: "2023-11-01T00:00:00Z" },
          { ...yearly, expiryTime: "2024-11-01T00:00:00Z" },
        ]),
      });
      const verified = await (await makeProvider()).verifyClaim(null, { accountId: "alice", expectedProviderReference: "pro:yearly", evidence: { purchaseToken: "tok_sub" } });
      expect(verified).toMatchObject({ providerReference: "pro:yearly", validUntil: Date.parse("2024-11-01T00:00:00Z") });
    });
  });

  it("answers an expired multi-item purchase with the item that served last", async () => {
    await testPrivateKey();
    scriptFetch({
      [SUBSCRIPTION_PATH]: {
        ...purchase("SUBSCRIPTION_STATE_EXPIRED"),
        lineItems: [
          { productId: "pro", expiryTime: "2023-01-01T00:00:00Z", offerDetails: { basePlanId: "monthly" } },
          { productId: "pro", expiryTime: "2023-06-01T00:00:00Z", offerDetails: { basePlanId: "yearly" } },
        ],
      },
    });
    const verified = await (await makeProvider()).verifyClaim(null, { accountId: "alice", expectedProviderReference: "pro:yearly", evidence: { purchaseToken: "tok_sub" } });
    expect(verified).toMatchObject({ providerReference: "pro:yearly", state: "expired" });
  });

  it("refuses add-on subscriptions rather than granting only the first item", async () => {
    await testPrivateKey();
    scriptFetch({
      [SUBSCRIPTION_PATH]: {
        ...purchase("SUBSCRIPTION_STATE_ACTIVE"),
        lineItems: [
          { productId: "pro", expiryTime: "2026-10-01T00:00:00Z", offerDetails: { basePlanId: "monthly" } },
          { productId: "themes", expiryTime: "2026-10-01T00:00:00Z", offerDetails: { basePlanId: "monthly" } },
        ],
      },
    });
    await expect((await makeProvider()).verifyClaim(null, { accountId: "alice", expectedProviderReference: "pro:monthly", evidence: { purchaseToken: "tok_sub" } })).rejects.toThrow(ProviderRefusal);
  });

  it("refuses a line item with no base plan rather than guessing one", async () => {
    await testPrivateKey();
    scriptFetch({ [SUBSCRIPTION_PATH]: { ...purchase("SUBSCRIPTION_STATE_ACTIVE"), lineItems: [{ productId: "pro", expiryTime: "2026-10-01T00:00:00Z" }] } });
    await expect((await makeProvider()).verifyClaim(null, { accountId: "alice", expectedProviderReference: "pro:monthly", evidence: { purchaseToken: "tok_sub" } })).rejects.toThrow(/no base plan/);
  });

  it("acknowledges on the v1 subscriptions resource, which is the only one that can", async () => {
    // `subscriptionsv2` has get, cancel, defer and revoke, and no acknowledge:
    // posting there is a 404, and an unacknowledged subscription is refunded.
    await testPrivateKey();
    const acknowledgePath = "/androidpublisher/v3/applications/com.example.game/purchases/subscriptions/pro/tokens/tok_sub:acknowledge";
    const state = scriptFetch({ [SUBSCRIPTION_PATH]: purchase("SUBSCRIPTION_STATE_ACTIVE"), [acknowledgePath]: null });
    const provider = await makeProvider();
    const verified = await provider.verifyClaim(null, { accountId: "alice", expectedProviderReference: "pro:monthly", evidence: { purchaseToken: "tok_sub" } });
    await provider.acknowledge?.(null, reference(verified));
    expect(state.seen).toEqual([`GET ${SUBSCRIPTION_PATH}`, `POST ${acknowledgePath}`]);
  });

  it("needs acknowledgement while Play is still waiting to be told", async () => {
    await testPrivateKey();
    scriptFetch({ [SUBSCRIPTION_PATH]: purchase("SUBSCRIPTION_STATE_ACTIVE", "ACKNOWLEDGEMENT_STATE_PENDING") });
    const provider = await makeProvider();
    const verified = await provider.verifyClaim(null, { accountId: "alice", expectedProviderReference: "pro:monthly", evidence: { purchaseToken: "tok_sub" } });
    expect(verified.requiresAcknowledgement).toBe(true);
  });
});

describe("google play notifications", () => {
  it("treats a developer notification as a signal and reads the purchase back", async () => {
    await testPrivateKey();
    scriptFetch({
      [SUBSCRIPTION_PATH]: {
        subscriptionState: "SUBSCRIPTION_STATE_ACTIVE",
        acknowledgementState: "ACKNOWLEDGEMENT_STATE_ACKNOWLEDGED",
        startTime: "2026-09-01T00:00:00Z",
        externalAccountIdentifiers: { obfuscatedExternalAccountId: "alice" },
        lineItems: [{ productId: "pro", expiryTime: "2026-10-01T00:00:00Z", offerDetails: { basePlanId: "monthly" } }],
      },
    });
    const provider = await makeProvider();
    const verified = await deliverCommerce(provider, notify({ subscriptionNotification: { purchaseToken: "tok_sub" } }));
    expect(verified).toMatchObject({ providerEventId: "msg-1", accountId: "alice" });
    expect(verified?.transaction).toMatchObject({ state: "active", providerReference: "pro:monthly" });
  });

  it("reads a one-time purchase notification back by its token alone", async () => {
    await testPrivateKey();
    scriptFetch({ [PRODUCT_PATH]: productPurchase("PURCHASED") });
    const verified = await deliverCommerce(await makeProvider(), notify({ oneTimeProductNotification: { notificationType: 1, purchaseToken: "tok_1", sku: "supporter_once" } }));
    expect(verified).toMatchObject({ accountId: "alice", transaction: { providerTransactionId: await digest("tok_1"), providerReference: "supporter_once", state: "active" } });
  });

  it("accepts a full void without needing the original purchase to remain readable", async () => {
    await testPrivateKey();
    scriptFetch({});
    const provider = await makeProvider();
    const job = await provider.verifyWebhook?.(null, notify({ voidedPurchaseNotification: { purchaseToken: "tok_1", productType: 2, refundType: 1 } }));
    if (!job) throw new Error("missing void");
    expect(JSON.stringify(job)).not.toContain("tok_1");
    expect(await provider.resolveNotification?.(null, job)).toEqual({ reversal: await digest("tok_1") });
  });

  it("checks remaining quantity only for a partial void", async () => {
    await testPrivateKey();
    scriptFetch({});
    const provider = await makeProvider();
    const work = await provider.verifyWebhook?.(null, notify({ voidedPurchaseNotification: { purchaseToken: "tok_1", productType: 2, refundType: 2 } }));
    if (!work) throw new Error("missing partial void");
    for (const left of [2, 0]) {
      scriptFetch({ [PRODUCT_PATH]: productPurchase("PURCHASED", { productLineItem: [{ productId: "supporter_once", productOfferDetails: { quantity: 3, refundableQuantity: left } }] }) });
      expect(await provider.resolveNotification?.(null, work)).toEqual(left ? null : { reversal: await digest("tok_1") });
    }
  });

  it("reads a voided subscription back from the subscription API", async () => {
    await testPrivateKey();
    scriptFetch({ [SUBSCRIPTION_PATH]: { subscriptionState: "SUBSCRIPTION_STATE_EXPIRED", startTime: "2026-09-01T00:00:00Z", externalAccountIdentifiers: { obfuscatedExternalAccountId: "alice" }, lineItems: [{ productId: "pro", expiryTime: "2023-11-01T00:00:00Z", offerDetails: { basePlanId: "monthly" } }] } });
    const verified = await deliverCommerce(await makeProvider(), notify({ voidedPurchaseNotification: { purchaseToken: "tok_sub", productType: 1, refundType: 1 } }));
    expect(verified?.transaction).toMatchObject({ kind: "subscription", state: "expired" });
  });

  it("names the token a resubscription replaced, and no account when Play has none", async () => {
    // Resubscribing from the Play Store after a lapse: a new token, linked to
    // the old one, and no obfuscated account id because the app was not there.
    await testPrivateKey();
    scriptFetch({ [SUBSCRIPTION_PATH]: { subscriptionState: "SUBSCRIPTION_STATE_ACTIVE", startTime: "2026-09-01T00:00:00Z", linkedPurchaseToken: "tok_old", lineItems: [{ productId: "pro", expiryTime: "2026-10-01T00:00:00Z", offerDetails: { basePlanId: "monthly" } }] } });
    const verified = await deliverCommerce(await makeProvider(), notify({ subscriptionNotification: { notificationType: 4, purchaseToken: "tok_sub" } }));
    expect(verified).not.toHaveProperty("accountId");
    expect(verified?.transaction).toMatchObject({ providerTransactionId: await digest("tok_sub"), replacesProviderTransactionId: await digest("tok_old") });
  });

  it("answers a console test notification with nothing to record", async () => {
    await testPrivateKey();
    const state = scriptFetch({});
    await expect(deliverCommerce(await makeProvider(), notify({ testNotification: { version: "1.0" } }))).resolves.toBeNull();
    expect(state.seen).toEqual([]);
  });

  it("answers a notification of a kind it does not read with nothing to record", async () => {
    await testPrivateKey();
    const state = scriptFetch({});
    await expect(deliverCommerce(await makeProvider(), notify({}))).resolves.toBeNull();
    expect(state.seen).toEqual([]);
  });
});

describe("google play catalog references", () => {
  it.each([
    ["supporter_once", "oneTime"],
    ["com.example.coins_100", "oneTime"],
    ["pro:monthly", "subscription"],
    ["pro:p1y-auto", "subscription"],
  ] as const)("accepts %s as a %s reference", async (reference, kind) => {
    expect(() => makeProviderSync().validateReference?.(reference, kind)).not.toThrow();
  });

  it.each([
    ["pro", "subscription", /productId:basePlanId/],
    ["pro:", "subscription", /productId:basePlanId/],
    ["pro:Monthly", "subscription", /productId:basePlanId/],
    ["supporter:once", "oneTime", /product id alone/],
    ["Supporter", "oneTime", /not a Play product id/],
  ] as const)("refuses %s as a %s reference", async (reference, kind, message) => {
    expect(() => makeProviderSync().validateReference?.(reference, kind)).toThrow(message);
  });

  it("fails the deploy, not the first purchase, on a subscription missing its base plan", () => {
    const catalog = { free: {}, entitlements: [{ key: "pro" }], offers: [{ key: "pro_monthly", name: "Pro", description: "", kind: "subscription" as const, entitlements: ["pro"], providerReferences: { google_play: "pro" } }] };
    expect(() => resolveCommerce({ catalog, providers: [makeProviderSync()] })).toThrow(/offer pro_monthly has an invalid google_play reference "pro": .*productId:basePlanId/);
  });
});

describe("google play boundaries", () => {
  it("launches no checkout, because the Billing library owns that on the device", async () => {
    const provider = await makeProvider();
    expect(provider.createCheckout).toBeUndefined();
    expect(provider.management).toBeUndefined();
  });
});

describe("google play notification delivery", () => {
  const purchased = { oneTimeProductNotification: { notificationType: 1, purchaseToken: "tok_1" } };

  /** Refused before Play is asked anything: a forged notification costs no
   * API call. */
  async function expectRefused(request: Request) {
    await testPrivateKey();
    const state = scriptFetch({ [PRODUCT_PATH]: productPurchase("PURCHASED") });
    await expect(deliverCommerce(await makeProvider(), request)).rejects.toThrow();
    expect(state.seen).toEqual([]);
  }

  it("reads a notification Pub/Sub delivered as the game's service account", async () => {
    await testPrivateKey();
    scriptFetch({ [PRODUCT_PATH]: productPurchase("PURCHASED") });
    await expect(deliverCommerce(await makeProvider(), notify(purchased))).resolves.toMatchObject({ transaction: { providerTransactionId: await digest("tok_1") } });
  });

  it("refuses a notification with no Pub/Sub token", async () => {
    await expectRefused(notify(purchased, "msg-1", null));
  });

  it("refuses a token Google did not sign", async () => {
    const forger = (await generateKeyPair("RS256")).privateKey;
    await expectRefused(notify(purchased, "msg-1", await pushToken({}, forger)));
  });

  it("refuses a token for another service account, which anyone's subscription could mint", async () => {
    await expectRefused(notify(purchased, "msg-1", await pushToken({ email: "mallory@evil.iam.gserviceaccount.com" })));
    await expectRefused(notify(purchased, "msg-1", await pushToken({ email_verified: false })));
  });

  it("refuses a token minted for another endpoint", async () => {
    await expectRefused(notify(purchased, "msg-1", await pushToken({ aud: "https://elsewhere.example/push" })));
  });

  it("refuses an expired token", async () => {
    const issuedAt = Math.floor(NOW / 1000) - 7200;
    await expectRefused(notify(purchased, "msg-1", await pushToken({ iat: issuedAt, exp: issuedAt + 3600 })));
  });
});

it("checkpoints Play void pages without persisting raw tokens", async () => {
  await testPrivateKey();
  scriptFetch({ "/androidpublisher/v3/applications/com.example.game/purchases/voidedpurchases": { voidedPurchases: [{ purchaseToken: "private-token", orderId: "order", voidedTimeMillis: "123" }], tokenPagination: { nextPageToken: "page2" } } });
  const provider = await makeProvider();
  const page = await provider.recovery?.voids(null, { from: NOW - 3600_000, until: NOW });
  expect(page).toMatchObject({ next: "page2", notifications: [{ kind: "void", reference: await digest("private-token") }] });
  expect(JSON.stringify(page)).not.toContain("private-token");
});
