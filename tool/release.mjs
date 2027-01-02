// The checked checkout, including its parent, is the release plan. Each
// dependency tier must be installable before dependents are announced.
import { execFileSync } from "node:child_process";
import { mkdtempDisposableSync, readFileSync, readdirSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
import { setTimeout as sleep } from "node:timers/promises";

const run = (command, args, cwd = ".") => execFileSync(command, args, { cwd, stdio: "inherit" });
const git = (...args) => execFileSync("git", args, { encoding: "utf8" }).trim();
const text = (file) => readFileSync(file, "utf8");

function manifest(dir) {
  const npm = dir.startsWith("server/packages/");
  const file = dir + (npm ? "/package.json" : "/pubspec.yaml");
  const fields = (source) => npm ? JSON.parse(source) : {
    name: source.match(/^name: (\S+)/m)?.[1],
    version: source.match(/^version: (\S+)/m)?.[1],
  };
  const { name, version } = fields(text(file));
  if (!name || !/^\d+\.\d+\.\d+$/.test(version)) throw new Error("Invalid release manifest " + file);
  const tag = npm ? name + "@" + version : name + "-v" + version;
  const changed = fields(git("show", "HEAD^:" + file)).version !== version;
  return { dir, npm, name, version, tag, changed };
}

const [rules, kernel, server, testkit] = ["rules", "kernel", "server", "testkit"].map(name => manifest("server/packages/" + name));
const cli = manifest("server/packages/create-eigen-game");
const api = manifest("server/clients/dart");
if ([rules, kernel, server, testkit].some(pkg => pkg.version !== api.version)) throw new Error("Engine and eigen_api versions differ");
const tiers = [
  [rules], [kernel], [server, testkit],
  [api, manifest("dart/eigen_codegen")], [manifest("dart/eigen_client")],
  [manifest("flutter")], ["shell", "firebase"].map(manifest), [cli],
];
const packages = tiers.flat();
const pending = readdirSync("server/.changeset").some(file => file.endsWith(".md") && file !== "README.md")
  || packages.some(pkg => !pkg.npm && /^## \[Unreleased\]/m.test(text(pkg.dir + "/CHANGELOG.md")));
const changed = packages.filter(pkg => pkg.changed);
if (process.argv[2] === "plan" && pending && changed.length) throw new Error("Unconsumed release notes beside version changes");

class RetractedVersion extends Error {}

async function visible({ name, version, npm }) {
  // Query the version index used by installers. A successful upload or a
  // downloadable tarball alone doesn't establish that a solver can find it.
  const url = npm ? "https://registry.npmjs.org/" + name.replace("/", "%2f") : "https://pub.dev/api/packages/" + name;
  const res = await fetch(url, { signal: AbortSignal.timeout(15000), headers: { "cache-control": "no-cache", "user-agent": "eigen-platform-release (+https://github.com/eigeninteractive/eigen-platform)" } });
  if (!res.ok) throw new Error(name + " registry lookup failed: " + res.status);
  const { versions } = await res.json();
  if (npm) return Boolean(versions[version]?.dist?.tarball);
  const entry = versions.find(v => v.version === version);
  if (entry?.retracted) throw new RetractedVersion("Retracted package " + name + " " + version);
  return Boolean(entry?.archive_url);
}

async function waitFor(pkg) {
  const deadline = Date.now() + 15 * 60_000;
  for (let attempt = 1; Date.now() < deadline; attempt++) {
    try {
      if (await visible(pkg)) return;
    } catch (error) {
      // Registry outages can recover. A withdrawn version needs a new release.
      if (error instanceof RetractedVersion) throw error;
      console.warn(error.message);
    }
    console.log("Waiting for", pkg.tag, attempt);
    await sleep(Math.min(30, attempt * 5) * 1000);
  }
  throw new Error(pkg.tag + " unavailable. Check the publishing run before retrying.");
}

async function publish(pkg) {
  const { dir, name, version, tag, npm } = pkg;
  const tagged = git("tag", "--list", tag) === tag;
  if (tagged && git("rev-list", "-1", tag) !== git("rev-parse", "HEAD")) {
    throw new Error(tag + " already belongs to another commit");
  }
  if (!tagged) {
    if (npm) {
      if (!(await visible(pkg))) {
        // pnpm pack replaces workspace:* with concrete versions. The npm CLI
        // performs the trusted-publisher exchange in release.yml.
        using temp = mkdtempDisposableSync(join(tmpdir(), "eigen-release-"));
        run("pnpm", ["pack", "--pack-destination", temp.path], dir);
        const archive = name.replace("@", "").replace("/", "-") + "-" + version + ".tgz";
        run("npm", ["publish", "./" + archive, "--access", "public", "--provenance"], temp.path);
      }
    } else if (await visible(pkg)) {
      throw new Error(tag + " is already public without a matching git tag");
    }
    run("gh", ["api", "--method", "POST", "repos/{owner}/{repo}/git/refs", "-f", "ref=refs/tags/" + tag, "-f", "sha=" + git("rev-parse", "HEAD")]);
  }
  await waitFor(pkg);
  if (npm) {
    const releases = execFileSync("gh", ["release", "list", "--limit", "100", "--json", "tagName"], { encoding: "utf8" });
    if (!JSON.parse(releases).some(r => r.tagName === tag)) {
      const notes = text(dir + "/CHANGELOG.md").split(/^## /m)[1];
      run("gh", ["release", "create", tag, "--verify-tag", "--title", tag, "--notes", notes]);
    }
  }
}

switch (process.argv[2]) {
  case "plan":
    console.log(pending ? "prepare" : changed.length ? "publish" : "none");
    break;
  case "check":
    await Promise.all(packages.map(waitFor));
    break;
  case "publish":
    if (!process.env.GITHUB_ACTIONS || !changed.length || git("rev-parse", "HEAD") !== process.env.GITHUB_SHA) throw new Error("Expected checked release commit");
    await Promise.all(packages.filter(pkg => !pkg.changed).map(waitFor));
    for (const tier of tiers) {
      const results = await Promise.allSettled(tier.filter(pkg => pkg.changed).map(publish));
      for (const result of results) if (result.status === "rejected") throw result.reason;
    }
    break;
  case "verify":
    run("node", ["web/scripts/sync-compatibility.mjs"]);
    run("git", ["diff", "--exit-code", "--", "web/docs/reference/compatibility.md"]);
    if (changed.length) {
      using temp = mkdtempDisposableSync(join(tmpdir(), "eigen-release-"));
      run("npx", ["--yes", "create-eigen-game@" + cli.version, "test-game", "--org", "dev.eigencheck", "--no-git", "--no-workflows", "--package-manager", "pnpm"], temp.path);
      const game = resolve(temp.path, "test-game");
      // Verify what a clean consumer resolved. The local workspace can hide
      // a stale dependency floor or an outdated CLI template.
      for (const pkg of [cli, rules, server, testkit]) {
        const root = pkg === cli ? game : join(game, "server");
        const installed = JSON.parse(text(join(root, "node_modules", pkg.name, "package.json")));
        if (installed.version !== pkg.version) throw new Error(`Expected ${pkg.tag}, installed ${installed.version}`);
      }
      const deps = JSON.parse(execFileSync("dart", ["pub", "deps", "--json"], { cwd: join(game, "app"), encoding: "utf8" }));
      for (const pkg of packages.filter(pkg => !pkg.npm && pkg.name !== "eigen_firebase")) {
        const installed = deps.packages.find(p => p.name === pkg.name);
        if (installed?.source !== "hosted" || installed.version !== pkg.version) {
          throw new Error(`Expected ${pkg.tag} from pub.dev, installed ${installed?.version ?? "nothing"} (${installed?.source ?? "missing"})`);
        }
      }
      run("pnpm", ["run", "assets", "check"], game);
      run("pnpm", ["run", "contract:check"], game);
      run("flutter", ["analyze", "--no-pub"], game + "/app");
    }
    break;
  default: throw new Error("Expected plan, check, publish or verify");
}
