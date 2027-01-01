import type { ApplyLifecycleArgs, GameRules, JsonObject, OutcomeEntry } from "@eigeninteractive/rules";
import { type CommitInput, type CommitPlan, commit, type GameRow, type Intent, isRejected } from "../../src/index.js";

// Test-only driver. Every move goes through the same kernel used in production.
// Keep the previous frames for the same-view check on concurrent submissions.
export function table(rules: CommitInput["rules"], clock: Partial<Pick<GameRow, "budgetSeconds" | "incrementSeconds" | "turnSeconds">> = {}, config: JsonObject = {}) {
  const game: GameRow = { status: "ready", origin: "online", config, schemaVersion: 1, rated: false, ratingPool: null, turnSeconds: null, budgetSeconds: null, incrementSeconds: null, ...clock };
  const roster = Array.from({ length: rules.playerLimits({ config }).minPlayers }, (_, playerIndex) => ({ playerIndex, userId: String(playerIndex), botId: null, type: "human" as const }));
  const history: CommitPlan[] = [];
  function step(intent: Intent, now: number) {
    const current = history.at(-1);
    const input: CommitInput = { game, state: current?.nextState ?? null, roster, rules, intent, now };
    if (intent.kind === "action" && current && intent.expectedVersion < current.nextState.version) {
      input.staleViews = { expected: history[intent.expectedVersion]?.frames[intent.seat] ?? null, current: current.frames[intent.seat] ?? null };
    }
    const result = commit(input);
    if (isRejected(result)) return result.code;
    history.push(result);
    game.status = result.outcomes ? "finished" : "active";
    return "ok";
  }
  if (step({ kind: "start", seed: "00112233445566778899aabbccddeeff" }, 0) !== "ok") throw new Error("start rejected");
  return {
    get last() {
      return history[history.length - 1];
    },
    play(seat: number, data: JsonObject, now: number, expectedVersion = history.length - 1) {
      return step({ kind: "action", seat, data, expectedVersion, actor: "user" }, now);
    },
    timeout(now: number) {
      return step({ kind: "lifecycle", type: "timeout" }, now);
    },
    resign(seat: number, now: number) {
      return step({ kind: "lifecycle", type: "forfeit", seat }, now);
    },
  };
}

export function places(seats: number, winner: number | null, teams = seats): OutcomeEntry[] {
  return Array.from({ length: seats }, (_, playerIndex) => {
    const teamIndex = playerIndex % teams;
    const won = teamIndex === winner;
    return { playerIndex, teamIndex, result: winner === null ? "draw" : won ? "win" : "loss", placement: winner === null || won ? 1 : 2 };
  });
}

export const duel = {
  playerLimits: () => ({ minPlayers: 2, maxPlayers: 2 }),
  timingOptions: () => [{ mode: "untimed" }, { mode: "budget", minBudgetSeconds: 10, maxBudgetSeconds: 120, minIncrementSeconds: 0, maxIncrementSeconds: 2 }] as const,
  ratingPool: () => null,
  botSeatable: () => false,
  applyLifecycle<S extends JsonObject>({ state, data }: ApplyLifecycleArgs<S>) {
    const losers = data.type === "timeout" ? data.expired : [data.playerIndex];
    return { state, outcome: places(2, losers.length === 1 ? 1 - losers[0] : null) };
  },
} satisfies Partial<GameRules>;
