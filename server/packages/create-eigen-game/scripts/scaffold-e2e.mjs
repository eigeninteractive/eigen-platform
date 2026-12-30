#!/usr/bin/env node

// Scaffolds a real project and compiles both halves of it.
//
// This is the only thing that checks the Dart templates at all. `pnpm -r
// typecheck` compiles `templates/worker` against the workspace engine, but
// nothing anywhere compiled `templates/app-overlay`, the files that import
// `package:eigen_flutter/eigen_flutter.dart`, so the pinned `eigen_flutter`
// range was an assertion no build ever tested. eigen-flutter's own `example/`
// is a different tree and cannot stand in for it.
//
// It is also the only check that `npm create eigen-game` produces something
// that builds, rather than something whose pieces each build separately.
//
// ── Which engine this resolves ────────────────────────────────────────────────
//
// The generated server declares the engine by RANGE, from npm. That is the
// wrong thing to resolve here, and fatally so at release time: when the version
// pull request raises the engine to a new line, the scaffolder emits that line
// before it exists on npm, and the install would fail on the very commit that
// publishes it. The gate would deadlock every line-crossing release.
//
// So the four engine packages are overridden to this workspace. That also makes
// the check the more useful one: it compiles the templates against the engine
// about to ship rather than the engine that shipped last.
//
// Future hosted Dart ranges cannot resolve before their packages are published.
// The unit test asserts exactly which ranges the production scaffolder passes
// to `flutter pub add`; this harness writes the Eigen ranges into the generated
// pubspec and lets pub manage the external dependencies as in a real install.
// A separate registry query below still checks the engine/eigen_api wire line.

import { execFileSync } from "node:child_process";
import { appendFileSync, existsSync, mkdtempSync, readFileSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { scaffoldGame } from "../dist/index.js";

const packageRoot = resolve(dirname(fileURLToPath(import.meta.url)), "..");
const workspaceRoot = resolve(packageRoot, "../..");
const platformRoot = resolve(workspaceRoot, "..");

const ENGINE_PACKAGES = ["rules", "kernel", "server", "testkit"];
const buildTarget = process.argv[2] ?? "all";

if (!["all", "android", "web"].includes(buildTarget)) {
  throw new Error(`unknown scaffold build target ${JSON.stringify(buildTarget)}; expected all, android, or web`);
}

const shell = (command, args, cwd) => {
  console.log(`\n$ ${command} ${args.join(" ")}   (${cwd})`);
  execFileSync(command, args, { cwd, stdio: "inherit" });
};

/** Only Eigen packages can require unpublished versions. */
const addAppDependencies = (specs, cwd) => {
  const dependencies = [];
  const external = [];
  for (const spec of specs) {
    const match = /^(eigen_[a-z_]+)@(.+)$/.exec(spec);
    if (match) dependencies.push(`  ${match[1]}: ${match[2]}`);
    else external.push(spec);
  }
  const path = resolve(cwd, "pubspec.yaml");
  const pubspec = readFileSync(path, "utf8");
  const markers = [...pubspec.matchAll(/^dependencies:\s*$/gm)];
  if (markers.length !== 1) throw new Error(`${path} must contain exactly one dependencies section`);
  writeFileSync(path, pubspec.replace(/^dependencies:\s*$/m, `dependencies:\n${dependencies.join("\n")}`));
  // flutter create already declares some packages (including material_ui).
  // pub add updates those constraints in place and adds the missing packages.
  if (external.length) shell("flutter", ["pub", "add", ...external], cwd);
};

/**
 * pnpm reads `overrides` from `pnpm-workspace.yaml` in a single-package project
 * too, and overrides apply transitively, which is what makes this work at all:
 * `@eigeninteractive/server` depends on `kernel` and peer-depends on `rules`,
 * and those would otherwise be fetched from npm at the very version that does
 * not exist yet.
 */
const overrideLines = () => ENGINE_PACKAGES.map((name) => `  "@eigeninteractive/${name}": "link:${resolve(workspaceRoot, "packages", name)}"`);

/** Preserve the generated server's build policy while adding local packages. */
const appendOverrides = (path) => {
  const existing = existsSync(path) ? readFileSync(path, "utf8") : "";
  if (/^overrides:\s*$/m.test(existing)) {
    writeFileSync(path, existing.replace(/^overrides:\s*$/m, ["overrides:", ...overrideLines()].join("\n")));
  } else {
    appendFileSync(path, ["", "overrides:", ...overrideLines(), ""].join("\n"));
  }
};

const target = resolve(mkdtempSync(resolve(tmpdir(), "eigen-scaffold-e2e-")), "e2e-game");

/**
 * The `name@range` arguments the scaffolder passed to `flutter pub add`.
 *
 * Captured from the seam rather than read out of `src/index.ts`, because the
 * floors are module-private constants there and the alternative is scraping the
 * source. `platform.mjs` used to scrape `docusaurus.config.ts` for a version
 * label; when that label became an expression the pattern did not fail, it
 * matched something else and reported the wrong string. What the scaffolder
 * emits is the thing worth checking anyway.
 */
const emittedFloors = new Map();
const recordFloors = (args) => {
  for (const argument of args) {
    const match = /^(?:dev:)?(eigen_[a-z_]+)@(.+)$/.exec(argument);
    if (match) emittedFloors.set(match[1], match[2]);
  }
};

const { root } = scaffoldGame({
  directory: target,
  packageManager: "pnpm",
  // The seam exists for the tests; here it is the hook that lands the overrides
  // after the templates are rendered and before anything is installed.
  run: (command, args, cwd) => {
    // Preserve the server template's explicit build-script policy. The root
    // needs a workspace file only for this test's unpublished local packages.
    if (args[0] === "install") appendOverrides(resolve(cwd, "pnpm-workspace.yaml"));
    // New platform packages cannot exist on pub.dev before the source that
    // introduces them lands. Put local roots in place and persist the exact
    // production arguments without asking pub to reject their old local
    // package versions against the future hosted constraints.
    if (command === "flutter" && args[0] === "pub" && args[1] === "add" && args.some((argument) => argument.startsWith("eigen_shell@"))) {
      writeFileSync(
        resolve(cwd, "pubspec_overrides.yaml"),
        [
          "dependency_overrides:",
          "  eigen_api:",
          `    path: ${JSON.stringify(resolve(workspaceRoot, "clients/dart"))}`,
          "  eigen_client:",
          `    path: ${JSON.stringify(resolve(platformRoot, "dart/eigen_client"))}`,
          "  eigen_codegen:",
          `    path: ${JSON.stringify(resolve(platformRoot, "dart/eigen_codegen"))}`,
          "  eigen_flutter:",
          `    path: ${JSON.stringify(resolve(platformRoot, "flutter"))}`,
          "  eigen_shell:",
          `    path: ${JSON.stringify(resolve(platformRoot, "shell"))}`,
          "  eigen_firebase:",
          `    path: ${JSON.stringify(resolve(platformRoot, "firebase"))}`,
          "",
        ].join("\n"),
      );
      addAppDependencies(args.slice(2), cwd);
      recordFloors(args);
      return;
    }
    if (command === "flutter" && args[0] === "pub" && args[1] === "add") recordFloors(args);
    shell(command, args, cwd);
  },
});

const serverRoot = resolve(root, "server");
const appRoot = resolve(root, "app");

/** The compatibility line a caret protects: the minor pre-1.0, the major after. */
const line = (version) => {
  const [major, minor] = version.replace(/^\D+/, "").split(".");
  return major === "0" ? `0.${minor}` : major;
};

/** The version `pub` actually settled on, read from the generated lockfile. */
const lockedVersion = (lock, name) => {
  const lines = lock.split("\n");
  const start = lines.indexOf(`  ${name}:`);
  if (start === -1) throw new Error(`${name} is not in the generated pubspec.lock`);
  for (let index = start + 1; index < lines.length && lines[index].startsWith("    "); index += 1) {
    const version = /^ {4}version: "?([^"\s]+)"?$/.exec(lines[index]);
    if (version) return version[1];
  }
  throw new Error(`no version recorded for ${name} in the generated pubspec.lock`);
};

/** Published releases that declare they speak a given engine line. */
const shellsSpeaking = async (engineLine) => {
  const url = "https://pub.dev/api/packages/eigen_flutter";
  const response = await fetch(url);
  if (!response.ok) throw new Error(`${url} responded ${response.status} ${response.statusText}`);
  const { versions = [] } = await response.json();
  return versions
    .filter((entry) => entry.retracted !== true && !entry.version.includes("-"))
    .filter((entry) => {
      const constraint = entry.pubspec?.dependencies?.eigen_api;
      return typeof constraint === "string" && line(constraint) === engineLine;
    })
    .map((entry) => entry.version);
};

// ── The two halves must speak the same wire ──────────────────────────────────
//
// `flutter analyze` below proves the templates match the shell's DART API. It
// says nothing about the wire: `eigen_flutter` records which engines it speaks
// through its own `eigen_api` constraint, and an integration one line behind can
// compile perfectly against templates that barely touch what changed. The
// mismatch would surface as a decode failure against a running server, long
// after the scaffold.
//
// So this asserts what the solver decided rather than predicting it.
//
// ── Why "mismatched" is not automatically "wrong" ────────────────────────────
//
// The integration CANNOT match a brand-new engine line, and that is structural rather
// than an oversight. `eigen_api` is published with the engine, and no
// `eigen_flutter` of any version number can constrain `^0.3.0` until
// `eigen_api 0.3.0` exists on pub.dev, which happens when the engine's own
// release merges.
//
// An unconditional assertion therefore fails on the version pull request that
// crosses the line, and as a required check it would block the very merge that
// publishes the `eigen_api` the shell is waiting for. The gate would deny
// entry to the only thing that could satisfy it.
//
// Asking pub.dev what exists separates the two states the raw comparison
// conflates:
//
//   no integration speaks this line yet → mid-crossing, expected, say so and pass
//   one does, and the pin misses it → the pin is stale, and that is a defect
//
// The second is also the signal to raise the pin: this job turns red the moment
// a compatible shell ships, which is exactly when the scaffolder should be
// released. Nothing has to notice on its own.
//
// This queries the registry the deleted resolver queried, for the opposite
// purpose. Choosing an integration by its `eigen_api` constraint is wrong, because the
// constraint cannot see the Dart API the templates call. Checking whether a
// integration for this line exists at all asks nothing about the Dart API, and the
// build above already answered that question.
const emittedEngine = JSON.parse(readFileSync(resolve(serverRoot, "package.json"), "utf8")).dependencies["@eigeninteractive/server"];
const lock = readFileSync(resolve(appRoot, "pubspec.lock"), "utf8");
const resolvedShell = lockedVersion(lock, "eigen_flutter");
const resolvedApi = lockedVersion(lock, "eigen_api");
const engineLine = line(emittedEngine);

console.log(`\nengine ${emittedEngine} · eigen_flutter ${resolvedShell} · eigen_api ${resolvedApi}`);

const speakers = await shellsSpeaking(engineLine);

if (speakers.length === 0) {
  console.log(
    `::notice::No published eigen_flutter constrains eigen_api ^${engineLine}.0 yet, so there is no wire pairing to check. ` +
      `This is the expected state between an engine line crossing and the integration release that follows it: eigen_flutter cannot be built for ${engineLine}.x until eigen_api ${engineLine}.0 is on pub.dev.`,
  );
} else if (line(resolvedApi) !== engineLine) {
  throw new Error(
    `the scaffolded halves speak different engines: the server takes ${emittedEngine} but eigen_flutter ${resolvedShell} resolved eigen_api ${resolvedApi} (the ${line(resolvedApi)}.x wire). ` +
      `eigen_flutter ${speakers.join(", ")} already speaks ${engineLine}.x, so this is a stale pin rather than a shell that has not caught up. ` +
      `Run \`node scripts/set-pins.mjs eigen_flutter=<version>\` from packages/create-eigen-game to raise flutterClientVersion and write the Changeset. ` +
      `The compatibility matrix regenerates itself from pub.dev; sync-compatibility.yml opens that pull request.`,
  );
}

// ── Every floor must name the newest published line ──────────────────────────
//
// The check above asks whether the two halves speak the same wire, which only
// `eigen_flutter` can answer: `eigen_shell`, `eigen_firebase` and
// `eigen_codegen` carry no `eigen_api` constraint, so they have no wire to
// compare. They still go stale the same way, and nothing noticed. The offline
// play release is the worked example: `eigen_shell` went 0.1.1 to 0.2.0 and
// `eigen_firebase` 0.2.0 to 0.3.0 on the same day, and `flutterShellVersion`
// and `firebaseAdapterVersion` sat at the lines those releases had left, so a
// freshly scaffolded project would have installed a shell two lines behind the
// templates written against it.
//
// Workspace resolution cannot see these either. It enforces the constraints
// workspace members name each other by; these are TypeScript literals naming
// *published* packages, and the repository's own version is the wrong thing to
// compare them against -- during the window between a version commit landing
// and the package publishing, the repository is ahead of pub.dev on purpose and
// a local comparison would demand a floor pointing at nothing.
//
// So the registry is the authority, and the comparison is DIRECTIONAL: a floor
// below the newest published line is the defect, a floor above it is a release
// in flight. That asymmetry is the whole point now. `version-dart-package.yml`
// raises these floors in the same commit that creates the versions they name,
// which is the only commit that knows those numbers, so between that commit and
// the pub.dev publish every floor it moved is legitimately ahead of the
// registry. An equality test would fail the release commit it exists to protect.
//
// Being ahead is not free, it is merely not this script's problem: what it
// costs is that a scaffolder published in that window would emit a range no user
// could resolve, and `release.yml` runs `check-pins.mjs` immediately before the
// npm publish to make sure one never is.
//
// What remains red here is a floor that has genuinely fallen behind -- someone
// published out of band, or a release moved a package the workflow did not pass
// through. That is still worth blocking on, and it is still the same signal the
// wire check above gives: the floors are only ever knowably behind once
// something has overtaken them.
const latestPublished = async (name) => {
  const url = `https://pub.dev/api/packages/${name}`;
  const response = await fetch(url);
  if (!response.ok) throw new Error(`${url} responded ${response.status} ${response.statusText}`);
  const { versions = [] } = await response.json();
  const published = versions.filter((entry) => entry.retracted !== true && !entry.version.includes("-")).map((entry) => entry.version);
  if (published.length === 0) throw new Error(`${name} has no published stable version`);
  // Ordered here rather than trusting the array: pub.dev happens to return
  // ascending, but 0.9.0 sorts after 0.10.0 under any string comparison, so an
  // ordering this cares about should not be inherited from a response shape.
  const rank = (version) => version.split(".").map(Number);
  const newest = published.reduce((best, candidate) => {
    const [a, b] = [rank(candidate), rank(best)];
    for (let index = 0; index < 3; index += 1) {
      if (a[index] !== b[index]) return a[index] > b[index] ? candidate : best;
    }
    return best;
  });
  return newest;
};

/**
 * Where a version sits on the compatibility ladder, as numbers.
 *
 * `line()` above answers the same question as a label, which reads well in a
 * message and sorts wrongly: "0.9" comes after "0.10" under any string
 * comparison, and this now needs to know which of two lines is higher.
 */
const rung = (version) => {
  const [major, minor] = version.replace(/^\D+/, "").split(".").map(Number);
  return major === 0 ? [0, minor] : [major, 0];
};

const behind = (floor, published) => {
  const [a, b] = [rung(floor), rung(published)];
  return a[0] !== b[0] ? a[0] < b[0] : a[1] < b[1];
};

const staleFloors = [];
const unpublishedFloors = [];
for (const [name, floor] of emittedFloors) {
  const published = await latestPublished(name);
  if (behind(floor, published)) {
    staleFloors.push(`${name} ${floor} is behind the published ${line(published)}.x line`);
  } else if (behind(published, floor)) {
    unpublishedFloors.push(`${name} ${floor} (pub.dev is still on ${published})`);
  }
}

if (unpublishedFloors.length > 0) {
  console.log(
    `::notice::Floors ahead of pub.dev: ${unpublishedFloors.join(", ")}. ` +
      "This is the expected state between a Dart release commit and the tags that publish it, and the templates above compiled against those versions from this checkout. " +
      "release.yml re-checks that they are installable before the scaffolder itself publishes.",
  );
}

if (staleFloors.length > 0) {
  throw new Error(
    `the scaffolder installs packages that have moved on: ${staleFloors.join("; ")}. ` +
      "A newly scaffolded project would get a release older than the templates were written against. " +
      "Floors normally move in the Dart release commit itself (see version-dart-package.yml), so a floor that is behind means a release reached pub.dev without going through it. " +
      "Run `node scripts/set-pins.mjs <package>=<version> ...` from packages/create-eigen-game to raise it and write the Changeset.",
  );
}

// The published resolution above checks what a newly scaffolded project gets
// today. The rest of this gate must check what this monorepo is about to ship.
// Root dependency overrides apply transitively, so the Flutter integration and shell, pure
// client runtime, generator, and generated Dart transport are pinned to the
// same checkout. Every unpublished workspace package must be named explicitly:
// a path dependency does not make its own sibling path dependencies available
// to the root solver.
writeFileSync(
  resolve(appRoot, "pubspec_overrides.yaml"),
  [
    "dependency_overrides:",
    "  eigen_api:",
    `    path: ${JSON.stringify(resolve(workspaceRoot, "clients/dart"))}`,
    "  eigen_client:",
    `    path: ${JSON.stringify(resolve(platformRoot, "dart/eigen_client"))}`,
    "  eigen_codegen:",
    `    path: ${JSON.stringify(resolve(platformRoot, "dart/eigen_codegen"))}`,
    "  eigen_flutter:",
    `    path: ${JSON.stringify(resolve(platformRoot, "flutter"))}`,
    "  eigen_shell:",
    `    path: ${JSON.stringify(resolve(platformRoot, "shell"))}`,
    "  eigen_firebase:",
    `    path: ${JSON.stringify(resolve(platformRoot, "firebase"))}`,
    "",
  ].join("\n"),
);
shell("flutter", ["pub", "get"], appRoot);

// The server half. `contract` already ran during bootstrap; this is the part a
// game author would run next, and it is what proves the emitted engine range
// and the template sources agree.
const bindings = resolve(serverRoot, "worker-configuration.d.ts");
const initialTypes = readFileSync(bindings, "utf8");
// A developer's local overrides must never change the committed Worker types.
writeFileSync(resolve(serverRoot, ".dev.vars"), "PRIVATE_LOCAL_BINDING=test\n", { flag: "wx" });
shell("pnpm", ["run", "typecheck"], serverRoot);
if (readFileSync(bindings, "utf8") !== initialTypes) throw new Error("typecheck changed the scaffolded Worker bindings");
shell("pnpm", ["run", "test"], serverRoot);

// The app half, against this platform commit. Analysis and tests cover the Dart
// contract; release builds also prove both supported platform integrations
// compile without secrets.
shell("dart", ["format", "--output=none", "--set-exit-if-changed", "."], appRoot);
shell("flutter", ["analyze"], appRoot);
shell("flutter", ["test"], appRoot);
if (buildTarget === "all" || buildTarget === "android") {
  shell("flutter", ["build", "apk", "--release", "--dart-define-from-file=app-config.json"], appRoot);
}
if (buildTarget === "all" || buildTarget === "web") {
  // The project's own script, because a web build is Flutter's output plus the
  // service worker Workbox generates from it; building Flutter alone would
  // leave the offline half unproven.
  shell("pnpm", ["run", "build:web"], root);
  for (const built of ["sw.js", "assets/packages/eigen_flutter/assets/drift/drift_worker.js"]) {
    if (!existsSync(resolve(root, "server/public", built))) throw new Error(`the web build did not produce server/public/${built}`);
  }
}

console.log(`\nScaffolded, built and tested ${buildTarget} at ${root}`);
