#!/usr/bin/env bash
# Builds the app into build/out/<target>/<name>.app; on a Mac with Xcode, Rust
# (rustup), CMake and Python 3.
#
#   scripts/build.sh aarch64-apple-ios        an iPhone or iPad; also the .ipa
#   scripts/build.sh aarch64-apple-ios-sim    the simulator on an Apple silicon Mac
set -euo pipefail
target=${1:?target: aarch64-apple-ios or aarch64-apple-ios-sim}
root=$(cd "$(dirname "$0")/.." && pwd)
source "$root/port.env"
case "$target" in
  aarch64-apple-ios) sdk=iphoneos platform=iPhoneOS ;;
  aarch64-apple-ios-sim) sdk=iphonesimulator platform=iPhoneSimulator ;;
  *) echo "unknown target $target" >&2; exit 1 ;;
esac

"$root/scripts/fetch.sh"
src=$root/build/source/src
export IPHONEOS_DEPLOYMENT_TARGET=$MIN_IOS

# FFmpeg is outside the source tree, so a newer Concat does not cost another
# build of it. ffmpeg-mobile.sh installs last, so its archive is the proof.
ffmpeg=$root/build/ffmpeg/$target
if [ ! -f "$ffmpeg/lib/libavutil.a" ]; then
  FFMPEG_WORK_DIR="$root/build/ffmpeg-src" "$src/scripts/ffmpeg-mobile.sh" "$target" "$ffmpeg"
fi

cd "$src"
rustup target add "$target"
export FFMPEG_DIR=$ffmpeg
# whisper.cpp's CMake build takes the device's SDK for either unless told.
export CMAKE_OSX_SYSROOT=$sdk
cargo build --locked --release -p concat --target "$target"

# --- the bundle ---
version=$(sed -n 's/^version = "\(.*\)"/\1/p' Cargo.toml | head -1)
out=$root/build/out/$target
app=$out/$APP_NAME.app
rm -rf "$out"
mkdir -p "$app"
cp "target/$target/release/concat" "$app/$APP_NAME"
strip -x "$app/$APP_NAME"
cp "$root/LICENSE" "$root/NOTICE.md" "$app/"
cp "$root/build/source/THIRD_PARTY_NOTICES.md" "$app/" 2>/dev/null || true
icon() { sips -z "$1" "$1" "$root/assets/icon.png" --out "$app/$2" > /dev/null; }
icon 120 AppIcon60x60@2x.png
icon 180 AppIcon60x60@3x.png
icon 152 AppIcon76x76@2x~ipad.png
icon 167 AppIcon83.5x83.5@2x~ipad.png

# The scene manifest opts into UIKit's scene lifecycle;
# SlintWindowSceneDelegate is the delegate Slint's winit backend provides.
# UIFileSharingEnabled and LSSupportsOpeningDocumentsInPlace put the app's
# Documents - projects, Imported, Exports - in the Files app.
cat > "$app/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>${APP_NAME}</string>
  <key>CFBundleDisplayName</key><string>${APP_NAME}</string>
  <key>CFBundleIdentifier</key><string>${BUNDLE_ID}</string>
  <key>CFBundleVersion</key><string>${BUILD_NUMBER:-1}</string>
  <key>CFBundleShortVersionString</key><string>${version}</string>
  <key>CFBundleExecutable</key><string>${APP_NAME}</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
  <key>CFBundleDevelopmentRegion</key><string>en</string>
  <key>CFBundleSupportedPlatforms</key><array><string>${platform}</string></array>
  <key>CFBundleIcons</key>
  <dict><key>CFBundlePrimaryIcon</key><dict>
    <key>CFBundleIconFiles</key><array><string>AppIcon60x60</string></array>
  </dict></dict>
  <key>CFBundleIcons~ipad</key>
  <dict><key>CFBundlePrimaryIcon</key><dict>
    <key>CFBundleIconFiles</key><array><string>AppIcon60x60</string><string>AppIcon76x76</string><string>AppIcon83.5x83.5</string></array>
  </dict></dict>
  <key>LSRequiresIPhoneOS</key><true/>
  <key>MinimumOSVersion</key><string>${MIN_IOS}</string>
  <key>UIRequiredDeviceCapabilities</key><array><string>arm64</string><string>metal</string></array>
  <key>UIDeviceFamily</key><array><integer>1</integer><integer>2</integer></array>
  <key>UILaunchScreen</key><dict/>
  <key>UISupportedInterfaceOrientations</key>
  <array>
    <string>UIInterfaceOrientationPortrait</string>
    <string>UIInterfaceOrientationLandscapeLeft</string>
    <string>UIInterfaceOrientationLandscapeRight</string>
  </array>
  <key>UIRequiresFullScreen</key><true/>
  <key>UIApplicationSceneManifest</key>
  <dict>
    <key>UIApplicationSupportsMultipleScenes</key><false/>
    <key>UISceneConfigurations</key>
    <dict>
      <key>UIWindowSceneSessionRoleApplication</key>
      <array>
        <dict>
          <key>UISceneConfigurationName</key><string>Slint</string>
          <key>UISceneDelegateClassName</key><string>SlintWindowSceneDelegate</string>
        </dict>
      </array>
    </dict>
  </dict>
  <key>CADisableMinimumFrameDurationOnPhone</key><true/>
  <key>LSApplicationCategoryType</key><string>public.app-category.video</string>
  <key>UIFileSharingEnabled</key><true/>
  <key>LSSupportsOpeningDocumentsInPlace</key><true/>
  <key>ITSAppUsesNonExemptEncryption</key><false/>
  <key>NSPhotoLibraryUsageDescription</key><string>${APP_NAME} imports the clips you pick.</string>
  <key>NSPhotoLibraryAddUsageDescription</key><string>${APP_NAME} saves your finished videos to Photos.</string>
  <key>NSMicrophoneUsageDescription</key><string>${APP_NAME} records voice-over.</string>
  <key>NSHumanReadableCopyright</key><string>AGPL-3.0-or-later. Built on Concat, copyright 2026 Jareer Abdullah.</string>
</dict>
</plist>
PLIST
plutil -lint "$app/Info.plist"

# Ad-hoc signed: enough for a simulator. A phone needs a developer's own
# identity, which a sideloading tool puts on the .ipa.
codesign --force --sign - "$app"
echo "Bundled $app"
if [ "$target" = aarch64-apple-ios ]; then
  mkdir -p "$out/ipa/Payload"
  cp -R "$app" "$out/ipa/Payload/"
  (cd "$out/ipa" && ditto -c -k --keepParent Payload "../$APP_NAME-$version-unsigned.ipa")
  rm -r "$out/ipa"
  ls -lh "$out"/*.ipa
fi
