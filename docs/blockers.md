# Upstream blockers

Limitations that still require a compatibility choice in the platform.
Last general review: **2026-11-02**; dependency PRs checked **2026-12-29**;
SWC native cache checked **2026-11-19**.
See [the dependency review](dependency-review-2026-11-02.md).

## Android built-in Kotlin and new DSL

Flutter 3.50.0 still generates `android.builtInKotlin=false` and
`android.newDsl=false`. Leave those choices to the Flutter template.
A fresh generated app built a release APK with its default AGP 9.3.1,
compile SDK 37 and core-library desugaring for local notifications.
Recheck both flags when updating the SDK or Android plugins.

References: [Flutter app migration](https://docs.flutter.dev/release/breaking-changes/migrate-to-built-in-kotlin/for-app-developers),
[in_app_review changelog](https://pub.dev/packages/in_app_review/changelog).

## TypeScript documentation toolchain

**Status:** Keep TypeScript 6.0.3 in `web/`. The server hold is removed.

tsdown 0.23.3 repaired stable TypeScript 7 support by selecting the compatible
declaration generator. The platform uses tsdown 0.23.7 and TypeScript 7.0.2 for
the server and generated Workers. The native compiler works without adding a
second compiler or opting into experimental TypeScript 7.1 APIs.

Web documentation has a separate npm graph: stable TypeDoc 0.28.20 accepts
TypeScript only through 6.0.x, and typedoc-plugin-markdown 4.14.1 requires
TypeDoc 0.28.x. There is no newer stable supported pair. Keep only the web
Dependabot TypeScript-major hold. Its TypeScript 6 compiler also checks the
server source while generating the cross-package documentation.

References: [tsdown 0.23.3](https://github.com/rolldown/tsdown/releases/tag/v0.23.3),
[TypeDoc releases](https://github.com/TypeStrong/typedoc/releases),
[Markdown plugin compatibility](https://typedoc-plugin-markdown.org/docs/CHANGELOG).

## SWC native addon cache on Workers Builds

**Status:** Keep `SWC_NATIVE_BINDING_CACHE_SKIP_SECURITY_CHECK=1` on the web
`build` script.

Since SWC 1.16, `@swc/core` and `@swc/html` ship a compressed native addon that
unpacks itself into a per-user cache before loading. The cache root and every
ancestor must not be replaceable by another user. A Workers Builds image update
between November 2 and November 18 (Node 24.22.2 to 24.22.3, same lockfile)
changed directory ownership so that both `/opt/buildhome/.cache` and the `/tmp`
fallback fail. The error says `/tmp` "has a parent writable by another user";
its only parent is `/`. No cache root on that image can pass, so
`SWC_NATIVE_BINDING_CACHE=0` or a custom root cannot help. Docusaurus then fails
with `ERR_SWC_NATIVE_CACHE` while loading `@swc/html`. The first failing build
was the merge of #157.

The flag skips only the ownership, permission and symlink checks on the cache
root and its ancestors. Integrity verification, the private 0700 namespace,
locking, atomic publication and the `noexec` rejection stay enforced. The check
defends against another local user swapping the verified addon before it is
loaded. That threat does not exist in a single-tenant, ephemeral build
container, and the project has one developer. It is a real risk on shared CI
hosts or multi-user machines: remove the flag before that changes.

The flag is on the `build` script, not a Workers Builds dashboard variable, so
it stays reviewable. `pnpm install` still logs a harmless `@swc/core`
postinstall failure on Workers Builds, because install runs before the script.
SWC 1.16.22 contains no cache-check change, and pinning SWC 1.15 would only
undo the upgrade.

Recheck by removing the flag on a branch and running a Workers Build. Remove it
once Cloudflare restores safe ownership or SWC changes the check. Do not pin
SWC below 1.16 to avoid it.

References: [SWC native addon carriers](https://github.com/swc-project/swc/blob/main/docs/native-addon-carriers.md),
[SWC opt-out PR #12469](https://github.com/swc-project/swc/pull/12469),
[SWC shared-ancestor issue #12498](https://github.com/swc-project/swc/issues/12498),
[Cloudflare Community report](https://community.cloudflare.com/t/workers-builds-fail-since-nov-4-swc-core-rejects-opt-buildhome-cache-and-tmp/977250).

## Development-tool audit findings

On 2026-12-31, separate `pnpm audit --json` runs reported the following
advisories. Multiple advisories can refer to one package.

| Lockfile | Critical | High | Moderate | Low |
| -------- | -------: | ---: | -------: | --: |
| Server   |        0 |    0 |        0 |   0 |
| Root     |        0 |    0 |        4 |   1 |
| Web      |        3 |   14 |       19 |   1 |

Scoped overrides select `ws` 8.23.4 under Miniflare 5.20261217.1 and
`js-yaml` 4.3.3 under openapi-to-postmanv2 6.4.2. Remove them when the
upstream ranges permit the fixes. Workbox still brings in `glob` 11.
Track an upstream update instead of forcing version 15 across major versions.

All three critical advisories are in the Docusaurus toolchain. The published
site is static. These dependencies remain in the lockfile and audit results.

- **Static rendering.** Docusaurus 3.10.2 with `future.v4` enables worker
  threads on large builds, including ours. We set
  `future.faster.ssgWorkerThreads` to `false` so rendering stays in-process
  and never loads Tinypool 1.1.1. Remove the setting once Docusaurus resolves
  a version that fixes both [worker initialization](https://github.com/advisories/GHSA-5gmw-xhrv-c9v3)
  and [task handling](https://github.com/advisories/GHSA-85c8-ppgw-ccpr)
  (2.1.2 or later), or replaces Tinypool.
- **Local development.** The development server uses `ws`. The optional SockJS
  transport pulls in [websocket-driver](https://github.com/advisories/GHSA-v36f-rjg3-3v46)
  0.7.5 but does not run in this configuration. Recheck before enabling
  SockJS or changing dev servers. The fixed driver starts at 0.8.0.

## Database migrations

The Drizzle hold is removed. ORM and Kit are pinned together at `1.0.0-rc.6`;
the deprecated esbuild-kit loader and its advisory are gone. D1 and SQLite
Durable Objects use fresh v1 migration baselines, table-level snake-case naming,
and explicit primary-key nullability. Wrangler consumes the nested D1 layout
natively. There is no old-format migration adapter or existing-database upgrade
path: disposable development databases must be recreated for this baseline.
See [the v1 upgrade](https://orm.drizzle.team/docs/upgrade-v1) and
[RC6 changes](https://github.com/drizzle-team/drizzle-orm/releases/tag/1.0.0-rc.6).

Text primary keys declare `.notNull()` on the column and `primaryKey(...)` in
the table constraints. Kit RC5 otherwise discards NOT NULL on inline primary
keys ([upstream issue](https://github.com/drizzle-team/drizzle-orm/issues/6165)).
This uses supported schema declarations; generated SQL and dependency sources
remain untouched. Real D1 and DO tests verify null-key rejection and transaction
rollback.
