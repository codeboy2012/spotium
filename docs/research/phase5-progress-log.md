# Phase 5 progress log — Vitrine, Pixie and Chroma integration

Timezone: UTC. Read-only audits and local tests; no commits/pushes/installs. Pre-existing
workspace baseline: branch `main`, HEAD `031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716`.

| Time (UTC) | Phase | Completed work / evidence |
|---|---|---|
| 2026-12-21 (earlier audit phase) | A–E | Three read-only subagents produced `docs/research/vitrine/vitrine-source-audit.md`, `docs/research/pixie/ipa-and-artifact-inventory.md`, `outputs/phase5-ipa-inventory.json` and `docs/research/pixie/pixie-implementation-and-provenance.md`; confirmed Vitrine HEAD `25deb9a…`, Pixie 1.5 source, PwEevee Pixie 1.2 artifact IPA-009, Pixie 1.4 IPA-015, Taurus 9.1.90 IPA-005/010/012 not the Pixie build. |
| 2026-12-21T21:0x | F | Vendored `vendor/vitrine-pixie` (363 files, 3.8 MB) with GPL-3.0 licence/notices; wrote `SPOTIUM-INTEGRATION.md`; adapted build identity and About footer only. |
| 2026-12-21T21:0x | F | Added Spotium host bridges: `PixieDownloads`, `PixieSettings`, `PixieNetwork`, `PixieArtistMenu`, `PlayerDownload`, `OfflineLyrics.x`, `OfflineLyricsStore.swift`; wired `ModSettings.x`, `AdNetwork.x`, `KaraokeSource.x`, `LyricsSources.{h,m}`, `Lyrics.h`, `SpeedPitch*`, `tweak/Makefile` (sqlite3). |
| 2026-12-21T21:0x | F/G | Added default-on Pixie pipeline (`--no-pixie` escape), `scripts/pixie-report.py`, `scripts/verify-pixie.py`, `scripts/phase5-chroma-disposition.py`; added `harness/pixie/{test.sh,test_pixie.py,test-build.sh}`. |
| 2026-12-21T21:0x | G | `sh scripts/check-layers.sh` exit 0; `bash -n scripts/pipeline.sh` exit 0; branding audit self-test 11 passed and audit exit 0 after narrow rules; upstream Pixie Python tests (compare_patterns 4, offline_success_layout 11, offline_library_package 3) passed. |
| 2026-12-21T21:0x | G | `select_target.py`: 9.1.90 → exit 0 profile `fbce22c17e1b…`; 9.2.4 (`outputs/Spotium-v4-test.ipa`) → exit 0 discovered `d7a6a3ae1b3a3f7c9f9029d39340d28e` in 10.0 s; 9.2.8 stock → exit 3 in 29.5 s. |
| 2026-12-21T21:08 | G | Tweak package build with Pixie host files: `gmake package` exit 0 (`tweak/packages/com.spotipw_3.6.2_iphoneos-arm.deb`, 2,640,702 B, SHA-256 prefix `91d12fff…`); Swift `OfflineLyricsStore.swift` compiled. |
| 2026-12-21T21:2x | F/G | Experimental `/tmp` Pixie build test: first run exposed build-report capture (stdout `::warning::` lines) and UUID hyphen normalization; added `scripts/pixie-report.py` and normalized UUID comparison in `verify-pixie.py`. |
| 2026-12-21T21:3x | G | Re-ran `sh harness/pixie/test-build.sh` on a `/tmp` copy of `outputs/Spotium-v4-test.ipa`: **PASSED** exit 0. `out.ipa` sha256 `f47e7cb2…962966`; `SpotifyAudioProbe.dylib` 2,234,512 B arm64, 9 exports, `LC_LOAD_DYLIB` linked to executable UUID `D7A6A3AE-1B3A-3F7C-9F90-29D39340D28E`; report flags native_limits, key_request_mode, offline_backup, offline_lyrics, audio_export and native_observation applied/present. Temp removed by trap; canonical `outputs/Spotium-v4-test.ipa` unchanged. |
| 2026-12-21T21:18 | G | Final checks: `harness/pixie/test.sh` exit 0 (8 tests, 43.367s); `check-layers.sh`, syntax checks, branding self-test (11 cases) exit 0; foundation gate exit 4 (fail-closed, not bypassed); reference hashes unchanged. |
| 2026-12-21T21:2x | H | Wrote Phase 5 architecture/compat docs, unified feature matrix + 85-ID disposition JSON, component inventory, licensing/provenance, final test results and `outputs/phase5-completion-report.md`; branding audit exit 0 after narrow rules for Phase 5 audit-only files. |
