import { collect, continueWith, type GameRules, IllegalMoveError, open } from "@eigeninteractive/rules";
import { expect, it } from "vitest";
import { z } from "zod";
import { buildGameContract, DEADLINE_GRACE_MS } from "../../src/index.js";
import { places, table } from "./table.js";

// A courier carries a sealed crate. Rivals can either race to intercept
// or submit sealed bids. The courier keeps the crate if nobody contests it.
const config = z.object({ sealed: z.boolean() });
const state = z.object({ bids: z.array(z.int().nullable()), winner: z.int().nullable() });
const view = z.object({ own: z.int().nullable(), winner: z.int().nullable() });
const response = z.object({ bid: z.int().min(0).max(3) });
type Crate = z.infer<typeof state>;
function settle(crate: Crate) {
  // Unanswered bids count as passes. Ties favour the earlier seat.
  const bids = crate.bids.map((b) => b ?? 0);
  const winner = bids.indexOf(Math.max(...bids));
  return { state: { ...crate, winner }, outcome: places(3, winner) };
}
const salvage: GameRules<Crate, z.infer<typeof view>, z.infer<typeof response>, z.infer<typeof config>> = {
  schemas: { config, state, observation: view, action: response },
  playerLimits: () => ({ minPlayers: 3, maxPlayers: 3 }),
  timingOptions: () => [{ mode: "untimed" }],
  ratingPool: () => null,
  botSeatable: () => false,
  initialState: ({ config }) => ({
    state: { bids: [0, null, null], winner: null },
    next: config.sealed ? collect([1, 2], { seconds: 5 }) : open([1, 2], { seconds: 5 }),
  }),
  applyAction({ playerIndex, pending, data, config, state }) {
    if (!config.sealed && data.bid !== 1) throw new IllegalMoveError("intercepts cost one");
    const crate = { ...state, bids: state.bids.with(playerIndex, data.bid) };
    const remaining = pending.filter((i) => i !== playerIndex);
    return remaining.length ? { state: crate, next: continueWith(remaining) } : settle(crate);
  },
  applyLifecycle({ state, data, pending }) {
    if (data.type === "timeout") return settle(state);
    // A negative bid marks a resigned seat. Never re-enable it when
    // another player leaves the same open window.
    const crate = { ...state, bids: state.bids.with(data.playerIndex, -1) };
    const others = [1, 2].filter((i) => crate.bids[i] === null);
    if (data.playerIndex === 0 || !others.length) return settle(crate);
    const remaining = pending.filter((i) => i !== data.playerIndex);
    if (remaining.length) return { state: crate, next: continueWith(remaining) };
    if (pending.length === 0) return { state: crate, next: continueWith([], others) };
    return settle(crate);
  },
  computeObservation({ state, playerIndex, pending }) {
    return { data: { own: playerIndex === null ? null : state.bids[playerIndex], winner: state.winner }, pendingPlayers: pending.filter((i) => i === playerIndex) };
  },
};

it("allows the first legal intercept, without turning a failed claim into a win", () => {
  buildGameContract({ game: "Salvage", gameModule: { versions: { 1: salvage } } });
  const t = table(salvage, {}, { sealed: false });
  expect(t.last.nextState.optional).toEqual([1, 2]);
  expect(t.last.nextState.pending).toEqual([]);
  expect(t.play(1, { bid: 2 }, 100)).toBe("illegalMove");
  expect(t.play(2, { bid: 1 }, 101)).toBe("ok");
  expect(t.play(1, { bid: 1 }, 102, 0)).toBe("notActive");
  expect(t.last.outcomes).toEqual(places(3, 2));
});

it("closes an unanswered optional window without charging anyone a timeout loss", () => {
  const t = table(salvage, {}, { sealed: false });
  expect(t.timeout(5000 + DEADLINE_GRACE_MS)).toBe("abstain");
  expect(t.timeout(5001 + DEADLINE_GRACE_MS)).toBe("ok");
  expect(t.last.outcomes).toEqual(places(3, 0));
});

it.each([
  [1, 2],
  [2, 1],
])("resolves sealed claims by bid, even if seat %i answered first", (first, second) => {
  const t = table(salvage, {}, { sealed: true });
  expect(t.play(first, { bid: first }, 2000)).toBe("ok");
  expect(t.last.nextState.deadline).toBe(5000);
  expect(t.play(second, { bid: second }, 3000, 0)).toBe("ok");
  expect(t.last.outcomes).toEqual(places(3, 2));
});

it("counts only submitted bids on expiry", () => {
  const t = table(salvage, {}, { sealed: true });
  t.play(1, { bid: 2 }, 3000);
  t.timeout(6000);
  expect(t.last.outcomes).toEqual(places(3, 1));
});

it("narrows an open window after resignation without resetting the clock", () => {
  const t = table(salvage, {}, { sealed: false });
  t.resign(1, 1000);
  expect(t.last.nextState.optional).toEqual([2]);
  expect(t.last.nextState.deadline).toBe(5000);
  expect(t.play(1, { bid: 1 }, 1500)).toBe("notPending");
  t.resign(2, 2000);
  expect(t.last.outcomes).toEqual(places(3, 0));
});
