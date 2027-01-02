import { createEngine, type Engine } from "@eigeninteractive/server";
import brand from "../../branding.json";
import gameModule from "./module/index.js";

const engine: Engine<Env> = createEngine<Env>({
  gameModule,
  appName: brand.name,
  d1: (env) => env.GAME_DB,
  gameDO: (env) => env.GAME_DO,

  // Add your operator details and review /support and the legal pages before launch.
  // https://eigeninteractive.com/docs/ship-it/branding
  // site: {
  //   tagline: brand.description,
  //   primaryColor: brand.colors.primary,
  //   screenshots: [], // selected filenames under app/web/screenshots/
  //   operator: {
  //     name: "Your Company Ltd",
  //     jurisdiction: "India",
  //     contactEmail: "hello@example.com",
  //     effectiveDate: "1 July 2026",
  //   },
  // },
});

export class GameDO extends engine.GameDO {}
export default engine.worker;
