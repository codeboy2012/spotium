# Spotium v4 — Phase 5 Completion Report

**Phase:** Comprehensive Vitrine, Pixie & Chroma Integration
**Date:** 21 December 2026 (checks run 2026-12-21T21:18Z)
**Workspace:** `/Users/codeboy2012/Documents/Spotium`
**Baseline:** branch `main`, HEAD `031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716`, remote `pweevee` →
`https://github.com/codeboy2012/PwEevee.git`. No commit, push, tag, remote change, signing change,
installation or reference-artifact modification was made. Existing uncommitted worktree changes
were preserved; `git status --porcelain` ends at 154 deleted, 77 modified, 70 untracked entries
(including pre-existing changes and Phase 5 files).

## 1. Outcome in one paragraph

The Vitrine repository was audited at source level (HEAD `25deb9a6c40ed23696f982c8744a3b7daf0757a8`),
the actual Pixie artifacts were separated from Taurus and older PwEevee downloads, and **Pixie 1.5
is now a required, default-on Spotium v4 feature at source level**: its GPL-3.0 engine is vendored
once at `vendor/vitrine-pixie/`, compiled into `SpotifyAudioProbe.dylib` by the upstream builder,
driven from Spotium Mod Settings / player / artist context menus / network hooks / offline lyrics,
applied by default in `scripts/pipeline.sh`, and checked by `scripts/verify-pixie.py`. The tweak
package builds cleanly with the new host bridge, all 8 `harness/pixie` tests pass, and an
experimental `/tmp`-only build on a copy of the existing 9.2.4 Spotium test IPA passes target
selection, engine build, report extraction and verification. The 85 Chroma IDs are preserved and
mapped to a Phase 5 disposition with no Chroma binary, icon, model or server contract reused. No
canonical IPA was produced (foundation gate unchanged and still failing) and **no runtime/device
behaviour was verified**.

## 2. Deliverables by status

### 2.1 Implemented and tested (source-level / local build / static verification)

| Deliverable | Paths | Evidence |
|---|---|---|
| Pixie 1.5 engine vendored once (GPL-3.0, 363 files) with minimal, documented Spotium adaptations (build revision/source commit, About footer, integration note) | `vendor/vitrine-pixie/` (incl. `SPOTIUM-INTEGRATION.md`) | Provenance/licence/notices tests in `harness/pixie/test_pixie.py`; upstream Python tests: `compare_patterns.py` 4 OK, `offline_success_layout.py` 11 OK, `test_offline_library_package.py` 3 OK; single-engine check |
| Spotium host bridges: runtime bridge, settings row + engine page fallback, player Download/Downloaded/Downloading row, artist context-menu "Download artist…" row presenting Pixie's picker, account-attributes/remote-config rewrite, validator stripping/304 replay, offline lyrics queue/store/fallback, source-cache additions, shared player-menu helper | `tweak/Sources/Shared/Pixie/{PixieDownloads.h,PixieDownloads.m,PixieSettings.m,PixieNetwork.h,PixieNetwork.m,PixieArtistMenu.x,OfflineLyrics.x,OfflineLyricsStore.swift}`, `tweak/Sources/Native/Player/PlayerDownload.x`; modified `App/ModSettings.x`, `Shared/AdBlock/AdNetwork.x`, `Shared/Lyrics/KaraokeSource.x`, `Shared/Lyrics/Lyrics.h`, `Shared/LyricsSources/LyricsSources.{h,m}`, `Shared/Player/SpeedPitch.{h,x}`, `Shared/Player/SpeedPitchMenu.x`, `tweak/Makefile` (`sqlite3`) | Full Theos `gmake package` exit 0; package `tweak/packages/com.spotipw_3.6.2_iphoneos-arm.deb` (2,640,702 B, SHA-256 `91d12fffa5fc243c9e1c79ab168e362cee72433af3299afede98fcec648c47f8`); static host-wiring tests pass; `scripts/check-layers.sh` exit 0 |
| Default-on Pixie pipeline with fail-closed cleanup, `--no-pixie`/`--pixie`, target selection, profile vs generic fallback, JSON report extraction, static IPA verifier (engine, arm64, 9 exports, executable link, UUID, notices, report flags) | `scripts/pipeline.sh`, `scripts/pixie-report.py`, `scripts/verify-pixie.py` | `bash -n scripts/pipeline.sh` exit 0; `python3 -m py_compile` exit 0; verifier failure-mode tests pass; build test below |
| Experimental 9.2.4 Pixie build on a `/tmp` copy of `outputs/Spotium-v4-test.ipa` (canonical files untouched, temp removed by trap) | `harness/pixie/test-build.sh` | Final run exit 0: `out.ipa` SHA-256 `f47e7cb286e65d27c7940aec8302ca501475ff2bb21f18e4067fb04259962966`; `SpotifyAudioProbe.dylib` 2,234,512 B arm64, 9 exports, `LC_LOAD_DYLIB` linked to executable UUID `D7A6A3AE-1B3A-3F7C-9F90-29D39340D28E`; report flags: `native_limits` applied, `key_request_mode` applied, `offline_backup` applied, `offline_lyrics` applied, `audio_export` and `native_observation` present, profile 9.2.4 build 920402656 |
| `harness/pixie` test suite (8 tests): provenance/licence, engine source/profile (92 TUs), minimal vendor edits, upstream tests, target selection on 9.1.90/9.2.4/9.2.8 references, verifier failure modes, host source wiring, pipeline wiring | `harness/pixie/test.sh`, `harness/pixie/test_pixie.py` | `sh harness/pixie/test.sh` exit 0: 8 tests in 43.367 s, OK |
| 85-ID Chroma disposition + unified comparison matrix (IDs preserved, no binary reuse) | `scripts/phase5-chroma-disposition.py`, `outputs/phase5-chroma-disposition.json`, `outputs/phase5-unified-feature-matrix.md` | Generator run; counts: 6 implemented/unverified, 34 incomplete/conflict, 1 Vitrine-reusable primary (21 also flagged reusable), 10 missing/reconstructable, 3 incompatible with 9.2.4 target, 10 blocked missing source, 14 blocked authorization, 7 unknown; 8 Chroma-1.3-only |
| Branding audit Phase 5 rules for audit-only/generated Phase 5 records and vendored GPL source | `scripts/branding-audit.py` | Self-test 11 cases passed; workspace audit exit 0 (see §4) |
| Documentation set and existing-document addenda (see §6) | `docs/research/…`, `outputs/…`, `SPOTIUM-IMPLEMENTATION-RECORD.md` | Written; cross-referenced; no runtime claims |

### 2.2 Implemented but not tested (runtime / device)

- All user-visible Pixie behaviour on Spotify: Mod Settings "Pixie Download Manager" page, engine
  download UI, player Download row state transitions/banners, artist picker, account-attributes
  rewrite, Offline Backup remote-config forcing, 304 replay, offline lyrics SQLite writes/restore
  and playback fallback, export/share, offline devices, troubleshooting/diagnostics.
- Pixie engine runtime execution on iOS: the compiled engine was only statically verified (source
  tests, binary link/exports/UUID, build report). It was never loaded by Spotify in this session.
- `OfflineLyricsStore.swift` compiled in the tweak package only; its SQLite operations and Spotify
  Codable type lookups were not exercised at runtime.
- Actual pipeline end-to-end `scripts/pipeline.sh` execution was not run (foundation gate blocks
  the canonical path); only its syntax, wiring tests and the `/tmp` builder/verifier path were
  exercised.

### 2.3 Partially implemented

- **Artist download entry:** uses an artist page context-menu footer row ("Download artist…") that
  opens Pixie's own picker, because Spotium's redesigned artist Kit has no Vitrine-style generic
  header action slot. Downloads/picker are the engine's; placement differs from Vitrine.
- **Chroma parity:** 6 IDs implemented-but-unverified and 34 incomplete/conflict remain from the
  existing inventory; Phase 5 did not merge new Chroma features. 21 IDs are flagged
  Vitrine-reusable as a secondary option, only 1 as primary Phase 5 status.
- **9.2.8 / generic builds:** pipeline falls back to `--generic` code-shape patches (export and
  profile diagnostics off). No 9.2.8 Spotium build or runtime test; upstream documents an
  Offline Backup page hang on this path.
- **Pixie export/offline device management:** engine source is present and the 9.2.4 profile build
  produced `audio_export`/`native_observation` patching, but the runtime flows are untested.

### 2.4 Documented only

- Vitrine source/architecture comparison (`docs/research/vitrine/vitrine-source-audit.md`) and
  the reusable-module list; no Vitrine UI/app-level change was ported in Phase 5 beyond Pixie host
  integration.
- Pixie IPA/provenance analysis (`docs/research/pixie/ipa-and-artifact-inventory.md`,
  `pixie-implementation-and-provenance.md`, `outputs/phase5-ipa-inventory.json`) and the
  integration/compatibility docs written in Phase 5.
- Chroma 1.3.0 feature disposition (85 IDs) and the licensing/provenance register; missing-source,
  authorization, server and target-incompatible items are listed, not implemented.
- `docs/research/phase5-progress-log.md`.

### 2.5 Blocked

| Blocker | Consequence | Status / required input |
|---|---|---|
| Foundation gate `scripts/verify-foundation.py` fails on available bases (observed exit 4 on `outputs/Spotium-v4-test.ipa`: already-built Spotium output, not a Chroma foundation); stock/compiled-only Chroma source absent | No canonical Spotium v4 IPA can be built; gate was not bypassed | Needs authorized, complete source foundation |
| Licence conflict: vendored/adapted Pixie + Vitrine code is GPL-3.0; tracked root `LICENSE` is PolyForm Strict 1.0.0 while untracked `COMMERCIAL-USE.md` claims GPL-3.0 | A Pixie-bearing IPA cannot be distributed until the owner/legal resolves the combined licence; root LICENSE untouched | Owner/legal decision |
| No device/signing runtime testing (credentials must not be used) | All runtime/UI/download/export/lyrics/network behaviours are unverified | Signed experimental build on a device by owner, with a runtime test checklist |
| Chroma 1.3.0 compiled-only (no verified source) plus memory protection, authorization and server/Plus contracts | 10 blocked missing source, 14 blocked authorization, 3 incompatible with 9.2.4, 7 unknown | Authorized source/assets/models/server contract or approved documented alternatives |
| Apple-Silicon-only Pixie host fixtures (`offline_success_layout`, `offline_library_package` host fixtures) | x86_64 host cannot run those fixtures; static/source tests only | Apple Silicon macOS runner |
| 9.2.8 no target profile and upstream Offline Backup page hang; export/profile diagnostics off in generic build | Full 9.2.8 parity not claimed | A verified 9.2.8 profile/engine fix and authorized Spotium 9.2.8 base |

### 2.6 Unknown

- 7 Chroma IDs marked `unknown` in the Phase 5 disposition.
- Runtime class/selector availability for Spotium host hooks on 9.2.8 and any version other than
  the static 9.2.4 source baseline.
- Actual device behaviour of Pixie 1.5 engine on 9.2.4 discovered profile (only build/static checks).
- Behaviour of Pixie on 9.2.2/9.2.6/9.2.10 targets (not built or run here).

## 3. Reference artifacts verified unchanged

| Artifact | Size (B) | SHA-256 | Notes |
|---|---:|---|---|
| `outputs/Spotium-v4-test.ipa` (IPA-008) | 155,270,196 | `9a613853649ecd685626bb0ed3ac96bc3f08102559c6a95d4e4f8878fe863c00` | Spotify 9.2.4 build 920402656; mtime unchanged (20 Dec 2026); used read-only as `/tmp` copy source |
| `PwEevee-3.6.2.ipa` (IPA-009) | 223,886,012 | `f6ded79bb52ebeb66274c34d5d71ddda20589033e4ba252fd97cfa5918cba0d0` | PwEevee on 9.2.4 with trimmed Pixie 1.2 |
| `9.1.90-clean.ipa` (IPA-014) | 153,481,523 | `409601a58953818eea17edb92963d10256ae6fcf00c69954105e5becc08ec296` | Spotify 9.1.90 build 919002269 |
| `EeveePrebuilt-Unpatched_bab99bf-9.2.2.ipa` (IPA-015) | 132,997,534 | `486645eb31b3cb619eab9ef99f45cf165d30c18afdc0b5bf49c7fc51228ac2e6` | Pixie 1.4 on 9.2.2 |
| `com.spotify.client_v9.2.8_und3fined.ipa` (IPA-017) | 169,137,134 | `7d624cbd31176e53d5cea3253f56d41c04aaa5279d35d5fafdb59124533fb87b` | Stock 9.2.8 build 920802985; target selection exits 3 |
| `tweak/packages/com.spotipw_3.6.2_iphoneos-arm.deb` (new build output) | 2,640,702 | `91d12fffa5fc243c9e1c79ab168e362cee72433af3299afede98fcec648c47f8` | Theos package with Pixie host files; not an IPA |

All 17 IPA records remain in `outputs/phase5-ipa-inventory.json`. No reference IPA or Desktop/Downloads
artifact was renamed, deleted or modified.

## 4. Commands and results (final pass, 2026-12-21T21:18Z)

| Command | Exit | Observed result |
|---|---:|---|
| `sh harness/pixie/test.sh` | 0 | `Ran 8 tests in 43.367s` — OK |
| `sh harness/pixie/test-build.sh` | 0 | `/tmp` copy of 9.2.4 test IPA → discovered profile `d7a6a3ae1b3a3f7c9f9029d39340d28e` → Pixie build → `Pixie verified: out.ipa on Spotify 9.2.4 (920402656)`; `Pixie build test passed on Spotium-v4-test.ipa`; temp cleaned |
| `cd tweak && THEOS=$HOME/theos env -u MAKELEVEL gmake package` | 0 | Package built (hash above); Swift `OfflineLyricsStore.swift` compiled and linked with `-lsqlite3` |
| `sh scripts/check-layers.sh` | 0 | Layer rules pass |
| `python3 scripts/branding-audit.py --self-test` | 0 | `Branding audit self-test: 11 cases passed.` |
| `python3 scripts/branding-audit.py --quiet` | 0 | Scan: 3,336 text files / 7,497 path entries; 0 user-facing legacy branding; 0 uncertain findings |
| `bash -n scripts/pipeline.sh` | 0 | Syntax OK |
| `python3 -m py_compile scripts/verify-pixie.py scripts/pixie-report.py scripts/phase5-chroma-disposition.py` | 0 | Syntax OK |
| `python3 scripts/verify-foundation.py outputs/Spotium-v4-test.ipa` | 4 | Fails closed: already-built Spotium output, not a Chroma foundation; **not bypassed** |
| `select_target.py` on 9.1.90 / 9.2.4 / 9.2.8 (from harness test + direct runs) | 0 / 0 / 3 | 9.1.90 checked-in profile `fbce22c17e1b3e0d9be866ff9291943e`; 9.2.4 discovered `d7a6a3ae1b3a3f7c9f9029d39340d28e` (~10 s); 9.2.8 no profile (~29.5 s) |

Earlier build-test runs failed twice and were fixed: (1) builder stdout produced no parseable report
from the naive redirect → added `scripts/pixie-report.py` to extract the last valid JSON object and
used it in `scripts/pipeline.sh` and `harness/pixie/test-build.sh`; (2) verifier compared raw
lowercase report UUID with hyphenated uppercase `dwarfdump` UUID → normalized both before compare.
The final run passed. Temporary files under `/tmp` were removed by the test trap; only log tails
outside the workspace were used during the session.

## 5. Safety and repository state

- Branch `main`, HEAD `031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716`, remote `pweevee`
  (`https://github.com/codeboy2012/PwEevee.git`) untouched; no commits, pushes, tags, rebases,
  resets, remote changes or replacement repo.
- No signing configuration, secrets, credentials or git history read or changed. No IPA installed.
- No Chroma binary/asset reused; no compiled-only payload injected; no foundation-gate bypass.
- `outputs/Spotium-v4-test.ipa` hash and size unchanged and matches IPA-008 in the inventory.

## 6. Files and documentation index

**New Phase 5 implementation/test files:** `tweak/Sources/Shared/Pixie/{PixieDownloads.h,PixieDownloads.m,PixieSettings.m,PixieNetwork.h,PixieNetwork.m,PixieArtistMenu.x,OfflineLyrics.x,OfflineLyricsStore.swift}`, `tweak/Sources/Native/Player/PlayerDownload.x`, `scripts/pixie-report.py`, `scripts/verify-pixie.py`, `scripts/phase5-chroma-disposition.py`, `harness/pixie/{test.sh,test_pixie.py,test-build.sh}`, `vendor/vitrine-pixie/` (363 files incl. `SPOTIUM-INTEGRATION.md`).

**Modified Phase 5 files:** `tweak/Sources/App/ModSettings.x`, `tweak/Sources/Shared/AdBlock/AdNetwork.x`, `tweak/Sources/Shared/Lyrics/KaraokeSource.x`, `tweak/Sources/Shared/Lyrics/Lyrics.h`, `tweak/Sources/Shared/LyricsSources/LyricsSources.{h,m}`, `tweak/Sources/Shared/Player/SpeedPitch.{h,x}`, `tweak/Sources/Shared/Player/SpeedPitchMenu.x`, `tweak/Makefile`, `scripts/pipeline.sh`, `scripts/branding-audit.py`.

**New/updated Phase 5 documentation:**
- `docs/research/vitrine/vitrine-source-audit.md` (Vitrine audit; pre-existing audit-phase output)
- `docs/research/pixie/ipa-and-artifact-inventory.md`, `docs/research/pixie/pixie-implementation-and-provenance.md` (audit phase + Phase 5 addendum)
- `docs/research/pixie/pixie-integration-architecture.md` (new)
- `docs/research/pixie/spotify-compatibility-matrix.md` (new)
- `docs/research/phase5-progress-log.md` (new)
- `outputs/phase5-ipa-inventory.json` (17 IPAs; audit phase)
- `outputs/phase5-unified-feature-matrix.md`, `outputs/phase5-chroma-disposition.json` (new)
- `outputs/phase5-component-inventory.md` (new)
- `outputs/phase5-completion-report.md` (this file)
- Addenda appended to: `outputs/spotium-v4-architecture-proposal.md`, `outputs/spotium-v4-gap-analysis.md`, `outputs/chroma-feature-matrix.md`, `outputs/chroma-dependencies.md`, `outputs/chroma-reconstruction-roadmap.md`, `outputs/spotium-v4-test-plan.md`, `outputs/licensing-redistribution-review.md`, `outputs/test-results.md`, `SPOTIUM-IMPLEMENTATION-RECORD.md`.

## 7. Next milestone

**Milestone P6-A — Licence decision + first device-verified build.** Before distributing a
Pixie-bearing Spotium IPA, the owner/legal must resolve the GPL-3.0 (Pixie/Vitrine) vs tracked
PolyForm Strict LICENSE conflict. Then produce a signed experimental build on the owner's side (not
in this session) and run the runtime checklist for Pixie settings, player/artist downloads, export
and sharing, offline backup, offline lyrics and ad-block regression on 9.2.4. In parallel, the next
source-only coding milestone is **P6-B**: port the highest-value GPL-3.0-compatible Vitrine modules
identified in `docs/research/vitrine/vitrine-source-audit.md` behind Spotium's existing layers with
tests, and implement the 10 `missing_reconstructable` Chroma items only where legitimate documented
behaviour exists. Canonical Spotium v4 IPA builds stay blocked until an authorized, complete source
foundation satisfies `scripts/verify-foundation.py` and a 9.2.8 compatibility adapter is designed
and verified separately.
