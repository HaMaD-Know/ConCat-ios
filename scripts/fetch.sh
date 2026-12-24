#!/usr/bin/env bash
# Fetches Concat's source at the commit port.env names into build/source,
# applies patches/ to it and puts the app's own name in the interface.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
source "$root/port.env"
dir=$root/build/source
stamp=$(cat "$root/port.env" "$root/scripts/rename.py" "$root/assets/icon.png" "$root"/patches/*.patch | shasum -a 256 | cut -d' ' -f1)
if [ -f "$dir/.port-stamp" ] && [ "$(cat "$dir/.port-stamp")" = "$stamp" ]; then
  echo "The source is ready in $dir"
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
python3 "$root/scripts/rename.py" "$dir" "$APP_NAME" "$APP_REPO"
echo "$stamp" > "$dir/.port-stamp"
echo "Concat at $ENGINE_COMMIT is ready in $dir, as $APP_NAME"
