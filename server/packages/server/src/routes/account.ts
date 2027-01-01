/**
 * Account lifecycle: the caller deleting their own
 * account. Runs the shared {@link purgeUser} path: forfeit/cancel/leave the
 * caller's live games, purge authentication and player data in D1.
 *
 * The D1 purge is atomic,
 * so the account is left fully intact and retriable, and we surface that to the
 * client as a 502 rather than half-deleting.
 */

import { createRoute } from "@hono/zod-openapi";
import { eq, sql } from "drizzle-orm";
import { isUniqueViolation } from "../d1/errors.js";
import { orm } from "../d1/orm.js";
import { users } from "../d1/schema.js";
import type { EngineApp, RouteContext } from "../engine.js";
import { HttpError } from "../http.js";
import { purgeUser } from "../lifecycle/purge.js";
import { invalidateAvatarCache } from "./avatars.js";
import { parsePreferences } from "./preferences.js";
import { displayNameBody, errorShape, preferencesBody, preferencesShape, profileOf, profileShape, usernameBody } from "./wire.js";

/** The username charset, the same one provisioning sanitizes to: lowercase
 * letters, digits, underscore, and dot, 3–20 chars. */
const USERNAME_RE = /^[a-z0-9_.]{3,20}$/;

/** The only UNIQUE column this UPDATE can violate is `username`, so the
 * un-narrowed {@link isUniqueViolation} is exactly right here, with no column name
 * to keep in sync with the schema. */
const isUsernameCollision = isUniqueViolation;

export function registerAccountRoutes(app: EngineApp, ctx: RouteContext): void {
  // The SQL merge is atomic even when two devices change unrelated fields.
  // A stale client can still change recognized fields after a schema edit.
  app.openapi(
    createRoute({
      method: "post",
      path: "/me/preferences",
      operationId: "updatePreferences",
      tags: ["Me"],
      request: { body: { content: { "application/json": { schema: preferencesBody } }, required: true } },
      responses: {
        200: { content: { "application/json": { schema: preferencesShape } }, description: "Current settings after merging valid fields. Obsolete and invalid values are ignored." },
        400: { content: { "application/json": { schema: errorShape } }, description: "Invalid request" },
        401: { content: { "application/json": { schema: errorShape } }, description: "Missing or invalid token" },
      },
    }),
    async (c) => {
      const patch = parsePreferences(ctx.gameModule, c.req.valid("json").changes)?.changes;
      let stored = c.var.auth.user.preferences;
      if (patch && Object.keys(patch).length) {
        const [updated] = await orm(ctx.d1(c.env))
          .update(users)
          .set({ preferences: sql`json_patch(${users.preferences}, ${JSON.stringify(patch)})` })
          .where(eq(users.id, c.var.auth.user.id))
          .returning({ preferences: users.preferences });
        if (!updated) throw new HttpError(401, "Unknown account");
        stored = updated.preferences;
      }
      return c.json({ preferences: parsePreferences(ctx.gameModule, stored)?.values ?? {} }, 200);
    },
  );

  // The caller changes their own username (the stable handle; distinct from the
  // provider display name). Charset-validated for a precise error, and unique,
  // so a clash is a clean 409.
  app.openapi(
    createRoute({
      method: "put",
      path: "/me/username",
      operationId: "updateUsername",
      tags: ["Me"],
      request: { body: { content: { "application/json": { schema: usernameBody } }, required: true } },
      responses: {
        200: { content: { "application/json": { schema: profileShape } }, description: "The caller's profile, with the new username" },
        400: { content: { "application/json": { schema: errorShape } }, description: "Invalid username" },
        401: { content: { "application/json": { schema: errorShape } }, description: "Missing or invalid token" },
        409: { content: { "application/json": { schema: errorShape } }, description: "Username already taken" },
      },
    }),
    async (c) => {
      const username = c.req.valid("json").username.toLowerCase();
      if (!USERNAME_RE.test(username)) {
        throw new HttpError(400, "A username is 3–20 characters of lowercase letters, digits, '_' or '.'", "usernameInvalid");
      }
      const userId = c.var.auth.user.id;
      try {
        await orm(ctx.d1(c.env)).update(users).set({ username, updatedAt: Date.now() }).where(eq(users.id, userId));
      } catch (error) {
        if (isUsernameCollision(error)) throw new HttpError(409, "That username is taken", "usernameTaken");
        throw error;
      }
      return c.json(profileOf({ ...c.var.auth.user, username }), 200);
    },
  );

  // The caller changes their own display name: the free-form label shown
  // beside their moves, seeded from the identity provider at provisioning.
  // Unlike the username it is neither unique nor charset-constrained, so there
  // is no failure here beyond the length bound the schema already enforces.
  app.openapi(
    createRoute({
      method: "put",
      path: "/me/display-name",
      operationId: "updateDisplayName",
      tags: ["Me"],
      request: { body: { content: { "application/json": { schema: displayNameBody } }, required: true } },
      responses: {
        200: { content: { "application/json": { schema: profileShape } }, description: "The caller's profile, with the new display name" },
        400: { content: { "application/json": { schema: errorShape } }, description: "Invalid display name" },
        401: { content: { "application/json": { schema: errorShape } }, description: "Missing or invalid token" },
      },
    }),
    async (c) => {
      const displayName = c.req.valid("json").displayName.trim();
      await orm(ctx.d1(c.env)).update(users).set({ displayName, updatedAt: Date.now() }).where(eq(users.id, c.var.auth.user.id));
      return c.json(profileOf({ ...c.var.auth.user, displayName }), 200);
    },
  );

  app.openapi(
    createRoute({
      method: "delete",
      path: "/me",
      operationId: "deleteAccount",
      tags: ["Me"],
      responses: {
        204: { description: "The account and its data were deleted" },
        401: { content: { "application/json": { schema: errorShape } }, description: "Missing or invalid token" },
        502: { content: { "application/json": { schema: errorShape } }, description: "Deletion failed; the account is intact, retry" },
      },
    }),
    async (c) => {
      const userId = c.var.auth.user.id;
      const avatarUrl = c.var.auth.user.avatarUrl;
      try {
        await purgeUser({ d1: ctx.d1(c.env), stub: (gameId) => ctx.stub(c.env, gameId), avatarBucket: ctx.avatars === null ? null : ctx.avatars.bucket(c.env) }, userId);
      } catch (error) {
        console.error(`delete-account for ${userId} failed`, error);
        throw new HttpError(502, "Account deletion failed. Please try again");
      }
      // The R2 object is gone; drop any edge-cached copy so the (immutable)
      // versioned URL stops serving it. Awaited so deletion completes fully.
      if (ctx.avatars !== null) await invalidateAvatarCache(c.req.url, avatarUrl);
      return c.body(null, 204);
    },
  );
}
