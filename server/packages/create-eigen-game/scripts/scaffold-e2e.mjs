#!/usr/bin/env node

// CI compiles the generated game against the checkout. After publication,
// release.yml repeats a clean install against the public registries.

import { execFileSync } from "node:child_process";
import { once } from "node:events";
import { appendFileSync, existsSync, mkdtempDisposableSync, readFileSync, writeFileSync } from "node:fs";
import { createServer } from "node:net";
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
const overrideLines = () => [`  "create-eigen-game": "link:${packageRoot}"`, ...ENGINE_PACKAGES.map((name) => `  "@eigeninteractive/${name}": "link:${resolve(workspaceRoot, "packages", name)}"`)];

/** Preserve the generated server's build policy while adding local packages. */
const appendOverrides = (path) => {
  const existing = existsSync(path) ? readFileSync(path, "utf8") : "";
  if (/^overrides:\s*$/m.test(existing)) {
    writeFileSync(path, existing.replace(/^overrides:\s*$/m, ["overrides:", ...overrideLines()].join("\n")));
  } else {
    appendFileSync(path, ["", "overrides:", ...overrideLines(), ""].join("\n"));
  }
};

using temp = mkdtempDisposableSync(resolve(tmpdir(), "eigen-scaffold-e2e-"));

const { root } = scaffoldGame({
  directory: resolve(temp.path, "e2e-game"),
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
      return;
    }
    shell(command, args, cwd);
  },
});

const serverRoot = resolve(root, "server");
const appRoot = resolve(root, "app");

// The web job runs shared checks once. Android only needs to compile its APK.
if (buildTarget !== "android") {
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
  shell("node", [resolve(packageRoot, "tool/eigen.mjs"), "assets", "check"], root);
  shell("flutter", ["analyze"], appRoot);
  shell("flutter", ["test"], appRoot);
}
if (buildTarget === "all" || buildTarget === "android") {
  shell("flutter", ["build", "apk", "--release", "--dart-define-from-file=app-config.json"], appRoot);
}
if (buildTarget === "all" || buildTarget === "web") {
  // The project's own script, because a web build is Flutter's output plus the
  // service worker Workbox generates from it; building Flutter alone would
  // leave the offline half unproven.
  // WebKit can retain origin-scoped filesystem data across temporary profiles.
  // Reserve a fresh loopback port while compiling the app for that Worker.
  {
    await using listener = createServer().listen(0, "127.0.0.1");
    await once(listener, "listening");
    const origin = `http://localhost:${listener.address().port}`;
    appendFileSync(resolve(serverRoot, ".dev.vars"), `BETTER_AUTH_URL=${origin}\n`);
    const config = resolve(appRoot, "app-config.json");
    writeFileSync(config, JSON.stringify({ ...JSON.parse(readFileSync(config, "utf8")), API_BASE_URL: origin, EMAIL_OTP_ENABLED: true }));
    shell("pnpm", ["run", "build:web"], root);
  }
  process.env.SCAFFOLD_ROOT = root;
  shell("pnpm", ["exec", "playwright", "test", "--config", "scripts/playwright.config.mjs"], packageRoot);
}

console.log(`\nScaffolded, built and tested ${buildTarget}`);
