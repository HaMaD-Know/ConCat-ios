#!/usr/bin/env bash
# Fetches Concat's source at the commit engine.env names into build/engine
# and applies patches/ to it.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
source "$root/engine.env"
dir=$root/build/engine
stamp=$(cat "$root/engine.env" "$root"/patches/*.patch | shasum -a 256 | cut -d' ' -f1)
if [ -f "$dir/.port-stamp" ] && [ "$(cat "$dir/.port-stamp")" = "$stamp" ]; then
  echo "Engine source is ready in $dir"
  exit 0
fi
mkdir -p "$dir"
git -C "$dir" init -q
git -C "$dir" fetch -q --depth 1 "$ENGINE_REPO" "$ENGINE_COMMIT"
git -C "$dir" checkout -q -f FETCH_HEAD
# The last run's new files go; src/target and src/vendor are ignored and stay.
git -C "$dir" clean -fdq
for patch in "$root"/patches/*.patch; do
  echo "Applying $(basename "$patch")"
  git -C "$dir" apply --whitespace=nowarn "$patch"
done
echo "$stamp" > "$dir/.port-stamp"
echo "Engine $ENGINE_VERSION ($ENGINE_COMMIT) is ready in $dir"
