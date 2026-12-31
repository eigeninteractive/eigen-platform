#!/usr/bin/env bash
# Run from a clean, disposable checkout of checked main.
set -euo pipefail
cd "$(dirname "$0")/.."

# Preview the engine version before changing any pubspec. Melos needs a
# resolvable workspace, and Changesets must see the final CLI floors once.
plan=$(mktemp)
trap 'rm -f "$plan"' EXIT
(cd server && pnpm exec changeset status --output "$plan")
engine=$(jq -r '.releases[] | select(.name=="@eigeninteractive/server") | .newVersion' "$plan")
if [[ -n "$engine" ]]; then
  # Engine ranges are packed into the CLI even on engine-only changes.
  if ! jq -e '.releases[] | select(.name=="create-eigen-game")' "$plan" >/dev/null; then
    printf '%s\n' '---' '"create-eigen-game": patch' '---' '' "Use engine $engine for new games." > "server/.changeset/engine-$engine.md"
  fi
  current=$(node -p "require('./server/packages/server/package.json').version")
  if [[ "${current%%.*}" != "${engine%%.*}" || ( "$engine" == 0.* && "${current%.*}" != "${engine%.*}" ) ]]; then
    for path in dart/eigen_client flutter; do
      cider --project-root="$path" log changed "Requires eigen_api $engine, generated from engine $engine."
    done
  fi
fi

paths=(dart/eigen_client dart/eigen_codegen flutter shell firebase)
before=()
args=()
for path in "${paths[@]}"; do
  name=$(awk '/^name:/ { print $2; exit }' "$path/pubspec.yaml")
  current=$(cider --project-root="$path" version)
  before+=("$current")
  changes=$(cider --project-root="$path" describe --only-body)
  [[ -n "${changes//[[:space:]]/}" ]] || continue
  bump=patch
  # Below 1.0 Melos calls a breaking (0.x -> 0.y) bump major.
  if [[ "$changes" == *"BREAKING:"* ]]; then
    bump=major
  elif [[ "$current" != 0.* && "$changes" == *"### Added"* ]]; then
    bump=minor
  fi
  args+=("--manual-version=$name:$bump")
done

if (( ${#args[@]} )); then
  melos version "${args[@]}" --no-changelog --no-git-commit-version --yes
  pins=()
  for i in "${!paths[@]}"; do
    path=${paths[i]}
    version=$(cider --project-root="$path" version)
    [[ "$version" != "${before[i]}" ]] || continue
    name=$(awk '/^name:/ { print $2; exit }' "$path/pubspec.yaml")
    changes=$(cider --project-root="$path" describe --only-body)
    if [[ -z "${changes//[[:space:]]/}" ]]; then
      cider --project-root="$path" log changed "Require the matching release of the platform dependencies."
    fi
    cider --project-root="$path" release
    pins+=("$name=$version")
  done
  (( ${#pins[@]} )) || { echo "Melos did not version the requested packages" >&2; exit 1; }
  node server/packages/create-eigen-game/scripts/set-pins.mjs "${pins[@]}"
fi

if [[ -n "$engine" ]]; then
  (cd server && pnpm run version-packages)
  test "$engine" = "$(node -p "require('./server/packages/server/package.json').version")"
elif [[ -n "$(find server/.changeset -name '*.md' ! -name README.md -print -quit)" ]]; then
  (cd server && pnpm exec changeset version)
fi
node tool/check-dart-releases.mjs
node web/scripts/sync-compatibility.mjs --planned
