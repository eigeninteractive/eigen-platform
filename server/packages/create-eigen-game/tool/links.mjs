import { readFileSync } from "node:fs";

// Only inspect the scaffold's literal Kotlin DSL and manifest. Compare against
// the running local Worker so games can assemble deepLink however they like.
export async function checkLinks(origin) {
  const read = (path) => readFileSync(`app/${path}`, "utf8");
  const { APP_HOST: host } = JSON.parse(read("app-config.json"));
  if (!host || new URL(`https://${host}`).hostname !== host) throw new Error("Set APP_HOST to the public hostname in app/app-config.json.");
  const manifest = read("android/app/src/main/AndroidManifest.xml").replace(/<!--[\s\S]*?-->/g, "");
  const paths = new Set();
  for (const [filter] of manifest.matchAll(/<intent-filter\b[^>]*>[\s\S]*?<\/intent-filter>/g)) {
    if (!filter.includes(`android:host="${host}"`)) continue;
    const prefixes = [...filter.matchAll(/android:pathPrefix="([^"]*)"/g)];
    for (const required of ["android.intent.action.VIEW", "android.intent.category.BROWSABLE", "android.intent.category.DEFAULT"]) {
      if (!filter.includes(`android:name="${required}"`)) throw new Error(`Missing ${required} in the ${host} intent filter.`);
    }
    if (!filter.includes('android:autoVerify="true"') || !filter.includes('android:scheme="https"') || !prefixes.length) throw new Error("Scope verified HTTPS App Links to /join/ and /game/ in AndroidManifest.xml.");
    for (const [, prefix] of prefixes) paths.add(prefix);
  }
  if (paths.size !== 2 || !paths.has("/join/") || !paths.has("/game/")) throw new Error(`Expected /join/ and /game/ App Links for ${host} in AndroidManifest.xml.`);

  const id = /\bapplicationId\s*=\s*"([^"]+)"/.exec(read("android/app/build.gradle.kts"))?.[1];
  if (!id) throw new Error("Expected a literal applicationId in android/app/build.gradle.kts.");
  const get = async (path) => {
    const res = await fetch(origin + path, { signal: AbortSignal.timeout(5000), redirect: "error" });
    if (!res.ok) throw new Error(`Local Worker returned ${res.status} for ${path}. Check site and deepLink in server/src/index.ts.`);
    return res;
  };
  const response = await get("/.well-known/assetlinks.json");
  if (!response.headers.get("content-type")?.includes("application/json")) throw new Error("Expected /.well-known/assetlinks.json. Configure deepLink.android on the Worker.");
  const links = await response.json();
  const certs = links.find(({ target }) => target.package_name === id)?.target.sha256_cert_fingerprints;
  if (!certs?.length || !certs.every((s) => /^(?:[a-f\d]{2}:){31}[a-f\d]{2}$/i.test(s))) throw new Error(`Check the Worker Android package name (${id}) and SHA-256 signing fingerprints.`);
  for (const path of ["/support", "/privacy", "/terms", "/delete-account", "/download"]) {
    const html = await (await get(path)).text();
    if (!html.includes("<html") || html.includes("flutter_bootstrap.js")) throw new Error(`Expected a public page at ${path}. Check site and run_worker_first.`);
  }
  console.log("Local site and Android App Links configuration match. Verify domain ownership and signing on a release device.");
}
