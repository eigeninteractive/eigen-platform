#!/usr/bin/env node
/**
 * Regenerate the API reference from the server tree in this monorepo.
 *
 * Commit the generated reference so the site builds independently. Run
 * this from web/ after the engine's public surface changes:
 *
 *     pnpm sync-api
 *
 * It does three things:
 *
 *   1. copies the engine's emitted `openapi.json` in, both as the generator's
 *      input and as a static file. `/openapi.json` is the machine-readable
 *      HTTP contract, which is what an agent should read instead of a prose
 *      rendering of it;
 *   2. runs TypeDoc over the package barrels (see `typedoc.config.mjs`);
 *   3. runs `docusaurus gen-api-docs` to turn the spec into MDX pages.
 *
 * Step 2's output is renamed on the way through: TypeDoc names files after the
 * module, so `@eigeninteractive/server/testing` lands as `@eigeninteractive.server.testing.md` and
 * would be served from a URL with an `@` in it. We flatten those to plain
 * slugs and rewrite the cross-links to match.
 */

import { execFileSync } from "node:child_process";
import { copyFileSync, mkdirSync, readdirSync, readFileSync, renameSync, rmSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const siteDir = join(dirname(fileURLToPath(import.meta.url)), "..");
const engineDir = join(siteDir, "..", "server");
const tsDocsDir = join(siteDir, "docs", "reference", "typescript");
const repositoryDir = join(siteDir, "..");

const run = (cmd, args) => execFileSync(cmd, args, { cwd: siteDir, stdio: "inherit" });
const step = (msg) => console.log(`\n\x1b[36m▸ ${msg}\x1b[0m`);

// A module name becomes a file slug: "@eigeninteractive/server/testing" arrives as
// "@eigeninteractive.server.testing.md" and leaves as "server-testing.md". Namespace
// pages carry a literal "Namespace" segment we drop.
const slugFor = (file) =>
  `${file
    .replace(/\.md$/, "")
    .replace(/^@eigeninteractive\./, "")
    .replace(/\.Namespace\./g, ".")
    .replace(/\./g, "-")
    .toLowerCase()}.md`;

step("Copying openapi.json from the engine");
const spec = join(engineDir, "packages", "server", "openapi.json");
mkdirSync(join(siteDir, "api"), { recursive: true });
copyFileSync(spec, join(siteDir, "api", "openapi.json"));
copyFileSync(spec, join(siteDir, "static", "openapi.json"));
console.log(`  ${spec} → api/openapi.json, static/openapi.json`);

step("Generating the TypeScript reference (typedoc)");
rmSync(tsDocsDir, { recursive: true, force: true });
run("pnpm", ["exec", "typedoc"]);

step("Normalising generated filenames");
const generated = readdirSync(tsDocsDir).filter((f) => f.endsWith(".md"));
const renames = new Map(generated.filter((f) => f !== "index.md").map((f) => [f, slugFor(f)]));
const trackedFiles = new Set(execFileSync("git", ["ls-files", "--cached", "--others", "--exclude-standard", "-z"], { cwd: repositoryDir, encoding: "utf8" }).split("\0"));
const sourceLink = /\[([^\]\n]+)\]\(https:\/\/github\.com\/eigeninteractive\/eigen-platform\/blob\/main\/([^\s)]+)#L\d+\)/g;

for (const file of generated) {
  const path = join(tsDocsDir, file);
  let body = readFileSync(path, "utf8");
  // Rewrite every cross-link before the files move underneath them.
  for (const [from, to] of renames) {
    body = body.replaceAll(`](${from})`, `](${to})`).replaceAll(`](${from}#`, `](${to}#`);
  }
  // `disableGit` makes source URLs deterministic in linked worktrees, but it
  // also assumes generated declarations and dependency files are linkable.
  // Match TypeDoc's normal Git-backed behaviour by keeping URLs only for files
  // that actually exist in the repository.
  body = body.replace(sourceLink, (link, label, path) => (trackedFiles.has(path) ? link : label));
  // TypeDoc occasionally leaves padding after multiline signature parameters.
  // Keep committed generated docs friendly to repository-wide whitespace checks.
  body = body
    .split("\n")
    .map((line) => line.trimEnd())
    .join("\n");
  writeFileSync(path, body);
}
for (const [from, to] of renames) {
  renameSync(join(tsDocsDir, from), join(tsDocsDir, to));
  console.log(`  ${from} → ${to}`);
}

// TypeDoc's default module list is technically correct but gives a game
// implementor no clue which package to open first. Keep the declarations
// generated while owning this small task-oriented landing page here.
writeFileSync(
  join(tsDocsDir, "index.md"),
  `# TypeScript API

This reference is generated from the published package barrels. Start with the
package that owns the task you are doing:

| Package | Open it when you need to… |
|---|---|
| [\`@eigeninteractive/rules\`](rules.md) | Implement a \`GameModule\`, payload schemas, hooks, observations, ratings, or bots. This is where most game code lives. |
| [\`@eigeninteractive/rules/schema\`](rules-schema.md) | Inspect the portable JSON Schema profile when writing tooling. |
| [\`@eigeninteractive/server\`](server.md) | Compose the Cloudflare Worker with \`createEngine\`, \`GameDO\`, bindings, deep links, avatars, or the public site. |
| [\`@eigeninteractive/testkit\`](testkit.md) | Run twin fixtures, emit/check \`game-contract.json\`, or drive rules through the kernel in tests. |
| [\`@eigeninteractive/server/testing\`](server-testing.md) | Mint test-only player tokens and provide no-op push effects for Worker integration tests. Never use it in production code. |

Selling something is optional. The storefronts ship inside
\`@eigeninteractive/server\` as separate entry points, so importing one carries
only that one into your Worker and a game that sells nothing carries none:

| Entry point | Open it when you need to… |
|---|---|
| [\`@eigeninteractive/server/commerce/google-play\`](server-commerce-google-play.md) | Sell through Google Play Billing on Android: purchase verification, the acknowledgement Play refunds you for skipping, and developer notifications. |
| [\`@eigeninteractive/server/commerce/stripe\`](server-commerce-stripe.md) | Sell on the web through Stripe: hosted Checkout, Billing subscriptions, the customer portal, and signed webhooks. |
| [\`@eigeninteractive/server/commerce/razorpay\`](server-commerce-razorpay.md) | Sell in India through Razorpay: payment links, subscriptions, and signed webhooks. |
| [\`@eigeninteractive/server/commerce-kit\`](server-commerce-kit.md) | Write your own provider adapter. The Workers-side primitives the three above share. |

Game Workers depend directly on \`rules\` and \`server\`; \`testkit\` and
\`server/testing\` are test-only. The [task guides](../../build-a-game/the-contract.md)
show how the TypeScript and Dart halves fit together.

The kernel page is an engine internal. It remains available for debugging and
contributors, but a game should not import it to implement rules or deploy a
Worker. The D1 and Durable Object storage schemas are not documented here at
all: they are private to the engine, and \`readGameRow\` returns a game row
typed without them.
`,
);

step("Generating the HTTP reference (openapi)");
rmSync(join(siteDir, "docs", "reference", "http-api"), { recursive: true, force: true });
run("pnpm", ["exec", "docusaurus", "gen-api-docs", "all"]);
// The security tabs template pads otherwise empty lines.
const info = join(siteDir, "docs", "reference", "http-api", "eigeninteractive-engine-api.info.mdx");
writeFileSync(info, readFileSync(info, "utf8").replace(/[ \t]+$/gm, ""));

console.log("\n\x1b[32m✓ API reference synced.\x1b[0m Review the diff and commit it.\n");
