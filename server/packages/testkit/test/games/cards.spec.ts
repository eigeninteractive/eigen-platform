import { type GameRules, IllegalMoveError, turn } from "@eigeninteractive/rules";
import { expect, it } from "vitest";
import { z } from "zod";
import { buildGameContract, projectView } from "../../src/index.js";
import { duel, places, table } from "./table.js";

// One-card poker. A single bet may follow a check. A fold never reveals
// either hand, including to spectators viewing the finished game.
const betting = z.enum(["check", "bet", "call", "fold"]);
const hand = z.object({ cards: z.array(z.int()), bets: z.array(betting), showdown: z.boolean() });
const view = z.object({ card: z.int().nullable(), shown: z.array(z.int()), bets: z.array(betting) });
const wager = z.object({ move: betting });
const poker: GameRules<z.infer<typeof hand>, z.infer<typeof view>, z.infer<typeof wager>> = {
  ...duel,
  schemas: { config: z.object({}), state: hand, observation: view, action: wager },
  initialState({ rng }) {
    const deck = [1, 2, 3];
    const first = deck.splice(Math.floor(rng.next() * deck.length), 1)[0];
    return { state: { cards: [first, deck[Math.floor(rng.next() * deck.length)]], bets: [], showdown: false }, next: turn(0) };
  },
  applyAction({ state, playerIndex, data: { move } }) {
    const facingBet = state.bets.at(-1) === "bet";
    if (facingBet !== (move === "call" || move === "fold")) throw new IllegalMoveError("invalid wager");
    const bets = [...state.bets, move];
    if (move === "fold") return { state: { ...state, bets }, outcome: places(2, 1 - playerIndex) };
    if (move === "call" || (move === "check" && bets.length === 2)) {
      return { state: { ...state, bets, showdown: true }, outcome: places(2, state.cards[0] > state.cards[1] ? 0 : 1) };
    }
    return { state: { ...state, bets }, next: turn(1 - playerIndex) };
  },
  computeObservation({ state, playerIndex, pending }) {
    return { data: { card: playerIndex === null ? null : state.cards[playerIndex], shown: state.showdown ? state.cards : [], bets: state.bets }, pendingPlayers: pending };
  },
};

it("deals reproducibly, rejects a free call and shows both cards only at showdown", () => {
  buildGameContract({ game: "Poker", gameModule: { versions: { 1: poker } } });
  const t = table(poker);
  const cards = t.last.frames.map((f) => f.data.card);
  expect(new Set(cards).size).toBe(2);
  expect(table(poker).last.frames).toEqual(t.last.frames);
  expect(t.play(0, { move: "call" }, 1)).toBe("illegalMove");
  expect(t.play(0, { move: "check" }, 2)).toBe("ok");
  expect(t.play(1, { move: "bet" }, 3)).toBe("ok");
  expect(t.last.frames[0].data).toEqual({ card: cards[0], bets: ["check", "bet"], shown: [] });
  expect(t.play(0, { move: "call" }, 4)).toBe("ok");
  expect(t.last.frames[1].data.shown).toEqual(cards);
  expect(t.last.outcomes).toEqual(places(2, Number(cards[0]) > Number(cards[1]) ? 0 : 1));
});

it("keeps folded hands private in replay", () => {
  const t = table(poker);
  t.play(0, { move: "bet" }, 1);
  t.play(1, { move: "fold" }, 2);
  expect(t.last.outcomes).toEqual(places(2, 0));
  expect(projectView(poker, { seat: null, config: {}, isReplay: true, state: t.last.nextState.state, pending: [] }).data).toEqual({ card: null, shown: [], bets: ["bet", "fold"] });
});

// One-trick partnership contract. The first bid wins the contract. Declarer
// controls the exposed hand opposite them after the opening lead. Tens encode suit.
const deal = z.object({ hands: z.array(z.array(z.int())), declarer: z.int().nullable(), trick: z.array(z.int()) });
const seatView = z.object({ hand: z.array(z.int()), dummy: z.array(z.int()), declarer: z.int().nullable(), trick: z.array(z.int()) });
const bidOrPlay = z.discriminatedUnion("type", [z.object({ type: z.literal("bid") }), z.object({ type: z.literal("pass") }), z.object({ type: z.literal("play"), card: z.int() })]);
const suit = (card: number) => Math.floor(card / 10);
const partnerships: GameRules<z.infer<typeof deal>, z.infer<typeof seatView>, z.infer<typeof bidOrPlay>> = {
  ...duel,
  playerLimits: () => ({ minPlayers: 4, maxPlayers: 4 }),
  schemas: { config: z.object({}), state: deal, observation: seatView, action: bidOrPlay },
  initialState: () => ({
    state: {
      hands: [
        [14, 21],
        [12, 23],
        [13, 22],
        [11, 24],
      ],
      declarer: null,
      trick: [],
    },
    next: turn(0),
  }),
  applyAction({ state, playerIndex, data }) {
    const { declarer, hands, trick } = state;
    if (declarer === null) {
      if (data.type === "play") throw new IllegalMoveError("bid first");
      if (data.type === "pass" && playerIndex === 3) return { state, outcome: places(4, null, 2) };
      return { state: { ...state, declarer: data.type === "bid" ? playerIndex : null }, next: turn((playerIndex + 1) % 4) };
    }
    if (data.type !== "play") throw new IllegalMoveError("auction closed");
    const leader = (declarer + 1) % 4;
    const seat = (leader + trick.length) % 4;
    const held = hands[seat];
    if (!held.includes(data.card)) throw new IllegalMoveError("card not held");
    if (trick.length && suit(data.card) !== suit(trick[0]) && held.some((c) => suit(c) === suit(trick[0]))) throw new IllegalMoveError("follow suit");
    const played = [...trick, data.card];
    const nextState = {
      ...state,
      trick: played,
      hands: hands.with(
        seat,
        held.filter((c) => c !== data.card),
      ),
    };
    if (played.length === 4) {
      const high = Math.max(...played.filter((c) => suit(c) === suit(played[0])));
      return { state: nextState, outcome: places(4, (leader + played.indexOf(high)) % 2, 2) };
    }
    const next = (seat + 1) % 4;
    return { state: nextState, next: turn(next === (declarer + 2) % 4 ? declarer : next) };
  },
  applyLifecycle({ state, data }) {
    const loser = data.type === "timeout" ? data.expired[0] : data.playerIndex;
    return { state, outcome: places(4, 1 - (loser % 2), 2) };
  },
  computeObservation({ state: { hands, trick, declarer }, playerIndex, pending }) {
    const dummy = declarer !== null && trick.length > 0 ? hands[(declarer + 2) % 4] : [];
    return { data: { hand: playerIndex === null ? [] : hands[playerIndex], dummy, trick, declarer }, pendingPlayers: pending };
  },
};

it("switches from bidding to play and charges the deciding seat for the exposed hand", () => {
  buildGameContract({ game: "Partnerships", gameModule: { versions: { 1: partnerships } } });
  const t = table(partnerships, { budgetSeconds: 10 });
  t.play(0, { type: "bid" }, 1000);
  expect(t.last.frames[0].data.dummy).toEqual([]);
  t.play(1, { type: "play", card: 12 }, 2000);
  expect(t.last.frames[0].data.dummy).toEqual([13, 22]);
  expect(t.play(2, { type: "play", card: 13 }, 2100)).toBe("notPending");
  expect(t.play(0, { type: "play", card: 22 }, 2200)).toBe("illegalMove");
  expect(t.play(0, { type: "play", card: 13 }, 3000)).toBe("ok");
  expect(t.last.nextState.playerTimes).toEqual([8000, 9000, 10000, 10000]);
  t.play(3, { type: "play", card: 11 }, 4000);
  t.play(0, { type: "play", card: 14 }, 5000);
  expect(t.last.outcomes).toEqual(places(4, 0, 2));
});

it("assigns a forfeit to the whole partnership even outside the actor's turn", () => {
  const t = table(partnerships);
  t.play(0, { type: "pass" }, 100);
  t.resign(2, 200);
  expect(t.last.outcomes).toEqual(places(4, 1, 2));
});
