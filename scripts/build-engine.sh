#!/usr/bin/env bash
# Builds the engine for one iOS target, as one static library with FFmpeg
# in it, and its Swift bindings.
#
#   scripts/build-engine.sh aarch64-apple-ios | aarch64-apple-ios-sim
#
# Leaves build/out/<target>/libConcatEngine.a and build/bindings/.
set -euo pipefail
target=${1:?target: aarch64-apple-ios or aarch64-apple-ios-sim}
root=$(cd "$(dirname "$0")/.." && pwd)
export IPHONEOS_DEPLOYMENT_TARGET=${IPHONEOS_DEPLOYMENT_TARGET:-17.0}

"$root/scripts/fetch-engine.sh"
"$root/scripts/ffmpeg-ios.sh" "$target"

workspace=$root/build/engine/src
export FFMPEG_DIR=$root/build/ffmpeg/$target
export CARGO_TARGET_DIR=${CARGO_TARGET_DIR:-$root/build/target}
min=$IPHONEOS_DEPLOYMENT_TARGET
if [ "$target" = aarch64-apple-ios ]; then
  sdk=iphoneos; triple=arm64-apple-ios$min
else
  sdk=iphonesimulator; triple=arm64-apple-ios$min-simulator
fi
sysroot=$(xcrun --sdk "$sdk" --show-sdk-path)
# bindgen reads the headers with its own libclang, which has to be told the SDK.
export "BINDGEN_EXTRA_CLANG_ARGS_${target//-/_}=-isysroot $sysroot -target $triple"
# whisper.cpp's CPU kernels for the oldest chip iOS 17 runs on (A12).
export GGML_NATIVE=OFF GGML_CPU_ARM_ARCH=armv8.2-a+fp16

cd "$workspace"
channel=$(sed -n 's/^channel = "\(.*\)"/\1/p' rust-toolchain.toml)
rustup target add --toolchain "$channel" "$target"
cargo rustc --locked --release -p concat-mobile --lib --crate-type staticlib --target "$target"

lib=$CARGO_TARGET_DIR/$target/release/libconcat_mobile.a
out=$root/build/out/$target
mkdir -p "$out"
xcrun libtool -static -no_warning_for_no_symbols -o "$out/libConcatEngine.a" "$lib" "$FFMPEG_DIR"/lib/*.a 2>&1 |
  grep -v 'same member name' || true
ls -lh "$out"

# The Swift side of the engine's UniFFI surface, from the library's metadata.
bindings=$root/build/bindings
rm -rf "$bindings"
(
  cd "$root/build/engine/android-native/uniffi-bindgen"
  env -u IPHONEOS_DEPLOYMENT_TARGET CARGO_TARGET_DIR="$root/build/bindgen" cargo run -q --release -- \
    generate --library "$lib" --language swift --no-format --out-dir "$bindings"
)
mkdir -p "$bindings/include"
mv "$bindings"/*.h "$bindings/include/"
cat "$bindings"/*.modulemap > "$bindings/include/module.modulemap"
rm "$bindings"/*.modulemap
find "$bindings" -type f
