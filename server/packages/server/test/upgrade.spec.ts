import { createExecutionContext, waitOnExecutionContext } from "cloudflare:test";
import { env } from "cloudflare:workers";
import type { GameModule } from "@eigeninteractive/rules";
import { describe, expect, it } from "vitest";
import { orm } from "../src/d1/orm.js";
import { bots } from "../src/d1/schema.js";
import { createWorker } from "../src/engine.js";
import { testBearer, testFirebaseAdmin, testMutationHeaders, testVerifier } from "../src/testing.js";
import { testGame, upgradedGame } from "./worker.js";

function deployment(gameModule: GameModule) {
  const { fetch } = createWorker(
    {
      gameModule,
      appName: "Upgrade",
      d1: (e: Cloudflare.Env) => e.DB,
      gameDO: (e: Cloudflare.Env) => e.GAME_DO,
    },
    { auth: testVerifier(), firebaseAdmin: () => testFirebaseAdmin },
  );
  if (!fetch) throw new Error("missing handler");
  return async (uid: string, path: string, body?: object, status = 200) => {
    const ctx = createExecutionContext();
    const response = await fetch(
      new Request(`https://x/api/engine/games${path}`, {
        method: body ? "POST" : "GET",
        headers: body ? await testMutationHeaders({ uid }) : await testBearer({ uid }),
        body: JSON.stringify(body),
      }),
      env,
      ctx,
    );
    await waitOnExecutionContext(ctx);
    const result = await response.json();
    expect(response.status, JSON.stringify(result)).toBe(status);
    return result;
  };
}

const v1 = deployment(testGame);
const v2 = deployment(upgradedGame);
const settings = { config: { target: 2 }, minPlayers: 2, maxPlayers: 2, schemaVersion: 1, rated: false };
const lobby = () => ({ ...settings, access: "public", creationId: crypto.randomUUID() });

describe("deploying a new rules version over retained games", () => {
  it("replays committed requests only for the original creator and normalized input", async () => {
    const body = lobby();
    const first = await v1("host", "", body, 201);
    expect(await v2("host", "", body, 201)).toEqual(first);
    expect(await v2("host", "", { ...body, access: "private" }, 409)).toMatchObject({ code: "creationConflict" });
    expect(await v2("other", "", body, 409)).toMatchObject({ code: "clientUpdateRequired" });
    expect(await v2("host", "", lobby(), 409)).toMatchObject({ code: "clientUpdateRequired" });
    expect(await v1("host", "", { ...lobby(), schemaVersion: 2 }, 409)).toMatchObject({ code: "serverUpdateRequired" });
  });

  it("continues and replays v1, refusing older clients before seating them in v2", async () => {
    const { gameId } = (await v1("host", "", lobby(), 201)) as { gameId: string };
    await v1("guest", `/${gameId}/join`, { clientSchemaVersion: 1 });
    await v1("host", `/${gameId}/start`, {});
    expect(await v2("host", `/${gameId}/session`)).toMatchObject({ schemaVersion: 1, frame: { data: { count: 0 } } });
    await v2("host", `/${gameId}/action`, { seat: 0, expectedVersion: 0, data: { add: 2 } });
    expect(await v2("guest", `/${gameId}/frames?from=0&to=1`)).toMatchObject({ frames: [{ data: { count: 0 } }, { data: { count: 2 } }] });

    const current = (await v2("host", "", { ...lobby(), schemaVersion: 2 }, 201)) as { gameId: string };
    const path = `/${current.gameId}`;
    expect(await v2("old", `${path}/join`, { clientSchemaVersion: 1 }, 409)).toMatchObject({ code: "clientUpdateRequired" });
    await v2("new", `${path}/join`, { clientSchemaVersion: 2 });
    expect(await v2("host", `${path}/start`, {})).toMatchObject({ session: { schemaVersion: 2, frame: { data: { count: 10 } } } });
  });

  it("recovers a solo creation and imports v1 offline play without opening new v1 games", async () => {
    const id = "test-engine-bot";
    await orm(env.DB).insert(bots).values({ id, username: id, displayName: "Test bot", schemaVersion: 1, type: "engine", ratedEligible: false, config: {}, createdAt: Date.now() });
    const body = { ...settings, turnSeconds: 60, creationId: crypto.randomUUID(), botIds: [id] };
    const first = (await v1("solo", "/solo", body, 201)) as { session: { gameId: string } };
    expect(await v2("solo", "/solo", body, 201)).toEqual(first);
    expect(await v2("solo", "/solo", { ...body, creationId: crypto.randomUUID() }, 409)).toMatchObject({ code: "clientUpdateRequired" });
    await v2("solo", `/${first.session.gameId}/action`, { seat: 0, expectedVersion: 0, data: { add: 2 } });
    expect(await v2("solo", "/solo", body, 201)).toMatchObject({ session: { gameId: first.session.gameId, status: "finished" } });
    const gameId = crypto.randomUUID();
    await v2("solo", "/local", { gameId, schemaVersion: 1, config: settings.config, minPlayers: 2, maxPlayers: 2, botIds: [id], seed: "00112233445566778899aabbccddeeff", createdAt: Date.now() }, 201);
    expect(await v2("solo", `/${gameId}/local/transitions`, { fromVersion: 0, transitions: [{ seat: 0, kind: "game", data: { add: 2 } }] })).toMatchObject({ applied: 1, session: { schemaVersion: 1, frame: { data: { count: 2 } } } });
  });
});
