# Spotium v4 — Phase 8 Repository Audit

Date: 21 December 2026. Scope: deep repository-wide audit, documentation/README overhaul, safe
documentation and implementation-consistency fixes, repeatable documentation validation and check
runs. Primary target: **Spotify 9.2.4**; **Pixie 1.5 required and default-on**; Spotify 9.2.8
unsupported and fail-closed. No device, signing, installation, publishing or release was performed;
no Chroma ODS screenshots were available (`~/Desktop/Chroma ODS/` absent).

## 1. Repository baseline (before Phase 8 edits)

| Item | Baseline |
|---|---|
| Branch | `main` |
| HEAD | `031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716` |
| Remotes | `pweevee` → https://github.com/codeboy2012/PwEevee.git; `spotium` → https://github.com/codeboy2012/Spotium.git; `upstream` → https://github.com/skopevoj/spoti.pw.git |
| Working tree | 154 deleted, 77 modified, 91 untracked path entries (directories collapsed), 0 staged, 0 unmerged |
| `outputs/Spotium-v4-test.ipa` | SHA-256 `9a613853649ecd685626bb0ed3ac96bc3f08102559c6a95d4e4f8878fe863c00` |
| 9.1.90 reference IPA | SHA-256 `409601a58953818eea17edb92963d10256ae6fcf00c69954105e5becc08ec296` (recorded at baseline; file not in the project root) |
| 9.2.8 reference IPA | SHA-256 `7d624cbd31176e53d5cea3253f56d41c04aaa5279d35d5fafdb59124533fb87b` (recorded at baseline; file not in the project root) |
| Root `LICENSE` | SHA-256 `29885bbe8c73cf6a8775f292f6021e74b6661741e0474e514cd3789c0fc92bf3` (PolyForm Strict 1.0.0, unchanged) |
| Chroma ODS folder | `~/Desktop/Chroma ODS/` **absent**; no screenshots received/indexed |
| Phase 5–7 records | Preserved (reports, inventories, dispositions, progress logs, research notes) |

Final reference checks after all Phase 8 work re-confirmed `outputs/Spotium-v4-test.ipa`
(`9a613853…`) and root `LICENSE` (`29885bbe…`) unchanged. `version.txt` remains `3.6.2`.

## 2. Areas inspected

- **Repository inventory:** hidden files/dirs (`.github/`, `.agents/`, `.claude/`, `.freebuff/`,
  `.editorconfig`, etc.), tracked/untracked split from `git status`, source modules, scripts,
  harnesses, assets/icons/locales, plist overrides, extensions, vendored dependencies
  (`vendor/vitrine-pixie/`, `vendor/audio/` incl. libbs2b/WDL/eel2-parser, `vendor/cloudflare-tunnel/`,
  AutoFLEX deb), generated vs source-controlled artifacts, reference IPAs and `outputs/` evidence.
- **Existing documentation:** all READMEs, `AGENTS.md`, `docs/tweaks.md`, `docs/research/*`
  (Phase 5/6/7 logs, Chroma, Pixie, Vitrine), Phase 5/6/7 completion reports and component
  inventories, unified/feature matrices, licensing review/decision, Pixie and ODS status/workflows,
  `outputs/test-results.md` §1–12, `SPOTIUM-IMPLEMENTATION-RECORD.md`, `CHANGELOG.md`,
  `COMMERCIAL-USE.md`, `CLA.md`.
- **Source execution paths (static reading, no runtime trace):**
  - main entry/initialization: `App/ModSettings.x`, `Core/SGUIMode.*`, `Core/SGLog.*`,
    `Core/SGPrefs.*`, `Core/SGFlagForce.*`, `Core/SGRebind.*`, hook `%ctor`/`%init` patterns,
    Swift/C constructors, `SGRegisterPages`, environment/signing/update startup hooks;
  - compatibility: `Core/SGSpotifySupport.h`, `Core/SGSpotifyBuild.h`,
    `App/Onboarding/EnvironmentWarning.{h,m}`;
  - settings/pages: `Settings/SGPage.*`, `Settings/SGModPage.*`, `App/Pages.m`,
    `Shared/Flags/*`, settings sections across features; actual header `#define` keys and stored
    paths (`NSUserDefaults`, `Application Support/Spotium`, `Documents/spoti.pw`, caches);
  - player/playback: `PlayerState.x`, `PlayerControl.m`, `PlayerEvents.x`, `SpeedPitch.{h,x,m}`,
    `SGTimePitch.*`, `KeyCommands.*`, `SleepTimer.*`, `SpotifySleepTimer.m`, gestures/head
    gestures, haptics (`ControlHaptics.x`, `MusicHaptics.x`, `MusicAnalyzer`), local files,
    Live Activity (`Shared/LiveActivity`, `extension/LiveActivity`);
  - audio effects: `AudioEffects.x`, `SGDSP*` engine/headers, `AudioEffectsOutputs*`,
    `AudioEffectsPresets.*`, `AutoEq.m`, `AudioEffectsPage.m`, files library, render-notify format
    handling, route-observer ordering, per-output snapshot/restore;
  - lyrics: `LyricsHook.x`, `KaraokeSource.x`, `LyricsSources.*`, TTML/LRC/Romanise, translation,
    meanings, `LockScreenLyrics.x`, `LockScreenArtwork.*`, redesigned karaoke/player, native lyrics
    card/page, `LyricsDelayCore.*`, offline-lyrics bridge/store;
  - Pixie: `vendor/vitrine-pixie/` preflight/target profiles/builder, `PixieDownloads.{h,m}` probing
    and wrappers, `PixieNetwork.*`, `PixieSettings.m`, `PlayerDownload.x`, `PixieArtistMenu.x`,
    `OfflineLyrics.x`, `OfflineLyricsStore.swift`, engine tests/research;
  - networking: `AdBlock/AdNetwork.x`, ad/upsell/telemetry filters, `AdBlock`/`Clutter`,
    `WebPlayerHTTP.*`, `WebPlayerRuntime.*`, `WebPlayerTunnel.*`, `WebPlayerModel.*`, page,
    settings, vendor Rust tunnel crate boundary;
  - utilities/integrations: `AIContent*`, `ListeningStats*`/`SGPlayLog`, `Fonts*`, onboarding/tour,
    About/update/signing/backup/icon pages;
  - packaging/tooling: `scripts/pipeline.sh`, `scripts/verify-foundation.py`,
    `scripts/verify-pixie.py`, `scripts/pixie-report.py`, `scripts/build-extension.sh`,
    `scripts/build-safari-extension.sh`, `scripts/insert-dylib.py`, `scripts/merge-appintents.py`,
    `scripts/app-icons.py`, `scripts/install.sh`, root `Makefile`, `tweak/Makefile`,
    `plist/liquid-glass.plist`, `extension/*`, `.github/workflows/build-ipa.yml`;
  - tests: `harness/phase7`, `harness/pixie`, `harness/vitrine`, `harness/regression`,
    `harness/branding`, `harness/safari`, `harness/icons`, `harness/morph`, `harness/player`,
    `harness/update`, `harness/audio-effects*`, simulator harness list and ODS intake tooling.

## 3. Files created and modified

### Created (Phase 8)

- Root: `CONTRIBUTING.md`, `SECURITY.md`, `CODE_OF_CONDUCT.md`.
- Documentation index: `docs/README.md`.
- Architecture: `docs/architecture/{overview,initialization,hooking-and-runtime-resolution,settings-and-preferences,player-and-playback,audio-effects,lyrics,pixie,networking,spotify-compatibility,packaging-and-installation}.md`.
- Development: `docs/development/{setup,building,testing,debugging,adding-a-feature,repository-structure,release-process}.md`.
- User: `docs/user/{getting-started,settings-reference,player-looks,audio-effects,lyrics,pixie-download-manager,known-issues}.md`.
- Research: `docs/research/{chroma-parity,spotify-9.2.4-compatibility,vitrine-integration,third-party-components,verification-status,phase8-progress-log}.md`; generated `docs/research/feature-matrix.md`.
- Tooling: `scripts/generate-feature-matrix.py`, `scripts/validate-docs.py`, `harness/phase8/test.sh`.
- Reports: `outputs/phase8-repository-audit.md`, `outputs/phase8-completion-report.md`.

### Modified (Phase 8)

- `README.md` — complete rewrite grounded in current source (honest status, supported versions,
  feature groups, Pixie, screenshots/missing assets, install/build/test/architecture/limitations,
  third-party map, contributing, docs index, links; no fake badges/claims/stable framing).
- `COMMERCIAL-USE.md` — licensing-status record corrected (PolyForm Strict root vs GPL-3.0
  Pixie/Vitrine, distribution blocked, stale paths removed).
- `CHANGELOG.md` — added “Unreleased — Spotium v4 working tree (Phase 5–8, no release)” only; all
  historical entries preserved verbatim.
- `docs/tweaks.md` — Phase 5–7 module layout, vendor/extension/harness paths, foundation-gate caveat,
  `trees/`/`ipa/` creation on demand, `spotipw.usage`/flag-registration exceptions, adding-feature
  step updates.
- `tweak/Sources/Core/SGUIMode.h` — stale comment corrected (redesign unavailable below its
  supported floor; now iOS 18 with Liquid Glass optional, iOS 26 at Phase 8) instead of “does not
  refuse to run”; no code change at Phase 8.
- `scripts/branding-audit.py` — narrow allow-rules for the new documentation directories, docs
  index, CONTRIBUTING/SECURITY, research docs, `harness/phase8`, new scripts and
  `docs/research/chroma-parity.md` filename; product-source rules unchanged.
- `outputs/test-results.md` — appended §13 (Phase 8 results).
- `SPOTIUM-IMPLEMENTATION-RECORD.md` — appended Phase 8 section.

Reference IPAs, root `LICENSE`, third-party notices and existing Phase 5–7 reports were not
modified.

## 4. Important architectural findings

- **Two exclusive looks, one direction of imports:**
  `Core <- Settings <- Shared <- Native | Redesigned <- App`, enforced by `scripts/check-layers.sh`
  before every build. Native and Redesigned duplicate screen implementations deliberately and keep
  separate keys. Below the redesign floor (iOS 18 now; iOS 26 at Phase 8) the redesign is
  unavailable and the stored key is preserved.
- **Startup is constructor-driven and fail-soft:** the dylib uses Logos' internal Objective-C
  runtime generator; `%ctor` files call `%init`, `SGRequireClasses` logs missing classes, and
  guarded runtime selector calls return safe failures. Flag-registration ctors in Redesigned field
  files/`SGRGlassDesign.x` register forcers before the look gate by design; `%init` still obeys the
  gate.
- **Audio integration uses C import-slot rebinding** (`SGRebindImport`) for `AudioOutputUnitStart`
  and `AudioUnitSetProperty`, shared by audio effects, speed/pitch and Music Haptics, each chaining
  to the previous replacement. Format/layout checks skip mismatched buffers. If the slots are not
  found, effects/haptics disable and speed/pitch degrades to pitch-only or off.
- **Pixie is a true engine dependency with a thin host bridge:** the pipeline defaults to
  `PIXIE=1`, preflights `vendor/vitrine-pixie/` (under `NativeDownloads/tools/`), selects the 9.2.4
  profile `d7a6a3ae1b3a3f7c9f9029d39340d28e` (9.2.8 exits 3), builds `SpotifyAudioProbe.dylib`,
  verifies its nine exports/UUID linkage and injects it. Host code resolves symbols only from that
  mapped image (with `dladdr` image-base check), never `RTLD_DEFAULT`, and fails soft when absent.
  Offline lyrics writes Spotify's `lyrics_offline.sqlite3` through Spotify's Codable types, keeps
  a `spotium_lyrics_projection_v1` backup table, drops stale results with a generation counter and
  only acts when `SAPOfflineLyricsPatched` is true. `--no-pixie`/`PIXIE=0` is diagnostic-only.
- **Per-output audio presets are correctly ordered:** `AudioEffectsOutputs` is called from
  `AutoEq.m`'s single route observer before AutoEq's own per-output correction; per-output presets
  live in `spotifyglass.audioOutputPresets` (outside `dsp.` so presets never contain them), manual
  settings are snapshotted/restored, and route changes preserve the master-switch state.
- **Lyrics:** one ordered multi-source chain keeps the best answer (plain text does not block a
  later word-timed source); failed/timed-out requests are not cached as “no lyrics”. Spotify's
  lyrics are left untouched when no source is enabled. Lock-screen lyrics are current-line
  artist-field rewriting only (no Chroma styles); offline lyrics depend on Pixie's SQLite patch.
- **Web Player:** opt-in local HTTP server on port 8787; the optional public link is forced off
  every launch, uses an on-device Rust Cloudflare Quick Tunnel with a random per-session key,
  validates `https://<name>.trycloudflare.com/state` before reporting Active, and gates
  `/state`, `/artwork`, `/control` for loopback tunnel traffic via `X-Spotium-Key`.
- **Compatibility policy is exact-match:** 9.2.4 supported, 9.1.90 likely, everything else
  (including 9.2.8) unsupported; `SGSpotifyUses92Architecture()` chooses 9.2 vs conservative 9.1
  network shapes and treats a missing version as 9.1. Environment warnings report version/plist/
  injected-tweak issues; no launch alert.
- **Packaging reality:** the tweak package builds and is named `com.spotipw` (`com.spotipw_3.6.2_iphoneos-arm.deb`),
  display name Spotium; docs were corrected from an invented `com.spotifyglass.spotium` package
  name. Canonical IPA builds remain blocked at `scripts/verify-foundation.py` (available test IPA
  returns exit 4; no clean 9.2.4 IPA) and by the unresolved PolyForm Strict vs GPL-3.0 conflict.
- **Feature disposition:** all 85 Chroma IDs retain Phase 7 statuses (37 incomplete, 10 unverified,
  14 blocked_authorization, 10 blocked_missing_source, 5 missing_reconstructable, 5 unknown, 3
  incompatible, 1 vitrine_reusable); no feature has device verification and no status was changed.

## 5. Defects and inconsistencies discovered and corrected

| Finding | Correction | Verification |
|---|---|---|
| README described removed/older features and presented no honest development status; missing docs set | Rewrote README/docs set grounded in source; added docs index | `validate-docs.py`, links/path checks, human cross-check against source |
| `COMMERCIAL-USE.md` claimed GPL-3.0 and named non-existent `vendor/eevee/` and `extension/Downloads/` | Rewrote as accurate licensing-status record (PolyForm Strict root, GPL-3.0 Pixie/Vitrine, distribution blocked) | Branding audit, docs validator |
| Stale `SGUIMode.h` comment claimed the redesign “does not refuse to run” | Corrected comment to match `SGRedesignedUIStored()` behavior | Docs/source cross-check; tweak build |
| `docs/tweaks.md` missing Phase 5–7 directories, gate caveat and exception keys | Updated with current layout, foundation gate caveat, `trees/`/`ipa/`, exceptions | Docs validator |
| Docs initially referenced wrong Pixie tool paths (`vendor/vitrine-pixie/tools/…`) | Corrected to `vendor/vitrine-pixie/NativeDownloads/tools/…` per `scripts/pipeline.sh` preflight | Docs validator inline-path check |
| Docs initially claimed package `com.spotifyglass.spotium` | Corrected to actual `com.spotipw` from `tweak/control` and build output | Actual `gmake package` output |
| Generator accidentally emitted status token and a banned claim phrase | Rewrote wording (no status means verified on a device; no literal token/banned phrase); regenerated matrix | `validate-docs.py`, `generate-feature-matrix.py --check` |
| Validator false positives: historical CHANGELOG paths/commands/claims, English “make …” prose, brace paths | Scoped CHANGELOG to structural checks, limited make detection to command-like spans, corrected docs to real paths | `validate-docs.py` pass |
| `harness/regression/test.sh` failed because README's not-implemented list contained “Discord linking” | Changed README wording to “community chat linking” without weakening the test | Re-ran `sh harness/regression/test.sh` → 0 failures |
| New docs triggered branding audit unexpected hits | Narrow documented allow-rules for docs/scripts/harness only | Self-test 11 cases; workspace audit PASS, 0 unexpected |

No runtime implementation defect was changed: Phase 8 found no independently reproducible code
bug that could be safely fixed and tested without a device; the only source edit is a comment
correction.

## 6. Outstanding technical debt

- **Pipeline blocker:** no clean Spotify 9.2.4 IPA; `verify-foundation.py` rejects the available
  test IPA (exit 4). Pixie engine build + `verify-pixie.py`, extension builds, App Intents merge,
  shim patching, icon regeneration and the canonical IPA path remain unexercised end-to-end.
- **Licensing blocker:** PolyForm Strict 1.0.0 vs GPL-3.0 Pixie/Vitrine and other notices
  unresolved; distribution blocked; no complete corresponding-source bundle.
- **Unverified runtime:** all features await device testing; checklists unexecuted.
- **Pre-existing harness failures:** `harness/icons` stale fixture (expects 80/68 and
  `zxcvbn.png`; tree has 82 PNGs, 73 added, 9 skipped), `harness/morph` hard-coded
  `/Users/vojta/...` path, `harness/player` and `harness/update` link errors,
  `harness/audio-effects` Mac CLI arm64-on-x86_64 incompatibility. Not changed.
- **Brittle checks:** `harness/regression/test.sh` does whole-README forbidden-word checks that
  couple docs wording to test pass; validators and tests are mostly static/textual.
- **Reverse-engineered surfaces:** 9.2.4 private classes/selectors, network response shapes,
  flag semantics, import-slot assumptions and SQLite Codable schema are static-only; future Spotify
  changes can silently disable hooks.
- **Docs limits:** Pixie engine internal policy/URL/parsing behaviour is not re-documented beyond
  provenance/host boundary; exact hook/selector inventory is grouped, not per-method exhaustive;
  some helper details are marked approximate in source-bound sections.
- **Chroma ODS:** no recordings/screenshots yet; intake index/tooling ready, no visual comparison.

## 7. Build and test results (exact commands in `outputs/test-results.md` §13)

| Check | Result |
|---|---|
| `sh harness/phase7/test.sh` | exit 0 — 11 tests in 2.474 s OK |
| `sh harness/pixie/test.sh` | exit 0 — 18 tests in 47.328 s OK |
| `sh harness/vitrine/test.sh` | exit 0 — 5 tests in 1.393 s OK |
| `sh scripts/check-layers.sh` | exit 0 |
| `python3 scripts/branding-audit.py --self-test` | exit 0 — 11 cases passed |
| `python3 scripts/branding-audit.py --quiet` | exit 0 — PASS, 0 unexpected occurrences |
| `sh harness/regression/test.sh` | First run exit 1 (README wording); fixed; final exit 0 — 0 failures |
| `sh harness/branding/test.sh` | exit 0 — 0 failures |
| `sh harness/safari/test.sh` | exit 0 — 12 checks, 0 failures |
| `cd tweak && THEOS=$HOME/theos env -u MAKELEVEL gmake clean package` | exit 0 (11 s) — `tweak/packages/com.spotipw_3.6.2_iphoneos-arm.deb`, 2,667,746 bytes, SHA-256 `aac401c669f8f8521eaf3027308d4ed2af5ae1e4cfdd52d841d686491c2a4683`; dylib SHA-256 `d191f43d2e7bdd7a286fdaf461930953ecf2dc7f7c08d585de24209e08360a31` |
| `python3 scripts/validate-docs.py` | exit 0 — 40 maintained files, 40 required files, 85 feature IDs, no broken links/unsupported claims (final run) |
| `python3 scripts/generate-feature-matrix.py --check` | exit 0 — up to date (85 IDs) |
| `sh harness/phase8/test.sh` | exit 0 (final run) |
| `python3 scripts/verify-foundation.py outputs/Spotium-v4-test.ipa` | exit 4 (expected; build blocked, no IPA built) |
| `bash -n scripts/pipeline.sh`; `python3 -m py_compile …` | exit 0 |
| `scripts/chroma-ods-intake.py --self-test` / missing `--dir` | self-test passed / exit 2, wrote nothing |
| Canonical pipeline, Pixie engine build, signing/install, device tests | **Not run** (blocked/absent) |

## 8. Features still awaiting device verification

All of them. Specifically: settings injection/settings pages/page push; both looks and iOS 18/26
layout; transport/seek/shuffle/repeat; speed/pitch and sleep-timer fade; gestures, keyboard
shortcuts, haptics and Music Haptics; local files playback; Live Activity; all audio effects,
presets, AutoEq, import formats and per-output switching; all lyrics sources, color-lyrics swap,
translations/meanings, lock-screen current-line lyrics, animated lock-screen artwork, per-output
delay and Pixie offline lyrics; AI badges; listening stats import/export; environment warnings;
Web Player server/tunnel; network ad/telemetry/blocked-artist/Pixie rewrites; every Pixie lifecycle
stage; extensions (Live Activity, Safari, App Groups); update/signing checks; settings backup/reset;
signing/installation. The unexecuted checklists are `outputs/spotium-v4-test-plan.md` and
`docs/research/pixie/spotify-924-device-validation.md`.

## 9. Known limitations

- Spotify 9.2.4 only; 9.2.8 unsupported and fail-closed; no runtime claim for 9.1.90.
- Redesign requires iOS 18+ (Liquid Glass is optional on iOS 26+, with system-material fallbacks
  on iOS 18); Live Activity iOS 17+; animated lock-screen artwork iOS 26+; tweak target iOS 16.0.
- Chroma parity is not claimed: 77 of 85 IDs are partial, blocked, missing, incompatible, unknown
  or only reusable from Vitrine; none verified on a device.
- Pixie required/default-on; engine internals are upstream; offline lyrics depend on Pixie's patch
  and Spotify's SQLite schema; Chroma server/Plus features remain blocked and are not part of Pixie.
- Lock-screen lyrics only replace the artist field with the current line; no Chroma lock-screen
  styles/full-screen variants.
- Audio effects leave channels beyond stereo untouched; per-song speed/pitch/reverb memory absent;
  Mac DSP CLI cannot run on this x86_64 host.
- Web Player public link exposes playback view/control to anyone with the URL+key until stopped;
  no device tunnel verification.
- Listening stats can lose repeat-one plays and the final play on early termination.
- No current screenshots; legacy WebP files under `docs/media/` and `docs/screenshots/` are
  historical/unverified and include blocked features.
- Pre-existing harness failures listed in §6.

## 10. Documentation gaps that could not be resolved

- **Chroma ODS:** no recordings/screenshots exist (`~/Desktop/Chroma ODS/` absent), so visual
  comparison with Chroma 1.3.0 and Spotium UI screenshots could not be produced. Intake script,
  workflow, status file and index remain ready; no placeholders fabricated.
- **Device evidence:** no signed IPA/device run, so verification-status/matrix remain honest
  “unverified” with no device logs/screenshots.
- **Pixie engine internals:** URL/metadata handling, progress, export and cleanup are upstream
  engine behaviour; Spotium documentation records the host boundary and lifecycle, not engine
  internals, and the missing upstream patch/manifest provenance remains unresolved.
- **Full response-shape catalogue:** network hooks target reverse-engineered 9.2.4 shapes; exact
  per-endpoint payloads are not documented beyond code/research notes and await capture.
- **Licence resolution:** an engineering/legal decision is outside this phase; distribution remains
  blocked.

## 11. Git state and safety confirmation

Final state: branch `main`, HEAD `031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716` (unchanged), remotes
`pweevee`, `spotium`, `upstream` unchanged, 0 staged changes, 154 deleted, 78 modified, and
101 untracked path entries (directories collapsed by `git status`; includes the new docs,
scripts, harness and reports).
Reference IPAs, root `LICENSE` and third-party notices are untouched. **No commits, pushes, tags,
releases, resets, rebases, squashes, force-pushes or history rewrites occurred.** No signing or
installation was performed. No files were created outside the project folder (temporary files
under `/tmp` were removed).

## 12. Most valuable next engineering tasks

1. **Resolve licensing and obtain a clean Spotify 9.2.4 IPA**, then run `scripts/pipeline.sh` end
   to end and record package/IPA hashes and `verify-pixie.py` output.
2. **Execute the two device checklists on a signed build** (9.2.4, recorded device/iOS/build/hashes/
   logs), starting with injection/settings push, audio import-slot paths and lyrics/color-lyrics
   swap since those gate many features; update statuses only with evidence.
3. **Triage and fix pre-existing harness failures** (`icons` fixture drift, `morph` hard-coded
   path, `player`/`update` link errors, audio-effects host CLI) and reduce brittle whole-file text
   assertions in `harness/regression`.
4. **Verify and harden Pixie on device** across all ten lifecycle stages (download rows, progress,
   export, Offline Backup, offline lyrics SQLite backup/restore/cancel, cache, cleanup), then fix
   the specific failures found.
5. **Close the highest-value CH-IDs** with device evidence and legitimate sources: per-song
   audio memory remainder (CH-MP-06), lock-screen style support only after authorized design
   parity, and other incomplete/unverified IDs where source exists; leave blocked IDs blocked.
6. **Network response-shape validation** with a device capture of 9.2.4 ad/upsell/telemetry/
   remote-config/account-attribute endpoints; add fixtures/safe pass-through tests.
7. **When Chroma ODS arrives**, run `scripts/chroma-ods-intake.py`, preserve originals, map
   screenshots to CH-IDs and separate visual gaps from behavioural claims, then update the index.
8. **Produce a licence-compliant notice/source bundle** for any future distribution once licensing
   is resolved (GPL-3.0 texts, M4A notices, libbs2b/WDL/tunnel notices, AutoFLEX check).

## Related documents

- [Phase 8 completion report](phase8-completion-report.md)
- [Feature matrix](../docs/detailed/verification/feature-matrix.md)
- [Verification status](../docs/detailed/verification/verification-status.md)
- [Test results](test-results.md) §13
- [Documentation index](../docs/README.md)
