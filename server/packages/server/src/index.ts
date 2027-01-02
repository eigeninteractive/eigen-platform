/**
 * Game Worker configuration, provider contracts and runtime entry points.
 * The storage layout, projection writers and object RPC are internal.
 *
 * @module @eigeninteractive/server
 */

export { deriveBotKey } from "./bot/bot-auth.js";
export type { AccessGrant, CommerceCatalog, CommerceConfig, CommerceOffer, CommercialLimit, ContentDefinition, EngineAccessCapability, EntitlementDefinition } from "./commerce/types.js";
export type { AvatarsConfig, DeepLinkConfig, EngineConfig, LegalConfig, OperatorConfig, SiteConfig } from "./engine.js";
export type { LifecycleOptions } from "./lifecycle/cron.js";
export { createEngine, type Engine } from "./worker.js";
