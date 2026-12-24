# Spotium v4 Phase 6 component and dependency inventory

Date: 21 December 2026
Baseline: `outputs/phase5-component-inventory.md` (preserved; this file lists the updated state
after Phase 6). No Chroma binary or reference IPA was added as a component.

## 1. Components and status

| Component | Location | Layer | Language / build | Licence / provenance | Phase 6 status | Verification |
|---|---|---|---|---|---|---|
| Pixie 1.5 engine | `vendor/vitrine-pixie/` (`NativeDownloads/`, `LICENSE`, `SOURCE.md`, `SPOTIUM-INTEGRATION.md`) | Vendored companion dylib (`SpotifyAudioProbe.dylib`) | ObjC/C engine sources compiled by the Python builder (92 companion TUs: manager, export, offline backup/lyrics, network) | GPL-3.0; snapshot bases noted in `SOURCE.md`; provenance gap: v1.4 snapshot vs v1.5 profiles, missing patch/manifest; stb_vorbis notice in `M4A-NOTICES.md` | Hardened via 3 vendor edits; embedded GPL-3.0 text and M4A notices; 9.2-only shapes gated | Upstream Python tests + 17 host tests; temporary build tests on 9.1.90/9.2.4/9.2.8 |
| Pixie host bridge | `tweak/Sources/Shared/Pixie/PixieDownloads.{h,m}` | Shared | Objective-C | GPL-3.0 attribution | Added `SGPixieProbeSymbol` + typed wrappers; restricted image lookup; nil guards; main-thread marshalling; timeout clamp | `harness/pixie/test_pixie.py` |
| Pixie settings / artist / player menus | `Shared/Pixie/PixieSettings.m`, `PixieArtistMenu.x`, `PlayerDownload.x`, `Shared/Player/SpeedPitchMenu.x` | Shared | Objective-C/Logos | GPL-3.0 adaptation | `PlayerDownload.x` moved from `Native/Player/` to `Shared/Pixie/` and un-gated; no duplicate hook | 17 Pixie tests; tweak compile |
| Pixie network rewrite | `Shared/AdBlock/AdNetwork.x`, `Shared/Pixie/PixieNetwork.{h,m}` | Shared | Objective-C | GPL-3.0 adaptation in `AdNetwork.x`; `PixieNetwork` host additions | Capability decoupling; 4 MiB cap + bypass; cache clear; replay pin; 9.2 version guard | `test_adnetwork_regressions`, `harness/vitrine` guard test; builds |
| Offline lyrics | `Shared/Pixie/OfflineLyrics.x`, `OfflineLyricsStore.swift`; hooks in `Shared/Lyrics/KaraokeSource.x`, `Shared/LyricsSources/LyricsSources.{h,m}`, `Shared/Lyrics/Lyrics.h` | Shared | Objective-C + Swift + sqlite3 | GPL-3.0 adaptation (14 host files explicitly cite GPL); coupled lyric hooks unlabelled | Generation-cancelled fetches/saves; SQLite open/busy/prepare/bind/finalize checks; zero-length BLOB binding | `test_offline_lyrics_and_sqlite_regressions`; Swift compile |
| App-wide Fonts | `tweak/Sources/Shared/Fonts/{Fonts.h,Fonts.x,FontImport.m,FontsCore.h,FontsCore.m}` | Shared | Objective-C + CoreText | GPL-3.0, ported from Vitrine `25deb9a…` (CH-AC-05) | New in Phase 6; wired into both looks via `SGAppFontRows()` in `App/Pages.m`; branded storage folder | `harness/vitrine/test.sh` (5 tests); tweak compile |
| Spotify build helper | `tweak/Sources/Core/SGSpotifyBuild.h` | Core | Header-only Objective-C | GPL-3.0, ported from Vitrine `25deb9a…` (CH-EI-11 partial) | New in Phase 6; `SGSpotifyUses92Architecture()` | `harness/vitrine/test.sh` |
| Settings/appearance UI host | `tweak/Sources/App/Pages.m` | App | Objective-C | PolyForm Strict root; modified | Fonts row added to both Appearance branches | 5 Vitrine tests; tweak compile |
| Tweak build | `tweak/Makefile`, `tweak/packages/com.spotipw_3.6.2_iphoneos-arm.deb` | Build | Theos/gmake | Root licence; build artifact untracked | Added `CoreText`; `sqlite3` already linked | `gmake package` exit 0; package 2,648,988 B, SHA-256 `b3360a723cfda21209a1440ea0a3d8af5dcaec3bc37b2e3b460419ba7e4b675d` |
| Build pipeline | `scripts/pipeline.sh`, `scripts/verify-foundation.py` (unchanged), `scripts/check-layers.sh` (unchanged) | Build | Bash/Python | Root licence | Preflight Pixie source; input SHA-256; fail-closed unsupported targets; staging + trap cleanup; atomic move; diagnostic `--no-pixie` naming; foundation gate unchanged | `test_pipeline_*`, `bash -n`, foundation gate exit 4 |
| Pixie builder/verifier/report | `vendor/vitrine-pixie/NativeDownloads/tools/`, `scripts/verify-pixie.py`, `scripts/pixie-report.py`, `harness/pixie/test-build.sh` | Build/verification | Python | GPL-3.0 vendor + root-licence scripts | `verify-pixie.py` schema/type validation + capability checks + 2 licence files; deterministic sorted report with `input_sha256`; `export_release_materials.py` embeds GPL text | 17 Pixie tests; temp builds on all three targets |
| Pixie test harness | `harness/pixie/test_pixie.py`, `harness/pixie/test-build.sh` | Test | Python | Root licence | 16 → 17 tests including static host classes/selectors and new pipeline/AdNetwork/SQLite checks | `sh harness/pixie/test.sh` (17 tests) |
| Vitrine port harness | `harness/vitrine/test_vitrine_ports.py`, `harness/vitrine/test.sh` | Test | Python/clang host | Root licence | New in Phase 6 | `sh harness/vitrine/test.sh` (5 tests) |
| Chroma disposition generator | `scripts/phase6-chroma-disposition.py` | Docs/data generator | Python | Root licence | New; regenerates Phase 6 85-feature disposition | `outputs/phase6-chroma-disposition.json`, `outputs/phase6-unified-feature-matrix.md` |
| App extensions | `extension/AppGroups`, `extension/LiveActivity`, `extension/OpenSpotify` | App extensions | ObjC/Swift | Root licence | Unchanged in Phase 6 | Not rebuilt/tested this pass |
| Other Spotium tweak modules | `tweak/Sources/{Core,Settings,Shared,Native,Redesigned,App}` (350 files total) | All layers | ObjC/ObjC++/Swift/Logos | PolyForm Strict root for Chroma-derived files; provenance per file unresolved | Preserved; no unrelated changes made | Tweak full compile passes |
| Vendored audio | `vendor/audio/` (libbs2b MIT, WDL EEL2 zlib, eel2-parser) | Vendor | C/C++ | Own third-party terms; unchanged | Not touched | Not re-audited |
| Other vendor items | `vendor/cloudflare-tunnel`, AutoFlex deb | Vendor | — | Shipped terms; not re-audited | Not touched | — |
| Reference IPAs (read-only) | `outputs/Spotium-v4-test.ipa` (9.2.4); `/Users/codeboy2012/Downloads/SpotifyIPAs/9.1.90-clean.ipa`, `com.spotify.client_v9.2.8_und3fined.ipa` | Reference/test only | IPA | Stock Spotify/Apple + prebuilt Spotium/tweak for 9.2.4 | Unmodified; hashes unchanged | SHA-256 verified after work |

## 2. Layer and gate state

- Layer order remains `Core <- Settings <- Shared <- Native | Redesigned <- App`;
  `sh scripts/check-layers.sh` exits 0. `PlayerDownload.x` now lives in Shared and works under
  both looks; Native/Redesigned `%ctor` gates are unchanged.
- `scripts/verify-foundation.py` is unchanged and was not bypassed: on
  `outputs/Spotium-v4-test.ipa` it exits 4 (already-built Spotium output, not a Chroma foundation).
- Branding audit self-test passes 11 cases; workspace audit exits 0 with 0 unexpected legacy
  branding and 0 uncertain findings after adding narrow historical rules for the Phase 6
  disposition generator/data and progress log.
- No canonical release IPA was built, signed, installed, published, committed or pushed.

## 3. Added/modified component files (Phase 6)

Created:
- `tweak/Sources/Shared/Fonts/Fonts.h`, `Fonts.x`, `FontImport.m`, `FontsCore.h`, `FontsCore.m`
- `tweak/Sources/Core/SGSpotifyBuild.h`
- `tweak/Sources/Shared/Pixie/PlayerDownload.x` (moved from `tweak/Sources/Native/Player/PlayerDownload.x`)
- `harness/vitrine/test.sh`, `harness/vitrine/test_vitrine_ports.py`
- `scripts/phase6-chroma-disposition.py`

Modified:
- `tweak/Sources/Shared/Pixie/PixieDownloads.h`, `PixieDownloads.m`, `PixieSettings.m`,
  `OfflineLyrics.x`, `OfflineLyricsStore.swift`
- `tweak/Sources/Shared/AdBlock/AdNetwork.x`
- `tweak/Sources/App/Pages.m`
- `tweak/Makefile`
- `scripts/pipeline.sh`, `scripts/verify-pixie.py`, `scripts/pixie-report.py`, `scripts/branding-audit.py`
- `harness/pixie/test_pixie.py`
- `vendor/vitrine-pixie/NativeDownloads/tools/export_release_materials.py`
- `vendor/vitrine-pixie/SPOTIUM-INTEGRATION.md`

Documentation outputs:
- `outputs/phase6-chroma-disposition.json`, `outputs/phase6-unified-feature-matrix.md`
- `outputs/phase6-licensing-decision.md`, `outputs/phase6-component-inventory.md`
- `outputs/phase6-completion-report.md`, `outputs/test-results.md` (Phase 6 section)
- `outputs/licensing-redistribution-review.md` (Phase 6 addendum)
- `docs/research/pixie/pixie-integration-review.md`, `docs/research/pixie/pixie-integration-architecture.md`
- `docs/research/pixie/spotify-compatibility-matrix.md`
- `docs/research/vitrine/vitrine-porting-status.md`
- `docs/research/phase6-progress-log.md`
- `SPOTIUM-IMPLEMENTATION-RECORD.md` (Phase 6 section)
