/**
 * The RPS {@link GameModule}: the {@link GameRules} units keyed by
 * `schemaVersion`: exactly the versions this build ships.
 */

import type { GameModule } from "@eigeninteractive/rules";
import { z } from "zod";
import { rulesV1 } from "./v1.js";

export default {
  preferences: z.object({ showHint: z.boolean().default(true) }),
  versions: { 1: rulesV1 },
} satisfies GameModule;
