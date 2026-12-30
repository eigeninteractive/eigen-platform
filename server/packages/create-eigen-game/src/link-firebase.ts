/** Read the project configured for optional push. */
import { existsSync, readFileSync } from "node:fs";
import { resolve } from "node:path";

/** What the Firebase step managed to settle, and what it left for the console. */
export interface FirebaseLink {
  /** The project now in `wrangler.jsonc`, or null when FlutterFire recorded none. */
  projectId: string | null;
}

function readJson(path: string): unknown {
  if (!existsSync(path)) return undefined;
  try {
    return JSON.parse(readFileSync(path, "utf8"));
  } catch {
    // A file this step only reads is never worth failing a finished scaffold
    // for. The value counts as unset, and the summary says so.
    return undefined;
  }
}

/**
 * The project FlutterFire recorded for the Dart output this app uses.
 *
 * `firebase.json` is FlutterFire's own record rather than something this
 * scaffold writes, so it is read defensively: a shape that does not match is
 * treated as "not configured", which is the same answer as a run that never
 * happened.
 */
export function configuredProject(appRoot: string): string | null {
  const record = readJson(resolve(appRoot, "firebase.json")) as { flutter?: { platforms?: { dart?: Record<string, { projectId?: unknown }> } } } | undefined;
  const projectId = record?.flutter?.platforms?.dart?.["lib/firebase_options.dart"]?.projectId;
  return typeof projectId === "string" && projectId !== "" ? projectId : null;
}

/** What the Firebase step settled, for the summary to report. */
export function readFirebaseLink(root: string): FirebaseLink {
  const appRoot = resolve(root, "app");
  return { projectId: configuredProject(appRoot) };
}
