import { deliverCommerce } from "./deliver-commerce.js";
/**
 * The Stripe adapter against a scripted API.
 *
 * What is worth testing here is the boundary, not Stripe: that a signature is
 * actually checked and actually rejected, that a status Stripe invented maps
 * onto the five states the engine has, and that nothing in a webhook body is
 * believed without reading the object back.
 */

import { afterEach, describe, expect, it, vi } from "vitest";
import { ProviderRefusal } from "../src/commerce/provider-kit.js";
import { stripeCommerceProvider } from "../src/commerce/providers/stripe.js";

const SECRET = "whsec_test_secret";
const config = { secretKey: () => "sk_test", webhookSecret: () => SECRET, now: () => 1_700_000_000_000 };
const provider = stripeCommerceProvider<unknown>(config);

/** Answer each request from a table keyed by the path it asks for. */
function scriptFetch(routes: Record<string, unknown>): string[] {
  const seen: string[] = [];
  vi.stubGlobal("fetch", async (request: Request) => {
    const url = new URL(request.url);
    seen.push(`${request.method} ${url.pathname}`);
    const body = routes[url.pathname];
    if (body === undefined) return new Response("no such object", { status: 404 });
    return new Response(JSON.stringify(body), { status: 200, headers: { "content-type": "application/json" } });
  });
  return seen;
}

async function sign(body: string, timestamp: number, secret = SECRET): Promise<string> {
  const key = await crypto.subtle.importKey("raw", new TextEncoder().encode(secret), { name: "HMAC", hash: "SHA-256" }, false, ["sign"]);
  const mac = await crypto.subtle.sign("HMAC", key, new TextEncoder().encode(`${timestamp}.${body}`));
  return [...new Uint8Array(mac)].map((byte) => byte.toString(16).padStart(2, "0")).join("");
}

/** Basil (2025-03-31) and later: the billing period lives on the line item. */
const subscription = (status: string) => ({
  id: "sub_1",
  metadata: { eigenAccountId: "alice" },
  status,
  customer: "cus_1",
  start_date: 1_699_000_000,
  items: { data: [{ price: { id: "price_pro" }, current_period_start: 1_699_000_000, current_period_end: 1_701_000_000 }] },
});

afterEach(() => vi.unstubAllGlobals());

describe("stripe subscriptions", () => {
  it.each([
    ["active", "active"],
    ["trialing", "active"],
    ["past_due", "grace"],
    ["incomplete", "pending"],
    ["unpaid", "suspended"],
    ["paused", "suspended"],
    ["canceled", "revoked"],
  ])("maps %s onto %s", async (stripeStatus, expected) => {
    scriptFetch({ "/v1/subscriptions/sub_1": subscription(stripeStatus) });
    const verified = await provider.refresh?.(null, { providerTransactionId: "sub_1", accountId: "a", providerReference: "price_pro", kind: "subscription", acknowledgementPending: false });
    expect(verified?.state).toBe(expected);
    expect(verified?.providerReference).toBe("price_pro");
    expect(verified?.providerAccountId).toBe("cus_1");
  });

  it("reads the billing period from the purchased line item", async () => {
    scriptFetch({ "/v1/subscriptions/sub_1": subscription("active") });
    const verified = await provider.refresh?.(null, { providerTransactionId: "sub_1", accountId: "a", providerReference: "price_pro", kind: "subscription", acknowledgementPending: false });
    // Without this, validUntil is absent and the grant never expires: a
    // cancelled subscription would keep paying out forever.
    expect(verified?.validUntil).toBe(1_701_000_000_000);
    expect(verified?.validFrom).toBe(1_699_000_000_000);
  });

  it("pins the API version on every request, so the merchant's dashboard cannot reshape the response", async () => {
    const versions: string[] = [];
    vi.stubGlobal("fetch", async (request: Request) => {
      versions.push(request.headers.get("stripe-version") ?? "(none)");
      return new Response(JSON.stringify(subscription("active")), { headers: { "content-type": "application/json" } });
    });
    await provider.refresh?.(null, { providerTransactionId: "sub_1", accountId: "a", providerReference: "price_pro", kind: "subscription", acknowledgementPending: false });
    expect(versions).toEqual(["2026-08-26.dahlia"]);
  });

  it("refuses a subscription whose items represent more than one purchase", async () => {
    const active = subscription("active");
    const [item] = active.items.data;
    scriptFetch({
      "/v1/checkout/sessions/cs_sub": { id: "cs_sub", mode: "subscription", subscription: "sub_1", client_reference_id: "alice" },
      "/v1/subscriptions/sub_1": { ...active, items: { data: [item, { ...item, price: { id: "price_other" }, current_period_end: 1_702_000_000 }] } },
    });
    await expect(provider.verifyClaim(null, { accountId: "alice", expectedProviderReference: "price_pro", evidence: { sessionId: "cs_sub" } })).rejects.toThrow(/exactly one unit/);
  });
});

describe("stripe claims", () => {
  it.each(["someone-else", null])("refuses a session with account reference %s", async (account) => {
    scriptFetch({ "/v1/checkout/sessions/cs_1": { id: "cs_1", mode: "payment", payment_status: "paid", customer: "cus_1", subscription: null, client_reference_id: account, created: 1_699_000_000 } });
    await expect(provider.verifyClaim(null, { accountId: "alice", expectedProviderReference: "price_supporter", evidence: { sessionId: "cs_1" } })).rejects.toThrow(ProviderRefusal);
  });

  it("reads the price from the expanded session rather than the client", async () => {
    scriptFetch({
      "/v1/checkout/sessions/cs_1": { id: "cs_1", mode: "payment", payment_status: "paid", customer: "cus_1", subscription: null, client_reference_id: "alice", created: 1_699_000_000, line_items: { data: [{ price: { id: "price_supporter" } }] } },
    });
    const verified = await provider.verifyClaim(null, { accountId: "alice", expectedProviderReference: "price_supporter", evidence: { sessionId: "cs_1" } });
    expect(verified).toMatchObject({ providerTransactionId: "cs_1", providerReference: "price_supporter", kind: "oneTime", state: "active", providerAccountId: "cus_1" });
  });

  it("ends an unpaid purchase when its Checkout Session expires", async () => {
    scriptFetch({
      "/v1/checkout/sessions/cs_1": { id: "cs_1", mode: "payment", status: "expired", payment_status: "unpaid", customer: null, subscription: null, client_reference_id: "alice", created: 1_699_000_000, line_items: { data: [{ price: { id: "price_supporter" } }] } },
    });
    const verified = await provider.verifyClaim(null, { accountId: "alice", expectedProviderReference: "price_supporter", evidence: { sessionId: "cs_1" } });
    expect(verified.state).toBe("expired");
  });

  it("ends a completed session whose delayed payment failed", async () => {
    scriptFetch({
      "/v1/checkout/sessions/cs_1": {
        id: "cs_1",
        mode: "payment",
        status: "complete",
        payment_status: "unpaid",
        customer: "cus_1",
        subscription: null,
        client_reference_id: "alice",
        created: 1_699_000_000,
        line_items: { data: [{ price: { id: "price_supporter" } }] },
        payment_intent: { id: "pi_failed", status: "requires_payment_method" },
      },
    });
    const verified = await provider.verifyClaim(null, { accountId: "alice", expectedProviderReference: "price_supporter", evidence: { sessionId: "cs_1" } });
    expect(verified.state).toBe("expired");
  });
});

describe("stripe webhook signatures", () => {
  const event = JSON.stringify({ id: "evt_1", type: "customer.subscription.updated", data: { object: { id: "sub_1", client_reference_id: "alice" } } });

  it("accepts a current signature and re-reads the object", async () => {
    scriptFetch({ "/v1/subscriptions/sub_1": subscription("active") });
    const timestamp = Math.floor(config.now() / 1000);
    const verified = await deliverCommerce(provider, new Request("https://x/hook", { method: "POST", headers: { "stripe-signature": `t=${timestamp},v1=${await sign(event, timestamp)}` }, body: event }));
    expect(verified).toMatchObject({ providerEventId: "evt_1", accountId: "alice" });
    expect(verified?.transaction.state).toBe("active");
  });

  it("records nothing for an event about no purchase", async () => {
    const seen = scriptFetch({});
    const invoice = JSON.stringify({ id: "evt_2", type: "invoice.paid", data: { object: { id: "in_1" } } });
    const timestamp = Math.floor(config.now() / 1000);
    expect(await deliverCommerce(provider, new Request("https://x/hook", { method: "POST", headers: { "stripe-signature": `t=${timestamp},v1=${await sign(invoice, timestamp)}` }, body: invoice }))).toBeNull();
    expect(seen).toEqual([]);
  });

  it("refuses a forged signature", async () => {
    scriptFetch({ "/v1/subscriptions/sub_1": subscription("active") });
    const timestamp = Math.floor(config.now() / 1000);
    await expect(deliverCommerce(provider, new Request("https://x/hook", { method: "POST", headers: { "stripe-signature": `t=${timestamp},v1=${"0".repeat(64)}` }, body: event }))).rejects.toThrow(/did not verify/);
  });

  it("refuses a correctly signed payload that is too old to be fresh", async () => {
    scriptFetch({ "/v1/subscriptions/sub_1": subscription("active") });
    const stale = Math.floor(config.now() / 1000) - 3600;
    await expect(deliverCommerce(provider, new Request("https://x/hook", { method: "POST", headers: { "stripe-signature": `t=${stale},v1=${await sign(event, stale)}` }, body: event }))).rejects.toThrow(/tolerance/);
  });

  it("ignores a v0 scheme rather than accepting a downgrade", async () => {
    scriptFetch({ "/v1/subscriptions/sub_1": subscription("active") });
    const timestamp = Math.floor(config.now() / 1000);
    await expect(deliverCommerce(provider, new Request("https://x/hook", { method: "POST", headers: { "stripe-signature": `t=${timestamp},v0=${await sign(event, timestamp)}` }, body: event }))).rejects.toThrow(/did not verify/);
  });
});

describe("stripe checkout", () => {
  it("scopes Stripe idempotency to the Eigen account and operation", async () => {
    const seenKeys: (string | null)[] = [];
    let seenForm = "";
    vi.stubGlobal("fetch", async (request: Request) => {
      seenKeys.push(request.headers.get("idempotency-key"));
      seenForm = await request.text();
      return new Response(JSON.stringify({ id: "cs_1", url: "https://checkout.stripe.com/c/pay/cs_1", customer: "cus_1", mode: "payment", payment_status: "unpaid", subscription: null, client_reference_id: "alice", created: 1, expires_at: 1_700_003_600 }), { headers: { "content-type": "application/json" } });
    });
    const start = async (accountId: string) =>
      await provider.createCheckout?.(null, {
        accountId,
        offer: { key: "supporter", kind: "oneTime", name: "Supporter" } as never,
        providerReference: "price_supporter",
        returnUrl: "https://game.example/store",
        operationId: "op-42",
        expiresAt: 1_700_003_600_000,
      });
    const checkout = await start("alice");
    await start("alice");
    await start("bob");
    expect(seenKeys[0]).toMatch(/^[0-9a-f]{64}$/);
    expect(seenKeys[1]).toBe(seenKeys[0]);
    expect(seenKeys[2]).not.toBe(seenKeys[0]);
    expect(seenForm).toContain("client_reference_id=bob");
    expect(new URLSearchParams(seenForm).get("expires_at")).toBe("1700003600");
    expect(checkout).toMatchObject({ url: "https://checkout.stripe.com/c/pay/cs_1", providerAccountId: "cus_1" });
  });

  it("brings the session id back on the return, because the claim needs it", async () => {
    // `verifyClaim` reads the session from `{ sessionId }`, and a returning
    // browser has no other way to know it. Without the placeholder a web
    // purchase can only be recognized when the webhook arrives, which may be
    // after the player has given up and asked for a refund.
    let seenForm = "";
    vi.stubGlobal("fetch", async (request: Request) => {
      seenForm = await request.text();
      return new Response(JSON.stringify({ id: "cs_2", url: "https://checkout.stripe.com/c/pay/cs_2", customer: null, mode: "payment", payment_status: "unpaid", subscription: null, client_reference_id: "alice", created: 1 }), { headers: { "content-type": "application/json" } });
    });
    await provider.createCheckout?.(null, {
      accountId: "alice",
      offer: { key: "supporter", kind: "oneTime", name: "Supporter" } as never,
      providerReference: "price_supporter",
      returnUrl: "https://game.example/store",
      operationId: "op-43",
      expiresAt: 1_700_003_600_000,
    });
    const form = new URLSearchParams(seenForm);
    // Stripe substitutes this itself, so the braces have to survive encoding.
    expect(form.get("success_url")).toBe("https://game.example/store?session_id={CHECKOUT_SESSION_ID}");
    // Cancelling identifies nothing, and a cancel URL claiming a session would
    // invite a claim for a purchase that never happened.
    expect(form.get("cancel_url")).toBe("https://game.example/store");
  });

  it("puts a single session id in the query before the return URL fragment", async () => {
    let seenForm = "";
    vi.stubGlobal("fetch", async (request: Request) => {
      seenForm = await request.text();
      return new Response(JSON.stringify({ id: "cs_3", url: "https://checkout.stripe.com/c/pay/cs_3", customer: null, mode: "payment", payment_status: "unpaid", subscription: null, client_reference_id: "alice", created: 1 }), { headers: { "content-type": "application/json" } });
    });
    await provider.createCheckout?.(null, {
      accountId: "alice",
      offer: { key: "supporter", kind: "oneTime", name: "Supporter" } as never,
      providerReference: "price_supporter",
      returnUrl: "https://game.example/store?from=offer&session_id=old#offers",
      operationId: "op-44",
      expiresAt: 1_700_003_600_000,
    });
    expect(new URLSearchParams(seenForm).get("success_url")).toBe("https://game.example/store?from=offer&session_id={CHECKOUT_SESSION_ID}#offers");
  });

  it("lets Stripe create the first subscription customer and tags the subscription with its owner", async () => {
    let form = new URLSearchParams();
    vi.stubGlobal("fetch", async (request: Request) => {
      form = new URLSearchParams(await request.text());
      return Response.json({ url: "https://checkout.stripe.com/c/pay/cs_1", customer: null });
    });
    await provider.createCheckout?.(null, {
      accountId: "alice",
      offer: { key: "pro", kind: "subscription" } as never,
      providerReference: "price_pro",
      returnUrl: "https://game.example/store",
      operationId: "op-45",
      expiresAt: 1_700_003_600_000,
    });
    expect(form.get("mode")).toBe("subscription");
    expect(form.has("customer_creation")).toBe(false);
    expect(form.get("subscription_data[metadata][eigenAccountId]")).toBe("alice");
  });
});

describe("stripe catalog references", () => {
  it("refuses a Product id where a Price belongs, and takes any Price", () => {
    expect(() => provider.validateReference?.("prod_PRO", "subscription")).toThrow(/Price/);
    expect(() => provider.validateReference?.("price_1Pro", "subscription")).not.toThrow();
    expect(() => provider.validateReference?.("pro-monthly", "subscription")).toThrow(/Price/);
  });
});

describe("stripe refunds", () => {
  /** A paid one-time session, read back with its payment's latest charge. */
  const paidSession = (charge: Record<string, unknown>) => ({
    id: "cs_1",
    mode: "payment",
    payment_status: "paid",
    customer: "cus_1",
    subscription: null,
    client_reference_id: "alice",
    created: 1_699_000_000,
    line_items: { data: [{ price: { id: "price_supporter" } }] },
    payment_intent: { id: "pi_1", latest_charge: { refunded: false, disputed: false, ...charge } },
  });
  const claim = () => provider.verifyClaim(null, { accountId: "alice", expectedProviderReference: "price_supporter", evidence: { sessionId: "cs_1" } });

  async function deliver(type: string, object: Record<string, unknown>) {
    const body = JSON.stringify({ id: "evt_refund", type, data: { object } });
    const timestamp = Math.floor(config.now() / 1000);
    return await deliverCommerce(provider, new Request("https://x/hook", { method: "POST", headers: { "stripe-signature": `t=${timestamp},v1=${await sign(body, timestamp)}` }, body }));
  }

  it("revokes a one-time purchase whose charge was fully refunded", async () => {
    // The session still reads as paid: only the charge records the refund.
    scriptFetch({ "/v1/checkout/sessions/cs_1": paidSession({ refunded: true }) });
    expect((await claim()).state).toBe("revoked");
  });

  it("keeps a partly refunded purchase", async () => {
    scriptFetch({ "/v1/checkout/sessions/cs_1": paidSession({ refunded: false }) });
    expect((await claim()).state).toBe("active");
  });

  it("revokes a purchase once its dispute is lost, and not while it is open", async () => {
    scriptFetch({ "/v1/checkout/sessions/cs_1": paidSession({ disputed: true }), "/v1/disputes": { data: [{ status: "needs_response" }] } });
    expect((await claim()).state).toBe("active");
    scriptFetch({ "/v1/checkout/sessions/cs_1": paidSession({ disputed: true }), "/v1/disputes": { data: [{ status: "lost" }] } });
    expect((await claim()).state).toBe("revoked");
  });

  it("finds the session a refunded charge paid for", async () => {
    scriptFetch({ "/v1/checkout/sessions": { data: [paidSession({ refunded: true })] }, "/v1/checkout/sessions/cs_1": paidSession({ refunded: true }) });
    const verified = await deliver("charge.refunded", { id: "ch_1", payment_intent: "pi_1", metadata: {} });
    expect(verified).toMatchObject({ providerEventId: "evt_refund", transaction: { providerTransactionId: "cs_1", state: "revoked" } });
  });

  it("finds the session a lost dispute took back", async () => {
    scriptFetch({ "/v1/checkout/sessions": { data: [paidSession({ disputed: true })] }, "/v1/checkout/sessions/cs_1": paidSession({ disputed: true }), "/v1/disputes": { data: [{ status: "lost" }] } });
    const verified = await deliver("charge.dispute.closed", { id: "dp_1", status: "lost", payment_intent: "pi_1" });
    expect(verified?.transaction).toMatchObject({ providerTransactionId: "cs_1", state: "revoked" });
  });

  it("records nothing for a refunded charge no checkout took, such as a subscription invoice's", async () => {
    scriptFetch({ "/v1/checkout/sessions": { data: [] } });
    expect(await deliver("charge.refunded", { id: "ch_2", payment_intent: "pi_invoice", metadata: {} })).toBeNull();
  });
});

it("recovers the same event id and follows a session after a browser closes", async () => {
  scriptFetch({ "/v1/events": { has_more: true, data: [{ id: "evt_repair", type: "checkout.session.completed", data: { object: { id: "cs_1" } } }] }, "/v1/checkout/sessions/cs_1": { id: "cs_1", status: "open", mode: "payment" } });
  const page = await provider.recovery?.events(null, { from: config.now() - 3600_000, until: config.now() });
  expect(page?.next).toBe("evt_repair");
  const notice = page?.notifications[0];
  if (!notice) throw new Error("expected session");
  expect(notice.providerEventId).toBe("evt_repair");
  expect(await provider.resolveNotification?.(null, notice)).toBe("pending");
  scriptFetch({ "/v1/checkout/sessions/cs_1": { id: "cs_1", status: "complete", mode: "payment", payment_status: "paid", customer: null, client_reference_id: "alice", created: 1_699_000_000, line_items: { data: [{ price: { id: "price_supporter" } }] } } });
  expect(await provider.resolveNotification?.(null, notice)).toMatchObject({ accountId: "alice", transaction: { state: "active" } });
});
