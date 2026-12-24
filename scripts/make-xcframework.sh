#!/usr/bin/env bash
# Packs the engine libraries build-engine.sh made, whichever there are, into
# App/Generated/ConcatEngine.xcframework, with the Swift bindings beside it.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
generated=$root/App/Generated
rm -rf "$generated"
mkdir -p "$generated"
args=()
for lib in "$root"/build/out/*/libConcatEngine.a; do
  args+=(-library "$lib" -headers "$root/build/bindings/include")
done
xcodebuild -create-xcframework "${args[@]}" -output "$generated/ConcatEngine.xcframework"
cp "$root"/build/bindings/*.swift "$generated/"
