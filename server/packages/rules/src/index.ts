/**
 * `@eigeninteractive/rules`: the contract a game implements. A `GameModule` bundles one
 * `GameRules` unit per schema version; the engine calls its hooks and never
 * inspects game state directly. This package is types plus a couple of
 * helpers: it has no runtime dependencies and pulls in no engine code.
 *
 * @module @eigeninteractive/rules
 */

export type {
  ActionKind,
  ActionType,
  AnyGameRules,
  ApplyActionArgs,
  ApplyLifecycleArgs,
  BotAction,
  BotActionArgs,
  BotSeatableArgs,
  ComputeObservationArgs,
  ContentForCreateArgs,
  ContentForCreateResult,
  Decision,
  DecisionOptions,
  Envelope,
  GameAccess,
  GameModule,
  GameResult,
  GameRules,
  GameSchemas,
  InitialStateArgs,
  LifecycleAction,
  LifecycleType,
  ObservationSlice,
  OutcomeEntry,
  PlayerLimits,
  PlayerLimitsArgs,
  RatingPoolArgs,
  Rng,
  TimingOption,
  TimingOptionsArgs,
  TransitionCause,
} from "./contract.js";
export { collect, continueWith, getBotSeatable, getPlayerLimits, getRatingPool, getTimingOptions, open, turn } from "./contract.js";
export { IllegalMoveError, passthroughObservation } from "./helpers.js";
export type { Json, JsonObject } from "./json.js";
export type { PortableSchemaViolation } from "./portable-schema.js";
export { assertPortableSchema, PortableSchemaError, portableSchemaViolations } from "./portable-schema.js";
export type {
  GamePayloadSchema,
  StandardJSONSchemaV1,
} from "./standard-json-schema.js";
