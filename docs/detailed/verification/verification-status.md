# Verification status

**No feature in this tree has real-device verification.** This page separates what was actually
checked from what is implemented but unverified. **Current state (26 December 2026, after Build 158
repository cleanup):** the source foundation is **BLOCKED** at **32 of 77** required Chroma 1.2
features complete and **45 unmet**; there is no stable release; GitHub Issues is enabled with
structured bug-report/feature-request forms; version and package metadata are `4.0.0`;
GitHub has one earlier unstable test prerelease (`v3.6.2-dev.1-preview`, not Spotium v4) with 0
assets; local dev.3 artifacts (`outputs/Spotium-v4-dev.3-unsigned.ipa` and
`outputs/Spotium-v4-dev.3-unstable.ipa`) are unpublished and not verified on a device; **0**
features are verified in Spotify 9.2.4 or on a physical device. The upcoming release is
**Spotium v4** (version `4.0.0`), with no v4 prerelease or stable release published yet;
see [versioning and release identity](../development/versioning.md). Canonical status facts are
in [status-facts.json](status-facts.json); exact commands and outputs are in `outputs/`, especially
the Phase 19–23 reports. Phase 23 clarified README wording, feature labels, navigation and the
planned repository transition; it did not change any verification result or feature status.
The 24 December simulator-to-tweak integration pass added the tab-bar fade and mini-player
artist live hooks plus the production-integration regression suite; it did not change any
feature baseline status or verification level (still **0** verified inside Spotify and **0** on a
physical device; foundation gate still **32/77**). The audit follow-up extracted the fade/artist
logic into testable production helpers and added 27 executable UIKit helper checks in the
Phase 14 simulator app; the real Spotify hooks remain unverified in Spotify. See
`outputs/simulator-tweak-integration/feature-parity-report.md` and
`outputs/simulator-tweak-integration/verification-report.md`.

The earlier sections and tables below retain their per-phase snapshots. Older counts (10/77,
31/77) are historical results, not current status. For per-ID status see the
[feature matrix](feature-matrix.md); visual and functional Chroma-to-Spotium comparisons from the
307-screenshot evidence library are in `outputs/phase8-chroma-visual-comparison.md` and
`outputs/phase8-chroma-functional-comparison.md`. Evidence about Chroma is not verification of
Spotium.

## Evidence levels used here

| Level | Meaning | What it can prove |
|---|---|---|
| Build | The tweak package compiles and links (`gmake clean package`) | Source compiles for arm64; does not prove behaviour |
| Host test | A script compiles/runs production Foundation/model code on macOS | Pure logic (parsers, stores, selection helpers) behaves as asserted |
| Static check | Source wiring/text checks, reference-binary string/class presence, generated matrix checks | Names/wiring exist in source or binaries; **not** ABI or runtime proof |
| Simulator harness | Harness app/script on the iOS Simulator | Layout/helper behaviour in a harness; no Spotify 9.2.4 and no device |
| Device test | Signed build installed on a physical iPhone with recorded evidence | Only source of runtime/UI/audio verification |

## What was run

| Check | Level | Result |
|---|---|---|
| `sh harness/phase7/test.sh` | Host + static | 13/13 tests OK (Phase 11; includes audio host checks) |
| `sh harness/pixie/test.sh` | Host + static + host tests | 20/20 tests OK (Phase 11); includes PixieCore/host glue C tests, offline-lyrics SQLite test and verifier failure modes; pipeline fixtures updated for preflight/final verifier |
| `sh harness/pixie/test-build.sh` | Temporary engine build | Passed in Phase 10 on a `/tmp` copy of the test IPA: 9.2.4 profile `d7a6a3ae…`, 9 exports, arm64, UUID match, output SHA-256 `db4bccd3…`; temp output deleted |
| `sh harness/vitrine/test.sh` | Host + static | 5/5 tests OK (Phase 11) |
| `sh harness/phase8/test.sh` | Host + static | Docs validator, matrix freshness, branding, Python compile, intake self-test, evidence validator, stats host test (25 checks), edge-case harness (293 `ok` lines across 3 TZ/first-weekday runs), preference migration (13 checks) and static plus clean-9.2.4 reference checks pass (Phase 11) |
| `sh harness/phase9/test.sh` | Host + build | 12 checks OK (pipeline syntax, Python compile, foundation, regression, morph/player/update builds, audio host/sim/page builds, DSP engine CLI on generated WAV, lyrics guards) (Phase 11) |
| `sh harness/phase10/test.sh` | Host/static/CLI | 27/27 tests OK (27 December 2026 rerun): same coverage plus the 9.2.4 two-App-Group entitlement regression and negative `plist.mac_compat` cases; preserved test IPA expectation is 4 failures (`plist.overlay` and three Pixie checks) with `entitlements.main` PASS; no-main load/Pixie checks are now `NOT_VERIFIABLE` |
| `sh harness/phase11/test.sh` | Host/static | 9/9 tests OK (Phase 12): root GPL-3.0 hash/equality/no PolyForm, authorized-successor declaration and scope limits, contradictory-claim guards, third-party notices, 9.2.4 pattern manifest, clean 9.2.4 classification and v4 exit 3, and 9.2.4 two-App-Group entitlement pass/missing-widget fail |
| `sh harness/phase12/test.sh` | Host/static/CLI fixtures | 12/12 tests OK (Phase 12): explicit source-foundation readiness contract passes a complete synthetic source fixture and rejects wrong Spotify version/build, missing components, missing Pixie, no-Pixie candidate, bad load commands, garbage/encrypted archives (structured, no traceback) and failed-build overwrite; real repo contract was BLOCKED exit 3 at that time (10/77 features, no candidate; now 32/77); retained v4 gate statuses (clean 3, C12/C13 5, test IPA 4); preflight provenance checks |
| `sh harness/phase13/test.sh` | Host/static + Foundation helper compile | 78 helper checks, 7/7 tests OK (Phase 14 rerun) |
| `sh harness/integration/test.sh` | Build + static/compiled checks | 24 December 2026 integration pass: builds the arm64 tweak, **2155/2155** production-integration checks, 0 failures (target membership, Logos placement, harness-fixture isolation, page reachability, settings-key consumers and row defaults, helper extraction/wiring and executable hook-test presence, compiled dylib symbols/strings/object freshness, parity-matrix honesty and evidence paths) |
| `sh harness/phase14/test.sh` | Host/static + simulator harness | 24 December 2026 integration rerun: 51 helper checks, 9/9 static/audit tests, **43/43** simulator interaction cases on iPhone 16e iOS 26.3 (including tab-bar Fade, live mini-player Artist/cover, and `hooktest` with 27 executable checks over the production helper logic); earlier Phase 14/15B pass: 29/29; `harness/sleep-timer/test.sh` 0 failures on the same simulator; 22 new captures (21 distinct pages + restart state) |
| `sh harness/phase15b/test.sh` | Host + static wiring | Phase 15B: diagnostics 24, localization 23, settings search 16, page transition 5, source wiring 35/35 checks — all pass; no Spotify runtime |
| `sh harness/sleep-timer/test.sh` | Simulator | Phase 14: passes on booted iPhone 16e iOS 26.3 simulator, 0 failures (Phase 13 gap was environmental: no booted simulator) |
| `sh harness/compat/test.sh` | Host + static + build | Static wiring checks pass; host capability/settings-migration test 38 checks, 0 failed; simulator binary builds (not launched in Phase 11) |
| `harness/compat/run_sim.sh` | Simulator | Phase 10: iOS 18.6, 26.3.1 and 17.5: 0 failed; redesign 52 checks on iOS 17.5/18.6 and 41 on iOS 26.3.1 (conditional fallback checks), native 17 checks on each (iOS 18 compatibility layer, not Spotify 9.2.4) |
| `harness/compat/tabbar_sim.sh` | Simulator | Phase 10: iOS 18.6 and 26.3.1: tab bar/mini-player verify mode passes (material fallback on 18, Liquid Glass platter on 26, player-close stand-in fallback material) |
| `sh harness/foundation/test.sh`, `harness/regression/test.sh`, `harness/branding/test.sh`, `harness/safari/test.sh` | Host/static/Node | Phase 11: foundation 0 failures; regression 7372 checks 0 failures; branding (self-test 11 cases) and safari 0 failures; icons (Phase 10: 82/73/9 verified 73) not rerun |
| `scripts/chroma-video-frames.swift` | Read-only AVFoundation extraction | 750 adaptive frames from 31 official clips (11–55 per clip, 70 state-change transitions, 0 missed target timestamps, 4 clips with a decoder tail error after all target frames were written); originals unchanged (see §14) |
| `python3 scripts/validate-chroma-evidence.py` | Static + archive hashes | OK: 307 screenshots, 31 clips, 403 evidence records, 85 feature IDs; video dimensions/frame files, disposition-vs-index consistency and Phase 8 evidence citations checked; no original file changed (see §14) |
| `sh scripts/check-layers.sh` | Static | Pass (Phase 11) |
| `python3 scripts/branding-audit.py --self-test` / `--quiet` | Static | Pass (Phase 11; see §13 and §18) |
| `cd tweak && THEOS=$HOME/theos env -u MAKELEVEL gmake clean package` | Build | Phase 10 package/dylib preserved in Phase 11: package 2,673,778 bytes SHA-256 `73ec95436a7ed17ea702a32e05403077463fb8b9259838c7660f2fcd8b2066f0`, packaged dylib SHA-256 `77a0dd0e0b331ad8e44b6c53b3e833154f1ec1324455f880cb202b92cacc66b5`; Phase 11 changed only `About/Licenses.m`, checked with `clang -fsyntax-only` exit 0; package not rebuilt so preserved artifacts stay unchanged |
| `python3 scripts/validate-docs.py` | Static | Pass (current: 82 Markdown files, 71 required files, 85 feature IDs; licensing, layout, link, media, Spotium v4 identity and status-fact checks included) |
| `python3 scripts/generate-feature-matrix.py --check` | Static | Pass (85 IDs, Phase 11) |
| `sh harness/regression/test.sh`, `harness/branding/test.sh`, `harness/safari/test.sh` | Static/Node | Phase 11 results in §18 |
| `python3 scripts/verify-foundation.py outputs/Spotium-v4-test.ipa` | Gate | Expected exit 4 (already-built output rejected) |
| `python3 scripts/verify-foundation.py out/chroma-1.2.0.ipa --mode v4`; `out/chroma-1.3.0.ipa` | Gate | Phase 11: exit 5 both — 1.2.0 is compiled-only on 9.2.4; 1.3.0 is compiled-only and Spotify 9.2.8; both refused by policy |
| `python3 scripts/verify-preflight.py <clean 9.2.4> --require-pixie --json` | Pre-build verification | Exit 0, overall PASS (Phase 12, 27 PASS): host/tools, iPhoneOS 26.2 SDK, real arm64 clang compile-link probe, project inputs, audio/tunnel static libraries, Pixie sources, discovered 9.2.4 profile `discovered-spotify-9.2.4-d7a6a3ae1b3a3f7c9f9029d39340d28e`, and 4 provenance/licence input checks |
| `python3 scripts/verify-source-foundation.py --json` | Opt-in source readiness contract | Exit 3 BLOCKED (current, also Phase 20–21): **32/77** Chroma 1.2 features complete and **45 unmet**, no authorized source-built candidate IPA; not wired into `scripts/pipeline.sh`; synthetic complete fixture passes exit 0. Earlier Phase 12 result was 10/77 |
| `python3 scripts/verify-ipa.py outputs/Spotium-v4-test.ipa --json` | Post-build verifier | Expected exit 1 (Phase 12): 25 PASS / 4 FAIL (`plist.overlay`, `pixie.engine`, `pixie.injection`, `pixie.notices`); `entitlements.main` PASS; `--no-pixie` gives 25 PASS / 1 FAIL / 3 `NOT_APPLICABLE`; artifact hash unchanged; a 9.2.4 IPA with wrong build number now fails `app.build` |
| `python3 scripts/verify-ipa.py <clean 9.2.4> --json` | Post-build verifier | Expected exit 1 (Phase 11): 16 PASS / 13 FAIL — clean Spotify 9.2.4 lacks tweak, Spotium extensions and Pixie; version/architecture/`entitlements.main` PASS |
| Clean 9.2.4 reference gate + `scripts/pipeline.sh --check` | Gate | Clean 9.2.4 exists at `~/Downloads/SpotifyIPAs/com.spotify.client_v9.2.4_und3fined.ipa`; classified `clean-spotify` and refused by v4 policy (exit 3). Phase 11 rerun: `scripts/pipeline.sh <clean> --no-flex --check` exits 3 with foundation BLOCKED, architecture preflight `OVERALL: PASS (exit 0)`, combined preflight status preserved at 3, and no IPA written. See `outputs/phase11-completion-report.md`, `outputs/phase10-pipeline-verification.md`, `outputs/phase11-completion-report.md` and `outputs/phase9-build-pipeline-audit.md` |
| Canonical `scripts/pipeline.sh` build, extensions, signing/install | Build | **Not run for a canonical/release build**: the foundation gate stays blocked (needs an authorized, buildable Chroma 9.2.4 foundation; **32/77** features complete, **45 unmet**, no candidate). Phase 19–21 `--development-preview` runs built an unsigned, ad-hoc-signed local unstable test IPA only; no stable release, signing profile or install |
| Device tests | Device | **Not run**: no signed IPA; checklists unexecuted |

Earlier-phase simulator results are recorded in `outputs/test-results.md` (for example local files,
Web Player, sleep timer, adblock, head-gestures, lyrics LRC/romanise, speed/menu, glass, haptics,
lockart). They remain simulator-level evidence only. The Phase 8 harness problems (`icons`, `morph`,
`player`, `update`, audio-effects host/CLI) are resolved: see `outputs/phase9-completion-report.md`
§2 and `outputs/phase9-test-results.md`. The temporary Pixie engine build/verify test passed on a
`/tmp` copy in Phase 9 and Phase 10; it is build evidence, not runtime evidence. Phase 10 reports:
`outputs/phase10-completion-report.md`, `outputs/phase10-test-results.md`,
`outputs/phase10-pipeline-verification.md` and `outputs/phase10-runtime-readiness.md`. Phase 11
evidence: `outputs/phase11-completion-report.md` and `outputs/test-results.md` §18. Root `LICENSE`
is GPL-3.0 after the owner-approved Phase 11 alignment. Spotium is the authorized successor to
PwEevee under the declaration recorded in `NOTICE.md`; the permission covers eligible PwEevee code
only. Distribution remains not authorized (see §8 and §9 of
`outputs/licensing-redistribution-review.md`). Phase 12 evidence: `outputs/phase12-completion-report.md`
and `outputs/test-results.md` §19; no feature status or device-verification claim changed.

### Phase 13 (22 selected settings/feature targets)

- `sh harness/phase13/test.sh` passed: 78 Foundation helper checks and 7/7 source/wiring tests for
  the 22 targets, look primitives, search, restart bar, runtime hooks and shipped-source branding.
- `cd tweak && THEOS=$HOME/theos env -u MAKELEVEL gmake package` passed (source compiled, linked,
  packaged). Host suites (`phase7`, `phase8`, `phase9`, `phase10`, `phase11`, `phase12`, `pixie`,
  `vitrine`, `compat`, `branding`, `safari`, `regression`), `scripts/check-layers.sh`,
  `scripts/branding-audit.py --quiet`, `scripts/validate-docs.py` and
  `scripts/generate-feature-matrix.py --check` passed after the Phase 13 changes.
- Phase 13 statuses: 9 `implemented_unverified_in_spotium`, 13
  `implemented_incomplete_in_spotium` of 22; baseline Phase 7/8 statuses unchanged. Rendered visual
  comparison was not performed and no target is verified on a device. See
  [Phase 13 completion report](../../../outputs/phase13-completion-report.md).

### Earlier Phase 14 pass (rendered audit and simulator verification; preserved, superseded by the reconstruction pass below)

- `harness/phase14/test.sh` passes: 51 Foundation helper checks (including alias keys), 8/8
  static/audit/evidence tests, and 21/21 simulator interaction cases on the booted iPhone 16e
  iOS 26.3 simulator (the booted iPhone 16e simulator), rendering the shipped look pages
  with Spotify/network stubs. `harness/sleep-timer/test.sh` passes on the same simulator with
  0 failures (the Phase 13 exit 148 was an environmental "no booted simulator" failure; the harness
  itself did not need a product fix).
- All 22 targets were individually audited in `outputs/phase14-feature-audit.json` and compared as
  rendered settings pages with Chroma references in `outputs/phase14-visual-comparison.md` (21
  distinct fixed iOS 26.3 page renders plus 2 state captures, covering all 22 targets; not
  pixel-perfect; no in-Spotify surfaces).
- Earlier-pass results (superseded by the full 85-ID dispositions below): **1 `verified`** — CH-MP-13 (sleep timer), explicitly scoped to the simulator
  harness (real SleepTimer backend harness + look page action/rendering); **21 `incomplete`**
  (settings-page render/interaction verified, full Spotify runtime and device unverified); 0
  `blocked`/`not_verifiable` in the 22-target result field. Phase 7/8/13 fields are unchanged and
  no target is verified on a physical device.
- Blockers at the time of this pass (historical; the gate is now 32/77): foundation gate BLOCKED
  (`verify-source-foundation.py` exit 3, 10/77 features then, no candidate IPA); `verify-foundation.py outputs/Spotium-v4-test.ipa` exit 4;
  `verify-ipa.py outputs/Spotium-v4-test.ipa --require-pixie` exit 1 (`plist.overlay` and three
  Pixie checks). No full Spotium simulator/device run was possible. See
  [Phase 14 completion report](../../../outputs/phase14-completion-report.md),
  [visual comparison](../../../outputs/phase14-visual-comparison.md) and
  [known limitations](../../../outputs/phase14-known-limitations.md).

## What is unverified

Every runtime path, by subsystem:

- **Initialization/settings:** constructor order, Mod Settings injection, `SGPage` push,
  environment warnings appearing, restart behavior, settings backup/reset.
- **Hooking/runtime resolution:** `SGRequireClasses` behavior, guarded selector calls, import-slot
  rebinding for audio, Pixie symbol probe in a signed IPA.
- **Looks:** both Native and Redesigned UI on physical device sizes/safe areas, real Spotify 9.2.4
  tab/player views, Reduce Transparency toggled on device, iOS 18 fallback materials on a physical
  iOS 18 device, iOS 26 Liquid Glass layouts, iOS 27 runtime behaviour, landscape, iPad.
  Host/static checks and iOS 17.5, 18.6 and 26.3.1 simulator runs exist for the compatibility
  layer; no iOS 27 runtime was available, and none of this is device evidence.
- **Player/playback:** transport/seek/shuffle/repeat guards, local files playback, gesture zones,
  keyboard shortcuts, sleep timer fade, haptics strength, Music Haptics output, Live Activity
  start/update/taps, lock-screen artwork.
- **Audio effects:** audible output, latency, CPU/memory, every effect, file imports, presets,
  AutoEq parsing/downloading, per-output switching and snapshot/restore, interaction with
  speed/pitch and haptics.
- **Lyrics:** source requests (all five), color-lyrics swap and donor fallback, spclient timing
  request, word timing/duets/pronunciation/translation/meanings, lock-screen current-line swap and
  splitting, per-output delay, imported LRC, Pixie offline SQLite render.
- **Pixie:** all ten lifecycle stages (initiation rows, URL/metadata behavior by the engine,
  network rewrites, progress/completion, storage, export/share, Offline Backup, offline lyrics,
  cache, errors/cleanup), engine build verification, artist picker, settings page, flag forcers.
- **Networking:** each response rewrite shape, ads/upsell/telemetry filtering, blocked artists,
  Pixie attribute rewrites, AutoEq/artwork/update requests, Web Player HTTP server and Cloudflare
  tunnel (including public link health check, key gating in a real tunnel, background handling).
- **AI content, listening stats, environment warnings:** badge rendering, real streaming-history
  imports/exports, warning rows/tap alerts, log output.
- **Packaging/install:** full pipeline, extension builds, App Intents merge, App Groups shim,
  signing/installing, App Group and bundle-ID matching, GitHub Actions workflow.

## Not yet executed device checklists

- `outputs/spotium-v4-test-plan.md` — general device test plan (Spotify 9.2.4).
- `docs/detailed/spotify-compatibility/spotify-924-device-validation.md` — Pixie 1.5 checklist.
- Phase 14 device verification checklist in [Testing](../development/testing.md#phase-14-device-verification-checklist-unexecuted) — 22-target signed-device checks (unexecuted).

When they are executed, record device model, iOS version, Spotify 9.2.4 build, package/IPA hashes,
steps, expected vs actual result and log excerpt. Update this page, the affected feature row and
matrix status only with that evidence. Failed or partial results stay recorded; do not mark a
feature as verified on a device without a recorded pass.

## What static evidence exists for Spotify

- Class/selector/flag strings checked in reference executables (9.2.4, plus 9.1.90/9.2.8 where
  recorded) are **presence checks only**; see
  [Spotify 9.2.4 compatibility](../spotify-compatibility/spotify-9.2.4-compatibility.md).
- The 9.2.4 flag list (2,504 keys) informed the generated flag table; generation succeeded from
  the binary, not a runtime test.
- Phase 6 temporary Pixie build tests built the engine for 9.2.4/9.1.90/9.2.8 profiles on temporary
  copies and checked exports/linkage (not a canonical pipeline build, not device behaviour); see
  `outputs/test-results.md` §11.

## Related documents

- [Feature matrix](feature-matrix.md)
- [Chroma parity](../research-and-evidence/chroma-parity.md)
- [Spotify 9.2.4 compatibility](../spotify-compatibility/spotify-9.2.4-compatibility.md)
- [Test results](../../../outputs/test-results.md)
- [Known issues](../../troubleshooting.md)
- [Phase 8 repository audit](../../../outputs/phase8-repository-audit.md)
- [Phase 11 completion report](../../../outputs/phase11-completion-report.md)
- [Phase 12 completion report](../../../outputs/phase12-completion-report.md)
- [Phase 13 completion report](../../../outputs/phase13-completion-report.md)
- [Phase 14 completion report](../../../outputs/phase14-completion-report.md)
- [Phase 14 known limitations](../../../outputs/phase14-known-limitations.md)
- [Licensing notice](../../../NOTICE.md)


### Full Chroma reconstruction pass (23 December 2026)

- **Settings look rebuilt:** rose-red default accent `#FF375F`, blue action/chevron/restart accent
  `#0A84FF`, neutral near-black mock Spotify preview cards, centred dark lyric preview, six-swatch
  row, grey selected pills, round glass back button and restart bar floating above a mock live
  mini-player/tab bar dock. Earlier `outputs/phase14-screenshots/` and the earlier report remain
  preserved; the new comparison is `outputs/phase14-chroma-visual-comparison.md` with 22 captures
  in `outputs/phase14-simulator-evidence/` (21 distinct pages + restart state).
- **Tests:** `harness/phase14/test.sh` exit 0 — 51 helper checks, 9/9 static tests, 23/23 simulator
  cases in the Phase 14 pass (29/29 after Phase 15B additions) on the booted iOS 26.3 simulator;
  channel host checks pass for production/testing+resources/unknown configurations. Regression
  suite: 8,077 checks, 0 failures in the Phase 15B rerun. Package build exit 0
  (`tweak/packages/com.spotipw_3.6.2_iphoneos-arm.deb`). See
  [Phase 14 test results](../../../outputs/phase14-test-results.md).
- **Full 85-ID audit:** `outputs/phase14-full-feature-audit.json` + implementation plan cover all
  85 IDs. 19 targets have reconstructed settings UI simulator-verified; 3 shader follow-up IDs
  (CH-AC-13, CH-AC-14, CH-AC-16) are partial clean-room shader implementations verified in the
  simulator harness; CH-EI-06 adds the testing/production channel boundary; CH-MP-13 is
  simulator-harness verified; CH-MI-05 has settings search present; remaining IDs are audited as
  implemented/partial (source+host only), reconstructable, unknown evidence, blocked authorization/
  source, or target-incompatible. No completion percentage is claimed.
- **Temporary repository isolation:** `App/About/UpdateChannel.{h,m}` fails closed; production
  defaults to PwEevee and never exposes testing metadata; the raw testing base is compiled only
  with `SG_UPDATE_CHANNEL=testing` and `SG_ENABLE_TESTING_RESOURCES=1`. `PixieSettings.m` no longer
  links production UI to `codeboy2012/Spotium`. See
  `outputs/phase14-testing-repository-audit.md`.
- **Still blocked/unverified:** foundation gate unchanged (BLOCKED exit 3; existing test IPA exit
  4; `verify-ipa.py` 25 PASS / 4 FAIL); no full Spotium simulator/device run, no Spotify runtime
  verification and no physical-device verification; iOS 18.6 not rendered; not pixel-perfect.

### Shader workstream (23 December 2026)

- The redesigned player gained an optional, **off-by-default** clean-room Metal shader background
  with five templates (`prism`, `caustics`, `pulse`, `aurora`, `liquid`), a Shaders settings page
  (Settings > Player, redesigned only), audio input from the existing RemoteIO render notify
  (`MusicHaptics.x`), lyric input from the existing karaoke pipeline, artwork textures, local
  `spotium.shader` v1 manifest import/export and safe fallback to the existing artwork field.
- **Verified at simulator-harness level only:** `sh harness/shader/test.sh` exit 0 — 66 host
  checks, 130 static checks, 60 simulator selftest checks (all five Metal pipelines, switching,
  pause/resume and disable/render-failure fallback) and 12/12 screenshot validations on the booted iPhone 16e
  iOS 26.3 simulator. The simulator captures use synthetic audio, original lyric stubs and a mock
  player overlay, not Spotify's player.
- **Not verified / not implemented:** no in-Spotify runtime or physical-device test; the full app
  remains blocked by the foundation gate. Chroma WGSL/`manifest.json` compatibility, the private
  compiler service, Hub/Workshop/lyric-shader stores, Visualizer backgrounds, HDR and tab-bar
  shaders are not available or not implemented (CH-AC-15 remains blocked; CH-AC-13/14/16 are
  partial clean-room implementations). Beat detection is an approximation. The render loop uses a
  run-loop timer, not a `CADisplayLink`, so 120 Hz player transitions are not capped. See
  [shader audit](../../../outputs/phase14-shader-audit.md),
  [shader architecture](../../../outputs/phase14-shader-architecture.md),
  [compatibility matrix](../../../outputs/phase14-shader-compatibility.json),
  [test results](../../../outputs/phase14-shader-test-results.md) and
  [visual comparison](../../../outputs/phase14-shader-visual-comparison.md).


### Phase 15B follow-up (23 December 2026)

- **Phase 15B checks:** `sh harness/phase15b/test.sh` exit 0 — diagnostics 24 checks, localization
  23 checks (Automatic plus ten languages; all 74 keys used by Spotium-owned pages resolve with 86
  call sites), settings search 16 checks, page transition 5 checks and 35 source-wiring checks.
- **Simulator:** `sh harness/phase14/test.sh` exit 0 — 51 helper checks, 9/9 static tests and 29/29
  simulator cases on iPhone 16e iOS 26.3, including the new Pronunciation Alphabet case and five
  settings-search fixture cases (Appearance row, page target, root-switch target, nested subpage
  target, no-match state). `sh harness/shader/test.sh` exit 0 — 66 host, 130 static, 60 simulator
  checks and 12/12 screenshot files. `sh harness/lyrics/test-romanise.sh` exit 0 — 24 checks.
- **Source and feature status:** settings-wide search now builds from the same root sections as
  Mod Settings (including Appearance), opens the owning page for nested results and uses folded
  index fields; new labels are in the ten-language table. CH-LS-05 and CH-EI-06 are resolved for
  Phase 15B in `outputs/phase15b-feature-status.json`; CH-DA-06, CH-MI-16, CH-MI-17, CH-MI-18 and
  CH-MP-07 remain not implemented or unknown. The frozen Phase 8 disposition and feature matrix
  are unchanged.
- **Gates:** `scripts/verify-source-foundation.py --json` exit 3 BLOCKED (10/77 at the time; now 32/77; no candidate IPA).
  The old `outputs/Spotium-v4-test.ipa` exits 4 from `verify-foundation.py --mode v4` and exit 1
  from `verify-ipa.py`. No IPA was built, signed or installed. Nothing was verified in Spotify or
  on a physical device. See `outputs/phase15b-build-and-regression-results.md` and
  `outputs/phase15b-remaining-blockers.md`.

### Phase 17–18 evidence recovery (24 December 2026)

- **Foundation score:** `python3 scripts/verify-source-foundation.py --json` exit 3
  BLOCKED with **31/77** required Chroma 1.2 features complete and **46 unmet** (18
  incomplete, 10 missing source, 10 authorization, 4 missing_reconstructable, 3 unknown,
  1 Vitrine-only). Phase 17 reached 29/77; Phase 18 resolved `CH-MI-10` (Library
  settings preview, `SHOW IN LIBRARY`, Filter chips default on as Spotium's choice;
  CH-ODS-220/221 show the settings preview and switch on, not a live header or proof of
  Chroma's default) and `CH-MP-12` (Local Files module and Labs row, flag table check,
  extracted seeding behavior test and simulator cases; CH-ODS-268 shows the row off) to
  `implemented_unverified_in_spotium`. The reconstructable
  `CH-DA-06`/`CH-MI-16` and unknown `CH-MI-17`/`CH-MI-18`/`CH-MP-07` investigations
  kept their statuses due to insufficient evidence.
- **Phase 18 tests:** `sh harness/phase18/test.sh` exit 0 (iPhone 16e iOS 26.3 only) —
  92 static checks, 2 features, 0 failures; flag table simulator 3 checks, 0 failures;
  `SGLocalFilesSeed.m` seeding behavior 8 checks, 0 failures; Local Files harness 105
  checks, 0 failures. `sh harness/phase14/test.sh` exit 0 — 51 helper checks, 9/9
  static tests, **40/40 simulator cases** on iPhone 16e iOS 26.3 including the three new
  Library/Labs cases (Filter chips default/toggle, relaunch persistence, Labs toggle).
  `sh harness/phase17/test.sh` exit 0 — 401 static checks, 20
  features, paste 42, Safari and head-detector checks, 0 failures.
  `sh harness/phase16/test.sh` exit 0 — 118 Workshop, 42 diagnostics, 773 static checks.
  `sh harness/phase15b/test.sh` exit 0 — 24 diagnostics, 23 localization, 16 search, 5
  transition, 35/35 source checks. Lyrics romanise 24 checks, sleep timer 30 checks,
  Local Files 105 checks and shader harness (66 host, 130 static, 61 simulator selftest,
  12/12 screenshots on iPhone 15 Pro iOS 17.5) all exit 0.
- **Build and gates:** Theos tweak build exit 0 —
  `tweak/packages/com.spotipw_3.6.2_iphoneos-arm.deb`, 2,816,510 bytes, SHA-256
  `3b00990a8961de5e52a8222cf6fd7294fd1d33a8df5b51afa5da4713fd9a6471`; dylib has 0
  matches of the legacy `SpotifyGlassLiveActivity.appex` literal and contains the
  `spotifyglass.flags.localFilesSeeded` key. The old
  `outputs/Spotium-v4-test.ipa` still exits 4 from `verify-foundation.py --mode v4` and
  exit 1 (25 PASS / 4 FAIL) from `verify-ipa.py`; no IPA was created.
- **Verification status:** 0 Phase 18 features were tested in Spotify 9.2.4 runtime or
  on a physical device. Screenshots are behavior/structure evidence only. Launch
  remains blocked. Details: `outputs/phase18-implementation-report.md`,
  `outputs/phase18-test-results.md`, `outputs/phase18-feature-status.json`,
  `outputs/phase18-evidence-index.json`, `outputs/phase18-remaining-blockers.md` and
  `outputs/phase18-independent-audit.md`.


## Phase 19 development preview (2026-12-24)

- **Source foundation:** `scripts/verify-source-foundation.py --ipa outputs/Spotium-3.6.2-dev.1-unstable.ipa --json` exits **3 BLOCKED** (10 PASS / 1 BLOCKED / 0 FAIL). **32/77** required Chroma 1.2 features are `implemented_unverified_in_spotium`; 45 remain (17 incomplete, 10 missing source, 10 authorization-blocked, 4 reconstructable, 3 unknown, 1 Vitrine-only).
- **Chroma roadmap inventory:** 30 requested versions (20 with public release notes, 10 documented source gaps), 425 catalogued entries; all remain source-level/static statuses with no Spotify-runtime or device verification.
- **Development IPA:** `scripts/pipeline.sh <clean 9.2.4 IPA> --development-preview` built `outputs/Spotium-3.6.2-dev.1-unstable.ipa` (Spotify 9.2.4 / 920402656, arm64, 157,016,132 bytes, SHA-256 `aded27266fe19e1a23f3858ae4ae45b7dc673d49e547e47917436cb4dc46f064`). `verify-ipa.py --require-pixie` passes 29/29 checks; `verify-foundation.py` still refuses the modified output (exit 4) and a clean input (exit 3) because the official v4 foundation gate is unchanged.
- **Device/runtime:** none. No physical-device install, no Spotify 9.2.4 runtime test, no signed release profile. The development IPA is ad-hoc signed for testing, is marked unstable and unreleased in-app and in metadata, and is not an official release.
- **Repository:** temporary public `codeboy2012/spotium`; source and Phase 19 reports pushed on `main` (see `outputs/phase19-github-repository-report.md` for commit hashes), with a clearly labelled temporary development prerelease `v3.6.2-dev.1-preview` (prerelease=true, 0 assets). Update checks tested through `UpdateParser` host tests (48/48 production and 48/48 preview build checks), per-song memory (32/32), reverb restore (11/11 simulator), banner layout (60/60 default and 60/60 Accessibility XXXL simulator), localization (10/10), audit fixes, and live authenticated GitHub API checks including the real C parser (**8/8**; 1 stable 0 / 1 prerelease, parser `valid=1 stable=0`, latest 404). Details are in the Phase 19 reports under `outputs/`.

## Phase 20 preview update validation, audio room and runtime readiness (2026-12-24)

- **Source foundation:** BLOCKED and unchanged at **32/77** required Chroma 1.2 features complete; **45 unmet** = 19 incomplete, 10 missing source, 10 authorization-blocked, 2 reconstructable, 3 unknown, 1 Vitrine-only. `CH-MI-19` and `CH-MI-21` were reclassified from reconstructable to `implemented_incomplete_in_spotium` (existing Phase 15B source/tests, broad parity incomplete); `CH-DA-06` and `CH-MI-16` remain `missing_reconstructable` because Spotify 9.2.4 contracts/evidence are absent. No requirement became complete (`resolved_this_phase: []`). `outputs/phase20-feature-status.json` records the Phase 20 review; the Phase 8 fields are untouched.
- **Update channels:** Production keeps the existing endpoint, stable-only parsing, documents/prereleases rejected, unchanged `spotifyglass.update.*` cache keys and no preview marker, preview-parser/channel code or `Development Build` string in the arm64 production dylib (localized preview UI text remains compile-gated). Development previews compile only with `SG_DEVELOPMENT_PREVIEW=1`, use only `codeboy2012/spotium`, accept only an explicitly marked `vX.Y.Z-dev.N-preview` prerelease (draft=false, prerelease=true) with exactly one fully validated `Spotium-X.Y.Z-dev.N-unstable.ipa` asset (uploaded, 1..512 MiB integer, allowed type, sha256 digest, exact GitHub download URL, repository/API URL checks), label results `(development preview — alpha)`, and isolate state under `spotifyglass.update.preview.*`. Production stubs for preview helpers fail closed.
- **Update tests:** `harness/phase20/test.sh` exit 0 — static 106/106; compiled policy production 53/53 and preview 119/119; compiled cache/state probe PASS (releases/checked/told never collide); per-song 48/48; reverb simulator 20/20; live preview GitHub check 15/15. Phase 19 suite exit 0 — static 98/98, parser 51/51 both builds, per-song 48/48, localization 10/10, reverb 20/20, banner 60/60 default + 60/60 Accessibility XXXL, live 8/8.
- **Live GitHub limitation:** pre-existing prerelease id `495732370` `v3.6.2-dev.1-preview` had its body updated (only body) to include the exact temporary notice and marker; it remains `prerelease=true`, `draft=false`, `assets=0`, latest endpoint 404. Compiled preview parser discovers the tag and expects `Spotium-3.6.2-dev.1-unstable.ipa`, rejects as `missing_ipa_asset` and offers 0; production parser offers 0. No IPA was uploaded; asset acceptance is fixture-only.
- **Per-song audio:** `CH-MP-06` snapshot now stores validated/clamped reverb room preset 0–8 alongside speed/pitch/reverb; legacy entries without the key stay valid and leave the room unchanged; malformed values ignored; restore clamp helper preserves Effects master and reverb switches and cannot affect another song; deterministic 500-entry pruning unchanged. Host 48/48 and simulator 20/20; still unverified in Spotify/device.
- **Roadmap audit:** `python3 scripts/phase20-roadmap-audit.py` PASS 20/20 — 30/30 versions, 20 with release records, 10 source gaps preserved without invented entries, 425 entries (273 features, 144 fixes, 7 performance, 1 chore) with original attribution; 343 mapped / 82 unmapped; 9 exact duplicate groups (28 entries) and 4 near pairs preserved; 466 source refs (465 exist, 1 stale path recorded); 2 explicit 9.2.8 entries and 40 entries in 9.2.8-associated releases; 46 ranked new candidates. `outputs/phase20-roadmap-priorities.md` / `.json`.
- **Development IPA:** rebuilt via `scripts/pipeline.sh <clean 9.2.4 IPA> --development-preview` exit 0 — `outputs/Spotium-3.6.2-dev.1-unstable.ipa`, 157,023,786 bytes, SHA-256 `b22933bd73fe861951928643f7f851ec5ab33b4835d4b748bce3a0466fab16b5`; metadata `SpotiumDevelopmentPreview=true`, `SpotiumDevelopmentPreviewBuild=1`, designation `Spotium 3.6.2 — Development Preview (unstable)`; preview marker/repo/cache/warning template present in embedded dylib. `verify-ipa.py --require-pixie` PASS 29/29 (`outputs/phase20-ipa-verification.json`); `verify-pixie.py` PASS (probe 2,234,512 bytes, 9 exports, UUID `D7A6A3AE-1B3A-3F7C-9F90-29D39340D28E`); `verify-source-foundation.py --ipa` BLOCKED exit 3; `verify-foundation.py` refuses dev output exit 4 and clean input exit 3. Production arm64 build exit 0 with preview strings absent.
- **Runtime/device:** **0** subsystems are Spotify-runtime-tested or physical-device-tested. Read-only device audit: paired iPhone `eyePhone 18` had 0 apps listed; paired iPad was locked (CoreDevice 10003 / RemotePairing 1016); three other devices unavailable. No install/unlock/reset attempted. See `outputs/phase20-runtime-readiness.md` for the subsystem evidence matrix and conservative device checklist.
- **Regression and docs:** `harness/phase8/test.sh` docs/matrix/branding checks, `harness/phase14/test.sh` (51 helper, 9/9 static, 40/40 simulator), `harness/shader/test.sh` (66 host, 130 static, 61 simulator selftest, 12/12 screenshot files), Phase 7 (13/13), Phase 13 (78 + 7/7), Phase 15B (diagnostics 24, localization 23, search 16, transition 5, source 35/35), Phase 16 (118 workshop, 42 diagnostics, 773 static), Phase 17 (401 static, 20 features, paste 42, Safari/head checks), Phase 18 (92 static, 2 features, flag 3, seed 8, Local Files 105), LRC 43, romanise 24, regression 8,782 checks 0 failures, compat static + 38 host checks, pixie 20/20 all passed. `harness/phase14/build.sh` and `harness/shader/build.sh` now link the real `UpdateParser.m` (required after `LookPages.m` began using `SGUpdateReleaseLabel`); no check was weakened. Full command/exit evidence is in `outputs/phase20-test-results.md`; independent audit in `outputs/phase20-independent-audit.md`.
- **Independent audit:** one `freebuff_auditor` review found no Critical/High findings; three Medium findings (malformed flag/cache type parsing, non-canonical preview tags rejected by cache validation, feature-status unmet-breakdown mismatch) and seven Low clusters were fixed and affected tests rerun. Phase 20 static checks are 106/106, production policy 53/53, preview policy 119/119; see `outputs/phase20-independent-audit.md`.
- **Release gate:** Official Spotium v4 release readiness remains **BLOCKED**. Details: `outputs/phase20-implementation-report.md`, `outputs/phase20-update-channel-validation.md`, `outputs/phase20-build-and-ipa-report.md`, `outputs/phase20-remaining-blockers.md`.


## Build 158 repository cleanup (2026-12-26)

- **No feature-verification change:** foundation gate still BLOCKED at **32/77** complete and **45 unmet**; **0** features verified in Spotify 9.2.4 or on a device. No release was published.
- **Metadata and identity:** `version.txt`, `SG_VERSION`, `SGAssemblyVersion`-derived About identity and `.release-please-manifest.json` are `4.0.0`; legacy persisted preference/App Group identifiers, production PwEevee feed URLs and signing help links stay unchanged as compatibility safeguards. Local dev.3 artifacts exist only on the maintainer's machine and are unpublished/unverified.
- **Bug reporting and CI:** GitHub Issues is enabled with structured bug-report/feature-request forms, a canonical 33-label manifest and email fallback; source changes add accessibility labels, atomic karaoke source state, batched privacy counters, private App Group path logging and honest ad-block wording. The obsolete Chroma kit/patcher workflow was replaced by read-only validation and manual fail-closed build workflows.
- **Checks:** host/static checks and staging builds are recorded in the local Build 158 cleanup record (kept outside Git); all evidence is host/static/simulator or staging only, never Spotify runtime or physical-device verification.

## Phase 21 licensing, dependent settings and lyrics hardening (2026-12-24)

- **Source foundation:** unchanged and BLOCKED at **32/77** required Chroma 1.2 features complete and **45 unmet**; no 77-ID status changed. Four separately tracked roadmap targets were implemented locally with host, static and simulator checks: a Licenses page with exact third-party texts, dependent settings rows that stay visible and disabled under an off switch, defensive lyric timing/page splitting, and per-song reverb-room memory.
- **Tests:** `harness/phase21/test.sh` exit 0 — static 181/181 plus host and simulator UI, licences byte/SHA-256, lyrics and regression checks; full regression 8,858 checks, 0 failures. All evidence is host/static/simulator only; **no Spotify 9.2.4 runtime or physical-device verification**.
- **Release:** no stable release; the published preview is unchanged (`v3.6.2-dev.1-preview`, 0 assets). Official v4 release readiness remains **BLOCKED**. See `outputs/phase21-implementation-report.md`, `outputs/phase21-test-results.md`, `outputs/phase21-remaining-blockers.md` and `outputs/phase21-independent-audit.md`.

## Phase 22 documentation-only repository redesign (2026-12-24)

- **No app, build, signing, feature-status or verification change.** README, changelog, human and detailed docs, agent guides, simulator media and validators were reorganised for visitors, developers and AI agents. Current status facts are loaded from [status-facts.json](status-facts.json).
- **Release identity correction:** the upcoming release is **Spotium v4** (planned version `4.0.0`), not PwEevee `3.6.2`. Spotium v4 prerelease is not published yet; target 24 December 2026 only if repository, build and release checks are ready, stabilization target before 31 December 2026 only if testing/verification support it. Dates are targets, not guarantees. Internal `version.txt`, package/update metadata, legacy feeds and build configuration were not changed; the scheme and migration work are in [versioning](../development/versioning.md).
- **Current state is unchanged:** no stable release; foundation gate BLOCKED at **32/77** complete and **45 unmet**; one earlier unstable test prerelease (`v3.6.2-dev.1-preview`, not Spotium v4) with 0 assets; **0** features verified in Spotify 9.2.4 or on a device. New simulator captures are harness renders, not Spotify or device evidence.
- **Final Phase 22 repository transformation pass (24 December 2026):** README now follows the 16-section human-first order with all 15 ShieldCN repository badges plus the Agent-friendly badge (32 light/dark SVG endpoints verified live) and a categorized simulator gallery. The changelog adds Security and separate planned work; agent docs and validators were updated; docs validator now checks links/fences under `outputs/` and `.github/` too. Final reports are in `outputs/phase22-repository-transformation/` (`README-REDESIGN.md`, `DOCUMENTATION-INVENTORY.md`, `DOCUMENTATION-MIGRATION.md`, `AGENT-DOCUMENTATION.md`, `BADGE-VALIDATION.md`, `SCREENSHOT-GALLERY-AUDIT.md`, `CHANGELOG-AUDIT.md`, `LINK-VALIDATION.md`, `REPOSITORY-STATUS.md`, `FINAL-REVIEW.md`). This was still documentation/presentation only: no app, build, gate, version, feed, release or IPA change.
- **Earlier Phase 22 reports:** `outputs/phase22-repository-redesign.md`, `outputs/phase22-documentation-validation.md` and `outputs/phase22-version-identity-audit.md` (historical snapshots with banners); the predecessor-line historical snapshots below retain their recorded `3.6.2` artifacts.
