import { BaseGameDO } from "./do/game-do.js";
import { createWorker, type EngineConfig, type TestServices } from "./engine.js";

/** Export the handler as default and subclass GameDO under the configured binding name. */
export interface Engine<TEnv> {
  worker: ExportedHandler<TEnv>;
  GameDO: new (ctx: DurableObjectState, env: TEnv) => BaseGameDO<TEnv>;
}

/** Configure the Worker and its game objects once.
 * @example
 * ```ts
 * const engine: Engine<Env> = createEngine<Env>({
 *   gameModule, appName: "My Game",
 *   d1: env => env.GAME_DB,
 *   gameDO: env => env.GAME_DO,
 * });
 * export class GameDO extends engine.GameDO {}
 * export default engine.worker;
 * ```
 */
export function createEngine<TEnv extends object>(config: EngineConfig<TEnv>): Engine<TEnv> {
  return buildEngine(config);
}

export function buildEngine<TEnv extends object>(config: EngineConfig<TEnv>, testing?: TestServices<TEnv>): Engine<TEnv> {
  class GameDO extends BaseGameDO<TEnv> {
    constructor(ctx: DurableObjectState, env: TEnv) {
      super(ctx, env, config.gameModule, config.d1(env), testing?.firebaseAdmin);
    }
  }
  return { worker: createWorker(config, testing), GameDO };
}
