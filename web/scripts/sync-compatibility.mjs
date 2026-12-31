#!/usr/bin/env node
// The release PR previews the planned Flutter version alongside published
// history. The release job checks the result against pub.dev after uploads.
import { readFileSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const siteDir = join(dirname(fileURLToPath(import.meta.url)), "..");
const specPath = join(siteDir, "api", "openapi.json");
const pagePath = join(siteDir, "docs", "reference", "compatibility.md");

// MDX comments, not HTML ones. Docusaurus v3 defaults `markdown.format` to
// `mdx` for `.md` as well as `.mdx`, and MDX has no HTML comment syntax, so a
// `<!-- -->` here fails the build with "Unexpected character `!` before name".
const BEGIN = "{/* generated:compatibility-table, rewritten by scripts/sync-compatibility.mjs; do not edit between these markers */}";
const END = "{/* /generated:compatibility-table */}";

// pub.dev asks clients to identify themselves, and an unattributed script
// hammering the API is the kind of thing that gets a User-Agent blocked.
const USER_AGENT = "eigen-platform-sync-compatibility (+https://github.com/eigeninteractive/eigen-platform)";

/**
 * The compatibility line a caret protects: the minor while pre-1.0, the major
 * after. `^0.2.0` resolves to `>=0.2.0 <0.3.0`, so pre-1.0 the MINOR is the
 * breaking axis: the same rule `docusaurus.config.ts` and eigen-server's
 * scaffold gate apply, and the one thing every version number here agrees on.
 */
const lineOf = (version) => {
  const parsed = /^\D*(\d+)\.(\d+)\./.exec(version);
  if (!parsed) return undefined;
  const [, major, minor] = parsed;
  return major === "0" ? `0.${minor}` : major;
};

/** Newest line first. Compares numerically so `0.10` sorts above `0.9`. */
const compareLines = (a, b) => {
  const parts = (line) => line.split(".").map(Number);
  const [aMajor, aMinor = 0] = parts(a);
  const [bMajor, bMinor = 0] = parts(b);
  return bMajor - aMajor || bMinor - aMinor;
};

/** Newest version first, by major/minor/patch. Prereleases are filtered out before this. */
const compareVersions = (a, b) => {
  const parts = (v) => v.split(".").map(Number);
  const left = parts(a);
  const right = parts(b);
  return right[0] - left[0] || right[1] - left[1] || right[2] - left[2];
};

const fetchPackage = async (name) => {
  const url = `https://pub.dev/api/packages/${name}`;
  const response = await fetch(url, { signal: AbortSignal.timeout(30000), headers: { "cache-control": "no-cache", accept: "application/json", "user-agent": USER_AGENT } });

  if (!response.ok) throw new Error(`${url} responded ${response.status} ${response.statusText}`);

  const { versions = [] } = await response.json();
  return versions.filter((entry) => entry.retracted !== true && !entry.version.includes("-"));
};

const { version: engineVersion } = JSON.parse(readFileSync(specPath, "utf8")).info;
const currentLine = lineOf(engineVersion);
if (!currentLine) throw new Error(`api/openapi.json carries a version this script cannot read: "${engineVersion}"`);

console.log(`Engine line from api/openapi.json: ${currentLine}.x (${engineVersion})`);

const [shells, wireClients] = await Promise.all([fetchPackage("eigen_flutter"), fetchPackage("eigen_api")]);
if (process.argv.includes("--planned")) {
  const spec = readFileSync(join(siteDir, "../flutter/pubspec.yaml"), "utf8");
  const version = spec.match(/^version: (\S+)/m)?.[1];
  const api = spec.match(/^ {2}eigen_api: (\S+)/m)?.[1];
  if (!version || !api) throw new Error("Missing eigen_flutter version or API constraint");
  if (!shells.some((entry) => entry.version === version)) {
    shells.push({ version, pubspec: { dependencies: { eigen_api: api } } });
  }
}

/** engine line → the shell versions declaring they speak it, newest first. */
const shellsByLine = new Map();
for (const entry of shells) {
  const constraint = entry.pubspec?.dependencies?.eigen_api;
  if (typeof constraint !== "string") continue;
  const line = lineOf(constraint);
  if (!line) continue;
  shellsByLine.set(line, [...(shellsByLine.get(line) ?? []), entry.version]);
}
for (const versions of shellsByLine.values()) versions.sort(compareVersions);

// Every line that ever shipped a wire client, plus the one these docs describe
// which may have no `eigen_api` yet, in the window between the engine's npm
// publish and its pub.dev tag job.
const lines = [...new Set([currentLine, ...wireClients.map((entry) => lineOf(entry.version)).filter(Boolean)])].sort(compareLines);

const row = (line) => {
  const label = line === currentLine ? `**${line}.x** *(this version)*` : `${line}.x`;
  const paired = shellsByLine.get(line) ?? [];
  const shell = paired.length > 0 ? paired.map((version) => `\`${version}\``).join(", ") : "*none yet*";
  return `| ${label} | \`^${line}.0\` | \`^${line}.0\` | ${shell} |`;
};

const table = [BEGIN, "", "| Docs | Engine (`@eigeninteractive/*`) | Wire client (`eigen_api`) | Flutter integration (`eigen_flutter`) |", "| --- | --- | --- | --- |", ...lines.map(row), "", END].join("\n");

const page = readFileSync(pagePath, "utf8");
const begin = page.indexOf(BEGIN);
const end = page.indexOf(END);
if (begin === -1 || end === -1) {
  throw new Error(`docs/reference/compatibility.md is missing the ${BEGIN} / ${END} markers this script writes between. Restore them before running it.`);
}

const updated = `${page.slice(0, begin)}${table}${page.slice(end + END.length)}`;
writeFileSync(pagePath, updated);

for (const line of lines) console.log(`  ${line}.x → eigen_flutter ${(shellsByLine.get(line) ?? []).join(", ") || "(none)"}`);
console.log(updated === page ? "\n✓ Table already current." : "\n✓ Table rewritten.");
