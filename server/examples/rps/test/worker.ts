import { createTestEngine } from "@eigeninteractive/server/testing";
import { engineConfig } from "../src/index";

const engine = createTestEngine<Env>(engineConfig);
export class GameDO extends engine.GameDO {}
export default engine.worker;
