import type { CommerceProvider } from "../src/commerce/types.js";

/** Exercise both halves of an authenticated provider delivery. */
export async function deliverCommerce(provider: CommerceProvider, request: Request) {
  const job = await provider.verifyWebhook?.(null, request);
  if (!job) return null;
  const event = await provider.resolveNotification?.(null, job);
  if (!event) return null;
  if (event === "pending" || "reversal" in event) throw new Error("Expected a purchase observation");
  return { providerEventId: job.providerEventId, ...event };
}
