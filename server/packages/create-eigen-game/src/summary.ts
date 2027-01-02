/**
 * The closing summary, and the only output of a scaffold anyone reads.
 *
 * A run drives several tools with plenty to say, so where the project went,
 * what to edit, and what to run are worth restating at the bottom. Returned in
 * pieces rather than as one block, because the CLI renders each in a different
 * shape: the outcomes as status lines, the commands as a boxed note, the
 * destination as the closing line.
 *
 * Its own module so it can be asserted: `cli.ts` is the bin entry and runs
 * `main` on import, which makes anything defined there untestable. The package
 * `exports` map does not expose this, so it is internal despite being
 * importable by the tests.
 */
import type { PackageManager, ScaffoldResult } from "./index.js";

export interface Summary {
  /** What became of the repository and of Firebase, when there is something to say. */
  status: string[];
  /** The commands worth having, as one block. */
  next: string;
  /** One-line asides, after the block. */
  footnotes: string[];
  /** The closing line. */
  headline: string;
}

/** Two-column rows, aligned to the widest left cell. */
function columns(rows: [string, string][]): string[] {
  const width = Math.max(...rows.map(([left]) => left.length));
  return rows.map(([left, right]) => `  ${left.padEnd(width)}  ${right}`);
}

export function summarise(result: ScaffoldResult, manager: PackageManager, workflows: boolean): Summary {
  const run = manager === "npm" ? "npm run" : "pnpm";
  const status: string[] = [];

  // Only the outcomes that leave the reader something to know. `failed` has
  // already warned, in more detail than a summary line could carry.
  if (result.git === "committed") status.push(`Committed as "Scaffold ${result.name}"`);
  if (result.git === "existing") status.push("Created inside a repository you already had, so nothing was committed");
  if (result.firebase === "configured") status.push(result.git === "committed" ? "Firebase is configured, and everything it generated is in that commit" : "Firebase is configured");
  if (result.link?.projectId != null) status.push(`FIREBASE_PROJECT_ID is set to ${result.link.projectId}, and app-config.json points at the local Worker`);

  const next = [
    "Write the game",
    ...columns([
      ["server/src/module/v1.ts", "the authoritative rules"],
      ["app/lib/game/v1/rules.dart", "the presentation twin"],
    ]),
    "",
    `Then, from ${result.name}/`,
    ...columns([
      [`${run} dev`, "play locally in Chrome"],
      [`${run} dev:android`, "play on an Android emulator"],
      [`${run} check`, "check both halves"],
      [`cd server && ${run} test:watch`, "rules and twin fixtures"],
    ]),
    ...(result.firebase === "configured" ? ["Choose optional Firebase services in app/app-config.json. Web push requires FIREBASE_VAPID_KEY."] : []),
  ].join("\n");

  const footnotes = ["Docs: https://eigeninteractive.com"];
  if (!workflows) footnotes.unshift("Run `create-eigen-game add workflows` to enable pull request checks.");

  return { status, next, footnotes, headline: `${result.name} is ready, at ${result.root}` };
}
