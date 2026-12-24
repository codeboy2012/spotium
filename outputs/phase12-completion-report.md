# Spotium v4 — Phase 12 completion report: Chroma foundation reconstruction and canonical build readiness

Date: 22 December 2026. Working tree only. No commit, push, tag, release, publish, signing, install or
device operation was performed. Paths are relative to the repository root unless stated otherwise.
Host commands ran on macOS (Darwin 25.6.0, x86_64). No reference IPA, source archive, signing
material or ignored build output was modified.

## 1. Executive summary

- **Verdict: Spotium cannot build a complete source-maintained Chroma-compatible 9.2.4 foundation
  from the materials available today.** The public/workspace source is the 0.22.0-era `spoti.pw`
  base, not Chroma 1.2.0/1.3.0. Chroma 1.2.0 and 1.3.0 exist only as compiled IPAs; the 1.2.0 kit
  has no source files. No private Chroma 1.2/1.3 source, decoder or redistribution permission is
  present, and no git ref or tag contains Chroma 1.2/1.3 source.
- **The v4 foundation gate is retained unchanged.** `scripts/pipeline.sh` still requires
  `scripts/verify-foundation.py --mode v4`; no input currently passes. Clean 9.2.4 exits 3,
  compiled-only Chroma 1.2.0/1.3.0 exit 5, and `outputs/Spotium-v4-test.ipa` exits 4. The gate was
  not changed to make the pipeline pass.
- **An explicit opt-in source-foundation contract is now testable.**
  `scripts/verify-source-foundation.py` checks provenance inputs, required source/Pixie
  components, the Spotify 9.2.4/build 920402656 target profile, complete feature status for the 77
  Chroma 1.2 features, and an optional candidate IPA through `scripts/verify-ipa.py --require-pixie`.
  It is **not wired into `scripts/pipeline.sh`**. On the real repository it exits 3 (BLOCKED): 9
  checks pass, `features.chroma_1_2` is blocked at 10/77 complete (`implemented_unverified_in_spotium`)
  and `candidate.ipa` is blocked because no source-built candidate exists.
- **Verifier defects were fixed without weakening checks.** `verify-ipa.py` no longer reports
  vacuous `PASS` for main load commands or Pixie injection when the main executable is missing; it
  rejects a wrong Spotify 9.2.4 build number; `verify-preflight.py` turns encrypted/corrupt main
  binaries and missing provenance inputs into structured FAIL results instead of tracebacks;
  `verify-foundation.py` classifies unreadable archive members as `not-readable` (exit 2) instead of
  raising. `verify-preflight.py` now checks GPL/Pixie/notice provenance (27 PASS on clean 9.2.4).
- **No feature status changed and no canonical IPA exists.** The disposition remains 10 complete
  (unverified), 36 incomplete, 10 missing source, 10 authorization-blocked, 5 missing
  reconstructable, 5 unknown and 1 Vitrine-reusable out of 77 Chroma 1.2 features. Host fixtures
  prove the contract accepts a complete synthetic source fixture and rejects wrong versions,
  missing components, missing Pixie, bad load commands, invalid archives and failed builds that
  would overwrite an existing artifact.

## 2. Complete source and artifact inventory

All artifacts below were inspected read-only. Hashes are SHA-256; `…` abbreviates an already
recorded full hash. Binaries are not proof of source availability or redistribution rights.

| Component | Form / location | Version and target | Size / hash | Dependencies | Spotium equivalent | Completeness / rebuild / provenance / missing inputs |
|---|---|---|---|---|---|---|
| Chroma 1.2.0 IPA | Compiled IPA `out/chroma-1.2.0.ipa` | 1.2.0; Spotify 9.2.4 (920402656) | 168,720,658 B; `7648319ad2c2f260bc945c1782e7149d6675e5e86fa02aa076e35151902ff9f3` | Spotify 9.2.4 host | Partial reimplementation in Spotium tweak/extensions | 1,017 files: 215 added (206 `SGAppIcon*`, 4 dylibs, 5 Live Activity appex files), 5 changed, 46 removed vs clean 9.2.4. Compiled-only; **not independently rebuildable**; no source or distribution licence. Missing: authorized source and rights. |
| Chroma 1.2.0 kit | Compiled ZIP `out/spoti.pw-1.2.0-kit.zip` | 1.2.0; Spotify 9.2.4 | 118,084,424 B; `b40cc2d6f1c08e2e8e74e65c714f29960c9fe5630f890c47ba4cb477d28932fe` | Spotify 9.2.4 host | No Spotium consumer | 54 files: compiled main/helper dylibs, Live Activity, `kit.json`, 42 icons; **0 source files**. Main dylib matches C12. Prior manifest check: 11/11 non-icon hashes matched, 0/42 declared icon hashes matched (protected blobs). No patcher/decoder/licence. |
| Chroma 1.3.0 IPA | Compiled IPA `out/chroma-1.3.0.ipa` | 1.3.0; Spotify 9.2.8 (920802985) | 174,006,779 B; `23b7fa30cbe5bcec8f48e358db4e099f0604d0d04309cf384bb4cb1bbea2ed29` | Spotify 9.2.8 host | Not a 9.2.4 target | 1,033 files, 1,070 named classes; 225 added, 5 changed, 48 removed vs clean 9.2.8; 7 appex (adds Links). Compiled-only; wrong target and no source. |
| Chroma reference main/helper dylibs | Inside C12/C13/kit | C12 9.2.4; C13 9.2.8 | C12 main 15,251,296 B `73dfc87e…b1974d9c`; C13 main 19,059,088 B `597068a7…e6d63198`; AutoMix 116,576 B `b49bcab6…`; AutoMix26 84,560 B `46fc3b59…`; AppGroups 68,976 B `b6ae7437…` | Spotify/SonicKit/host symbols | `spotifyglass.dylib`, `SpotifyGlassAppGroups.dylib` (Spotium has no AutoMix) | Compiled only; AutoMix weak-links private SonicKit; helpers byte-identical across C12/C13/kit. Not source, not reusable/redistributable. |
| Chroma evidence library | `~/Desktop/Chroma ODS/` (read-only), `outputs/chroma-*` | 1.2.0 device screenshots, 31 official clips, 13 stills | 307 screenshots, 31 clips, 403 records (Phase 8) | — | Visual/functional comparison inputs | Evidence only; not source or runtime proof of Spotium. Unchanged. |
| Public `spoti.pw` source | Workspace snapshot/HEAD source tree (`skopevoj/spoti.pw`, upstream remote) | 0.22.0-era; `version.txt` 0.22.0; README calls it Chroma 1.2 | HEAD `031be5df…`; 278 tracked `tweak/Sources` files; current worktree has 375 source-extension files (2,855,779 B) | Theos, audio lib, host frameworks | Spotium descends from this base; 142 named classes in preserved Spotium test IPA vs 906 in C12 | PolyForm Strict 1.0.0 from 0.50 onward (public code remains 0.22-era). Not Chroma 1.2/1.3 implementation. Zero `SGHubPageController`/`SGRShaderStore`/`SGRThemeSession` markers in refs/tags; tags `v1.2.0`, `v0.50.0` point to `425d68b` (0.22.0). Missing source for 1.2/1.3 delta and permission. |
| Spotium tweak source | `tweak/Sources/` | Spotium 3.6.2 (version.txt); Spotify 9.2.4 | 375 source files, 2,855,779 B | Theos, iPhoneOS 26+ SDK, `libsgaudio.a`, frameworks | The current Spotium implementation | Builds as tweak package (`gmake clean package`). Feature coverage 10/77 Chroma 1.2 complete-unverified; many partial. Owner/third-party mix with headers and notices; Chroma-derived provenance/open Pixie delta unresolved. |
| Spotium extension source | `extension/{AppGroups,LiveActivity,OpenSpotify}` (5 files) | iOS 16/17 targets | 25,238 B source-extension total | Xcode Swift/clang, App Intents, Safari web extension | App Groups shim, Live Activity, Open in Spotify | Buildable in principle via scripts; not rebuilt in Phase 12. Links extension is Spotium's own, not Chroma 1.3's compiled Links appex. GPL-3.0/third-party notices preserved. |
| PwEevee source/history | Local snapshot `~/Documents/PwEevee-main`; remote `pweevee/main` | 3.6.2 lineage; Spotify 9.2.4 | 530 `tweak/Sources` files, 75 extension files; remote tip `84116d8…` | Same Theos/host stack | Spotium is authorized successor; 10 adapted files documented | GPL-3.0. Local snapshot README predates the authorized-successor declaration; remote README has it. Contains Sing/Karaoke/DSP/Canvas/Look pieces, no Chroma Hub/ShaderStore/LockStyle/Recap/Theme/Recognition source. **Not imported in Phase 12**; per-file eligibility must be established before reuse. |
| Taurus source/artifacts | `~/Documents/taurus-main` snapshot; reference IPAs | Taurus 0.60.5 | 499 `tweak/Sources` files, 68 extension files | Same stack | None imported | LICENSE first line: `Required Notice: Copyright Vojtěch Škopek…`; README claims GPL-3.0 and a built-in-Premium fork — unresolved contradiction. **Not imported**; identical PwEevee/Taurus files are not proof of common ownership. |
| Vitrine / Pixie vendor source | `vendor/vitrine-pixie/` and `vendor/vitrine-pixie/NativeDownloads/` | Pixie 1.5; Snapshots `SOURCE.md` says v1.4 delta | 364 files, 3,086,589 B (330 sources per earlier audit); `LICENSE` `3972dc97…` | Theos/clang, vendored deps, host build tools | Pixie 1.5 engine + host bridges in Spotium | GPL-3.0; 204 source-extension files under `NativeDownloads/src` (1,549,995 B). Rebuildable by upstream builder for 9.2.4 (temporary build verified in Phases 9–10); **provenance gap:** `patches/vitrine-pixie.patch` and `source-manifest.json` absent, upstream repo commit `25deb9a6…` not cloned locally. |
| Pixie host integration | `tweak/Sources/Shared/Pixie/` (12 files: `PixieCore.{h,m}`, `PixieDownloads.{h,m}`, `PixieNetwork.{h,m}`, `PixieSettings.m`, `PlayerDownload.x`, `PixieArtistMenu.x`, `OfflineLyrics.x`, `OfflineLyricsStore.swift`, `OfflineLyricsDatabase.swift`) | Pixie 1.5; Spotify 9.2.4 profile `d7a6a3ae1b3a3f7c9f9029d39340d28e` | Included in tweak source | Pixie engine, Spotify host classes, SQLite | Spotium's required default-on integration | Source-present and compiled in tweak package; engine rebuild/verify path exists; GPL-3.0 notices present. Cannot be disabled in production; fixture rejects missing engine/host files and no-Pixie candidates. |
| Supporting compiled libraries | `vendor/audio/build/ios/libsgaudio.a`; `vendor/cloudflare-tunnel/build/ios/libspotium_cloudflare_tunnel.a` | Spotium 3.6.2 | 387,288 B `0035bad8c810e8fe3cfa5e300a15f728dc757122fa96c70206e6ef7f8328e166`; 17,894,152 B `7c308c46a2f59f4ef217d25ac6052b103fd0c31288fc0d4f51df0bc94e8d4d49` | libbs2b, WDL/EEL2, Rust tunnel | Linked into tweak | Static libs are build outputs from source/vendored trees (libbs2b MIT, WDL zlib, tunnel MIT/Apache-2.0); arm64 member checks pass. Rust toolchain absent for rebuilding tunnel here; no new distribution claim. |
| Built helpers/extensions (preserved) | `out/SpotifyGlassAppGroups.dylib`; `out/extension/*` | Spotium 3.6.2 | AppGroups 85,680 B `340e7c1169c1c9868f55de5a0fa1daa7bbb6c77f396fc62393d67eed263ee85e` | Host extensions | App Groups/Live Activity/Links outputs | Existing ignored build outputs preserved; not rebuilt or newly distributed. |
| Preserved test IPA | `outputs/Spotium-v4-test.ipa` | Spotify 9.2.4; predates Pixie 1.5/Phase 7 plist | 155,270,196 B; `9a613853649ecd685626bb0ed3ac96bc3f08102559c6a95d4e4f8878fe863c00` | — | Earlier non-canonical output | Rejected by v4 gate (exit 4); fails `verify-ipa.py` with 25 PASS/4 FAIL (`plist.overlay`, `pixie.engine`, `pixie.injection`, `pixie.notices`). Not canonical, not modified. |
| Clean Spotify bases | `~/Downloads/SpotifyIPAs/com.spotify.client_v9.2.4_und3fined.ipa` (9.2.4) | 9.2.4 (920402656) | 165,540,314 B; `0cbca7e6761c71cb98ce87fd0d0f427d043a2c462842f7c581358ed587cf9793` | User-supplied base | Build input only | Faithful clean reference; refused by v4 gate (exit 3). Not redistributed. |
| Tweak package build output | `tweak/packages/com.spotipw_3.6.2_iphoneos-arm.deb`; packaged dylib `tweak/.theos/obj/spotifyglass.dylib` | Spotium 3.6.2 | 2,673,778 B `73ec9543…`; dylib 8,776,384 B `77a0dd0e…` | Theos build | Current tweak package | Preserved Phase 10 artifact; source compiles, but package not rebuilt in Phase 12 (source unchanged). No device verification. |
| Build/verification infrastructure | `scripts/` (pipeline, foundation/verifier scripts, build helpers), `harness/`, `plist/`, `icons/`, `assets/`, `outputs/phase8-chroma-disposition.json` | Phase 12 | Disposition 374,682 B `309a7727…`; `NOTICE.md` 8,480 B `c76663ae…`; `LICENSE` 35,149 B `3972dc97…`; `version.txt` 6 B `bb8408e7…` | Python 3.9, bash, Theos/Xcode | Foundation verification and build orchestration | Pipeline gate works; new opt-in source contract and Phase 12 fixtures work. Canonical IPA blocked upstream of build; provenance checks added to preflight. |

## 3. Chroma-to-Spotium architecture comparison

Chroma's compiled architecture is the same layer layout as Spotium (`Core` → `Settings` → `Shared`
→ `Native`/`Redesigned` → `App` plus `extension`, `plist`, `scripts`, `tweak/Makefile`), but the
implementation inside it is not available. The public tree supplies only the 0.22.0-era base
(Theos tweak `spotifyglass`, plus AppGroups and LiveActivity extensions). Chroma 1.2.0 adds four
compiled dylibs, a Live Activity appex, 206 icon assets and a modified host plist/main binary;
Chroma 1.3.0 adds a Links appex and targets 9.2.8.

| Layer / concern | Chroma 1.2.0 evidence | Spotium equivalent | Gap / relationship |
|---|---|---|---|
| Spotify host + compatibility | Modified `Spotify` main binary (load commands/signature), modified Info.plist/Assets.car/WidgetExtension/App Intents metadata | Untouched user-supplied clean 9.2.4 host; plist overlay; runtime class/selector guards | Spotium must stay a tweak injected into clean host; cannot depend on compiled Chroma host modifications. |
| Core tweak (`spotifyglass.dylib`) | 15.25 MB compiled dylib, 906 named classes; 0 source in refs | 375 source files, 142 named classes in old test IPA; builds `spotifyglass.dylib` | Same namespace/layer rule; Spotium is a partial independent implementation, not source parity. |
| Chroma-compatible features | Compiled into main dylib/helpers; behavioral evidence from 307 screenshots/31 clips and feature disposition | Many partial reimplementations; 10/77 complete-unverified | 67/77 Chroma 1.2 features lack complete source implementation; 10 authorization-blocked and 10 missing-source features have no legitimate public source. |
| App Groups shim | Compiled `SpotifyGlassAppGroups.dylib` (68,976 B) | `extension/AppGroups/AppGroups.m` builds `out/SpotifyGlassAppGroups.dylib`; widget load patched by `scripts/insert-dylib.py` | Spotium has independent source; hashes differ; no binary reuse. |
| AutoMix helpers | Compiled `SpotifyGlassAutoMix.dylib` / `AutoMix26.dylib`, weak-link private SonicKit | None | Missing source/private framework compatibility; not reconstructed speculatively. |
| Extensions / Live Activity | Compiled `SpotifyGlassLiveActivity.appex` (C12); adds `SpotifyGlassLinks.appex` in C13 | `extension/LiveActivity` (Swift) and `extension/OpenSpotify` (Safari); both sources present | Buildable independently; not verified on device; C13 Links not same as Spotium Safari extension. |
| Pixie Download Manager | Not part of Chroma 1.2 (separate required Spotium v4 component) | `vendor/vitrine-pixie` engine + `Shared/Pixie/*` host bridges; default-on | Available and build/verify-tested historically; provenance delta still unresolved. |
| Supporting libs | Compiled into Chroma dylib; strings reference libbs2b/WDL/etc. | `vendor/audio` (libbs2b/WDL/EEL2) and `vendor/cloudflare-tunnel` static libs | Sources/vendored licences exist; compiled libs preserved; no binary reuse from Chroma. |
| Icons/resources/configuration | 206 `SGAppIcon*` assets, 41 alternate icons, modified stock assets | Spotium `icons/` (82 PNGs, 73 added), `assets/branding`, plist overlay | Spotium has its own approved artwork; Chroma icons cannot be reused. |
| Build/packaging/verification | Chroma kit + external patcher (`chroma.pw/patcher.mjs` in CI) | `scripts/pipeline.sh`, `verify-foundation.py`, `verify-preflight.py`, `verify-ipa.py`, check-publishable, Phase 12 contract | Spotium pipeline is source-first and fail-closed, but still requires the old v4 Chroma gate. |

Dependencies of Chroma features are recorded per feature in `outputs/phase8-chroma-disposition.json`
and `docs/research/feature-matrix.md` (purpose, source paths, evidence, tests, remaining work).
Chroma source analysis (`outputs/chroma-source-analysis.md`) identifies public base implementations
for lyrics providers, DSP/audio, speed/pitch, haptics, tab bar, Redesigned pages, appearance and
settings, but shows private/compiled-only code for Hub/Workshop, shaders/themes, Plus/account,
recognition, ambient/Recaps, Sing/stems/Stage/AutoMix, Local Files, stats and app language.

## 4. Feature reconstruction assessment

The authoritative scope is 85 feature IDs in `outputs/phase8-chroma-disposition.json`. **77** are
marked `phase7_origin.exists_in_chroma_1_2 = true` and must be satisfied by a 9.2.4-compatible
foundation; **8** are 1.3-only (`CH-AC-01`, `CH-AC-11`, `CH-DA-05`, `CH-LS-09` authorization-blocked;
`CH-DA-01`, `CH-LS-10`, `CH-MI-14` incompatible with the current target; `CH-EI-01` incomplete).
No status was changed in Phase 12 because no device or new implementation evidence was added.

| Chroma 1.2 status | Count | Feature IDs | Reconstruction assessment / needed inputs / tests |
|---|---:|---|---|
| `implemented_unverified_in_spotium` | 10 | `CH-AC-02`, `CH-AC-03`, `CH-AC-05`, `CH-DA-04`, `CH-DA-07`, `CH-EI-09`, `CH-LS-01`, `CH-MI-02`, `CH-MP-05`, `CH-MP-14` | Source-level Spotium equivalents complete by host/static/build evidence only; require device tests defined in the disposition/matrix. Treated as source-complete for the opt-in contract. |
| `implemented_incomplete_in_spotium` | 36 | `CH-AC-04`, `CH-AC-06`, `CH-AC-07`, `CH-AC-13`, `CH-AC-17`, `CH-AS-05`, `CH-EI-02`, `CH-EI-03`, `CH-EI-04`, `CH-EI-07`, `CH-EI-10`, `CH-EI-11`, `CH-LS-02`, `CH-LS-03`, `CH-LS-04`, `CH-LS-06`, `CH-LS-07`, `CH-LS-08`, `CH-MI-01`, `CH-MI-03`, `CH-MI-06`, `CH-MI-07`, `CH-MI-08`, `CH-MI-09`, `CH-MI-10`, `CH-MI-11`, `CH-MI-12`, `CH-MI-13`, `CH-MI-15`, `CH-MI-20`, `CH-MP-01`, `CH-MP-03`, `CH-MP-04`, `CH-MP-06`, `CH-MP-12`, `CH-MP-13` | Existing Spotium code covers part of each requirement (for example redesign pages, icons, lyrics, audio/player, Live Activity); each needs gap closure, Spotify 9.2.4 API evidence and tests. |
| `blocked_missing_source` | 10 | `CH-AC-08`, `CH-AC-14`, `CH-AC-15`, `CH-AC-16`, `CH-DA-02`, `CH-MP-02`, `CH-MP-08`, `CH-MP-09`, `CH-MP-10`, `CH-MP-11` | No source or complete behavioral spec; shader stores/visualizer, ambient/stats source, stems/voice/AutoMix models and related hooks. Requires authorized source or clean-room evidence; not reconstructable from compiled binaries alone. |
| `blocked_authorization` | 10 | `CH-AC-09`, `CH-AC-10`, `CH-AC-12`, `CH-AS-01`, `CH-AS-02`, `CH-AS-03`, `CH-AS-04`, `CH-DA-03`, `CH-EI-08`, `CH-MI-04` | Chroma Plus/account/cloud features and shared artwork; require permission/service/model terms and no entitlement bypass. No reconstruction justified. |
| `missing_reconstructable` | 5 | `CH-DA-06`, `CH-EI-05`, `CH-MI-16`, `CH-MI-19`, `CH-MI-21` | Functional requirements exist but no implementation; can be scoped as clean-room work with Spotify API tests/device tests. |
| `unknown` | 5 | `CH-EI-06`, `CH-LS-05`, `CH-MI-17`, `CH-MI-18`, `CH-MP-07` | Evidence insufficient to define behavior or scope; needs research before code. |
| `implemented_in_vitrine_reusable` | 1 | `CH-MI-05` | Vitrine module reusable under GPL-3.0 but not yet ported/complete for Chroma 1.2 parity. |
| **Total Chroma 1.2** | **77** | **10 + 36 + 10 + 10 + 5 + 5 + 1 = 77** | Contract requires every one of the 77 to reach `implemented_unverified_in_spotium` before a source gate could be proposed. |


Per-feature details (what each feature does, components, Spotify classes/methods/resources, Spotium
status, reconstruction feasibility, missing research and test approach) remain in
`outputs/phase8-chroma-disposition.json` and the generated `docs/research/feature-matrix.md`;
Phase 12 did not invent undocumented behavior or promote speculative work. Concrete test strategy
for each category: host/static fixtures for parsers/stores/wiring, build/tweak package for compile
proof, unified IPA verifier on synthetic fixtures for packaging invariants, and only the recorded
device checklist can establish Spotify 9.2.4 runtime behavior. Current complete features remain
unverified on device.

## 5. Proposed foundation architecture and gate decision

### 5.1 Target architecture

A legitimate Spotium v4 foundation should be **source-maintained** and own every shipped
component except the user-supplied Spotify host. The existing v4 gate is retained because this
architecture is not complete enough to replace it yet.

| Component | Ownership / licensing | Build inputs | Target / deps / hooks | Packaging and verification |
|---|---|---|---|---|
| Spotify host + compatibility layer | User-supplied clean Spotify IPA (Spotify rights); Spotium compatibility code GPL-3.0 | Decrypted arm64 Spotify 9.2.4 (920402656); `patterns-9.2.4.json`; `SGSpotifySupport.h` | Spotify 9.2.4 classes/selectors via guarded runtime lookup; no invented symbols; no 9.2.8 fallback | Preflight version/build/arch/target-profile checks; `verify-foundation.py` stays v4 until replacement contract met. |
| Spotium core tweak (`spotifyglass.dylib`) | Spotium GPL-3.0 plus documented third-party/PwEevee provenance | `tweak/Sources/**`, `tweak/Makefile`, `libsgaudio.a`, frameworks | arm64, iPhoneOS 26+ SDK; Spotify hooks and Core/Settings/Shared/Native/Redesigned/App layers | `gmake clean package`; Phase 10 verifier checks dylib ID/load; device tests required for runtime. |
| Chroma-compatible functionality | Spotium-authored clean-room code plus authorized reuse only; Chroma binaries/source not licensed | Source files mapped from disposition requirements and behavioral evidence | 77 Chroma 1.2 features for 9.2.4; 8 Chroma 1.3-only excluded | Feature status contract requires 77/77 `implemented_unverified_in_spotium` minimum; host/static/fixture tests per feature; device checklist unexecuted. |
| Pixie Download Manager 1.5 | GPL-3.0 (`vendor/vitrine-pixie`, adapted host files); third-party notices preserved | `vendor/vitrine-pixie/NativeDownloads/{src,targets,tools}`, `Shared/Pixie/*`, profile `patterns-9.2.4.json` | arm64 engine `SpotifyAudioProbe.dylib`; host hooks and SQLite/offline lyrics | Default-on and required; `select_target.py`, upstream builder, `verify-pixie.py`, `verify-ipa.py --require-pixie`; notices embedded. |
| Supporting libraries | MIT/zlib/MIT-Apache third-party sources; wrapper MIT | `vendor/audio` (libbs2b, WDL/EEL2), `vendor/cloudflare-tunnel` (Rust) | arm64 static libs linked into tweak | Source build where toolchains exist; preflight checks arm64 archives and prerequisites; preserve third-party notices. |
| Extensions / Live Activity | Spotium GPL-3.0 plus Apple framework terms | `extension/AppGroups`, `extension/LiveActivity`, `extension/OpenSpotify` | iOS 16/17 extension targets; App Intents, Safari web extension, App Groups entitlement | `scripts/build-extension.sh`, `build-safari-extension.sh`, `merge-appintents.py`, `insert-dylib.py`; `verify-ipa.py` structural checks. |
| Resources / icons / configuration | Spotium-owned approved artwork; third-party fonts/notices preserved | `icons/*.png`, `assets/branding`, `plist/liquid-glass.plist`, localization resources | 73 added alternate icons (non-Chroma), overlay plist keys | `scripts/app-icons.py`, pipeline merge; branding audit; `verify-ipa.py` plist/overlay checks. |
| Build/packaging/verification | Spotium GPL-3.0 | Python 3.9, bash, Theos, Xcode iPhoneOS 26+ SDK, `cyan`, `ldid`, `dpkg-deb`, `gmake` | Deterministic stages, atomic staging, fail-closed errors | `pipeline.sh` gate → preflight → build → Pixie → verify-ipa → check-publishable → atomic `mv`; Phase 12 source contract and fixtures for the future gate. |

### 5.2 Gate decision (Phase 12)

- **Keep `scripts/pipeline.sh --foundation v4` and `scripts/verify-foundation.py` unchanged.**
  Evidence does not support replacing the compiled-Chroma gate with a source gate: 67/77 required
  features are not complete, key functionality has no authorized source, no candidate source-built
  IPA exists, and Pixie 1.5/Chroma provenance gaps remain.
- **Do not disguise a source check as a Chroma check.** The proposed readiness contract is an
  independent, explicit, opt-in script: `scripts/verify-source-foundation.py`. It is not called by
  the pipeline and accepts no mode change in `verify-foundation.py` or `pipeline.sh`.
- **What the opt-in contract proves:** for a supplied source tree, it proves provenance inputs are
  the verified GPL-3.0/Pixie texts with preserved successor scope and notices, no PolyForm header
  or Chroma reference binary sits in `tweak/Sources`/`extension`, required tweak/extension/Pixie/
  library/resource/build files exist, the target profile and support header agree on Spotify 9.2.4
  build 920402656, all 77 Chroma 1.2 features have complete source-level status, and (if supplied)
  a candidate IPA passes the full `verify-ipa.py --require-pixie` post-build verifier.
- **What it does not prove:** device/runtime behavior, correct Spotify hook behavior, signing or
  installation, legal clearance, Pixie 1.5 exact delta provenance, or complete source quality. It
  is a readiness checklist, not a guarantee that a future gate should replace v4.
- **Required future evidence before changing the gate:** (1) all 77 Chroma 1.2 features complete
  with tests and honest `implemented_unverified_in_spotium` status; (2) actual reproducible build
  of a candidate IPA from source inputs via an explicit documented build path; (3) provenance
  resolution for Chroma-derived code, PwEevee-adapted files, Pixie delta/AutoFLEX and third-party
  notices; (4) fixtures proving the new contract's acceptance/rejection/atomic-output behavior
  (now present for the opt-in contract); (5) owner-approved documented gate contract with explicit
  limits and no silent fallback. Until then the v4 gate and exit codes remain authoritative.

## 6. Implementation changes

- **New `scripts/verify-source-foundation.py`** (standalone, executable): read-only checker with
  `--source-root`, optional `--ipa`, `--overlay-plist`, `--disposition`, `--json`. Checks:
  `provenance.{root_license,pixie_license,notice,notice_files,no_conflicting_header,no_chroma_binary}`,
  `source.components`, `source.pixie_integration`, `target.spotify_924`, `features.chroma_1_2`,
  `candidate.ipa`. It runs `verify-ipa.py --require-pixie` in a subprocess for a candidate and
  reports BLOCKED (exit 3) when features or candidate are missing. No build, write, network, sign
  or install operation.
- **New `harness/phase12/test_phase12.py` and `harness/phase12/test.sh`**: 12 host/static tests
  with synthetic source/IPA fixtures. The valid fixture copies real licence/notice files and real
  target/support headers, creates all required source paths, synthetically completes all 77
  feature statuses, and builds a synthetic valid IPA; it passes the contract (exit 0). Mutations
  prove rejection of wrong Spotify versions/builds, missing components, missing Pixie source,
  candidate without Pixie, incorrect load commands, garbage/encrypted archives, and failed builds
  preserving a previously valid output. Regression tests cover the no-main verifier, preflight
  provenance checks, real-repository BLOCKED state and retained gate exit codes.
- **Verifier hardening** (no check weakened): see section 7. `verify-preflight.py` gained
  build-time provenance input checks (`provenance.root_license`, `provenance.pixie_license`,
  `provenance.notice`, `provenance.notice_files`), raising clean 9.2.4 preflight from 23 to 27 PASS.
- **Scope discipline:** no tweak/Pixie/Vitrine source edits, no feature-matrix status changes, no
  pipeline wiring changes, no feature-contract change, no new feature implementation without
  established source/requirements. `scripts/pipeline.sh` still has only `--foundation v4` (default)
  and rejects `--foundation source` as an unknown mode (argparse exit 2).
- **Supporting updates:** narrow branding-audit allow rules for `scripts/verify-source-foundation.py`
  and `harness/phase12/` (historical/reference docs and test text only; not shipped); documentation
  updates listed in section 8 and `outputs/test-results.md` §19; no licence/notice file changed.
  Existing ignored build outputs and reference IPAs were preserved untouched.

## 7. Verifier changes and justification

| Script | Audit finding | Change | Justification / regression |
|---|---|---|---|
| `scripts/verify-ipa.py` | Missing/unreadable main executable made `linked()` return PASS for `main.load.spotifyglass`, `main.load.appgroups` and `pixie.injection` because `target_slices` was empty — vacuous PASS violated never-pass-if-unchecked. | `linked()` now returns `None` when no target slices exist; load and Pixie injection checks report `NOT_VERIFIABLE` unless actually inspected. When a main exists, they still require exact `LC_LOAD_DYLIB` entries. | Prevents a build with a missing main from showing green load/Pixie evidence; Phase 10 no-main assertions and Phase 12 tests assert `NOT_VERIFIABLE`. |
| `scripts/verify-ipa.py` | Spotify version checked but `CFBundleVersion` only checked non-empty, so wrong 9.2.4 build could pass. | Added `SUPPORTED_BUILD = "920402656"`; when version is 9.2.4, a different build is FAIL; missing/empty remains FAIL; legacy 9.1.90 remains `NOT_VERIFIABLE` at version check. | Aligns post-build verification with the 9.2.4 target profile used by preflight; Phase 12 rejects alternate build, existing fixtures unaffected. |
| `scripts/verify-preflight.py` | Encrypted/corrupt main binary raised uncaught `RuntimeError` from `archive.read` instead of a structured result; no build-time provenance validation existed. | Wraps main read in `(BadZipFile, RuntimeError, OSError)` and reports `target.architecture` FAIL with the read error; added `check_provenance(report, root)` checking root GPL-3.0 hash, Pixie licence equality, NOTICE successor phrases, and 9 required notice/licence files (including `LICENSE`) in both CLI and testable form. | Structured failure reporting required by Phase 12; provenance checks catch tampered licence/notice inputs before compilation without claiming legal clearance. |
| `scripts/verify-foundation.py` | Encrypted/corrupt `Frameworks/*.dylib` raised uncaught `RuntimeError` from hash/read during `--mode identify`. | Reads/hashes dylibs and Info.plist under `READ_ERRORS`; unreadable members return structured `kind: not-readable` (exit 2); classification and v4 gate rules unchanged. | Invalid archives fail safely with JSON/error text; gate behavior for clean/C12/C13/test IPA unchanged. |
| `scripts/verify-preflight.py` / `verify-ipa.py` | Audit confirmed `LSSupportsOpeningDocumentsInPlace`/`UIFileSharingEnabled` overlay checks and two-App-Group 9.2.4 entitlement rule. | Preserved as-is from Phase 11; did not reintroduce 9.2.8 `localfiles` App Group; `--require-pixie` default and `--no-pixie` diagnostic distinction unchanged. | Protected prior 9.2.4 compatibility fix and mandatory Pixie integration. |
| `scripts/verify-reconstruction.py` | Stale Chroma 1.3.0/Spotify 9.2.8 historical script, exit 5 BLOCKED, not called by pipeline. | Inspected only; left unchanged and documented as historical/unused. | Avoids disguising a 1.3.0 check as a 9.2.4 contract. |
| `scripts/sg_verify_common.py`, `scripts/pipeline.sh`, `scripts/check-publishable.sh` | Reviewed Mach-O/ar/status helpers, gate order, atomic staging/publish, input-hash guard. | No changes needed; pipeline preserves foundation-first gate, staging cleanup, verify-ipa/check-publishable before `mv`, and output/input protection. | Confirmed by Phase 12 tests and existing harnesses; gate not bypassed or weakened. |

## 8. Test results

All checks below are **host/static/CLI or host build checks** unless marked simulator. No signed IPA
was installed and no device test ran. Exact commands and logs are recorded in `outputs/test-results.md`
§19. The Phase 12 suite was added after the Phase 11 baseline; all pre-existing suites were rerun
against the Phase 12 tree.

| Check / command | Level | Exit | Result |
|---|---|---:|---|
| `sh harness/phase12/test.sh` | Host/static Python + synthetic CLI fixtures | 0 | **12/12 tests OK** (valid source accepted; wrong version/build, missing components, missing Pixie, no-Pixie candidate, bad load commands, garbage/encrypted archives, failed build preserve existing output; real repo BLOCKED; retained gate; provenance; no-main verifier) |
| `sh harness/phase10/test.sh` | Host/static/CLI | 0 | 26/26 tests OK (includes updated no-main load/Pixie `NOT_VERIFIABLE` expectations) |
| `sh harness/phase11/test.sh` | Host/static | 0 | 9/9 tests OK (licensing, successor scope, 9.2.4 entitlement regression) |
| `sh harness/foundation/test.sh` | Host/CLI | 0 | 0 failures (gate, `--check`, output/path guards, garbage zip) |
| `sh harness/phase7/test.sh` | Host + static | 0 | 13/13 tests OK |
| `sh harness/pixie/test.sh` | Host + static | 0 | 20/20 tests OK |
| `sh harness/vitrine/test.sh` | Host + static | 0 | 5/5 tests OK |
| `sh harness/phase8/test.sh` | Host + static | 0 | Passed (docs/matrix/branding/Python/evidence/stats/edge cases/migration; clean-9.2.4 static checks) |
| `sh harness/phase9/test.sh` | Combined host/build | 0 | 12 checks OK (pipeline/compile/foundation/regression/harness builds/audio engine/lyrics guards) |
| `sh harness/compat/test.sh` | Host + static + simulator build | 0 | 38 host checks, 0 failed; static checks OK; simulator binary built (not launched for Phase 12) |
| `sh harness/regression/test.sh` | Static | 0 | 7,372 checks, 0 failures |
| `sh harness/branding/test.sh` | Static/Python | 0 | self-test 11 cases passed; 0 failures |
| `sh harness/safari/test.sh` | Node/static | 0 | 0 failures |
| `python3 scripts/validate-docs.py` | Static | 0 | OK: 41 maintained Markdown files, 41 required files, 85 feature IDs |
| `python3 scripts/generate-feature-matrix.py --check` | Static | 0 | up to date (85 IDs) |
| `sh scripts/check-layers.sh` | Static | 0 | Pass |
| `python3 scripts/branding-audit.py --self-test` / `--quiet` | Static | 0 / 0 | 11 cases passed / audit pass (narrow Phase 12 allow rule for provenance wording) |
| `python3 scripts/verify-source-foundation.py --json` (real repo) | Host/static contract | 3 | BLOCKED: 9 PASS / 0 FAIL / 2 BLOCKED (`features.chroma_1_2`: 10/77; `candidate.ipa`: none) |
| Synthetic valid source fixture via contract | Host/static/CLI | 0 | PASS: 11/11 checks including 77/77 features and valid synthetic candidate IPA |
| `python3 scripts/verify-preflight.py <clean 9.2.4> --require-pixie --json` | Build preflight | 0 | PASS: 27 PASS / 0 FAIL (was 23 PASS; +4 provenance checks) |
| `sh scripts/pipeline.sh <clean 9.2.4> --no-flex --no-icon --check` | Gate + preflight | 3 | Gate BLOCKED (clean 9.2.4), architecture preflight OVERALL PASS (exit 0), combined status 3, no IPA written |
| `python3 scripts/verify-foundation.py outputs/Spotium-v4-test.ipa` | Gate | 4 | Rejected as already-built output (unchanged preserved artifact) |
| `verify-foundation.py out/chroma-1.2.0.ipa` / `out/chroma-1.3.0.ipa` | Gate | 5 / 5 | Compiled-only Chroma refused (C12 9.2.4, C13 9.2.8) |
| `python3 scripts/verify-ipa.py outputs/Spotium-v4-test.ipa --json` | Post-build verifier | 1 | 25 PASS / 4 FAIL (`plist.overlay`, `pixie.engine`, `pixie.injection`, `pixie.notices`); expected for preserved pre-Pixie/old-overlay IPA |
| `bash -n scripts/pipeline.sh`; `python3 -m py_compile ...` | Syntax | 0 | Pass |
| Canonical pipeline build, extension rebuild, signing/install, device tests | Build/device | — | **Not run/blocked:** foundation gate blocks; no signed IPA; no device evidence; tweak/package artifacts preserved unchanged |

### Fixture coverage of required Phase 12 proofs

| Required proof | Test / observed result |
|---|---|
| Valid source inputs accepted | `test_valid_source_fixture_accepted`: complete synthetic source tree with real licence/notice inputs, all required paths, 77/77 features and a valid candidate IPA → contract PASS exit 0, 11/11 checks; its candidate passes all `verify-ipa.py` checks with Pixie required. |
| Incorrect Spotify versions rejected | `test_wrong_spotify_version_rejected`: candidate 9.2.8 (920802985) → contract FAIL exit 1 (`app.version`); candidate 9.2.4 with wrong build 920402657 → FAIL (`app.build`); source profile mutated to 9.2.8 → `target.spotify_924` FAIL. |
| Missing required components rejected | `test_missing_required_components_rejected`: deleting `tweak/Sources/Redesigned` and `extension/OpenSpotify/Resources/content.js` → `source.components` FAIL listing both; Pixie/target/features unaffected. |
| Missing Pixie components rejected | `test_missing_pixie_source_rejected`: missing `select_target.py` and `PixieNetwork.m` → `source.pixie_integration` FAIL; `test_candidate_without_pixie_rejected`: no-Pixie candidate → FAIL listing `pixie.engine`, `pixie.injection`, `pixie.notices`. |
| Incorrect load commands rejected | `test_incorrect_load_commands_rejected`: candidate main with only `@rpath/spotifyglass.dylib` → direct verifier `main.load.appgroups` FAIL and `pixie.injection` FAIL; contract candidate check FAIL listing both. |
| Invalid archives rejected | `test_invalid_archives_rejected_without_traceback`: garbage IPA → contract candidate `archive.readable` FAIL and preflight structured FAIL; encrypted main → preflight structured `target.architecture` FAIL (no traceback); encrypted dylib → `verify-foundation.py --mode identify` returns `not-readable` exit 2 (no traceback). |
| Failed build does not overwrite a previously valid artifact | `test_failed_build_does_not_overwrite_existing_artifact`: synthetic clean 9.2.4 is classified `clean-spotify`; pipeline exits 3; pre-existing output bytes unchanged; output directory contains only the existing file (no staging leftovers). The existing output also remains unchanged when `--foundation source` is attempted (exit 2); Phase 10's final-verifier failure stub separately proves publish is blocked before atomic move. |

Test-level separation: source-level tests are the Python/static/CLI suites above; host-side integration is
`verify-preflight.py`/`verify-ipa.py` and fixture pipeline tests; build validation is the tweak
package build/preserved artifacts and phase9/compat builds; simulator validation from earlier phases
is unchanged and not rerun except compat build; **actual device verification: none**.

## 9. Remaining missing inputs

1. **Chroma 1.2.0/1.3.0 source** (authorized, complete enough to rebuild the 1.2.0 feature delta)
   or explicit permission for a clean-room reconstruction from behavior — not present in workspace,
   git refs/tags, kit or public repo (public tree is 0.22.0-era under PolyForm Strict).
2. **Rights and provenance:** redistribution/modification permission for Chroma lineage; resolution
   of Chroma-derived files in the Spotium tree; PwEevee per-file eligibility beyond documented
   files; Taurus/identical-file contradiction; Pixie 1.5 exact delta (`patches/vitrine-pixie.patch`
   and `source-manifest.json` absent; upstream Vitrine commit not cloned locally); AutoFLEX licence.
3. **Service/model inputs:** Chroma Plus/account/cloud endpoints, shader compiler/runtime, stem/
   voice/AutoMix/SonicKit/recognition models or APIs — absent and not licensed; no entitlement
   bypass or invented APIs.
4. **Feature implementation coverage:** 67/77 Chroma 1.2 features not complete in Spotium source
   (36 incomplete, 10 missing source, 10 authorization-blocked, 5 missing reconstructable, 5
   unknown, 1 Vitrine-reusable). Missing Spotify 9.2.4 API/ABI evidence for several hooks/classes
   (for example some playback-controller classes absent in clean 9.2.4) and device behavioral tests.
5. **Source-built candidate IPA:** no candidate exists from a source-maintained foundation; the
   preserved test IPA predates Pixie 1.5/current overlay and fails four verifier checks.
6. **Signing/device inputs:** no signing install was attempted (by scope); device verification
   checklists remain unexecuted. `cargo`/Rust toolchain and full Xcode/Theos dependencies vary by
   host; host preflight verifies current tool availability.

## 10. Licensing and provenance limitations

- **Phase 11 licensing is preserved unchanged:** root `LICENSE` is verbatim GPL-3.0 (`3972dc97…`),
  byte-identical to `vendor/vitrine-pixie/LICENSE`; `NOTICE.md` keeps the exact authorized-successor
  wording and scope limits; third-party notices/headers are untouched; Pixie/Vitrine notices remain
  intact; no licence or notice file was edited in Phase 12. No distribution is authorized.
- **Phase 12 inventory adds provenance evidence only:** PwEevee and Taurus sources were inspected
  but not imported. PwEevee/Taurus identical files are not proof of common ownership; Taurus's
  PolyForm `Required Notice` header conflicts with its README and is not relied on. Chroma public
  source is 0.22.0-era under PolyForm Strict; Chroma 1.2/1.3 compiled artifacts carry no source
  licence and kit icons are protected opaque blobs (declared hashes do not match).
- **New components authored in Phase 12** (`scripts/verify-source-foundation.py`, Phase 12 harness,
  verifier/preflight changes) are Spotium-owned GPL-3.0 work with no external code copied; they
  reference third-party names only in provenance/historical checks and are not shipped in a build.
  The preflight/contract checks verify licence hashes and required notices mechanically; that is
  not a legal review or redistribution clearance.
- **Unresolved issues remain isolated:** Chroma binaries/assets are not injected or reused; Pixie
  delta and AutoFLEX remain documented gaps; the public 0.22.0 base is not presented as Chroma
  1.2/1.3 source. The source contract explicitly fails on PolyForm headers or Chroma reference
  binary hashes in `tweak/Sources`/`extension`. See `outputs/licensing-redistribution-review.md` §9.

## 11. Canonical IPA readiness

**Not ready; blocked.** The complete pipeline path is:

| Stage | Status |
|---|---|
| 1. Foundation input discovery | Works (clean 9.2.4 reference found); no authorized Chroma 9.2.4 source/kit found. |
| 2. Input provenance validation | New opt-in/preflight checks work; real repo contract blocked on missing source rights/features. |
| 3. Spotify version/build identification | Works (9.2.4/920402656; 9.2.8 fail-closed). |
| 4. Compatibility profile selection | Works (`patterns-9.2.4.json`; Pixie profile `d7a6a3ae…`). |
| 5. Dependency/SDK validation | Works (preflight 27 PASS; host tools/SDK/libs/Pixie present). |
| 6. Source compilation | Tweak package compiles from preserved source; not rebuilt Phase 12; required Chroma 1.2 feature gap remains. |
| 7. Tweak/extension integration | Source/scripts present; extension build not rerun; pipeline blocked before this stage. |
| 8. Pixie engine compilation/integration | Source and target profile present; temporary build/verify path passed in Phases 9–10; not run in canonical pipeline. |
| 9. Resources/configuration integration | Sources present (`icons/`, plist overlay); pipeline blocked before packaging. |
| 10. IPA assembly | Not reached: v4 foundation gate exits 3/5 first. |
| 11. Structural/integrity verification | Works on fixtures/preserved IPA/clean base; candidate gate not reached. |
| 12. Final artifact validation | Atomic publish guard tested; **no canonical IPA produced**. |

What prevents a canonical IPA today: the v4 gate requires an authorized buildable Chroma
foundation that does not exist; replacing it is not justified because only 10/77 required features
are complete source-level, 10 lack authorized source and 10 have no source at all, the source
architecture/provenance is unresolved, Pixie 1.5 delta/AutoFLEX/Chroma rights remain open, and no
source-built candidate passes the full verifier. The preserved test IPA is not canonical.

## 12. Recommended Phase 13 work

1. **Provenance and gate-contract decision first (owner/reviewer):** resolve Chroma source/rights
   and the Pixie 1.5 delta/AutoFLEX record; formally decide whether Phase 13+ targets a clean-room
   source foundation or retains compiled-Chroma policy. This blocks durable feature work but not
   isolated host tests.
2. **Close the highest-value feature gaps that are source-reconstructable:** prioritize
   `missing_reconstructable` (5) and `implemented_incomplete_in_spotium` items with clear Spotify
   9.2.4 evidence and tests; keep unsupported/model-dependent items (`blocked_missing_source`,
   `blocked_authorization`, `unknown`) out of implementation until evidence/rights exist.
3. **Device verification preparation:** when signing/install is authorized, run the existing
   `outputs/spotium-v4-test-plan.md` and Pixie 9.2.4 checklist on a real device; record Spotify
   9.2.4 build, package/IPA hashes, logs and results. Host tests cannot substitute for this.
4. **Extend source-foundation fixtures as components land:** require every new feature row to
   reach a documented test and honest matrix status; when 77/77 + provenance + candidate build
   exist, propose an explicit owner-approved gate replacement with the same contract limits and
   atomic-output regression suite. Keep `verify-source-foundation.py` opt-in until then.
5. **High-value engineering candidate:** finish a complete clean-room implementation of a small
   reconstructable Chroma 1.2 feature group with a Spotify 9.2.4 API test and device checklist
   (for example a missing-reconstructable settings/UI utility), rather than adding speculative
   shader/model/Plus features. Do not port Taurus/unauthorized files or compiled Chroma binaries.

## Direct answers to the seven questions

1. **Can Spotium realistically build its own Chroma-compatible 9.2.4 foundation?** Not from the
   materials available today. It is realistic only as a phased clean-room/source-owned
   reconstruction, and only after the 77-feature gap and Chroma/Pixie provenance are resolved. The
   existing v4 gate correctly blocks until then.
2. **Which components can already be built from available source?** The Spotium core tweak
   (`tweak/Sources`, 375 source files) builds as `com.spotipw_3.6.2_iphoneos-arm.deb`; the App Groups
   shim, Live Activity and Safari extension sources exist with build scripts; Pixie 1.5 engine
   source (`vendor/vitrine-pixie`) builds through the upstream 9.2.4 target profile and host bridges;
   `vendor/audio` and the Rust tunnel are source-present (prebuilt arm64 static libs exist, Rust
   toolchain absent here). The old test IPA/package are preserved artifacts, not rebuilds from a
   complete source foundation.
3. **Which components still depend on unavailable inputs?** Chroma 1.2.0/1.3.0 source and
   redistribution permission; 67/77 Chroma 1.2 feature implementations (including shaders,
   visualizer, Hub/Workshop, Plus/account/cloud, recognition/ambient/Recaps, Sing/stems/Stage/
   AutoMix/SonicKit, and several UI/lyrics/playback gaps); kit decoder/protected icon blobs; Pixie
   1.5 exact source delta and AutoFLEX licence; signing/device verification inputs. Chroma compiled
   binaries/kit are not source substitutes.
4. **Did any implementation work materially advance the project?** Yes, at the verification and
   build-readiness layer: an explicit opt-in source-foundation contract with a passing synthetic
   fixture and negative tests for all required failure modes; fixes for vacuous PASS load checks,
   wrong 9.2.4 build acceptance, uncaught encrypted/corrupt archive errors, and missing build-time
   provenance checks. Feature implementation/status did not advance because no new feature
   source/evidence was added; canonical readiness remains blocked.
5. **Is the foundation verifier still appropriate?** Yes, for the current compiled-Chroma v4
   policy: `verify-foundation.py` and pipeline gate behavior are appropriate fail-closed guards
   (clean 9.2.4 exit 3, C12/C13 exit 5, test IPA exit 4) and were retained. They are not a viable
   long-term source-maintained contract by themselves; `verify-source-foundation.py` defines the
   explicit transition criteria without being wired in or disguised as the v4 gate.
6. **What exactly prevents a canonical IPA today?** The v4 gate requires an authorized buildable
   Chroma 9.2.4 foundation; none exists (public source is 0.22.0-era PolyForm code, C12/C13 are
   compiled-only, kit has 0 source files). Source coverage is only 10/77 required Chroma 1.2
   features; 10 are authorization-blocked and 10 missing source; Pixie delta/AutoFLEX/Chroma
   provenance is unresolved; no source-built candidate passes verification; distribution and
   signing/device work are not authorized/performed.
7. **What is the highest-value next engineering task?** Secure the gate-contract/provenance decision
   (Chroma rights/source, Pixie delta/AutoFLEX) and, in parallel, implement the next small
   clean-room reconstructable Chroma 1.2 feature group with tests, since device verification
   requires signing and a valid foundation path. Do not spend effort on compiled-binary similarity,
   speculative undocumented features, or bypassing the gate.

