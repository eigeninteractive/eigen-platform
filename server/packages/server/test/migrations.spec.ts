import { applyD1Migrations, runInDurableObject } from "cloudflare:test";
import { env } from "cloudflare:workers";
import { sql } from "drizzle-orm";
import { drizzle } from "drizzle-orm/durable-sqlite";
import { migrate } from "drizzle-orm/durable-sqlite/migrator";
import { describe, expect, it } from "vitest";
import { orm } from "../src/d1/orm.js";
import { users } from "../src/d1/schema.js";
import migrations from "../src/do/migrations/migrations.js";
import { meta, outbox, transitions } from "../src/do/schema.js";
import { userRow } from "./factories.js";

// Kit RC5 drops NOT NULL on inline text primary keys. These tests exercise
// physical constraints from the generated migrations, beneath TS nullability.
describe("generated migration integrity", () => {
  it("upgrades retained identities, ownership, ratings and matches from the first D1 baseline", async () => {
    const db = env.UPGRADE_DB;
    await applyD1Migrations(db, env.TEST_MIGRATIONS.slice(0, 1));
    await db.batch([
      db.prepare("INSERT INTO users (id,username,display_name,is_anonymous,created_at,updated_at) VALUES ('p','user','Player',0,1,1)"),
      db.prepare("INSERT INTO entitlement_grants (id,user_id,entitlement_key,source_transaction_id,valid_from,created_at,updated_at) VALUES ('grant','p','premium','purchase',1,1,1)"),
      db.prepare("INSERT INTO player_ratings (id,user_id,pool,mu,sigma,display_rating,revision,created_at,updated_at) VALUES ('rating','p','standard',25,8,1350,2,1,1)"),
      db.prepare("INSERT INTO games (id,created_by,status,access,schema_version,config,rated,min_players,max_players,short_code,seq,created_at,updated_at) VALUES ('g','p','active','public',1,'{}',1,2,2,'ABC123',7,1,2)"),
    ]);
    await applyD1Migrations(db, env.TEST_MIGRATIONS);
    expect(
      await db
        .prepare(`SELECT u.username, e.entitlement_key, r.display_rating, g.seq, g.roster_seq, g.schema_version
      FROM users u JOIN entitlement_grants e ON e.user_id=u.id JOIN player_ratings r ON r.user_id=u.id JOIN games g ON g.created_by=u.id
      WHERE u.id='p' AND g.id='g'`)
        .first(),
    ).toEqual({ username: "user", entitlement_key: "premium", display_rating: 1350, seq: 7, roster_seq: 0, schema_version: 1 });
  });

  it("upgrades a populated game object and preserves its transition log", async () => {
    const stub = env.GAME_DO.get(env.GAME_DO.idFromName(crypto.randomUUID()));
    await runInDurableObject(stub, async (_instance, { storage }) => {
      // The test DO's constructor already installed the current tables.
      await storage.deleteAll();
      const db = drizzle(storage);
      migrate(db, { migrations: Object.fromEntries(Object.entries(migrations.migrations).slice(0, 1)) });
      storage.sql.exec(`INSERT INTO meta (id,game_id,status,access,schema_version,config,rated,min_players,max_players,short_code,seq)
        VALUES (1,'g','active','public',1,'{}',0,2,2,'ABC123',3)`);
      storage.sql.exec(`INSERT INTO transitions (version,state,action,pending)
        VALUES (0,'{"count":0}',NULL,'[0]'),(1,'{"count":1}','{"add":1}','[1]')`);
      migrate(db, migrations);
      expect(db.select().from(meta).get()).toMatchObject({ gameId: "g", schemaVersion: 1, seq: 3, activityAt: 0 });
      expect(db.select().from(transitions).orderBy(transitions.version).all()).toMatchObject([
        { version: 0, state: { count: 0 }, pending: [0], optional: [] },
        { version: 1, state: { count: 1 }, action: { add: 1 }, pending: [1], optional: [] },
      ]);
    });
  });

  it("D1 rejects a null identity while accepting an otherwise identical row", async () => {
    const db = orm(env.DB);
    await db.insert(users).values(userRow("valid-identity")).run();

    await expect(
      db
        .insert(users)
        .values({ ...userRow("null-identity"), id: sql`NULL` })
        .run(),
    ).rejects.toThrow();
    expect(await db.select({ id: users.id }).from(users).all()).toEqual([{ id: "valid-identity" }]);
  });

  it("DO rejects a null finish key, rolls back synchronously, and can reapply migrations", async () => {
    const stub = env.GAME_DO.get(env.GAME_DO.idFromName(crypto.randomUUID()));
    await runInDurableObject(stub, async (_instance, state) => {
      const db = drizzle(state.storage);
      db.insert(outbox).values({ finishId: "valid-finish", outcomes: [], createdAt: 1 }).run();

      expect(() => {
        void db.transaction((tx) => {
          tx.update(outbox).set({ createdAt: 2 }).run();
          tx.insert(outbox).values({ finishId: sql`NULL`, outcomes: [], createdAt: 3 }).run();
        });
      }).toThrow();

      migrate(db, migrations);
      expect(db.select().from(outbox).all()).toEqual([{ finishId: "valid-finish", outcomes: [], createdAt: 1 }]);
    });
  });
});
