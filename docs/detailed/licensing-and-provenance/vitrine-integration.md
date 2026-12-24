# Vitrine integration

Spotium reuses selected Vitrine code and the Vitrine-Pixie engine under **GPL-3.0**, preserving
attribution. Vitrine is at commit `25deb9a6c40ed23696f982c8744a3b7daf0757a8` (`1.0.0-beta.24`)
per `outputs/phase6-licensing-decision.md` and `outputs/phase7-component-inventory.md`. This page
summarises what is ported, what is held, and the licence implications. Detailed Phase 5–7 records
remain in `outputs/` and `docs/detailed/research-and-evidence/pixie/`, `docs/detailed/research-and-evidence/vitrine/`.

## Ported or adapted

| Area | Files | Feature ID | Origin / licence | Status |
|---|---|---|---|---|
| Pixie Download Manager 1.5 engine | `vendor/vitrine-pixie/**` | Pixie infrastructure | Vitrine-Pixie / upstream Pixie Manager lineage; GPL-3.0 (`vendor/vitrine-pixie/LICENSE`) | Vendored, preflighted and built by the pipeline as `SpotifyAudioProbe.dylib`; required/default-on; build blocked by foundation gate in Phase 8 |
| Pixie host integration | `tweak/Sources/Shared/Pixie/` (plus `OfflineLyrics*` below) | Pixie | Adapted from Vitrine/Pixie host code; GPL-3.0 attribution in files | Implemented; Phase 7 hardened (single settings factory, main-thread guard, metadata validation, timeout clamp); runtime unverified |
| Offline lyrics bridge/store | `tweak/Sources/Shared/Pixie/OfflineLyrics.x`, `OfflineLyricsStore.swift` | Pixie / lyrics | Adapted; GPL-3.0 attribution retained | Implemented; depends on `SAPOfflineLyricsPatched`; runtime unverified |
| Pixie-specific network integration | `tweak/Sources/Shared/AdBlock/AdNetwork.x` (Pixie calls) and bridges in `Shared/Lyrics/KaraokeSource.x`, `Shared/LyricsSources/LyricsSources.{h,m}`, `Shared/Lyrics/Lyrics.h` | Pixie / lyrics | Functionally coupled to GPL engine; treat as GPL-covered until reviewed | Implemented; static only |
| App fonts | `tweak/Sources/Shared/Fonts/` | Fonts | Ported from Vitrine `Shared/Fonts`; GPL-3.0 | Phase 6 port; static/host tests; runtime unverified |
| 9.2 architecture helper | `tweak/Sources/Core/SGSpotifyBuild.h` | Compatibility | Ported from Vitrine `Core/SGSpotifyBuild.h`; GPL-3.0 | Used for 9.2 network shapes; host/static |
| Listening stats | `tweak/Sources/Shared/ListeningStats/` | CH-DA-04 | Adapted from Vitrine `Shared/ListeningStats`; GPL-3.0 | Phase 7; host tests for play log/export; runtime unverified. Log at `Application Support/Spotium/Listening.tsv`, export `Streaming_History_Audio_Spotium.json`, marker `spotium_counted` (legacy `vitrine_counted` read) |
| Hardware keyboard shortcuts | `tweak/Sources/Shared/Player/KeyCommands.x` | CH-EI-09 | Adapted from Vitrine `Shared/KeyCommands/KeyCommands.x`; GPL-3.0 | Phase 7; static + 3-reference-IPA symbol check; runtime unverified |
| Environment warnings (concept only) | `tweak/Sources/App/Onboarding/EnvironmentWarning.m` | CH-EI-11 | Spotium-native implementation based on the Vitrine warning concept | Phase 7; static; runtime unverified |

## Held / not ported

From `docs/detailed/research-and-evidence/vitrine/vitrine-porting-status.md` and Phase 7 records: Vitrine's Kit and other
modules outside the list above are **not** ported. Held items include app language tables,
settings search, Profile, and other Vitrine UI modules whose Kit dependencies are absent. CH-MI-05
is marked `implemented_in_vitrine_reusable` (a reference exists, not a Spotium port). No new
Vitrine modules were ported in Phase 8.

## Attribution and licence status

- Every adapted file keeps the GPL-3.0 notice and Vitrine commit attribution in its header.
  `vendor/vitrine-pixie/` keeps its full GPL-3.0 `LICENSE`, `SOURCE.md` and vendor notices; the
  built IPA verification (`scripts/verify-pixie.py`) requires both the full GPL-3.0 text and
  `PixieExportLicenses/M4A-NOTICES.md`.
- Phase 11 aligned the root tracked `LICENSE` to **GPL-3.0** with owner approval (exact PwEevee
  GPL-3.0 text), so the root and Vitrine/Pixie licences now agree. Attribution headers and notices
  are preserved. Distribution is still not authorized while provenance questions are open; see
  [COMMERCIAL-USE.md](../../../COMMERCIAL-USE.md), `outputs/phase6-licensing-decision.md` (historical
  Phase 6 record) and `outputs/phase11-completion-report.md`. Nothing in this document is legal
  advice.
- `harness/vitrine/test.sh` (5 checks) guards attribution/licence preservation and wiring of the
  ported modules.

## Tests and verification

| Check | Result |
|---|---|
| `sh harness/vitrine/test.sh` | 5/5 pass (Phases 6–8; see `outputs/test-results.md` §13) |
| `sh harness/pixie/test.sh` | 18/18 pass; covers Pixie host hardening, target profiles, default-on/escape hatch and offline-lyrics rules |
| Reference binary class checks | Static presence checks in `harness/pixie/test_pixie.py` on 9.1.90/9.2.4/9.2.8 executables |
| Engine build + `scripts/verify-pixie.py` | Could not run in Phase 8: pipeline blocked at foundation gate. Phase 6 temporary build tests (not canonical) passed for profiles; recorded in `outputs/test-results.md` §11 |
| Device verification | **None.** All ported features unverified on a device |

## Related documents

- [Third-party components](third-party-components.md)
- [Pixie architecture](../architecture/pixie.md)
- [Vitrine porting status](../research-and-evidence/vitrine/vitrine-porting-status.md)
- [Vitrine source audit](../research-and-evidence/vitrine/vitrine-source-audit.md)
- [Feature matrix](../verification/feature-matrix.md)
- [Phase 7 component inventory](../../../outputs/phase7-component-inventory.md)
