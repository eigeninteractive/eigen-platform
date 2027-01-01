import { collect, continueWith, type GameRules, IllegalMoveError, passthroughObservation, turn } from "@eigeninteractive/rules";
import { describe, expect, it } from "vitest";
import { z } from "zod";
import { buildGameContract, projectView } from "../../src/index.js";
import { duel, places, table } from "./table.js";

// A 3x3 pawn race. Win by reaching the far rank or immobilising the opponent.
const board = z.object({ cells: z.array(z.int().min(-1).max(1)).length(9) });
const move = z.object({ from: z.int().min(0).max(8), to: z.int().min(0).max(8) });
function legal(cells: number[], seat: number, from: number, to: number) {
  if (cells[from] !== seat || Math.floor(to / 3) - Math.floor(from / 3) !== (seat === 0 ? 1 : -1)) return false;
  const file = Math.abs((to % 3) - (from % 3));
  return file === 0 ? cells[to] === -1 : file === 1 && cells[to] === 1 - seat;
}
type Board = z.infer<typeof board>;
const pawns: GameRules<Board, Board, z.infer<typeof move>> = {
  ...duel,
  schemas: { config: z.object({}), state: board, observation: board, action: move },
  initialState: () => ({ state: { cells: [0, 0, 0, -1, -1, -1, 1, 1, 1] }, next: turn(0) }),
  applyAction({ state: { cells }, data: { from, to }, playerIndex: seat }) {
    if (!legal(cells, seat, from, to)) throw new IllegalMoveError("illegal pawn move");
    const state = { cells: cells.with(from, -1).with(to, seat) };
    const won = Math.floor(to / 3) === (seat === 0 ? 2 : 0) || !cells.some((_, a) => cells.some((_, b) => legal(state.cells, 1 - seat, a, b)));
    return won ? { state, outcome: places(2, seat) } : { state, next: turn(1 - seat) };
  },
  computeObservation: passthroughObservation,
};

// Both commanders secretly place a flag, then the attacker probes one lane.
// A setup submission must not expose which lane was chosen or who has locked in.
const flags = z.object({ lanes: z.array(z.int().nullable()), probe: z.int().nullable() });
const report = z.object({ own: z.int().nullable(), probe: z.int().nullable() });
const order = z.discriminatedUnion("type", [z.object({ type: z.literal("deploy"), lane: z.int().min(0).max(2) }), z.object({ type: z.literal("probe"), lane: z.int().min(0).max(2) })]);
const outposts: GameRules<z.infer<typeof flags>, z.infer<typeof report>, z.infer<typeof order>> = {
  ...duel,
  schemas: { config: z.object({}), state: flags, observation: report, action: order },
  initialState: () => ({ state: { lanes: [null, null], probe: null }, next: collect([0, 1]) }),
  applyAction({ state, playerIndex: seat, pending, data }) {
    if (data.type === "deploy" && state.lanes[seat] === null) {
      const left = pending.filter((i) => i !== seat);
      return { state: { ...state, lanes: state.lanes.with(seat, data.lane) }, next: left.length ? continueWith(left) : turn(0) };
    }
    if (data.type !== "probe" || state.lanes.includes(null)) throw new IllegalMoveError("wrong phase");
    return { state: { ...state, probe: data.lane }, outcome: places(2, data.lane === state.lanes[1] ? 0 : 1) };
  },
  computeObservation({ state, playerIndex, pending }) {
    return { data: { own: playerIndex === null ? null : state.lanes[playerIndex], probe: state.probe }, pendingPlayers: pending.filter((i) => i === playerIndex) };
  },
};

describe("board games", () => {
  it("exports both games as portable payloads", () => {
    for (const [game, rules] of Object.entries({ pawns, outposts })) buildGameContract({ game, gameModule: { versions: { 1: rules } } });
  });
  it("rejects illegal captures, pays increments and promotes on the last rank", () => {
    const t = table(pawns, { budgetSeconds: 10, incrementSeconds: 1 });
    expect(t.play(0, { from: 0, to: 4 }, 500)).toBe("illegalMove");
    expect(t.play(0, { from: 0, to: 3 }, 2000)).toBe("ok");
    expect(t.last.nextState.playerTimes).toEqual([9000, 10000]);
    expect(t.play(1, { from: 8, to: 5 }, 3000)).toBe("ok");
    expect(t.play(0, { from: 3, to: 7 }, 4000)).toBe("ok");
    expect(t.last.outcomes).toEqual(places(2, 0));
  });
  it("keeps hidden setup concurrent and starts a new decision after collection", () => {
    const t = table(outposts, { budgetSeconds: 10 });
    const before = t.last.frames[0];
    expect(t.play(1, { type: "deploy", lane: 2 }, 1000)).toBe("ok");
    expect(t.last.frames[0]).toEqual(before);
    expect(t.last.nextState.deadline).toBe(10000);
    expect(t.play(0, { type: "deploy", lane: 1 }, 3000, 0)).toBe("ok");
    expect(t.last.nextState.playerTimes).toEqual([7000, 9000]);
    expect(t.play(0, { type: "probe", lane: 2 }, 3200, 0)).toBe("stateUpdated");
    expect(t.play(0, { type: "probe", lane: 2 }, 3400)).toBe("ok");
    expect(t.last.outcomes).toEqual(places(2, 0));
    expect(projectView(outposts, { state: t.last.nextState.state, pending: [], seat: null, config: {}, isReplay: true }).data).toEqual({ own: null, probe: 2 });
  });
  it("expires only the outstanding commander's bank", () => {
    const t = table(outposts, { budgetSeconds: 10 });
    t.play(1, { type: "deploy", lane: 1 }, 3000);
    expect(t.timeout(11000)).toBe("ok");
    expect(t.last.outcomes).toEqual(places(2, 1));
  });
});
