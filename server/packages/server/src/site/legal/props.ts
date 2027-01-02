import type { OperatorConfig } from "../config.js";

export interface LegalProps {
  /** The game's public name. */
  appName: string;
  operator: OperatorConfig;
}
