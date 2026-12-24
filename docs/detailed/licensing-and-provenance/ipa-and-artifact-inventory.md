# Spotium v4 Phase 5 — IPA and Pixie artifact inventory

> **Historical provenance record.** This page preserves the provenance and implementation record from the Pixie/Vitrine integration period. Some statements, paths and licence states below describe the state at that time and are superseded by the current root [NOTICE.md](../../../NOTICE.md), [COMMERCIAL-USE.md](../../../COMMERCIAL-USE.md), [third-party components](third-party-components.md) and [licensing review](../../../outputs/licensing-redistribution-review.md). Do not treat old paths or pre-alignment licence statements as current.


Date: 2026-12-21. Read-only inventory; no reference IPA, extracted tree, or source file was modified, renamed, or deleted. All temporary extraction was done under `/tmp/inv_phase5` and removed. Machine-readable data: `outputs/phase5-ipa-inventory.json` (stable IDs `IPA-001`..`IPA-017`).

Workspace baseline at inspection: branch `main`, HEAD `031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716`, with pre-existing modified/untracked worktree changes left untouched. Vitrine source was reviewed from a temporary clone at `/tmp/vitrine-audit`, commit `25deb9a6c40ed23696f982c8744a3b7daf0757a8`.

## Master inventory

| ID | File | Bytes | SHA-256 | Spotify version (build) | Main executable UUID | Injected dylibs | Pixie / AudioProbe |
|---|---|---:|---|---|---|---|---|
| IPA-001 | `~/Desktop/PwEevee UI's/chroma-1.3.0.ipa` | 174,006,779 | `84ddd8664da1c2a9455c19be20e3da9db9a6366f8ec746633ec97a3c462c83dc` | 9.2.8 (920802985) | `2A0F170D-0BCB-3011-9AA4-C7830F500060` | SpotifyGlassAppGroups.dylib, SpotifyGlassAutoMix.dylib, SpotifyGlassAutoMix26.dylib, spotifyglass.dylib | — |
| IPA-002 | `~/Desktop/PwEevee UI's/chroma-1.3.0-no-duo.ipa` | 174,006,779 | `84ddd8664da1c2a9455c19be20e3da9db9a6366f8ec746633ec97a3c462c83dc` | 9.2.8 (920802985) | `2A0F170D-0BCB-3011-9AA4-C7830F500060` | SpotifyGlassAppGroups.dylib, SpotifyGlassAutoMix.dylib, SpotifyGlassAutoMix26.dylib, spotifyglass.dylib | — |
| IPA-003 | `~/Desktop/PwEevee UI's/chroma-1.3.0-only-duo.ipa` | 174,006,779 | `e2590cd822701d5a33f150fd90e2344e860853fa17b168b03d0d7e729bce0e4c` | 9.2.8 (920802985) | `2A0F170D-0BCB-3011-9AA4-C7830F500060` | SpotifyGlassAppGroups.dylib, SpotifyGlassAutoMix.dylib, SpotifyGlassAutoMix26.dylib, spotifyglass.dylib | — |
| IPA-004 | `~/Desktop/PwEevee UI's/chroma-1.3.0-pweevee.ipa` | 169,101,738 | `8c69b6bb57ccbe8acfd1e1ed12c539309500c2bb0d50e9c2c37d84757f4be396` | 9.2.8 (920802985) | `2A0F170D-0BCB-3011-9AA4-C7830F500060` | SpotifyGlassAppGroups.dylib, SpotifyGlassAutoMix.dylib, SpotifyGlassAutoMix26.dylib, spotifyglass.dylib | — |
| IPA-005 | `~/Desktop/PwEevee UI's/9tmvx3.ipa` | 138,223,149 | `6928cdfdad92a400534ee2ce91d0b8263a9fd405e9fac626867bca9502d2bcb7` | 9.1.90 (919002269) | `FBCE22C1-7E1B-3E0D-9BE8-66FF9291943E` | SpotifyAudioProbe.dylib, SpotifyGlassAppGroups.dylib, spotifyglass.dylib | Pixie 1.2 (trimmed) (AudioProbe) |
| IPA-006 | `~/Documents/Spotium/out/chroma-1.3.0.ipa` | 174,006,779 | `23b7fa30cbe5bcec8f48e358db4e099f0604d0d04309cf384bb4cb1bbea2ed29` | 9.2.8 (920802985) | `2A0F170D-0BCB-3011-9AA4-C7830F500060` | SpotifyGlassAppGroups.dylib, SpotifyGlassAutoMix.dylib, SpotifyGlassAutoMix26.dylib, spotifyglass.dylib | — |
| IPA-007 | `~/Documents/Spotium/out/chroma-1.2.0.ipa` | 168,720,658 | `7648319ad2c2f260bc945c1782e7149d6675e5e86fa02aa076e35151902ff9f3` | 9.2.4 (920402656) | `D7A6A3AE-1B3A-3F7C-9F90-29D39340D28E` | SpotifyGlassAppGroups.dylib, SpotifyGlassAutoMix.dylib, SpotifyGlassAutoMix26.dylib, spotifyglass.dylib | — |
| IPA-008 | `~/Documents/Spotium/outputs/Spotium-v4-test.ipa` | 155,270,196 | `9a613853649ecd685626bb0ed3ac96bc3f08102559c6a95d4e4f8878fe863c00` | 9.2.4 (920402656) | `D7A6A3AE-1B3A-3F7C-9F90-29D39340D28E` | SpotifyGlassAppGroups.dylib, spotifyglass.dylib | — |
| IPA-009 | `~/Downloads/PwEevee-3.6.2.ipa` | 223,886,012 | `f6ded79bb52ebeb66274c34d5d71ddda20589033e4ba252fd97cfa5918cba0d0` | 9.2.4 (920402656) | `D7A6A3AE-1B3A-3F7C-9F90-29D39340D28E` | EeveeSpotify.dylib, PwEeveeTurkish.dylib, SpotifyAudioProbe.dylib, SpotifyGlassAppGroups.dylib, spotifyglass.dylib | Pixie 1.2 (trimmed) (AudioProbe) |
| IPA-010 | `~/Downloads/Taurus v0.60.6.ipa` | 138,223,149 | `6928cdfdad92a400534ee2ce91d0b8263a9fd405e9fac626867bca9502d2bcb7` | 9.1.90 (919002269) | `FBCE22C1-7E1B-3E0D-9BE8-66FF9291943E` | SpotifyAudioProbe.dylib, SpotifyGlassAppGroups.dylib, spotifyglass.dylib | Pixie 1.2 (trimmed) (AudioProbe) |
| IPA-011 | `~/Downloads/chroma-1.2.0.ipa` | 168,720,658 | `340e82b838040dedba825eeaa6076be3346e641a60afe6e42e135251cf417dc8` | 9.2.4 (920402656) | `D7A6A3AE-1B3A-3F7C-9F90-29D39340D28E` | SpotifyGlassAppGroups.dylib, SpotifyGlassAutoMix.dylib, SpotifyGlassAutoMix26.dylib, spotifyglass.dylib | — |
| IPA-012 | `~/Downloads/SpotifyIPAs/9.1.90-base-modded.ipa` | 138,223,149 | `6928cdfdad92a400534ee2ce91d0b8263a9fd405e9fac626867bca9502d2bcb7` | 9.1.90 (919002269) | `FBCE22C1-7E1B-3E0D-9BE8-66FF9291943E` | SpotifyAudioProbe.dylib, SpotifyGlassAppGroups.dylib, spotifyglass.dylib | Pixie 1.2 (trimmed) (AudioProbe) |
| IPA-013 | `~/Downloads/SpotifyIPAs/9.1.90-base.ipa` | 153,481,523 | `409601a58953818eea17edb92963d10256ae6fcf00c69954105e5becc08ec296` | 9.1.90 (919002269) | `FBCE22C1-7E1B-3E0D-9BE8-66FF9291943E` | — | — |
| IPA-014 | `~/Downloads/SpotifyIPAs/9.1.90-clean.ipa` | 153,481,523 | `409601a58953818eea17edb92963d10256ae6fcf00c69954105e5becc08ec296` | 9.1.90 (919002269) | `FBCE22C1-7E1B-3E0D-9BE8-66FF9291943E` | — | — |
| IPA-015 | `~/Downloads/SpotifyIPAs/EeveePrebuilt-Unpatched_bab99bf-9.2.2.ipa` | 132,997,534 | `486645eb31b3cb619eab9ef99f45cf165d30c18afdc0b5bf49c7fc51228ac2e6` | 9.2.2 (920202587) | `BEDF0071-845D-39BB-B2D0-96F9A8095E66` | EeveeSpotify.dylib, SpotifyAudioProbe.dylib | Pixie 1.4 (AudioProbe) |
| IPA-016 | `~/Downloads/SpotifyIPAs/com.spotify.client_v9.2.4_und3fined.ipa` | 165,540,314 | `0cbca7e6761c71cb98ce87fd0d0f427d043a2c462842f7c581358ed587cf9793` | 9.2.4 (920402656) | `D7A6A3AE-1B3A-3F7C-9F90-29D39340D28E` | — | — |
| IPA-017 | `~/Downloads/SpotifyIPAs/com.spotify.client_v9.2.8_und3fined.ipa` | 169,137,134 | `7d624cbd31176e53d5cea3253f56d41c04aaa5279d35d5fafdb59124533fb87b` | 9.2.8 (920802985) | `2A0F170D-0BCB-3011-9AA4-C7830F500060` | — | — |

All main executables and injected dylibs are thin `arm64`. All app bundles use `com.spotify.client` and `CFBundleExecutable` `Spotify`; app bundle minimum OS is 16.1 except `IPA-015` (15.0 in `Info.plist`, main executable load command `minos 16.1`). ZIP entry counts include directories.

## Key finding: which artifacts carry Pixie Download Manager

There is no single exclusively-Pixie IPA. Three artifact families carry a Pixie Download Manager engine, and one of them (Taurus) is easy to misidentify:

| Artifact(s) | Package identity | Pixie component and evidence | Pixie version / build | License files in IPA | Classification |
|---|---|---|---|---|---|
| **IPA-009** `PwEevee-3.6.2.ipa` | PwEevee 3.6.2, Spotify 9.2.4 (920402656) | `Frameworks/SpotifyAudioProbe.dylib` (536,992 B, SHA-256 `89b13671…5562`) contains `SAPPwEeveeBridge`, `PwEevee Downloads 3.6.2 (Patchs_and_Fixs)`, `pixie_build` format `%s-v1.2`, profile descriptor `9.2.4:d7a6a3ae…:no-trace`; `spotifyglass.dylib` has “Pixie Download Manager” and “Pixie Exports” strings; `PwEevee-main/extension/Downloads/README.md` names **Pixie Download Manager** v1.2 trimmed for PwEevee with a verified 9.2.4 profile. | 1.2 trimmed; `pixie_build` = `%s-v1.2` (i.e. `9.2.4-v1.2` at runtime) | No embedded `PixieExportLicenses` (source has `LICENSE-Pixie-GPL-3.0`); export engine is trimmed out | **The PwEevee-built Pixie artifact.** Matches its release doc exactly (same size and SHA-256) |
| **IPA-015** `EeveePrebuilt-Unpatched_bab99bf-9.2.2.ipa` | EeveeSpotify 7.5.1 + Pixie, Spotify 9.2.2 (920202587) | `SpotifyAudioProbe.dylib` (2,233,584 B, SHA-256 `86346a11…b86b`) has `pixie_build` `9.2.2-v1.4-eevee-7.5.0-tg-build001`, `PixieExportFormat`, `SAPExport*`, `SAPDownloadsSettings`, `SAPOfflineDevicesSettings`, `SAPOfflineLibrary*`; `PixieExportLicenses/M4A-NOTICES.md` (1,308 B, SHA-256 `42345ecf…0fe2b`) is embedded. Local `EeveeSpotifyReincarnated-Master/NativeDownloads/provenance-pixie-v1.4.json` declares Pixie 1.4. | 1.4 full companion with Eevee integration and export | `PixieExportLicenses/M4A-NOTICES.md` only (no full GPL text inside IPA) | **The full upstream Pixie 1.4 artifact.** Prebuilt/test-tagged build (`tg-build001`); exact source rebuild not proven |
| **IPA-005 / IPA-010 / IPA-012** (byte-identical: `9tmvx3.ipa`, `Taurus v0.60.6.ipa`, `9.1.90-base-modded.ipa`) | Taurus 0.60.6, Spotify 9.1.90 (919002269) | `SpotifyAudioProbe.dylib` (537,296 B, SHA-256 `bccc52a4…20cd4`) is a trimmed Pixie v1.2 engine with `SAPTaurusBridge`, `pixie_build` `9.1.90-v1.2`, `pixie_*`/`PixieSupportLog` strings; `taurus-main/extension/Downloads/README.md` states it is Pixie v1.2 taken from Vitrine-Pixie and trimmed for Taurus. Taurus `spotifyglass.dylib` has “Pixie Download Manager”/”Glongq/Vitrine-Pixie” strings. | 1.2 trimmed; `9.1.90-v1.2` | No embedded `PixieExportLicenses` (Taurus source carries `LICENSE-Pixie-GPL-3.0`) | **Taurus 0.60.6, not the PwEevee/Spotium Pixie build or Chroma.** Its AudioProbe component is Pixie-derived, so `9tmvx3.ipa` is not “Pixie-free”, but it is not the PwEevee Pixie IPA. |

The other 12 artifacts have no Pixie engine or markers: the six Chroma 1.3.0 payloads (`IPA-001`–`004`, `IPA-006`), the two Chroma 1.2.0 payloads (`IPA-007`, `IPA-011`), `Spotium-v4-test.ipa` (`IPA-008`), and the four clean Spotify bases (`IPA-013`, `IPA-014`, `IPA-016`, `IPA-017`).

Pixie vs Taurus/AudioProbe points to keep separate:

- Taurus/AudioProbe is the *Taurus package’s* trimmed v1.2 engine with `SAPTaurusBridge`; it is not the PwEevee bridge (`SAPPwEeveeBridge`), not the Eevee 1.4 companion, and not Chroma’s `spotifyglass.dylib`/AutoMix helpers.
- PwEevee’s engine is also trimmed v1.2, but for Spotify 9.2.4 with `SAPPwEeveeBridge` and PwEevee’s own Mod Settings page (`SAPPwEeveeBridge`, not `SAPTaurusBridge`).
- Only the EeveeSpotify prebuilt (`IPA-015`) embeds the full Pixie 1.4 export stack, offline library, device manager and M4A notices.
- Chroma AutoMix helpers (`SpotifyGlassAutoMix*.dylib`) and stock Local Files have no connection to Pixie.

## Artifact families and payload equivalence

### Chroma 1.3.0 (compiled-only, no source tree)

- `IPA-001` `Desktop/PwEevee UI's/chroma-1.3.0.ipa` and `IPA-002` `...-no-duo.ipa`: byte-identical, SHA-256 `84ddd866…c83dc`, 174,006,779 B.
- `IPA-003` `...-only-duo.ipa`: SHA-256 `e2590cd8…0e4c`, 174,006,779 B. All 1,258 entries have identical content (CRC/size) to `IPA-001`; 7 entry timestamps are 30 s later.
- `IPA-006` `Documents/Spotium/out/chroma-1.3.0.ipa`: SHA-256 `23b7fa30…a2ed29`, 174,006,779 B. All 1,258 entries have identical content to `IPA-001`; 7 timestamps differ.
- `IPA-004` `...-pweevee.ipa`: SHA-256 `8c69b6bb…be396`, 169,101,738 B. All entries match `IPA-001` except `Frameworks/spotifyglass.dylib`: 18,967,008 B, SHA-256 `728020664c80b505774388f35d6ec764165dccae215e96a5f30aeb83f727c0f5` (vs 19,059,088 B / `597068a7…d63198`).
- Common Chroma 1.3.0 payload: Spotify 9.2.8 (920802985), main executable 263,437,840 B SHA-256 `61b2f59d…c75f4`, UUID `2A0F170D-0BCB-3011-9AA4-C7830F500060`; helpers `SpotifyGlassAppGroups.dylib` (68,976 B, `b6ae7437…3ea2`), `SpotifyGlassAutoMix.dylib` (116,576 B, `b49bcab6…c69a`), `SpotifyGlassAutoMix26.dylib` (84,560 B, `46fc3b59…cb58`); extensions include `SpotifyGlassLinks.appex` (`com.spotify.client.links`, 66,752 B) and `SpotifyGlassLiveActivity.appex` (`com.spotify.client.liveactivity`, 492,048 B) plus five stock appex. `spotifyglass.dylib` is 19,059,088 B (`597068a7…d63198`), UUID `16688E95-877B-3642-B58F-E15EA4657260`; strings identify 1.3.0-beta.4. 206 Chroma/SGAppIcon PNG entries among 222 `.png` entries; 41 alternate icons. No `SpotifyAudioProbe.dylib`, no Pixie, no Taurus entries. No Chroma 1.3.0 source exists; correspondence: compiled-only reference.

### Chroma 1.2.0 (compiled-only)

- `IPA-007` `out/chroma-1.2.0.ipa` (`7648319a…ff9f3`, 168,720,658 B) and `IPA-011` `Downloads/chroma-1.2.0.ipa` (`340e82b8…7dc8`, same size): identical payload across 1,240 entries; 6 timestamps differ.
- Spotify 9.2.4 (920402656), main executable 258,220,864 B SHA-256 `4dc570c4…80d0`, UUID `D7A6A3AE-1B3A-3F7C-9F90-29D39340D28E`; `spotifyglass.dylib` 15,251,296 B SHA-256 `73dfc87e…4d9c` (1.2.0 strings); same three helper dylibs as C13; 5 appex including `SpotifyGlassLiveActivity.appex`; 41 alternate icons; no Links appex, no Pixie/AudioProbe. No Chroma 1.2 source tree.

### Taurus 0.60.6 on Spotify 9.1.90

- `IPA-005` `Desktop/PwEevee UI's/9tmvx3.ipa`, `IPA-010` `Downloads/Taurus v0.60.6.ipa` and `IPA-012` `Downloads/SpotifyIPAs/9.1.90-base-modded.ipa` are byte-identical: 138,223,149 B, SHA-256 `6928cdfd…bcb7`.
- Spotify 9.1.90 (919002269), main executable 232,829,312 B SHA-256 `ad1704ad…f6cb`, UUID `FBCE22C1-7E1B-3E0D-9BE8-66FF9291943E`.
- Dylibs: `spotifyglass.dylib` 4,053,696 B `94e622a4…4632` (Taurus 0.60.6 identity/update URLs), `SpotifyAudioProbe.dylib` 537,296 B `bccc52a4…20cd4` (Pixie v1.2 trimmed, `SAPTaurusBridge`, `pixie_build` `9.1.90-v1.2`, UUID `D12EEDCD-377B-38D5-B4B8-A8F9F97B6663`), legacy `SpotifyGlassAppGroups.dylib` 86,592 B `64f238e1…89dd`.
- Extensions: `TaurusOpenSpotify.appex` (`com.spotify.client.TaurusOpenSpotify`) and `SpotifyGlassLiveActivity.appex` plus 4 stock appex. 8 alternate icons; no Chroma icons.
- Local `taurus-main` snapshot is version 0.60.5 (not 0.60.6) and has `extension/Downloads` Pixie v1.2 source; exact 0.60.6 rebuild is not proven.

### PwEevee 3.6.2 and Spotium test build

- `IPA-009` `Downloads/PwEevee-3.6.2.ipa`: 223,886,012 B, SHA-256 `f6ded79b…a0d0` (exact match to `PwEevee-main/RELEASE-3.6.2.md`). Spotify 9.2.4 (920402656), main 252,314,288 B `0ac2bcec…44a8`. Dylibs: `spotifyglass.dylib` 3,891,504 B `d6e74fec…6062` (PwEevee 3.6.2); `EeveeSpotify.dylib` 4,895,184 B `0168ebc9…e0a2` (v7.5.1, UUID `9012AFC2-FD71-3C69-B246-A021219F7DCE`); `PwEeveeTurkish.dylib` 228,624 B `d62597bf…6aa0`; `SpotifyAudioProbe.dylib` 536,992 B `89b13671…5562` (Pixie v1.2 trimmed, `SAPPwEeveeBridge`, 9.2.4 profile, UUID `7FAB2703-2373-31C6-904B-E238ED435833`); `SpotifyGlassAppGroups.dylib` 104,192 B `3f76a2e5…3324`. Extensions: `PwEeveeOpenSpotify.appex` (`com.spotify.client.PwEeveeOpenSpotify`), `SpotifyGlassLiveActivity.appex` (3.6.2), 4 stock appex. 49 alternate icons; `EeveeSpotify.bundle` present; no Pixie export license files.
- `IPA-008` `outputs/Spotium-v4-test.ipa`: 155,270,196 B, SHA-256 `9a613853…3c00`. Spotify 9.2.4 (920402656), main 253,776,288 B `95f00320…f9df`. Dylibs: `spotifyglass.dylib` 8,554,192 B `9bebbd46…e0a2` (Spotium 3.6.2) and `SpotifyGlassAppGroups.dylib` 86,704 B `2c4bc739…d848`. Extensions: built `SpotifyGlassLinks.appex` (68,240 B), `SpotifyGlassLiveActivity.appex` (423,616 B), 4 stock appex. 73 alternate icons; 296 app-root PNGs. No Pixie, no AudioProbe, no EeveeSpotify. Source: workspace output from earlier phase; rebuild currently blocked by the foundation gate.

### EeveeSpotify + Pixie 1.4 prebuilt (Spotify 9.2.2)

- `IPA-015` `Downloads/SpotifyIPAs/EeveePrebuilt-Unpatched_bab99bf-9.2.2.ipa`: 132,997,534 B, SHA-256 `486645eb…2e6`. Spotify 9.2.2 (920202587), `Info.plist` minimum OS 15.0 (executable `minos 16.1`), main 250,176,992 B `211fd833…c0f8`, UUID `BEDF0071-845D-39BB-B2D0-96F9A8095E66`.
- Dylibs: `EeveeSpotify.dylib` 4,900,928 B `57a28026…f8d3` (v7.5.1); `SpotifyAudioProbe.dylib` 2,233,584 B `86346a11…b86b` (Pixie 1.4, UUID `C21FF9AD-C69C-366A-BC6D-A1AA0B0BA9D3`, build `9.2.2-v1.4-eevee-7.5.0-tg-build001`). CydiaSubstrate framework present. Extension: `OpenSpotifySafariExtension.appex` (`com.spotify.client.OpenSpotify.Extension`); no Live Activity appex. 34 alternate icons; `EeveeSpotify.bundle`; `PixieExportLicenses/M4A-NOTICES.md`.
- Source: `EeveeSpotifyReincarnated-Master/NativeDownloads` has Pixie 1.4 source and targets 9.2.0/9.2.2; provenance says Eevee 7.5.0 while control/binary say 7.5.1; the `tg-build001` tag means exact rebuild is not proven.

### Clean Spotify bases

- `IPA-013` `9.1.90-base.ipa` = `IPA-014` `9.1.90-clean.ipa`: 153,481,523 B, SHA-256 `409601a5…c296`, Spotify 9.1.90, UUID `FBCE22C1-…943E`, 4 stock extensions; clean.
- `IPA-016` `com.spotify.client_v9.2.4_und3fined.ipa`: 165,540,314 B, SHA-256 `0cbca7e6…f9793`, Spotify 9.2.4, UUID `D7A6A3AE-…D28E`; clean.
- `IPA-017` `com.spotify.client_v9.2.8_und3fined.ipa`: 169,137,134 B, SHA-256 `7d624cbd…fb87b`, Spotify 9.2.8, UUID `2A0F170D-…0060`; clean (main hash differs from Chroma host as expected).

## Source snapshots located

| Source path | State | Pixie version claimed | License |
|---|---|---|---|
| `/tmp/vitrine-audit/vendor/vitrine-pixie/NativeDownloads` | Vitrine clone `25deb9a6…`; `SOURCE.md` says snapshot v1.4 based on Vitrine beta.16 `36d3b38e…`; code/docs/target file (`targets/spotify-9.1.90.json` has `pixie_version: 1.5`, 92 production sources) implement Pixie 1.5 features (code-shape builds on 9.2.8/9.2.10, offline backup/lyrics, export). | 1.4 snapshot / 1.5 code — discrepancy recorded, not resolved | GPL-3.0 (`vendor/vitrine-pixie/LICENSE`) |
| `~/Documents/EeveeSpotifyReincarnated-Master/NativeDownloads` | Pixie 1.4 source (186 src files), targets `spotify-9.2.0.json`, `spotify-9.2.2.json`; `provenance-pixie-v1.4.json`; whole tree control 7.5.1. No `.git`. | 1.4 | GPL-3.0 |
| `~/Documents/PwEevee-main/extension/Downloads` | Pixie v1.2 trimmed for PwEevee (53 src files), 9.1.90 + 9.2.4 profiles; README and bridge source; snapshot has release 3.6.2 doc matching IPA-009. No `.git`. | 1.2 trimmed | GPL-3.0 (`LICENSE-Pixie-GPL-3.0`) |
| `~/Documents/taurus-main/extension/Downloads` | Pixie v1.2 trimmed for Taurus (9.1.90), `TaurusBridge.m`; snapshot version 0.60.5 while IPA is 0.60.6. No `.git`. | 1.2 trimmed | GPL-3.0 (`LICENSE-Pixie-GPL-3.0`) |
| `~/Documents/Spotium` | Workspace HEAD `031be5d`, version.txt 3.6.2; before Phase 5 work no Pixie source/integration and no `SpotifyAudioProbe`; test IPA `IPA-008` has no Pixie. | n/a | `LICENSE` = PolyForm Strict 1.0.0; untracked `COMMERCIAL-USE.md` claims GPL-3.0 (pre-existing conflict) |

## Source correspondence summary

| Artifact(s) | Status | Basis |
|---|---|---|
| IPA-009 | Yes (release match) | PwEevee release doc publishes this exact SHA-256/size; `PwEevee-main` contains matching Pixie v1.2 Downloads source and Mod Settings UI. Rebuild not run. |
| IPA-015 | Partial | Pixie 1.4 source + 9.2.0/9.2.2 targets + EeveeSpotify 7.5.1 tree exist, but test tag `tg-build001` and 7.5.0/7.5.1 provenance mismatch prevent exact rebuild proof. |
| IPA-005/010/012 | Partial (Taurus 0.60.6) | `taurus-main` is 0.60.5 with Pixie v1.2 Downloads; exact 0.60.6 source/build not present. |
| IPA-008 | Partial (workspace output) | Built from earlier workspace state; current rebuild blocked by foundation gate; no Pixie. |
| IPA-001/002/003/004/006, IPA-007/011 | None | Chroma 1.2.0/1.3.0 are compiled-only; no matching source tree. |
| IPA-013/014/016/017 | n/a (clean bases) | Stock decrypted Spotify base IPAs. |

## Limitations and what could not be determined

- Static inspection only: no IPA was installed, launched, or executed, and no runtime behavior, signing validity, or service entitlement was tested.
- Executable and dylib identities come from Info.plist, Mach-O load commands, and embedded strings; a matching version string does not prove exact build reproducibility from a source snapshot.
- No clean Spotify 9.2.2 base IPA is present for byte comparison with the EeveePrebuilt 9.2.2 main executable; its UUID BEDF0071-845D-39BB-B2D0-96F9A8095E66 is recorded as observed.
- Source correspondence for PwEevee-3.6.2.ipa is supported by the release doc SHA-256; EeveePrebuilt/IPA-015 and Taurus/IPA-005 have only partial source correspondence (Pixie 1.4 snapshot targets 9.2.0/9.2.2 with tg-build001 tag; taurus-main is 0.60.5, not 0.60.6). No Git history was present in those extracted snapshots.
- The Vitrine clone at /tmp/vitrine-audit is a temporary review clone (main 25deb9a6...); its vendor/vitrine-pixie/SOURCE.md (v1.4 snapshot) and docs/target files (Pixie 1.5 features/version) disagree, so both are recorded and not resolved here.
- The exact set of files changed by Chroma/PwEevee relative to stock was not re-derived here; prior forensics covers that. Only requested identity/integrity metadata was collected.

Additional per-artifact fields (dylib hashes, extension bundle IDs, Mach-O UUIDs, icon counts, embedded resource paths) are in `outputs/phase5-ipa-inventory.json`.
