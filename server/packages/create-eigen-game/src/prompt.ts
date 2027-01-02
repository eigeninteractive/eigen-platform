import type { Readable, Writable } from "node:stream";
import { confirm, isCancel, S_BAR, select, text } from "@clack/prompts";
import color from "picocolors";
import type { PackageManager } from "./index.js";

export interface Io {
  input?: Readable;
  output?: Writable;
}

/**
 * Two or more dot-separated Java identifiers. `flutter create --org` accepts
 * anything and defers the complaint to Gradle, which reports it as a manifest
 * error in a generated file, so `com.example-games` costs a full scaffold and
 * a first build before anyone learns that a hyphen is not legal in a package
 * segment.
 */
export const ORG = /^[A-Za-z_][A-Za-z0-9_]*(\.[A-Za-z_][A-Za-z0-9_]*)+$/;

/** The default, which an empty answer accepts. */
export const DEFAULT_ORG = "com.example";

const bar = color.gray(S_BAR);

/** A `com.acme.chess` answer to a game called `chess`, which yields `com.acme.chess.chess`. */
export function repeatsGameName(org: string, game: string): boolean {
  return org.split(".").at(-1) === game;
}

/** The organization implied by an answer that already ends in the game name. */
export function withoutGameName(org: string): string | undefined {
  const shorter = org.split(".").slice(0, -1).join(".");
  return ORG.test(shorter) ? shorter : undefined;
}

/** Return the organization prefix, undefined for the default or null on cancellation. */
export async function askForOrg(game: string, registering: boolean, io: Io = {}): Promise<string | undefined | null> {
  const input = io.input ?? process.stdin;
  const output = io.output ?? process.stdout;
  output.write(`${bar}  ${color.dim("Prefixes the Android applicationId, which Google Play makes permanent at first upload.")}\n`);
  if (registering) output.write(`${bar}  ${color.dim("Also the Android app registered in the selected Firebase project.")}\n`);
  const org = await text({
    input,
    output,
    message: `Organization prefix (Flutter appends .${game})`,
    placeholder: DEFAULT_ORG,
    defaultValue: DEFAULT_ORG,
    validate: (value) => (!value || ORG.test(value) ? undefined : "Two or more dot-separated segments, as in com.example or dev.yourname.games."),
  });
  if (isCancel(org)) return null;
  if (org === DEFAULT_ORG) return undefined;

  const shorter = repeatsGameName(org, game) ? withoutGameName(org) : undefined;
  if (shorter !== undefined) {
    const shorten = await confirm({
      message: `That gives ${color.yellow(`${org}.${game}`)}, the game name twice. Use ${color.green(shorter)} instead?`,
      initialValue: true,
      input,
      output,
    });
    if (isCancel(shorten)) return null;
    if (shorten) return shorter;
  }

  return org;
}

async function ask(message: string, initialValue: boolean, hint: string, io: Io): Promise<boolean | null> {
  const input = io.input ?? process.stdin;
  const output = io.output ?? process.stdout;
  output.write(`${bar}\n${bar}  ${color.dim(hint)}\n`);
  const answer = await confirm({ message, initialValue, input, output });
  return isCancel(answer) ? null : answer;
}

/** Defaulted to yes: the scaffold is a few hundred generated files, and a commit is what makes the first `git diff` the first game change rather than all of them. */
export function askForGit(io: Io = {}): Promise<boolean | null> {
  return ask("Initialise a git repository and commit the scaffold?", true, "Commits once, so your first diff is your first game change.", io);
}

export function askForWorkflows(io: Io = {}): Promise<boolean | null> {
  return ask("Add GitHub Actions checks for pull requests?", false, "No signing credentials needed. Use `add workflows` to enable later.", io);
}

/**
 * The package manager, asked only when nothing else could say.
 *
 * `npm create` and `pnpm create` both set `npm_config_user_agent`, so this is
 * reached by the paths that do not: a global install, or running the binary
 * directly. Rare, but it decides what every generated script says, and the old
 * silent fallback to pnpm was a guess printed into a project's package.json.
 */
export async function askForPackageManager(io: Io = {}): Promise<PackageManager | null> {
  const answer = await select<PackageManager>({
    message: "Which package manager should the generated scripts use?",
    options: [
      { value: "pnpm", label: "pnpm" },
      { value: "npm", label: "npm" },
    ],
    input: io.input ?? process.stdin,
    output: io.output ?? process.stdout,
  });
  return isCancel(answer) ? null : answer;
}
