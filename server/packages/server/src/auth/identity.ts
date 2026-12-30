import { and, eq } from "drizzle-orm";
import { identities } from "../d1/auth-schema.js";
import { orm } from "../d1/orm.js";
import { ensureUser } from "./provision.js";

/** Authentication failure safe to report to an engine client. */
export class AuthError extends Error {}
export interface AuthClaims {
  uid: string;
  isAnonymous: boolean;
  email: string | null;
  name: string | null;
  picture: string | null;
}
export interface TokenVerifier {
  verify(token: string): Promise<AuthClaims>;
}

export interface Principal {
  id: string;
  isAnonymous?: boolean | null;
  email: string;
  name: string;
  image?: string | null;
}

export async function playerId(d1: D1Database, id: string) {
  const row = await orm(d1)
    .select()
    .from(identities)
    .where(and(eq(identities.userId, id), eq(identities.deleting, false)))
    .get();
  return row?.playerId;
}
export function claimsFor(user: Principal, uid: string): AuthClaims {
  return { uid, isAnonymous: !!user.isAnonymous, email: user.isAnonymous ? null : user.email, name: user.isAnonymous ? null : user.name, picture: user.image ?? null };
}

/** Called only after proof of the destination identity. A unique binding is
 * the arbiter for concurrent upgrades. Retire the old guest and its sessions
 * only if this exact guest was replaced in the same D1 transaction. */
export async function bindPlayer(d1: D1Database, user: Principal, guest?: Principal) {
  const db = orm(d1);
  let uid = await playerId(d1, user.id);
  if (guest) {
    if (uid) return null;
    const previous = await playerId(d1, guest.id);
    if (!previous || !guest.isAnonymous || user.isAnonymous) throw new AuthError("Guest session changed");
    const now = Date.now();
    const results = await d1.batch([
      d1.prepare("UPDATE OR IGNORE player_identity SET user_id=? WHERE player_id=? AND user_id=? AND deleting=0").bind(user.id, previous, guest.id),
      d1
        .prepare("UPDATE users SET is_anonymous=0,email=?,display_name=coalesce(nullif(?,''),display_name),avatar_url=?,updated_at=? WHERE id=? AND is_anonymous=1 AND EXISTS (SELECT 1 FROM player_identity WHERE player_id=? AND user_id=?)")
        .bind(user.email, user.name.trim(), user.image ?? null, now, previous, previous, user.id),
      d1.prepare("DELETE FROM auth_user WHERE id=? AND is_anonymous=1 AND EXISTS (SELECT 1 FROM player_identity WHERE player_id=? AND user_id=?)").bind(guest.id, previous, user.id),
    ]);
    if (!results[0]?.meta.changes) {
      if (await playerId(d1, user.id)) return null;
      throw new AuthError("Guest session changed");
    }
    uid = previous;
  } else if (!uid) {
    await db.insert(identities).values({ playerId: crypto.randomUUID(), userId: user.id }).onConflictDoNothing();
    uid = await playerId(d1, user.id);
  }
  if (!uid) throw new AuthError("Account unavailable");
  const claims = claimsFor(user, uid);
  await ensureUser(d1, claims, Date.now());
  return claims;
}
