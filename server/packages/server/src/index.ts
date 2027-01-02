/**
 * Game Worker configuration, provider contracts and runtime entry points.
 * The storage layout, projection writers and object RPC are internal.
 *
 * @module @eigeninteractive/server
 */

export { displayRating, type RatingDelta } from "@eigeninteractive/kernel";
export { type AuthClaims, AuthError, type TokenVerifier } from "./auth/identity.js";
// The operator utility for onboarding an external bot: derive the key you hand
// its owner. The signing/verifying halves stay internal; the engine does that.
export { deriveBotKey } from "./bot/bot-auth.js";
export { capabilityAllows, capabilityKey, DEFAULT_BOT_TIER } from "./commerce/capability.js";
export { resolveCommerce } from "./commerce/catalog.js";
export type {
  AccessGrant,
  AccessSnapshot,
  CommerceCatalog,
  CommerceCheckout,
  CommerceConfig,
  CommerceManagement,
  CommerceNotification,
  CommerceOffer,
  CommerceProduct,
  CommerceProvider,
  CommerceRecoveryPage,
  CommerceRecoveryWindow,
  CommerceTransactionReference,
  CommerceTransactionState,
  CommercialLimit,
  CommercialMetric,
  CommercialPeriod,
  ContentClassification,
  ContentDefinition,
  ContentGrant,
  ContentOwnershipScope,
  EngineAccessCapability,
  EntitlementDefinition,
  SelectedContent,
  VerifiedCommerceEvent,
  VerifiedCommerceTransaction,
} from "./commerce/types.js";
export { BaseGameDO, DEADLINE_GRACE_MS } from "./do/game-do.js";
export { createEngine, DEFAULT_CREDIT, type EngineConfig, type LegalConfig, type OperatorConfig, openApiDocument, type SiteConfig } from "./engine.js";
export type { FirebaseAdminEffects } from "./firebase/admin-effects.js";
export { HttpError } from "./http.js";
