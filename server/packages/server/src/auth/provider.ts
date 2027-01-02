import { drizzleAdapter } from "better-auth/adapters/drizzle";
import { addOAuthServerContext, createAuthMiddleware, getOAuthState } from "better-auth/api";
import { betterAuth } from "better-auth/minimal";
import { anonymous } from "better-auth/plugins/anonymous";
import { bearer } from "better-auth/plugins/bearer";
import { emailOTP } from "better-auth/plugins/email-otp";
import { authAccount, authRateLimit, authSession, authUser, authVerification } from "../d1/auth-schema.js";
import { orm } from "../d1/orm.js";
import { AuthError } from "./identity.js";
import { type AuthEnv, mailer } from "./mail.js";

export const lifetime = 60 * 60 * 24 * 90;
const schema = { user: authUser, session: authSession, account: authAccount, verification: authVerification, rateLimit: authRateLimit };

/** Per request so the D1 binding, secrets and OAuth context never cross Workers. */
export function createAuth(env: AuthEnv, d1: D1Database, appName: string, origins: readonly string[]) {
  const base = env.BETTER_AUTH_URL;
  const secret = env.BETTER_AUTH_SECRET ?? "";
  if (!base || !secret || secret.length < 32) throw new Error("Configure BETTER_AUTH_URL and BETTER_AUTH_SECRET");
  const { origin, protocol, hostname, port } = new URL(base);
  if (base !== origin) throw new Error("BETTER_AUTH_URL must be an origin");
  const local = protocol === "http:" && Number(port) > 0 && (hostname === "localhost" || hostname === "127.0.0.1");
  if (!local && !origin.startsWith("https://")) throw new Error("BETTER_AUTH_URL must use HTTPS");
  const send = mailer(env, local, appName);
  const google = env.GOOGLE_CLIENT_ID || undefined;
  if (google && !env.GOOGLE_CLIENT_SECRET) throw new Error("Configure GOOGLE_CLIENT_SECRET");
  const db = orm(d1);
  // Users can sign out or change guest sessions in another tab during OAuth.
  // Bind the callback to the initiating session with Better Auth's own state.
  let initiatingSession: string | null = null;
  const auth = betterAuth({
    appName,
    baseURL: origin,
    secret,
    trustedOrigins: [...origins],
    database: drizzleAdapter(db, { provider: "sqlite", schema, transaction: false }),
    advanced: { ipAddress: { ipAddressHeaders: ["cf-connecting-ip"] } },
    session: { expiresIn: lifetime, updateAge: 86400 },
    rateLimit: { enabled: true, storage: "database", window: 60, max: 80 },
    // We never call Google APIs on a player's behalf.
    account: { updateAccountOnSignIn: false },
    databaseHooks: {
      account: { create: { before: async () => ({ data: { accessToken: null, refreshToken: null, idToken: null } }) } },
    },
    hooks: {
      before: createAuthMiddleware(async (ctx) => {
        if (ctx.path === "/sign-in/social" && !ctx.body?.idToken) await addOAuthServerContext({ initiatingSession });
      }),
    },
    socialProviders: google
      ? {
          google: {
            clientId: google,
            clientSecret: env.GOOGLE_CLIENT_SECRET ?? "",
            async mapProfileToUser(profile) {
              const state = await getOAuthState();
              if (state && state.serverContext?.initiatingSession !== initiatingSession) throw new AuthError("Session changed during Google sign-in");
              // Third-party Google accounts must prove current mailbox ownership by OTP.
              if (!profile.email_verified || (!profile.hd && !profile.email.toLowerCase().endsWith("@gmail.com"))) throw new AuthError("Use an email code for this address");
              return {};
            },
          },
        }
      : {},
    plugins: [
      bearer({ requireSignature: true }),
      anonymous({ disableDeleteAnonymousUser: true }),
      emailOTP({
        expiresIn: 300,
        otpLength: 6,
        allowedAttempts: 5,
        storeOTP: "hashed",
        resendStrategy: "rotate",
        async sendVerificationOTP({ email, otp, type }) {
          if (type !== "sign-in" || !send) throw new Error("Email sign-in disabled");
          await send(email, otp);
        },
      }),
    ],
  });
  return {
    auth,
    origin,
    secret,
    local,
    google,
    emailEnabled: !!send,
    handle(request: Request, sessionId?: string) {
      initiatingSession = sessionId ?? null;
      return auth.handler(request);
    },
  };
}
