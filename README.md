# Splicewell

An unofficial port of [Concat](https://github.com/jub0t/Concat), the open-source
video editor, to iPhone and iPad.

Concat had an iOS version until late November 2026, when the project removed it.
This repository puts that version back on top of Concat's newest source, so it is
the real Concat editor and engine: timeline, effects, captions, text to speech,
voiceover, background removal and export, all on the device.

Concat's trademark policy asks modified builds to use their own name and icon,
which is why the app is not called Concat. "Splicewell" is a placeholder: change
`APP_NAME` and `BUNDLE_ID` in [`port.env`](port.env) and `assets/icon.png`, and the
next build carries yours. The new name must not contain "Concat".

## Get the app

1. Open the newest green run under **Actions → iOS** and download **unsigned-ipa**.
2. Unzip it. Install the `.ipa` with [Sideloadly](https://sideloadly.io) or
   [AltStore](https://altstore.io), which sign it with your own Apple ID.
3. On the iPhone, turn on **Settings → Privacy & Security → Developer Mode**, and
   trust your Apple ID under **Settings → General → VPN & Device Management**.

With a free Apple ID the app runs for 7 days and then has to be signed again; your
projects stay. TestFlight and the App Store need a paid Apple Developer account.

It needs iOS 15 or later.

## Build it yourself

On an Apple silicon Mac with Xcode, [rustup](https://rustup.rs) and `brew install cmake`:

```sh
scripts/build.sh aarch64-apple-ios       # build/out/aarch64-apple-ios/*.ipa
scripts/build.sh aarch64-apple-ios-sim   # for the simulator
scripts/smoke.sh --export tests/upright.mp4 build/out/aarch64-apple-ios-sim/Splicewell.app
```

## Take a newer Concat

Put its commit in `ENGINE_COMMIT` in `port.env` and run `scripts/fetch.sh`. If the
patch no longer applies, resolve it in a clone of Concat and write it out again.

| Path | What it is |
| --- | --- |
| `port.env` | the app's name and identifier, and the Concat commit |
| `patches/` | iOS support, put back and brought up to that commit |
| `scripts/fetch.sh` | fetches Concat, applies the patch and the name |
| `scripts/build.sh` | builds FFmpeg and the app, and packs the `.ipa` |
| `scripts/smoke.sh` | starts the app in a simulator and exports a clip |

## Good to know

- Keep the app open while it exports: iOS stops graphics work in the background.
  The screen is kept on until the export ends.
- Projects, imported clips and exports are in the Files app, under
  **On My iPhone → Splicewell**.
- Speech and background-removal models are downloaded the first time you use them.

## Licence

AGPL-3.0-or-later, as Concat is: see [`LICENSE`](LICENSE) and [`NOTICE.md`](NOTICE.md).
If you give the app to anyone, you must offer them its source under the same licence.
