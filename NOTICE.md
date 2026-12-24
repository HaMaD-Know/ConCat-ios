# Notices

This app is an unofficial iOS port of **Concat** (https://github.com/jub0t/Concat),
copyright 2026 Jareer Abdullah and Concat contributors, licensed under
AGPL-3.0-or-later. It is a modified version and is not made, endorsed or
supported by the Concat project. "Concat" and its logo are that project's marks.

Modified on 24 December 2026: iOS support, which Concat removed in commits
`4dbd3ebc` and `dc57831b`, is put back on top of Concat's source at the commit
named in `port.env`, with the changes in `patches/`.

The whole app is under AGPL-3.0-or-later; see `LICENSE`. Its complete source is
Concat's at that commit plus this repository: `scripts/fetch.sh` puts the two
together.

It links FFmpeg (LGPL-2.1-or-later), built from the source at ffmpeg.org by
`src/scripts/ffmpeg-mobile.sh`, and the libraries Concat's
`THIRD_PARTY_NOTICES.md` names, which is in the app beside this file.
