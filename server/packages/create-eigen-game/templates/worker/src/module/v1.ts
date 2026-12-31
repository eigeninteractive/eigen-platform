import { type GameRules, turn } from "@eigeninteractive/rules";
import { z } from "zod";

const stateSchema = z.object({ count: z.int().min(0) });
const observationSchema = z.object({ count: z.int().min(0) });
const actionSchema = z.object({ amount: z.int().min(1) });
const configSchema = z.object({ target: z.int().min(1) });

type State = z.infer<typeof stateSchema>;
type Observation = z.infer<typeof observationSchema>;
type Action = z.infer<typeof actionSchema>;
type Config = z.infer<typeof configSchema>;

const outcome = (winner: number) => [
  { playerIndex: winner, result: "win" as const, placement: 1, teamIndex: winner },
  { playerIndex: 1 - winner, result: "loss" as const, placement: 2, teamIndex: 1 - winner },
];

export const rulesV1: GameRules<State, Observation, Action, Config> = {
  schemas: {
    state: stateSchema,
    observation: observationSchema,
    action: actionSchema,
    config: configSchema,
  },

  initialState: () => ({
    state: { count: 0 },
    next: turn(0),
  }),

  applyAction: ({ state, data, playerIndex, config }) => {
    const count = state.count + data.amount;
    if (count >= config.target) return { state: { count }, outcome: outcome(playerIndex) };
    return { state: { count }, next: turn(1 - playerIndex) };
  },

  applyLifecycle: ({ state, data }) => {
    const loser = data.type === "timeout" ? data.expired[0] : data.playerIndex;
    return {
      state,
      outcome: outcome(1 - loser),
    };
  },

  computeObservation: ({ state, pending }) => ({
    data: state,
    pendingPlayers: pending,
  }),

  // Two seats because applyAction passes the turn with 1 - playerIndex.
  playerLimits: () => ({ minPlayers: 2, maxPlayers: 2 }),
  timingOptions: () => [{ mode: "untimed" }],
  ratingPool: () => null,
  botSeatable: () => true,

  // The in-engine bot brain, keyed by the bot registry's `username`. The Dart
  // twin in `app/lib/game/v1/local_rules.dart` ships a brain under the same
  // name, so one registered bot is playable on the server and on the device.
  botActions: {
    "example-bot": () => ({ amount: 1 }),
  },
};
