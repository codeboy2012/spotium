# Phase 16 remaining blockers

Date: 23 December 2026. Phase 16 implements a native Workshop foundation and real application
surfaces, but the project is still **not** release-ready. The source-foundation gate is preserved
and fails closed.

## 1. Source-foundation gate (BLOCKED, exit 3)

Command: `python3 scripts/verify-source-foundation.py --json`

Result: overall **BLOCKED**, exit **3** — PASS 9, BLOCKED 2, FAIL 0.

- `features.chroma_1_2`: 10/77 Chroma 1.2 feature records have complete source-level status in the
  frozen disposition (`implemented_unverified_in_spotium`); 67 remain:
  - `blocked_authorization=10`
  - `blocked_missing_source=10`
  - `implemented_in_vitrine_reusable=1`
  - `implemented_incomplete_in_spotium=36`
  - `missing_reconstructable=5`
  - `unknown=5`

  The verifier reads the frozen `phase7_status` in `outputs/phase8-chroma-disposition.json`;
  Phase 16 did not rewrite it or weaken the gate. The 10 passing records are unchanged from
  Phase 15B: CH-AC-02, CH-AC-03, CH-AC-05, CH-DA-04, CH-DA-07, CH-EI-09, CH-LS-01, CH-MI-02,
  CH-MP-05, CH-MP-14.
- `candidate.ipa`: no candidate IPA was supplied. The gate requires an arm64 output IPA with Pixie
  1.5 and the source-foundation evidence; the tweak `.deb` built in this phase is not a candidate
  IPA and is not presented as source.

## 2. IPA gates (FAIL)

The tweak package builds: `env -u MAKELEVEL THEOS=/Users/codeboy2012/theos gmake -C tweak clean
package` exits 0 and produces `./packages/com.spotipw_3.6.2_iphoneos-arm.deb`. That is a deb build
result, not an IPA gate pass.

The existing old artifact `outputs/Spotium-v4-test.ipa` is still rejected:

- `python3 scripts/verify-ipa.py outputs/Spotium-v4-test.ipa --json` → exit **1**, FAIL
  (`plist.overlay` MusicHapticsSupported missing; Pixie engine, injection and notices missing).
- `python3 scripts/verify-foundation.py outputs/Spotium-v4-test.ipa --mode v4 --json` → exit **4**,
  FAIL (already-built Spotium output, not a Chroma foundation).

No new IPA was built or labelled as a release candidate. No threshold, status or verifier was
changed to raise the foundation count.

## 3. Runtime and device evidence

- **Spotify 9.2.4 runtime:** not tested. No full Spotify runtime is available in this environment.
  Workshop pages, shader-player hooks, artwork/playback/audio/lyrics inputs, tab-bar refresh,
  lock-screen settings hooks and audio preset loading have not been observed inside Spotify.
- **Physical device:** not tested. No device evidence exists for the shader render loop, Metal
  rendering, lock-screen lyrics, tab-bar refresh, audio engine or workshop UI.
- **Simulator evidence is harness evidence:** `harness/phase14/test_sim.py` and
  `harness/shader` run standalone harness apps with stubs for Spotify, audio and player context.
  They prove the real Spotium view-controller/renderer code paths execute in the iOS simulator,
  not that the features work in Spotify or on a device.
- **Audio preset adapter:** host tests use audio stubs (`harness/phase16/audio_stubs.m`); the real
  audio-effects engine and user preset files were not loaded in the simulator harness. The adapter
  calls the existing loader functions, but end-to-end engine behaviour is unverified.
- **Shader real inputs:** the existing hooks in `PlayerField.x`, `MusicHaptics.x` and the lyrics
  pipeline are source-verified only. No runtime test proves Spotify supplies artwork, playback,
  audio samples or lyrics to the shader view in the current build.
- **Shader timer:** retained the existing `NSTimer`; no on-device frame pacing or thermal
  measurement was made, so no performance claim is made for the unchanged-frame skip.

## 4. Workshop service and compatibility limits

- **No online Workshop:** Chroma Workshop category URLs redirect to sign-in; no entries, bundles,
  accounts or APIs were retrieved. No authentication bypass, private endpoint or gated content was
  used. Spotium does not contact an online Workshop service.
- **No Chroma format compatibility claim:** the public client-side contracts and inferred schemas
  in `workshop/` are limited evidence, and several schemas are explicitly inferred. Spotium's
  `spotium.workshop` v1 format is independent; it does not parse Chroma WGSL, CSS, HTML or bundle
  formats, and it does not read the research archive at runtime.
- **No copied assets:** no Chroma code, CSS, media, fonts or Workshop binaries were copied. Built-in
  Workshop entries are original Spotium entries. Unknown local attribution remains `unknown`.
- **Lock screen:** third-party tweaks cannot replace the system lock screen or run arbitrary
  CSS/HTML there with the available public/legitimate interfaces. Phase 16 maps only existing
  lock-screen lyric options (`showLyrics`, `splitLines`, `lineGapSeconds`); CSS/HTML styles are not
  implemented and are rejected in local payloads. Turning lock-screen lyrics on still requires a
  Spotify restart.
- **Unsupported content:** unknown manifest keys, unknown versions, unsafe ids/paths, symlinks
  (including any symlinked asset path component), oversized/missing/hash-mismatched assets,
  duplicate conflicts, unknown types and failed compatibility checks are rejected or listed as load
  issues rather than partially applied.
- **Synchronous local scan:** `SGWorkshopCatalog reload` scans and hashes local assets
  synchronously on the caller thread. The limits keep this bounded (64 KB manifests, 512 scanned
  files, 16 MB/8 assets per item), but large local assets can delay the UI; moving asset validation
  off the main thread/caching it is future work (audit Low L5).

## 5. Deferred features (with reasons)

| Item | Why deferred |
| --- | --- |
| Chroma Hub / Workshop browsing, accounts, downloads | Requires authorization, service contracts and verified bundle formats; none available. |
| Chroma WGSL / web preview / lock-screen CSS/HTML execution | Spotium's renderer is clean-room Metal; CSS/HTML on the system lock screen is not available to a third-party tweak. |
| Tab-bar shaders / HDR / Visualizer | No legitimate interfaces or source evidence; not invented in Phase 16. |
| Audio preset import of Chroma formats | No verified format or engine contract; existing built-in/user audio presets are mapped instead. |
| Preset sharing/import from remote | Only local files and explicit envelope export are supported; no network or share backend. |
| Settings for options without hooks (for example tab-bar fade, artist under title) | Those existing Spotium keys are not implemented/hooked; exposing them would be nonfunctional UI. |
| Real Spotify lock-screen/now-playing artwork APIs | Not invented; renderer remains independently usable and the boundary is documented. |

## 6. Independent audit

One independent audit was run (no Critical findings; SPEC 6/10, DESIGN 6/10, CORRECTNESS 5/10,
QUALITY 6/10). All High/Medium findings and the concrete Low findings were fixed and affected tests
rerun: local shader provenance/reload dedupe, artwork-change cache invalidation, intermediate
symlink rejection, live shader switch restart marker, live lock-screen style refresh, catalog-scoped
preset shader validation, localized OK action, ISO-8601 `createdAt` validation, README qualification
and timer rationale wording. The single Low finding left as a documented limit is synchronous local
scan/hashing on reload; maintainability quality notes (category-switch duplication, duplicated audio
preset validation, double JSON parse, no UI surface for envelope export) were not changed. Full
record: `outputs/phase16-implementation-report.md` and `outputs/phase16-test-results.md`.

## 7. What must happen before release

1. Resolve or reclassify the 67 frozen source-foundation records with real source evidence (not
   status rewrites), and supply a source-built arm64 candidate IPA meeting the Pixie/source gate.
2. Re-run the IPA and source-foundation verifiers with no threshold changes.
3. Test the Workshop pages, shader renderer inputs, tab-bar/lyrics refresh, lock-screen hook and
   audio preset loader inside Spotify 9.2.4 and on physical devices; record evidence separately
   from simulator/host results.
4. Obtain actual authorization and format evidence before any Chroma/online Workshop integration
   is attempted; keep the current native format labelled Spotium-native.
