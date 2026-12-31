/**
 * End-to-end through the real API: create → join → start → simultaneous
 * commits (the same-view acceptance, live through the whole stack) →
 * finish → D1 summary → viewer replay with the post-game reveal.
 */

import { exports } from "cloudflare:workers";
import { testBearer, testMutationHeaders } from "@eigeninteractive/server/testing";
import { expect, it } from "vitest";

const ALICE = "rps-alice";
const BOB = "rps-bob";
const VIEWER = "rps-viewer";

async function api(uid: string, method: string, path: string, body?: unknown): Promise<Response> {
  return await exports.default.fetch(`https://rps.test/api/engine${path}`, {
    method,
    // Mutations share the test helper's authenticated JSON headers. Creation's
    // operation-specific identity lives in its body below.
    headers: method === "GET" ? { ...(await testBearer({ uid })), "content-type": "application/json" } : await testMutationHeaders({ uid }),
    ...(body !== undefined ? { body: JSON.stringify(body) } : {}),
  });
}

it("requires a token on every route", async () => {
  expect((await exports.default.fetch("https://rps.test/api/engine/lobby")).status).toBe(401);
});

it("plays a full game: waiting room, same-view simultaneous commits, finish, replay reveal", async () => {
  const created = await api(ALICE, "POST", "/games", {
    creationId: crypto.randomUUID(),
    access: "public",
    schemaVersion: 1,
    config: { targetWins: 1 },
    minPlayers: 2,
    maxPlayers: 2,
    budgetSeconds: 120,
    incrementSeconds: 0,
    rated: false,
  });
  expect(created.status).toBe(201);
  const { gameId } = (await created.json()) as { gameId: string };

  const joined = await api(BOB, "POST", `/games/${gameId}/join`, { clientSchemaVersion: 1 });
  // Every accepted command answers with the caller's own session, so a join, a
  // start and a move are all read the same way.
  expect((await joined.json()) as object).toMatchObject({ session: { status: "ready", version: null } });

  // No mirror wait: the DO seats Bob on the join command and verifies the
  // seat each client sends against its own roster, so Bob can act the
  // moment his join returns.
  const started = await api(ALICE, "POST", `/games/${gameId}/start`, {});
  const opening = (await started.json()) as { session: { frame: { turnStartedAt: number } } };
  const { turnStartedAt } = opening.session.frame;
  expect(opening).toMatchObject({ session: { status: "active", version: 0, frame: { pendingPlayers: [0], playerTimes: [120000, 120000], turnStartedAt: expect.any(Number), deadline: turnStartedAt + 120000 } } });

  // Both seats commit against v0. The second arrives stale, and lands,
  // because RPS masks the opponent's hidden commit (same-view rule).
  const rock = await api(ALICE, "POST", `/games/${gameId}/action`, { seat: 0, data: { move: "rock" }, expectedVersion: 0 });
  expect(await rock.json()).toMatchObject({ session: { version: 1, frame: { pendingPlayers: [], canReact: false, turnStartedAt, deadline: turnStartedAt + 120000 } } });

  const scissors = await api(BOB, "POST", `/games/${gameId}/action`, { seat: 1, data: { move: "scissors" }, expectedVersion: 0 });
  const resolved = (await scissors.json()) as { session: { version: number; status: string; frame: { outcomes?: unknown[] } } };
  expect(resolved).toMatchObject({ session: { version: 2, status: "finished" } });
  expect(resolved.session.frame.outcomes).toHaveLength(2);

  // The public replay becomes final once the finish effects land.
  await expect
    .poll(async () => {
      const replay = await api(VIEWER, "GET", `/games/${gameId}/frames`);
      return replay.ok && ((await replay.json()) as { finalized: boolean }).finalized;
    })
    .toBe(true);
  const replay = await api(VIEWER, "GET", `/games/${gameId}/frames?from=0&to=10`);
  const { frames, latestVersion } = (await replay.json()) as { latestVersion: number; frames: { version: number; data: { commits?: unknown } }[] };
  expect(latestVersion).toBe(2);
  expect(frames.map((f) => f.version)).toEqual([0, 1, 2]);
  expect(frames[1]?.data.commits).toEqual(["rock", null]);
});
