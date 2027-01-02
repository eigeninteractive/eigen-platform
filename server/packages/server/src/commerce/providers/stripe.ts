/**
 * Stripe for the EigenInteractive commerce runtime.
 *
 * Stripe is the web half of the intended pair: the player is redirected to a
 * Stripe-hosted Checkout Session and comes back, so this adapter owns a
 * checkout and a management portal that the store-SDK adapters do not have.
 *
 * Three things about the shape are deliberate:
 *
 * - **A Price, not a product.** Stripe sells a configured `price_...`, and a
 *   Product may carry several. The engine's `providerReference` is therefore
 *   the price id, which is also the only identifier that can be checked against
 *   what was actually paid for.
 * - **The Customer is ours to bind, once.** Checkout is created against the
 *   customer already bound to the account, and the customer Stripe reports back
 *   is returned to the ledger, which refuses to rebind an account to a second
 *   one. A portal session cannot be opened without that binding.
 * - **Nothing trusts the webhook body.** A notification is a signed hint; the
 *   adapter re-reads the Session, Subscription or PaymentIntent from the API
 *   before anything becomes an entitlement.
 * - **A refund changes the charge, not the session.** A one-time purchase is
 *   read with its payment's charge, so a full refund or a lost dispute revokes
 *   it, and the charge's own events find the session it paid for.
 *
 * @module @eigeninteractive/server/commerce/stripe
 */

import { basicAuth, hmacSha256Hex, ProviderRefusal, providerJson, requireSecret, timingSafeEqualHex } from "../provider-kit.js";
import type { CommerceNotification, CommerceProvider, CommerceTransactionState, VerifiedCommerceTransaction } from "../types.js";

const API = "https://api.stripe.com/v1";
const PROVIDER = "stripe";

/**
 * The API version every request pins.
 *
 * Unpinned, Stripe answers in whatever version the merchant's dashboard is set
 * to, which they can change without telling anyone who wrote code against it.
 * That is not hypothetical here: Basil (2025-03-31) moved a subscription's
 * billing period onto its line items, and an adapter reading the old field
 * would quietly stop knowing when a subscription ends.
 */
const API_VERSION = "2026-08-26.dahlia";

/** Everything this adapter needs from the Worker's environment. */
export interface StripeCommerceConfig<TEnv> {
  /** The restricted or secret API key. Never a publishable key. */
  secretKey(env: TEnv): string | undefined;
  /** The `whsec_...` signing secret for the endpoint Stripe posts to. */
  webhookSecret(env: TEnv): string | undefined;
  /** Seconds a signed payload stays acceptable. Stripe's own default is 300. */
  toleranceSeconds?: number;
  now?: () => number;
}

interface StripeSubscriptionItem {
  price: { id: string };
  quantity?: number;
  /** Basil and later. Each item bills on its own period. */
  current_period_start?: number;
  current_period_end?: number;
}

interface StripeSubscription {
  metadata?: { eigenAccountId?: string };
  id: string;
  status: "incomplete" | "incomplete_expired" | "trialing" | "active" | "past_due" | "canceled" | "unpaid" | "paused";
  customer: string;
  start_date?: number;
  items: { data: StripeSubscriptionItem[] };
}

interface StripeCheckoutSession {
  id: string;
  mode: "payment" | "setup" | "subscription";
  status?: "open" | "complete" | "expired";
  payment_status: "paid" | "unpaid" | "no_payment_required";
  customer: string | null;
  subscription: string | null;
  client_reference_id: string | null;
  created: number;
  url?: string;
  expires_at?: number;
  line_items?: { data: { price: { id: string }; quantity?: number }[]; has_more?: boolean };
  /** Expanded to its latest charge when a one-time session is read. */
  payment_intent?: string | { id: string; status?: string; latest_charge?: string | StripeCharge | null } | null;
}

interface StripeCharge {
  /** Fully refunded; a partial refund leaves it false. */
  refunded?: boolean;
  disputed?: boolean;
}

/** Stripe's subscription vocabulary, mapped onto the engine states. */
function subscriptionState(status: StripeSubscription["status"]): CommerceTransactionState {
  switch (status) {
    case "trialing":
    case "active":
      return "active";
    // Stripe keeps serving during a failed renewal's retry window, which is
    // exactly what the engine calls grace. `unpaid` is past the retries.
    case "past_due":
      return "grace";
    case "incomplete":
      return "pending";
    case "paused":
    case "unpaid":
      return "suspended";
    case "incomplete_expired":
      return "expired";
    case "canceled":
      return "revoked";
  }
}

function seconds(value: number | undefined, fallback: number): number {
  return value === undefined ? fallback : value * 1000;
}

async function checkoutIdempotencyKey(accountId: string, operationId: string): Promise<string> {
  const identity = new TextEncoder().encode(JSON.stringify([accountId, operationId]));
  const digest = await crypto.subtle.digest("SHA-256", identity);
  return Array.from(new Uint8Array(digest), (byte) => byte.toString(16).padStart(2, "0")).join("");
}

interface StripeEvent {
  id: string;
  type: string;
  data: { object: { id: string; payment_intent?: string } };
}

const eventTypes = [
  "checkout.session.completed",
  "checkout.session.async_payment_succeeded",
  "checkout.session.async_payment_failed",
  "checkout.session.expired",
  "customer.subscription.created",
  "customer.subscription.updated",
  "customer.subscription.deleted",
  "customer.subscription.paused",
  "customer.subscription.resumed",
  "charge.refunded",
  "charge.dispute.closed",
];

function notification(event: StripeEvent): CommerceNotification | null {
  if (!eventTypes.includes(event.type)) return null;
  const kind = event.type.startsWith("customer.") ? "subscription" : event.type.startsWith("checkout.") ? "session" : "payment";
  const reference = kind === "payment" ? event.data.object.payment_intent : event.data.object.id;
  return reference ? { providerEventId: event.id, kind, reference } : null;
}

export function stripeCommerceProvider<TEnv>(config: StripeCommerceConfig<TEnv>): CommerceProvider<TEnv> {
  const now = config.now ?? Date.now;
  const tolerance = (config.toleranceSeconds ?? 300) * 1000;

  const call = async <T>(env: TEnv, path: string, init?: { method: "POST"; form: Record<string, string>; idempotencyKey?: string }): Promise<T> => {
    const key = requireSecret(config.secretKey(env), "stripe secretKey");
    const request =
      init === undefined
        ? new Request(`${API}${path}`, { headers: { authorization: basicAuth(key, ""), "stripe-version": API_VERSION } })
        : new Request(`${API}${path}`, {
            method: "POST",
            headers: {
              authorization: basicAuth(key, ""),
              "stripe-version": API_VERSION,
              "content-type": "application/x-www-form-urlencoded",
              ...(init.idempotencyKey === undefined ? {} : { "idempotency-key": init.idempotencyKey }),
            },
            body: new URLSearchParams(init.form).toString(),
          });
    return await providerJson<T>(PROVIDER, request);
  };

  const fromSubscription = (subscription: StripeSubscription): VerifiedCommerceTransaction => {
    const [item, extra] = subscription.items.data;
    if (item === undefined || extra !== undefined || (item.quantity !== undefined && item.quantity !== 1)) {
      throw new ProviderRefusal("stripe subscription must contain exactly one unit of one Price");
    }
    const instant = now();
    const state = subscriptionState(subscription.status);
    const end = item.current_period_end;
    if ((state === "active" || state === "grace") && end === undefined) {
      throw new Error("stripe serving subscription has no billing period end");
    }
    return {
      providerTransactionId: subscription.id,
      providerReference: item.price.id,
      kind: "subscription",
      state,
      purchasedAt: seconds(subscription.start_date, instant),
      validFrom: seconds(item.current_period_start ?? subscription.start_date, instant),
      ...(end === undefined ? {} : { validUntil: end * 1000 }),
      providerAccountId: subscription.customer,
    };
  };

  const disputeLost = async (env: TEnv, paymentIntent: string): Promise<boolean> => (await call<{ data: { status: string }[] }>(env, `/disputes?payment_intent=${encodeURIComponent(paymentIntent)}`)).data.some((dispute) => dispute.status === "lost");

  const fromSession = async (env: TEnv, session: StripeCheckoutSession): Promise<VerifiedCommerceTransaction> => {
    if (session.mode === "subscription") {
      if (session.subscription === null) throw new Error("stripe subscription session has no subscription");
      return fromSubscription(await call<StripeSubscription>(env, `/subscriptions/${session.subscription}`));
    }
    if (session.mode !== "payment") throw new ProviderRefusal("stripe session is not a purchase");
    // A one-time session's line items are not expanded by default, and the
    // price is the only thing that says WHAT was bought. The charge is what
    // says whether the money was given back, which the session never records.
    const expanded = await call<StripeCheckoutSession>(env, `/checkout/sessions/${session.id}?expand[]=line_items&expand[]=payment_intent.latest_charge`);
    const [item, extra] = expanded.line_items?.data ?? [];
    if (item === undefined || extra !== undefined || expanded.line_items?.has_more === true || (item.quantity !== undefined && item.quantity !== 1)) {
      throw new ProviderRefusal("stripe checkout must contain exactly one unit of one Price");
    }
    const paid = expanded.payment_status === "paid" || expanded.payment_status === "no_payment_required";
    const intent = typeof expanded.payment_intent === "object" ? expanded.payment_intent : null;
    const charge = typeof intent?.latest_charge === "object" ? intent.latest_charge : null;
    const ended = expanded.status === "expired" || intent?.status === "canceled" || (expanded.status === "complete" && intent?.status === "requires_payment_method");
    // A dispute only takes the money once it is lost; until then the player
    // keeps what they bought.
    const reversed = charge !== null && (charge.refunded === true || (charge.disputed === true && intent !== null && (await disputeLost(env, intent.id))));
    const purchasedAt = session.created * 1000;
    return {
      providerTransactionId: session.id,
      providerReference: item.price.id,
      kind: "oneTime",
      state: reversed ? "revoked" : paid ? "active" : ended ? "expired" : "pending",
      purchasedAt,
      validFrom: purchasedAt,
      ...(session.customer === null ? {} : { providerAccountId: session.customer }),
    };
  };

  return {
    key: PROVIDER,
    retryCheckout: true,

    validateReference: (reference) => {
      if (!/^price_[A-Za-z0-9_]+$/.test(reference)) throw new Error("a Stripe offer needs a Price id (price_...)");
    },

    products: async (env, providerReferences) => {
      const priced = await Promise.all(providerReferences.map(async (providerReference) => await call<{ id: string; unit_amount: number | null; currency: string }>(env, `/prices/${providerReference}`)));
      // A price with no unit amount is tiered or metered, which this catalog
      // cannot show as one number. Omitted rather than displayed wrongly.
      return priced.flatMap((price) =>
        price.unit_amount === null
          ? []
          : [
              {
                providerReference: price.id,
                // The minor unit, as Stripe states it. Rendering it is the
                // storefront's job: zero-decimal currencies exist.
                displayPrice: String(price.unit_amount),
                currencyCode: price.currency.toUpperCase(),
              },
            ],
      );
    },

    // The client returns from Checkout with a session id and nothing else that
    // matters. Everything below is read from Stripe.
    verifyClaim: async (env, input) => {
      const sessionId = (input.evidence as { sessionId?: unknown } | null)?.sessionId;
      if (typeof sessionId !== "string" || !/^cs_[A-Za-z0-9_]+$/.test(sessionId)) throw new ProviderRefusal("stripe evidence needs a Checkout Session id");
      const session = await call<StripeCheckoutSession>(env, `/checkout/sessions/${sessionId}`);
      // The account that opened the session is the only account it can pay for.
      if (session.client_reference_id !== input.accountId) {
        throw new ProviderRefusal("stripe session belongs to another account");
      }
      return await fromSession(env, session);
    },

    verifyWebhook: async (env, request) => {
      const secret = requireSecret(config.webhookSecret(env), "stripe webhookSecret");
      const header = request.headers.get("stripe-signature") ?? "";
      // Raw body, before any parsing: the signature covers the exact bytes.
      const body = await request.text();
      const parts = new Map(header.split(",").map((part) => part.split("=", 2) as [string, string]));
      const timestamp = parts.get("t");
      if (timestamp === undefined) throw new Error("stripe signature has no timestamp");
      // The timestamp is inside the signed payload, so an attacker cannot move
      // it; rejecting an old one is what stops a replay of a valid capture.
      if (Math.abs(now() - Number(timestamp) * 1000) > tolerance) throw new Error("stripe signature is outside the tolerance window");
      const expected = await hmacSha256Hex(secret, `${timestamp}.${body}`);
      // `v1` only: honouring any other scheme is a downgrade waiting to happen.
      const signatures = header
        .split(",")
        .map((part) => part.split("=", 2))
        .filter(([scheme]) => scheme?.trim() === "v1")
        .map(([, value]) => value ?? "");
      if (!signatures.some((signature) => timingSafeEqualHex(expected, signature))) throw new Error("stripe signature did not verify");

      return notification(JSON.parse(body));
    },

    resolveNotification: async (env, { kind, reference }) => {
      const id = encodeURIComponent(reference);
      if (kind === "subscription") {
        const subscription = await call<StripeSubscription>(env, `/subscriptions/${id}`);
        return { accountId: subscription.metadata?.eigenAccountId, transaction: fromSubscription(subscription) };
      }
      const session = kind === "payment" ? (await call<{ data: StripeCheckoutSession[] }>(env, `/checkout/sessions?payment_intent=${id}`)).data[0] : await call<StripeCheckoutSession>(env, `/checkout/sessions/${id}`);
      if (!session || session.mode === "setup" || (kind === "payment" && session.mode !== "payment")) return null;
      if (session.status === "open") return "pending";
      if (session.mode === "subscription" && !session.subscription) return session.status === "expired" ? null : "pending";
      return { accountId: session.client_reference_id ?? undefined, transaction: await fromSession(env, session) };
    },

    recovery: {
      events: async (env, { from, until, cursor }) => {
        const earliest = now() - 30 * 86_400_000 + 60_000;
        if (from < earliest) {
          console.error("Stripe event recovery gap", { from, earliest });
          if (until < earliest) return { notifications: [] };
          from = earliest;
        }
        const params = new URLSearchParams({ "created[gte]": String(Math.floor(from / 1000)), "created[lte]": String(Math.floor(until / 1000)), limit: "100" });
        for (const type of eventTypes) params.append("types[]", type);
        if (cursor) params.set("starting_after", cursor);
        const page = await call<{ data: StripeEvent[]; has_more: boolean }>(env, `/events?${params}`);
        const next = page.has_more ? page.data.at(-1)?.id : undefined;
        if (page.has_more && !next) throw new Error("Stripe returned no continuation");
        return { notifications: page.data.flatMap((event) => notification(event) ?? []), next };
      },
    },

    refresh: async (env, ref) => (ref.kind === "subscription" ? fromSubscription(await call<StripeSubscription>(env, `/subscriptions/${ref.providerTransactionId}`)) : await fromSession(env, await call<StripeCheckoutSession>(env, `/checkout/sessions/${ref.providerTransactionId}`))),

    createCheckout: async (env, input) => {
      const mode = input.offer.kind === "subscription" ? "subscription" : "payment";
      // Stripe substitutes the session id into this placeholder on the way
      // back, and it is the only thing the returning client can present as
      // claim evidence -- `verifyClaim` reads the session from it. The braces
      // must reach Stripe unescaped, so this is string concatenation rather
      // than `URL.searchParams`, which would percent-encode them.
      const success = new URL(input.returnUrl);
      const fragment = success.hash;
      success.hash = "";
      success.searchParams.delete("session_id");
      const successUrl = `${success.href}${success.search ? "&" : "?"}session_id={CHECKOUT_SESSION_ID}${fragment}`;
      const form: Record<string, string> = {
        mode,
        expires_at: String(Math.floor(input.expiresAt / 1000)),
        "line_items[0][price]": input.providerReference,
        "line_items[0][quantity]": "1",
        success_url: successUrl,
        cancel_url: input.returnUrl,
        // Binds the session to the Eigen account in both directions: the claim
        // checks it, and a webhook that arrives first can still name the owner.
        client_reference_id: input.accountId,
        "metadata[eigenAccountId]": input.accountId,
      };
      if (input.providerAccountId !== undefined) {
        form.customer = input.providerAccountId;
      } else if (mode === "payment") {
        form.customer_creation = "always";
      }
      if (mode === "subscription") form["subscription_data[metadata][eigenAccountId]"] = input.accountId;
      // Stripe scopes keys to the merchant. Include the Eigen account because
      // the same client operation id can be used by two different players.
      const session = await call<StripeCheckoutSession>(env, "/checkout/sessions", {
        method: "POST",
        form,
        idempotencyKey: await checkoutIdempotencyKey(input.accountId, input.operationId),
      });
      if (session.url === undefined) throw new Error("stripe checkout session has no url");
      return {
        url: session.url,
        recovery: { providerEventId: `checkout:${session.id}`, kind: "session", reference: session.id },
        ...(session.customer === null ? {} : { providerAccountId: session.customer }),
        ...(session.expires_at === undefined ? {} : { expiresAt: session.expires_at * 1000 }),
      };
    },

    management: async (env, _accountId, providerAccountId, returnUrl) => {
      const session = await call<{ url: string }>(env, "/billing_portal/sessions", {
        method: "POST",
        form: { customer: providerAccountId, return_url: returnUrl },
      });
      return { url: session.url };
    },
  };
}
