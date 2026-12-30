import { index, integer, primaryKey, snakeCase, text, uniqueIndex } from "drizzle-orm/sqlite-core";

const id = () => text().notNull();
const date = () => integer({ mode: "timestamp_ms" }).notNull();
const timestamps = () => ({ createdAt: date(), updatedAt: date() });

/** Better Auth's core models, including the anonymous plugin. No provider
 * credentials or auth IDs are exposed through the public player profile. */
export const authUser = snakeCase.table(
  "auth_user",
  {
    id: id(),
    name: text().notNull(),
    email: text().notNull().unique(),
    emailVerified: integer({ mode: "boolean" }).notNull(),
    image: text(),
    isAnonymous: integer({ mode: "boolean" }).default(false),
    ...timestamps(),
  },
  (t) => [primaryKey({ columns: [t.id] })],
);
const owner = () =>
  text()
    .notNull()
    .references(() => authUser.id, { onDelete: "cascade" });
export const authSession = snakeCase.table(
  "auth_session",
  {
    id: id(),
    userId: owner(),
    token: text().notNull().unique(),
    expiresAt: date(),
    ipAddress: text(),
    userAgent: text(),
    ...timestamps(),
  },
  (t) => [primaryKey({ columns: [t.id] }), index("auth_session_owner").on(t.userId)],
);
export const authAccount = snakeCase.table(
  "auth_account",
  {
    id: id(),
    userId: owner(),
    accountId: text().notNull(),
    providerId: text().notNull(),
    accessToken: text(),
    refreshToken: text(),
    idToken: text(),
    accessTokenExpiresAt: integer({ mode: "timestamp_ms" }),
    refreshTokenExpiresAt: integer({ mode: "timestamp_ms" }),
    scope: text(),
    password: text(),
    ...timestamps(),
  },
  (t) => [primaryKey({ columns: [t.id] }), uniqueIndex("auth_provider_identity").on(t.providerId, t.accountId), index("auth_account_owner").on(t.userId)],
);
export const authVerification = snakeCase.table(
  "auth_verification",
  {
    id: id(),
    identifier: text().notNull().unique(),
    value: text().notNull(),
    expiresAt: date(),
    ...timestamps(),
  },
  (t) => [primaryKey({ columns: [t.id] })],
);
export const authRateLimit = snakeCase.table(
  "auth_rate_limit",
  {
    id: id(),
    key: text().notNull().unique(),
    count: integer().notNull(),
    lastRequest: integer().notNull(),
  },
  (t) => [primaryKey({ columns: [t.id] })],
);

/** The only mutable relationship on upgrade. Game seats and local replicas
 * always refer to playerId. Deletion cascades only toward authentication. */
export const identities = snakeCase.table(
  "player_identity",
  {
    playerId: id(),
    userId: owner().unique(),
    deleting: integer({ mode: "boolean" }).notNull().default(false),
  },
  (t) => [primaryKey({ columns: [t.playerId] })],
);
