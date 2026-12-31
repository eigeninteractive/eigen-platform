#!/usr/bin/env node

// Melos determines the Dart releases before Changesets versions npm packages.
// The generated Changeset joins any existing CLI changes in a single bump.
// A local scaffold uses workspace sources. Publication checks the registry.

import { readFileSync, writeFileSync } from "node:fs";
import { dirname, resolve } from "node:path";
import { fileURLToPath } from "node:url";

/** The floors this script owns: published package to the constant naming it. */
export const FLOORS = Object.freeze({
  eigen_flutter: "flutterClientVersion",
  eigen_shell: "flutterShellVersion",
  eigen_firebase: "firebaseAdapterVersion",
  eigen_codegen: "dartCodegenVersion",
});

/**
 * Released by the same workflow and deliberately not floors.
 *
 * `eigen_client` reaches a scaffolded app through `eigen_flutter` rather than
 * by name, and `eigen_api` is stamped from the engine and published on npm's
 * clock. Naming them here rather than ignoring unknown arguments keeps a typo
 * an error instead of a silent no-op.
 */
export const UNPINNED = Object.freeze(["eigen_api", "eigen_client"]);

const EXACT = /^(\d+)\.(\d+)\.(\d+)$/;

const parse = (value, what) => {
  const match = EXACT.exec(value);
  if (!match) throw new Error(`${what} must be an exact x.y.z version, got ${JSON.stringify(value)}`);
  return [Number(match[1]), Number(match[2]), Number(match[3])];
};

const compare = (a, b) => {
  for (let index = 0; index < 3; index += 1) {
    if (a[index] !== b[index]) return a[index] - b[index];
  }
  return 0;
};

// A patch may add an API the template now uses, so the minimum is the
// tested version. A lower release would strand an existing floor.
export function nextFloor(current, released, name) {
  const floor = /^\^(\d+\.\d+\.\d+)$/.exec(current);
  if (!floor) throw new Error(`${name}'s floor must be a caret on an exact version, got ${JSON.stringify(current)}`);

  const order = compare(parse(released, `${name}'s released version`), parse(floor[1], `${name}'s floor`));
  if (order < 0) {
    throw new Error(`${name} ${released} is older than the floor ${current} the scaffolder already names, so this release would lower it; reconcile the two by hand`);
  }
  return order === 0 ? undefined : `^${released}`;
}

/** Replaces one floor constant, insisting it appears exactly once. */
export function rewriteConstant(source, constant, floor) {
  const pattern = new RegExp(`(const ${constant} = ")\\^\\d+\\.\\d+\\.\\d+(")`, "g");
  const found = source.match(pattern) ?? [];
  if (found.length !== 1) {
    throw new Error(`expected exactly one \`const ${constant} = "^x.y.z"\` to rewrite, found ${found.length}`);
  }
  return source.replace(pattern, `$1${floor}$2`);
}

/** Check the match count so a changed test format cannot skip a floor. */
export function rewriteExpectations(spec, name, floor, expected) {
  const pattern = new RegExp(`${name}@\\^\\d+\\.\\d+\\.\\d+`, "g");
  const found = spec.match(pattern) ?? [];
  if (found.length !== expected) {
    throw new Error(`expected ${expected} \`${name}@^x.y.z\` expectations to rewrite, found ${found.length}`);
  }
  return spec.replace(pattern, `${name}@${floor}`);
}

/** How many times each floor is asserted in `test/scaffold.spec.ts`. */
const EXPECTATIONS = Object.freeze({
  eigen_flutter: 1,
  eigen_shell: 1,
  eigen_firebase: 1,
  // Once in the standard scaffold's arguments, once where the contract step
  // asserts the generator is installed.
  eigen_codegen: 2,
});

/** Parses `name=version` arguments into the releases this should apply. */
export function releases(args) {
  const parsed = new Map();
  for (const argument of args) {
    const separator = argument.indexOf("=");
    if (separator < 1) throw new Error(`expected <package>=<version>, got ${JSON.stringify(argument)}`);
    const name = argument.slice(0, separator);
    const version = argument.slice(separator + 1);
    if (UNPINNED.includes(name)) continue;
    if (!(name in FLOORS)) {
      throw new Error(`${name} is not a package the scaffolder pins; it emits ${Object.keys(FLOORS).join(", ")}`);
    }
    parse(version, `${name}'s released version`);
    parsed.set(name, version);
  }
  return parsed;
}

const packageRoot = resolve(dirname(fileURLToPath(import.meta.url)), "..");

function main(args) {
  const sourcePath = resolve(packageRoot, "src/index.ts");
  const specPath = resolve(packageRoot, "test/scaffold.spec.ts");

  let source = readFileSync(sourcePath, "utf8");
  let spec = readFileSync(specPath, "utf8");
  const raised = [];

  for (const [name, version] of releases(args)) {
    const constant = FLOORS[name];
    const current = new RegExp(`const ${constant} = "(\\^\\d+\\.\\d+\\.\\d+)"`).exec(source)?.[1];
    if (!current) throw new Error(`could not read the current ${constant} out of src/index.ts`);

    const floor = nextFloor(current, version, name);
    if (!floor) continue;

    source = rewriteConstant(source, constant, floor);
    spec = rewriteExpectations(spec, name, floor, EXPECTATIONS[name]);
    raised.push({ name, from: current, to: floor });
  }

  if (raised.length === 0) {
    console.log("Every scaffolder floor already names the versions being released.");
    return;
  }

  writeFileSync(sourcePath, source);
  writeFileSync(specPath, spec);

  const changesetPath = resolve(packageRoot, `../../.changeset/scaffold-${raised[0].name}-${raised[0].to.slice(1)}.md`);
  const versions = raised.map(({ name, to }) => `${name} ${to}`).join(", ");
  writeFileSync(changesetPath, ["---", '"create-eigen-game": patch', "---", "", `Use ${versions} in new games.`, ""].join("\n"));

  for (const { name, from, to } of raised) {
    console.log(`::notice::scaffolder floor ${name} ${from} -> ${to}`);
  }
}

// Only when run, so the test can import the pieces above.
if (process.argv[1] && resolve(process.argv[1]) === resolve(fileURLToPath(import.meta.url))) {
  main(process.argv.slice(2));
}
