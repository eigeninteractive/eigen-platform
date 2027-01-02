import { BaseGameDO, createEngine } from "@eigeninteractive/server";
import brand from "../../branding.json";
import gameModule from "./module/index.js";

export class GameDO extends BaseGameDO<Env> {
  protected readonly gameModule = gameModule;

  protected d1(env: Env): D1Database {
    return env.GAME_DB;
  }
}

export default createEngine({
  gameModule,
  appName: brand.name,
  d1: (env: Env) => env.GAME_DB,
  gameDO: (env: Env) => env.GAME_DO,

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
