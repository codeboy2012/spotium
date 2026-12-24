# Spotium v4 Phase 6 completion report — integration review, licensing decision and Vitrine porting

Date: 21 December 2026
Workspace: `/Users/codeboy2012/Documents/Spotium`, branch `main`, HEAD
`031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716` (uncommitted worktree; nothing committed, pushed,
tagged, published or deployed).
Status: **Phase 6 source/build work complete; distribution blocked by unresolved licensing;
runtime/device behaviour unverified.** Phase 5 artifacts and reference IPAs were preserved.

## 1. Pixie 1.5 integration review — defects fixed

Full detail: `docs/research/pixie/pixie-integration-review.md`. Summary of genuine defects fixed:

1. **Player row unreachable in Redesigned UI:** `PlayerDownload.x` was under `Native/Player/`
   with a native-look gate. Moved to `Shared/Pixie/PlayerDownload.x`; both looks now register the
   row once through the shared player-menu hook (`SGPlayerMenuIsPlayers`), no duplicate with
   `SpeedPitchMenu.x`.
2. **Unrestricted engine symbol lookup:** replaced `dlsym(RTLD_DEFAULT, ...)` in
   `PixieSettings.m`/`OfflineLyrics.x` with image-scoped `SGPixieProbeSymbol` + typed wrappers in
   `PixieDownloads.{h,m}` (`SGPixieCreateDownloadsSettings`, `SGPixieOfflineLyricsPatched`,
   `SGPixieFetchOfflineLyricsMetadata`); lookup only accepts mapped `SpotifyAudioProbe.dylib`.
3. **AdNetwork capability coupling/wrong hooks:** `sg_pixieOfflineBackup` is now independent of
   account attributes; hooks install when ad blocking **or** either Pixie capability is active;
   `unconditionalPixie` limited to `pixiePatchedURL(url)`.
4. **Network buffering/cache/replay:** 4 MiB cap (`kPixieMaxBuffer`) with bypass pass-through
   (`kPixieBypassKey`) and `deliverBody` flushing; failed rewrites clear cache; rewritten bodies
   are pinned (`kPixieReplayKey`) for matching 304 replay only.
5. **Offline lyrics cancellation race:** `sg_askGeneration` increments on ask/cancel; stale
   fetch/save callbacks return without writing; `cancelDownloads` detaches and bumps generation.
6. **SQLite lifecycle:** `OfflineLyricsStore.swift` closes/rethrows on failed open; checks
   busy-timeout, prepare, bind and finalize results; binds empty data as zero-length BLOB.
7. **Nullability/threading:** nil completion guards, main-thread marshalling for state read/track
   download, timeout clamped with `MAX(0, timeout)`.
8. **Verifier/report/pipeline:** report schema/type validation; boolean `generic`; profile builds
   must apply `key_request_mode`, `native_limits`, `offline_lyrics`, `offline_backup`; verifier
   requires full `PixieExportLicenses/GPL-3.0.txt` and `M4A-NOTICES.md`; input SHA-256 logged in
   deterministic sorted JSON; Pixie source preflight before foundation check; unsupported target
   fails closed; staging directory + trap cleanup + atomic move; `--no-pixie` output explicitly
   named `*-nopixie-DIAGNOSTIC.ipa` with a warning.
9. **Version-specific network shapes:** ported `SGSpotifyUses92Architecture()` gates Pixie's
   9.2-only attribute/remote-config URL rewrites off on 9.1.90.

No duplicate `%ctor`/host registration was found in the touched files; `sh scripts/check-layers.sh`
passes with `PlayerDownload.x` in Shared. No existing functionality was removed for simplification.

## 2. Licensing findings and distribution blockers

Full report: `outputs/phase6-licensing-decision.md`; addendum in
`outputs/licensing-redistribution-review.md`. Not legal advice; no licence or notice changed.

- **Tracked root `LICENSE` is PolyForm Strict 1.0.0**, Required Notice Copyright Vojtěch Škopek,
  SHA-256 `29885bbe…`; it is unmodified. Local `main` history descends from upstream commit
  `f44abdf` (2026-09-23) which switched to PolyForm Strict; merge base with `pweevee/main`
  (`f0fd8ef…`) already carries PolyForm Strict.
- **`pweevee/main` (tip `84116d8…`) carries GPL-3.0**, but its root `LICENSE` was added by
  `b6285c0` (2026-11-28, "replace tree") after `a3063fb` moved/removed the prior tree. No written
  Chroma-owner permission to relicense Chroma-derived code is present.
- **Workspace documents conflict:** README still states PolyForm Strict and forbids change/reuse/
  redistribution; untracked `COMMERCIAL-USE.md` claims GPL-3.0 and falsely says the GPL text is in
  `LICENSE`; `CLA.md` was modified to name CodeBoy2012/Spotium as Owner. The worktree is a large
  uncommitted mixture (278 tracked vs 350 present files under `tweak/Sources`) with no file-level
  provenance record.
- **GPL-3.0 components:** `vendor/vitrine-pixie/**` (GPL-3.0 LICENSE identical to Vitrine),
  ported `tweak/Sources/Shared/Fonts/**`, `tweak/Sources/Core/SGSpotifyBuild.h`, adapted Pixie host
  files under `Shared/Pixie/**` (14 host files explicitly cite GPL) and coupled edits in
  `Shared/AdBlock/AdNetwork.x`, `Shared/Lyrics*`. Vitrine clone at `25deb9a…` is GPL-3.0; Pixie
  provenance notes a v1.4 snapshot vs 1.5 profiles and missing patch/source-manifest.
- **Other licences:** remaining Chroma-derived files are PolyForm Strict; `vendor/audio` retains
  libbs2b MIT/WDL EEL2 zlib/eel2-parser terms; `M4A-NOTICES.md` covers stb_vorbis; other vendor
  licenses were not re-audited.
- **Combined-work conclusion:** GPL-3.0 adapted host code and engine in the same tweak/IPA, with
  remaining PolyForm Strict Chroma-derived code under a PolyForm root licence, cannot be
  distributed coherently. The GPL text embedded in built IPA is a partial compliance improvement
  only (no source archive/source offer yet).
- **Decision:** do not distribute, push, tag, publish or release builds. Possible models: (A) no
  distribution (current safe state); (B) GPL-3.0 clean tree after rights-holder permission or
  replacement of Chroma-derived files, reconciled LICENSE/README/CLA/COMMERCIAL-USE, notices and
  source offer (recommended if Pixie stays required); (C) non-GPL by removing all GPL components
  (incompatible with required Pixie); (D) separate-works argument (not safe/recommended).
  Source-only independent work continues.

## 3. Vitrine modules actually ported

Full status: `docs/research/vitrine/vitrine-porting-status.md`.

- **App-wide Fonts (CH-AC-05)** from Vitrine `tweak/Sources/Shared/Fonts/*` @ `25deb9a…`
  (GPL-3.0): new `tweak/Sources/Shared/Fonts/{Fonts.h,Fonts.x,FontImport.m,FontsCore.h,FontsCore.m}`.
  UIFont/CoreText hooks, design groups, import page using Files and branded
  `Application Support/Spotium/Font`, pure-Foundation `SGFontSingleFamily`, local checkmark
  accessory, `SGSectionHeaderHeight`, attribution headers. Wired once through `SGAppFontRows()`
  into both Appearance card branches in `App/Pages.m`; `CoreText` added to `tweak/Makefile`.
- **Spotify 9.2 architecture helper (CH-EI-11 partial)** from Vitrine
  `tweak/Sources/Core/SGSpotifyBuild.h` @ `25deb9a…` (GPL-3.0): new
  `tweak/Sources/Core/SGSpotifyBuild.h`; applied to `AdNetwork.x` 9.2-only URL predicates.
- **Tests:** new `harness/vitrine/{test.sh,test_vitrine_ports.py}` — 5 tests pass (source
  attribution/branding, host test for single-family parsing, host compile/test for 9.2 helper,
  AdNetwork guard use, no duplicate settings).
- **Evaluated/held:** AppGroups keychain/extension injection, extra lyrics providers, Connect
  relay/Bonjour, SponsorBlock, Music Haptics, language tables/settings search, environment
  warnings/What's New, Live Activity enhancements, Redesigned Kit/UI upgrades, Sing, Lossless,
  DJ queue, animated artwork/lock-screen clips, AutoMix/AlbumQueue/ListeningStats. Each has a
  concrete dependency, overlap, policy or device-verification blocker in the porting status.
  Excluded: Spoof Premium/logout blocking/radio restriction bypass, Vitrine icons/addon,
  default-off Pixie semantics. No whole directories were copied.

## 4. Chroma features actually implemented / disposition

- Generated `outputs/phase6-chroma-disposition.json` and
  `outputs/phase6-unified-feature-matrix.md` with `scripts/phase6-chroma-disposition.py`; all 85
  IDs and Phase 5 files preserved.
- **Only two statuses changed:** `CH-AC-05` (App-wide font) →
  `implemented_unverified_in_spotium`; `CH-EI-11` (Compatibility guards/environment checks) →
  `implemented_incomplete_in_spotium` (partial: 9.2 helper ported and applied; environment
  warnings not ported).
- Counts: `implemented_incomplete_in_spotium` 35, `implemented_unverified_in_spotium` 7,
  `implemented_in_vitrine_reusable` 1, `missing_reconstructable` 8,
  `incompatible_with_current_target` 3, `blocked_missing_source` 10, `blocked_authorization` 14,
  `unknown` 7.
- No other Chroma feature was implemented or promoted. No compiled Chroma binary was used as
  source; UI/setting existence alone was not counted as implementation.

## 5. Spotify versions validated

Full matrix: `docs/research/pixie/spotify-compatibility-matrix.md` §4. All builds used temporary
`/tmp` copies; no reference IPA changed and no device/runtime test was done.

| Target | Identity | Selection / build | Result and limits |
|---|---|---|---|
| **9.1.90** | Build `919002269`; checked-in profile UUID `FBCE22C1-7E1B-3E0D-9BE8-66FF9291943E` | `select_target.py` exit 0; temporary build + verify exit 0 | `generic=false`; native limits, key-request, offline backup, offline lyrics applied; native trace + audio export present; `out.ipa` SHA-256 `471e239a…`. No Spotium runtime test. |
| **9.2.4** | Build `920402656`; discovered profile UUID `D7A6A3AE-1B3A-3F7C-9F90-29D39340D28E` | `select_target.py` exit 0; temporary build + verify exit 0 | `generic=false`; required capabilities applied; export/native trace present; `out.ipa` SHA-256 `3876f73d…`. `SPTNowPlayingPlaybackControllerImplementation` absent from main executable → ArtistSkip fallback unverified. No runtime test. |
| **9.2.8** | Build `920802985`; UUID `2A0F170D-0BCB-3011-9AA4-C7830F500060` | `select_target.py` exit 3; **pipeline fails closed**. Only direct-harness diagnostic generic build exit 0 | **Not full compatibility.** `generic=true`; `companion_dependency.added=true`; offline backup/lyrics/key request/native limits applied; **audio export and native trace off**; upstream documents Offline Backup page hang; no target profile or runtime validation; `out.ipa` SHA-256 `45b9d321…`. |

- Static executable check: all 14 required host classes and 8 required selectors are present in
  the 9.1.90, 9.2.4 and 9.2.8 executables (`test_pixie_host_classes_in_reference_binaries`).
  Symbol presence is not proof of runtime ABI/hook compatibility.
- Unsupported/limited: 9.2.8 export/audio export, native trace, target profile, Offline Backup
  page and platform pipeline builds; 9.2.4/9.2.8 ArtistSkip controller hook inactive; all runtime
  behaviour unverified.
- Pipeline behavior verified: missing Pixie source fails preflight; unsupported target refuses
  exit 3 with no generic fallback; staging dir cleaned on success/failure; existing `$OUT` never
  replaced by a failed build; reports reproducible with input hash.

## 6. Tests and checks

Exact commands/results in `outputs/test-results.md` §11. All Phase 6 checks passed; no Phase 6
test failures remain.

- `sh harness/pixie/test.sh`: **17 tests, 47.206 s, exit 0** (init/symbol, settings wiring, player
  and artist menus, AdNetwork/network rewrite regressions, offline lyrics persistence hooks and
  SQLite error handling, pipeline default-on/no-Pixie/failure cleanup/target selection, verifier
  and licensing/attribution checks, static host symbols).
- `sh harness/vitrine/test.sh`: **5 tests, 1.435 s, exit 0** (Vitrine module integration,
  attribution, compatibility helper).
- Tweak compile/package: exit 0; `tweak/packages/com.spotipw_3.6.2_iphoneos-arm.deb` 2,648,988 B,
  SHA-256 `b3360a723cfda21209a1440ea0a3d8af5dcaec3bc37b2e3b460419ba7e4b675d`.
- `sh scripts/check-layers.sh` exit 0; branding self-test 11 passed and workspace audit exit 0
  (narrow historical rules added for Phase 6 disposition generator/data and progress log).
- Syntax: `bash -n scripts/pipeline.sh`, `python3 -m py_compile` on changed scripts — exit 0.
- Disposition regeneration exit 0; foundation gate unchanged, exit 4 on the test IPA (not bypassed).
- Trial-and-error during checks (fixed): static-symbol test initially picked a zip directory entry;
  CH-EI-11 disposition typo; branding allow-rules for new disposition script/data; stock IPA
  fixtures lacked `spotifyglass.dylib` so temporary test bases inserted the built dylib.
- Not run: device runtime/UI/visual tests, signing/install, canonical pipeline build, complete
  source bundle; pre-existing failures in `outputs/test-results.md` (`icons`, `morph`, `player`,
  `update`) were not rerun/changed.

## 7. Files created and modified in Phase 6

**Created**
- `tweak/Sources/Shared/Fonts/Fonts.h`, `Fonts.x`, `FontImport.m`, `FontsCore.h`, `FontsCore.m`
- `tweak/Sources/Core/SGSpotifyBuild.h`
- `tweak/Sources/Shared/Pixie/PlayerDownload.x` (moved from `tweak/Sources/Native/Player/`)
- `harness/vitrine/test.sh`, `harness/vitrine/test_vitrine_ports.py`
- `scripts/phase6-chroma-disposition.py`
- `docs/research/pixie/pixie-integration-review.md`
- `docs/research/vitrine/vitrine-porting-status.md`
- `docs/research/phase6-progress-log.md`
- `outputs/phase6-chroma-disposition.json`, `outputs/phase6-unified-feature-matrix.md`
- `outputs/phase6-licensing-decision.md`, `outputs/phase6-component-inventory.md`
- `outputs/phase6-completion-report.md`

**Modified**
- `tweak/Sources/Shared/Pixie/PixieDownloads.h`, `PixieDownloads.m`, `PixieSettings.m`,
  `OfflineLyrics.x`, `OfflineLyricsStore.swift`
- `tweak/Sources/Shared/AdBlock/AdNetwork.x`
- `tweak/Sources/App/Pages.m`, `tweak/Makefile`
- `scripts/pipeline.sh`, `scripts/verify-pixie.py`, `scripts/pixie-report.py`, `scripts/branding-audit.py`
- `harness/pixie/test_pixie.py`
- `vendor/vitrine-pixie/NativeDownloads/tools/export_release_materials.py`,
  `vendor/vitrine-pixie/SPOTIUM-INTEGRATION.md`
- `docs/research/pixie/pixie-integration-architecture.md`,
  `docs/research/pixie/spotify-compatibility-matrix.md`
- `outputs/licensing-redistribution-review.md`, `outputs/test-results.md`
- `SPOTIUM-IMPLEMENTATION-RECORD.md`
- Build artifact updated: `tweak/packages/com.spotipw_3.6.2_iphoneos-arm.deb` (untracked build output).

**Deleted**
- `tweak/Sources/Native/Player/PlayerDownload.x` (relocated to Shared; old file was untracked).

## 8. Remaining runtime/device verification and blockers

- **Distribution blocker:** PolyForm Strict/GPL-3.0 conflict and undocumented Chroma relicensing;
  no public push/build/release until legal/owner resolution and provenance audit. No source offer
  bundle yet; GPL text embed is partial.
- **Runtime unverified:** no device or signed install exists for any Pixie feature (settings page,
  downloads, export/share, Offline Backup, offline lyrics, player row, artist picker, network
  rewrite) or the new Fonts UI. No UI visual review was performed.
- **Compatibility gaps:** 9.2.8 pipeline is intentionally fail-closed (no profile, export/trace
  off, Offline Backup hang); 9.2.4/9.2.8 ArtistSkip controller hook inactive; 9.1.90/9.2.4 host
  ABI only static-verified. No canonical IPA could be built due to unchanged foundation gate
  (exit 4) and no signing/device approval.
- **Provenance gaps:** Pixie 1.5 source delta/patch/manifest not recovered; Chroma file-level
  provenance unresolved; third-party vendor licences not fully re-audited.

## 9. Exact next milestone

**Phase 7 — Distribution clearance and device validation.** Exit criteria:
1. Owner/legal decision on the licensing model: written Chroma rights-holder authorisation or a
   file-by-file replacement of Chroma-derived code, reconciliation of LICENSE/README/
   COMMERCIAL-USE/CLA, and a complete GPL-3.0 notice + corresponding-source bundle (including
   recovering exact Pixie 1.5 provenance).
2. Signed device/runtime validation on Spotify **9.1.90 and 9.2.4** covering Pixie initialization,
   settings, player/artist menus, downloads, export/share, offline lyrics/backup, network rewrite,
   and Fonts rendering; label each result as passed/failed on a real device.
3. Keep Spotify **9.2.8** fail-closed until an authorized target profile (or explicit
   diagnostic-only host test) and Offline Backup hang investigation exist; no compatibility claim
   without runtime evidence.
4. Only after licensing clearance and device validation: resolve foundation-gate/signing
   prerequisites with explicit authorization before any canonical release IPA, push or tag.
