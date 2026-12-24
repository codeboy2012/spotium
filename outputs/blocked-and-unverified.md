# Spotium v4 test IPA — features blocked, missing, or unverified

Date: 21 December 2026. This list separates (A) build blockers resolved, (B) intentionally held/absent features, (C) compiled but device-unverified features, and (D) non-device checks that failed or were limited.

> **Phase 9 note (22 December 2026):** This file records the earlier 21 December test-IPA pass.
> Its "no build blockers" statement and the harness caveats in section D are superseded by the
> Phase 9 records: the canonical pipeline is blocked by the v4 foundation gate (a clean 9.2.4
> reference exists under `~/Downloads/SpotifyIPAs/` but is refused by policy until an authorized,
> buildable Chroma 9.2.4 foundation is supplied), and the harness problems listed in D are resolved.
> See `outputs/phase9-completion-report.md`, `outputs/phase9-build-pipeline-audit.md` and
> `outputs/phase9-test-results.md`. Section C (device-unverified status) is unchanged: no device
> run exists.

## A. Build/package blockers

**None remain for building the tweak and IPA.** Resolved in this pass:

- `$THEOS` defaulted to `$HOME/theos`.
- Logos located and all 94 `.x` Logos sources processed (94 `.x` objects built).
- `tweak/Sources/Shared/Flags/SGFlagList.m` generated from Spotify 9.2.4 (2,504 flags; intentionally generated/gitignored; not invented).
- Missing `lzma` fixed by installing Homebrew `xz` 5.8.5 (`/usr/local/bin/lzma`); Theos packaging now succeeds with default lzma.
- Missing execute bits fixed on `scripts/build-safari-extension.sh`, `scripts/check-safari-ipa.py`, and `scripts/safari-extension-plist.py`; the full pipeline completes.

**Remaining deployment blocker:** device signing/installation is incomplete. No certificate/profile, `zsign`, or `ideviceinstaller`; output is fakesigned only. See `signing-and-install.md`.

## B. Held, absent, or not implemented by design

These are not compilation failures; they were already held/absent in the implementation record and were not added in a way that invents behavior or bypasses licensing/entitlements:

- **Premium spoofing / subscription-entitlement bypass / authentication or logout interference:** intentionally not implemented. Ad/upsell hiding is flag/URL/UI filtering only; server-controlled audio ads between songs and paid plan features are not unlocked.
- **Audio pipeline and Sing (P8/P9) / Sing shortcut:** held. Taurus-identical core files were not copied; Vitrine model weights have no verified licence. The Sing button and Sing shortcut are absent.
- **Player comfort extras (P14):** only landscape auto-hide exists; auto-lock, portrait auto-hide, volume slider, follow-the-cover were not imported because available implementations are Taurus-identical/private-control dependent.
- **Animated artwork clip generation (P13):** existing Spotify Canvas/Apple Music lock-screen artwork remains; Taurus-identical clip generation was not imported.
- **Chroma v1.3 Plus/server features, word-timing model, rhyme highlighting, Shazam recognition:** not attempted; unlicensed C13-derived resources/model weights and server entitlement checks preserved.
- **On-device translation:** unavailable placeholder; the PwEevee/Taurus `OnDeviceTranslation.swift` was not copied. Cloud translation providers are implemented and need keys/network/device testing.
- **Web Jam:** no Web Jam implementation exists in this Spotium source; native Spotify Jam entry points/flags were left untouched. Web Player is a second-screen Now Playing page, not Jam. (Taurus binary had a separate Web Jam that was not copied/ported.)
- **PwEevee EeveeSpotify-based features not present in this tree:** the local Spotium implementation is Chroma-based; the PwEevee repository main (281 unique commits, v3.6.2, EeveeSpotify-inside architecture) contains separate features/files not present in this workspace. This build does not magically merge or replace PwEevee's feature set. See `git-upstream-transition.md`.
- **Local Files limits recorded previously:** AVFoundation-supported formats (WAV/AAC tested) play; OGG/FLAC/ALAC/MP3 actual Spotify playback and lock-screen cover overlay need device verification. PwEevee's LocalFiles editor is not the same as this independently implemented Local Files browser/player.

## C. Compiled into the IPA but NOT verified on a real iPhone

The following are compiled/linked and (where noted) covered by simulator/static harnesses, but have **not** been installed, launched, or exercised on a device with Spotify 9.2.4:

- App launch/stability, all UI layout and settings pages (not visually viewed in this pass): Mod Info, top banner, “Premium, ads & privacy”, Audio effects/presets/AutoEq/balance, Lyrics settings, imported LRC page, Sleep timer/fade, AirPods gestures, Shortcuts/App Intents, Romanization/lyric delay, landscape player, Web Player settings, Local Files pages, App icon picker, Onboarding/Tour.
- Audio DSP output through Spotify's real audio pipeline (equalizer, bass, reverb, convolver/DDC, liveprog, balance, crossfeed, tube, compander, crossfades, wide, rate/reset — DSP harness built but could not be executed on this x86_64 host because the Mac harness binary is arm64). Static simulator build exists (`harness/audio-effects/build-sim.sh` passed), but it was not run.
- Ad/upsell/privacy hooks, flag forcing, popup/feed/component filters, counters on Spotify 9.2.4 (tested only in simulator/unit harnesses).
- Translation providers, saved translations, Keychain/network use, on-device placeholder.
- Real Spotify playback hooks: PlayerState/PlayerControl, local file playback, sleep timer fade in Spotify, AirPods head-motion permission/gestures, Like/shortcut actions, Action Button integration.
- Lyrics fetching/timing, romanization, delay, karaoke view and lock-screen artwork/lyrics, Live Activity widget/App Intents (extension builds; widget behavior and shared App Group suite unverified).
- Safari extension enablement in Safari settings and real Open in Spotify link handling on device (content routing tests passed; IPA resource/signing check passed).
- Icon picker switching, Home Screen icon change, Default restore across relaunch; primary Spotium icon on a 3x iPhone (cyan generated only 120×120 and 152×152 primary icons; no 180×180 @3x file) and iPad icon variants.
- Home-screen widget App Groups shim and Spotify widget data sharing after re-signing; requires a profile with an App Group entitlement.
- Web Player LAN page, QR code/share/copy UI, Local Network prompt, real browser on another device, real `NWListener` on device network; Cloudflare Quick Tunnel inside the app, background/suspension behavior, reconnect on real Wi-Fi/cellular transitions. (Simulator HTTP/state tests, real Rust engine start/stop, and prior host/simulator genuine external tunnel test passed; no real iPhone test.)
- Landscape window rotation, reveal shield, VoiceOver escape, orientation handling on device.
- Performance, battery, memory, crash behavior, and compatibility with iOS versions across the 16.1+ range. The main app minimum is 16.1, but the Live Activity extension's minimum is **17.0**, so Live Activity is not part of the supported floor on iOS 16.1–16.x.
- Code signing/installation itself (not done; fakesigned only).

## D. Harness, test, and packaging caveats observed

- **`harness/icons/test.sh` failed (pre-existing stale fixture):** it expects 80 PNGs / 68 added / 12 skipped including `icons/zxcvbn.png`, but the current untracked `icons/` folder has 82 PNGs and no `zxcvbn.png` (also newer `SpotiumMidnight.png`/`SpotiumSunset.png` etc.). The actual pipeline icon step succeeded with `discovered=82 added=73 skipped=9 (blank=4, picker=0, chroma=5, unrelated=0, duplicate=0) verified=73`. The harness was not rewritten to hide this.
- **`harness/morph/build.sh` failed (pre-existing script bug):** it references a hard-coded developer path `/Users/vojta/Documents/quick/custom_spotify/custom_spotify/tweak/Sources/...` instead of the repo path.
- **`harness/player/build.sh` failed at link (pre-existing harness not updated for newer modules):** 21 undefined symbols in the UI harness, including translation, imported-LRC, romanization/delay, meanings, landscape, and `SGTopController` symbols from `SGRKaraokeView.m`/`PlayerLyrics.x` objects; the actual tweak compiles and links these modules.
- **`harness/update/build.sh` failed at link (pre-existing):** undefined `_SGUsageNoteAsked` and `_SGUsageOwed` because that harness does not compile `About/Usage.m` (already noted in the implementation record).
- **Audio-effects Mac harness run failed (host limitation):** `./harness/audio-effects/build/audio-effects` is Mach-O arm64 but this host is x86_64 (`Bad CPU type in executable`). The harness build itself (Mac and simulator) passed.
- **Build warning:** only `ld: warning: -multiply_defined is obsolete` in the final tweak link. Harness builds emitted minor clang warnings (e.g. one in lyrics/album/playlist harness builds).
- **Primary icon caveat:** cyan `-k` replaced `CFBundleIcons` with 120×120 phone and 152×152 iPad loose PNGs; there is no 180×180 @3x primary icon, and the base `Assets.car` is unchanged. Verify Home Screen icon rendering on a 3x device.
- **Original IPA hashes:** unchanged. **Output IPA:** exists, 155,270,194 bytes, valid zip.
- **No public release, commit, merge, or push was done.**

## E. Git transition blockers

- `https://github.com/codeboy2012/Spotium.git` returns 404 via the GitHub API without auth and `git ls-remote` returns “Repository not found”. It may not exist yet or may be private; no GitHub token/`gh` CLI is available. It is configured as a remote (`spotium`) but cannot be fetched or pushed from here without access.
- No commits, merges, or pushes were performed. The worktree has 286 status entries: 285 pre-existing Spotium/unrelated entries (76 modified, 154 deleted, 55 untracked), including `CLA.md`, `README.md`, `COMMERCIAL-USE.md`, and deleted `.agents`/`.claude` files, plus this pass's new untracked `outputs/` directory. Those unrelated changes must not be committed. See `git-upstream-transition.md`.
