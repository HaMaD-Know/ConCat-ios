#!/usr/bin/env bash
# Builds FFmpeg's libraries for iOS from source, as static LGPL archives.
#
#   scripts/ffmpeg-ios.sh aarch64-apple-ios | aarch64-apple-ios-sim
#
# The iOS counterpart of Concat's own src/scripts/ffmpeg-mobile.sh: the same
# version, with Apple's hardware codecs (VideoToolbox, AudioToolbox) and
# nothing external linked in.
set -euo pipefail
target=${1:?target: aarch64-apple-ios or aarch64-apple-ios-sim}
root=$(cd "$(dirname "$0")/.." && pwd)
out=$root/build/ffmpeg/$target
version=${FFMPEG_VERSION:-8.1.4}
min=${IPHONEOS_DEPLOYMENT_TARGET:-17.0}

case "$target" in
  aarch64-apple-ios) sdk=iphoneos; triple=arm64-apple-ios$min ;;
  aarch64-apple-ios-sim) sdk=iphonesimulator; triple=arm64-apple-ios$min-simulator ;;
  *) echo "unknown target $target" >&2; exit 2 ;;
esac
if [ -f "$out/.version" ] && [ "$(cat "$out/.version")" = "$version-$min" ]; then
  echo "FFmpeg $version for $target is ready"; exit 0
fi

work=$root/build/ffmpeg/src
mkdir -p "$work"
if [ ! -f "$work/ffmpeg-$version/configure" ]; then
  curl -fsSL --retry 5 --retry-all-errors -o "$work/ffmpeg.tar.xz" \
    "https://ffmpeg.org/releases/ffmpeg-$version.tar.xz"
  tar -xf "$work/ffmpeg.tar.xz" -C "$work"
fi
build=$root/build/ffmpeg/obj-$target
rm -rf "$build" "$out"
mkdir -p "$build"
cd "$build"
sysroot=$(xcrun --sdk "$sdk" --show-sdk-path)
"$work/ffmpeg-$version/configure" \
  --prefix="$out" \
  --enable-cross-compile --target-os=darwin --arch=arm64 \
  --cc="$(xcrun --sdk "$sdk" -f clang)" --sysroot="$sysroot" \
  --extra-cflags="-target $triple" --extra-ldflags="-target $triple" \
  --enable-static --disable-shared --enable-pic \
  --disable-programs --disable-doc --disable-debug --disable-avdevice \
  --enable-videotoolbox --enable-audiotoolbox \
  --enable-zlib --disable-bzlib --disable-lzma --disable-iconv \
  --disable-sdl2 --disable-xlib --disable-libxcb --disable-securetransport \
  --disable-avfoundation --disable-coreimage --disable-appkit \
  --disable-vulkan --disable-opencl \
  || { tail -60 ffbuild/config.log; exit 1; }
licence=$(grep -o '#define FFMPEG_LICENSE "[^"]*"' config.h | cut -d'"' -f2)
echo "FFmpeg licence: $licence"
case "$licence" in LGPL*) ;; *) echo "not LGPL" >&2; exit 1 ;; esac
make -j"$(sysctl -n hw.ncpu)" install
echo "$version-$min" > "$out/.version"
