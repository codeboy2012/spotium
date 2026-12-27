# Third-party components, provenance and attribution map

Spotium contains original code, adapted upstream code and vendored components under several
licences. This page is a technical attribution and provenance map, **not legal advice**. See the
root [NOTICE.md](../../../NOTICE.md) for the PwEevee authorized-successor declaration and its scope,
[COMMERCIAL-USE.md](../../../COMMERCIAL-USE.md) for the practical licensing status, and
`outputs/licensing-redistribution-review.md` §8 for the review record. Distribution is still not
authorized while provenance questions and the canonical foundation blocker remain.

## Provenance classification

| Class | Examples / known files | Rights and licence status | Evidence and handling |
|---|---|---|---|
| Newly developed Spotium code | Spotium-specific UI, features, scripts, docs and tests with no upstream reuse header | GPL-3.0 under the root `LICENSE` unless a file states otherwise; contributions under the CLA | Phase records identify independent Spotium work. No blanket claim is made that every unmarked file received a separate ownership audit. |
| Inherited PwEevee code documented as owner-authorized | 10 adapted files: `tweak/Sources/Shared/AudioEffects/AudioEffectsPresets.h`, `tweak/Sources/Shared/AudioEffects/AudioEffectsPresets.m`, `AudioEffectsPresetsPage.m`, `SGDSPBalance.m`, `AutoEq.m`; `tweak/Sources/Shared/LyricsTranslation/LyricsTranslation.h`, `tweak/Sources/Shared/LyricsTranslation/LyricsTranslation.m`, `CloudTranslation.h`, `CloudTranslation.m`, `SavedTranslations.m` | PwEevee GPL-3.0 provenance; owner-authorized per existing provenance records and the PwEevee README additional permission; distributed in Spotium under the current GPL-3.0 root | The files start with `Reused from PwEevee 3.6.2 (owner-authorized; see docs/detailed/historical-development-reports/LOCKED-FEATURE-IMPORT-PLAN.md)`; `docs/detailed/historical-development-reports/SPOTIUM-IMPLEMENTATION-RECORD.md` records the adaptation. The README declaration does not itself prove per-file ownership; eligibility is limited to code `codeboy2012` holds rights in. Existing GPL-3.0 rights of PwEevee users are unchanged. |
| Other PwEevee, Taurus or Taurus-identical material | 407 PwEevee↔Taurus byte-identical files recorded in the earlier audit; four additional P9 candidates in the plan | Not eligible under the successor permission; Taurus licence unresolved | Held and excluded; not copied. Do not treat the successor permission as covering these files. |
| Third-party GPL-3.0 components | Pixie Download Manager 1.5 engine (`vendor/vitrine-pixie/`), Vitrine-adapted host files, EeveeSpotify lineage | Their own GPL-3.0 terms and attribution; the successor permission does not relicense them | Keep headers, `vendor/vitrine-pixie/LICENSE`, `SOURCE.md`, `M4A-NOTICES.md` and the built-IPA `PixieExportLicenses/` notices. |
| Third-party permissive or unclear components | libbs2b (MIT), WDL EEL2 (zlib-style), stb_vorbis (MIT option), Cloudflare Quick Tunnel (MIT OR Apache-2.0; wrapper MIT), AutoEq data (MIT), AutoFLEX (no licence file) | Each keeps its own terms; AutoFLEX terms unresolved | Keep licence files and notices; check terms before redistributing. |
| Chroma / upstream `spoti.pw` lineage and reference artifacts | Early tracked source/history; compiled `out/chroma-1.2.0.ipa`, `out/chroma-1.3.0.ipa` and `out/spoti.pw-1.2.0-kit.zip` | Rights in tracked lineage files are not individually established; compiled Chroma artifacts remain PolyForm Strict reference only; not covered by the successor permission | Historical credits retained. Do not copy or redistribute compiled Chroma artifacts; per-file provenance review is an open prerequisite. |
| Spotify, Apple, Shazam and external build tools | Spotify app/marks, Apple frameworks/services, ShazamKit, Theos, cyan, Node.js, etc. | Their own terms | Not licensed or redistributed by Spotium/PwEevee. |

## Inventory

| Component | Where | Licence / attribution | Notes |
|---|---|---|---|
| PwEevee (upstream predecessor) | `codeboy2012/PwEevee`; 10 adapted files under `tweak/Sources/Shared/AudioEffects/` and `tweak/Sources/Shared/LyricsTranslation/` | **GPL-3.0** (`LICENSE` matches Spotium); README additional permission for eligible owner-controlled code, recorded in [NOTICE.md](../../../NOTICE.md) | Scope limited to code `codeboy2012` holds the necessary rights in; third-party PwEevee material stays under its own terms; existing GPL-3.0 rights unchanged |
| Chroma / upstream tweak lineage | Tracked source/history on `main`; historical credits in source | Rights not individually established; compiled Chroma 1.2.0/1.3.0 binaries remain PolyForm Strict reference only | Upstream switched from GPL-3.0 to PolyForm Strict at commit `f44abdf…` (2026-09-23); root GPL-3.0 alignment does not establish rights in this lineage |
| Pixie Download Manager 1.5 engine (Vitrine-Pixie) | `vendor/vitrine-pixie/` | **GPL-3.0** (`vendor/vitrine-pixie/LICENSE`, SHA-256 `3972dc97…`); `SOURCE.md` describes the snapshot origin | Required and default-on; built to `SpotifyAudioProbe.dylib` and injected. Provenance gap: `patches/vitrine-pixie.patch` and `source-manifest.json` named in `SOURCE.md` are absent; target profiles/builder identify engine version 1.5 |
| Vitrine adaptations | `Shared/Fonts/*`, `Core/SGSpotifyBuild.h`, `Shared/ListeningStats/*`, `Shared/Pixie/*`, `Shared/Player/KeyCommands.*`, plus GPL-marked files in `Shared/AdBlock/AdNetwork.x`, `Shared/Lyrics/KaraokeSource.x`, `Shared/LyricsSources/LyricsSources.{h,m}`, `Shared/Lyrics/Lyrics.h`, `Shared/LyricsSources/AMLL.m` and `Shared/LyricsSources/SpicyLyrics.m` | **GPL-3.0**, Vitrine commit `25deb9a6c40ed23696f982c8744a3b7daf0757a8` (AMLL/Spicy Lyrics adapted from Vitrine, `github.com/My-Name-Is-Jeff/vitrine`); headers retained | Treat functionally coupled Pixie bridge files as GPL-covered until reviewed. Spicy Lyrics is used through its Developer Platform API on the user's own key and its terms require naming the provider and crediting/linking community sync makers and uploaders; the required credit is shown and linked in the lyrics view. AMLL TTML DB data (`github.com/amll-dev/amll-ttml-db`) is CC0 |
| Glassify lyrics adaptations | `Shared/LyricsSources/QQMusic.m`, `Shared/LyricsSources/KuGou.m`, `Shared/LyricsSources/LrcLib.m` (shared LRC result helper), `Shared/LyricsSources/LyricsExtraParsers.{h,m}` (matching and parser helpers) | **GPL-3.0**, Glassify (`github.com/MVTTSUN/glassify`), commit `9b72b51` (2026-10-11); headers retained | QQ Music, KuGou and part of LRCLIB are adapted for Spotium from Glassify. Do not remove the MVTTSUN/glassify contributor attribution or the GPL-3.0 headers |
| PetitLyrics protocol reference (Lyra) | `Shared/LyricsSources/PetitLyrics.m`, `Shared/LyricsSources/LyricsExtraParsers.{h,m}` | Spotium implementation is independent; the public protocol and sheet layout were documented by the **MIT-licensed Lyra** PetitLyrics decoder | No Lyra or Vitrine code is copied; the MIT reference note is kept in the source header |
| EeveeSpotify / EeveeSpotifyReincarnated lineage | Referenced/adapted inside vendored Pixie source and adapted store | **GPL-3.0** attribution retained in engine/source notices | Do not remove upstream headers |
| libbs2b (crossfeed) | `vendor/audio/libbs2b/` | **MIT** (`vendor/audio/libbs2b/COPYING`) | Static library for audio effects; source and licence preserved |
| WDL EEL2 (Liveprog) | `vendor/audio/wdl/` | **zlib-style** licence (`vendor/audio/wdl/LICENSE`) | EEL2 scripts run as portable bytecode, no JIT |
| eel2-parser | `vendor/audio/eel2-parser/` | Upstream licence/notice in directory (not re-audited in Phase 8) | Used by Liveprog tooling/parser |
| stb_vorbis | Embedded in Pixie export stack (`vendor/vitrine-pixie/NativeDownloads/vendor/M4A-NOTICES.md`) | **MIT** option; notice file copied into built IPAs | `scripts/verify-pixie.py` checks the notice file and full GPL-3.0 text |
| Cloudflare Quick Tunnel engine | `vendor/cloudflare-tunnel/` (upstream crate v0.3.1 per README, Spotium C ABI wrapper) | **MIT OR Apache-2.0** (upstream); wrapper **MIT** | Built by tweak Makefile; Rust 1.86+; used only when Web Player's optional public link is enabled. Keep upstream licence files |
| AutoFLEX inspector | `vendor/com.hopeless.autoflex_0.0.1_iphoneos-arm.deb` | No licence file in the package | Optional debug/FLEX helper (`make build`/`FLEX=1`), not part of release tweak behavior; attribute `hopeless`/FLEX. Do not redistribute without checking terms |
| AutoEq headphone data | Fetched at runtime from AutoEq (`jaakkopasanen/AutoEq`) | **MIT** (data); attribution in source/UI | Not bundled; cached under Caches for a month |
| Apple frameworks and system libraries | System SDKs | Apple terms | No redistribution |
| Theos, cyan, Pillow, Node.js, zlib/libiconv/etc. | Build/runtime tools | Their own licences | External tools; not vendored except listed libraries |

## Attribution obligations in the tree

- The root `LICENSE` (verbatim GPL-3.0 since Phase 11) and [NOTICE.md](../../../NOTICE.md) are kept;
  attribution headers, copyright notices and third-party licence files are preserved.
- Glassify (GPL-3.0; MVTTSUN/glassify contributors) keeps its headers in the adapted lyric
  providers; Vitrine (GPL-3.0) keeps its headers in the Vitrine-adapted lyric providers. The
  in-app, README and NOTICE credits name Glassify (MVTTSUN), Spicy Lyrics, AMLL (via Vitrine),
  PetitLyrics/Lyra and the EeveeSpotify lineage alongside the existing credits, and all credited
  people and projects remain listed; no credited person or contributor was removed.
- GPL-3.0 files must keep their headers and the full licence text. `vendor/vitrine-pixie/LICENSE`
  is the engine's GPL text. Any distributed IPA must include `PixieExportLicenses/GPL-3.0.txt` and
  `PixieExportLicenses/M4A-NOTICES.md` (checked by `scripts/verify-pixie.py`).
- `vendor/audio/libbs2b/COPYING`, `vendor/audio/wdl/LICENSE`, the WDL EEL2 notice, the
  `cloudflare-tunnel` upstream licence/README and the M4A notices must travel with any binary that
  includes the corresponding code. A complete corresponding-source bundle for GPL components is
  not present and is a release prerequisite.
- `Mod > Licenses` embeds those texts verbatim in the tweak through
  `tweak/Sources/Shared/Legal/SGLicenseTexts.h` and `tweak/Sources/Shared/Legal/SGLicenseTexts.m`,
  generated from the tracked files by
  `scripts/generate-license-texts.py`. `harness/phase21` checks the embedded bytes and SHA-256
  against the source files; the page is host/simulator checked only. The page covers every bundled
  third-party library with a tracked licence file and lists the EeveeSpotify lineage with the root
  GPL-3.0 text; the README acknowledgement and `NOTICE.md` credit the same lineage. The Spotium
  Cloudflare wrapper's MIT attribution is declared in `vendor/cloudflare-tunnel/Cargo.toml` and
  `README.md` (no separate wrapper licence file is tracked). Optional debug-only AutoFLEX,
  runtime-fetched AutoEq data and system/build tools are not bundled in the page (see `NOTICE.md`).
- Do not remove the name/attribution comments from adapted files. Branding audit
  (`scripts/branding-audit.py`) allows legacy names only in documented attribution/historical
  contexts.
- Reference IPAs, Apple Music/Spotify binaries and Chroma compiled artifacts are **not**
  third-party source for redistribution; they are test evidence only.

## Credit and licence status after Phase 11 and the successor review

- The root `LICENSE` is GPL-3.0 (owner-approved alignment with upstream PwEevee, matching
  `vendor/vitrine-pixie/LICENSE`). The root and Pixie/Vitrine licence conflict recorded in Phase 6
  is resolved at the licence level. That alignment does not relicense third-party or
  uncertain-provenance code.
- Spotium is the authorized successor to PwEevee. The PwEevee README grants Spotium additional
  permission for **eligible** PwEevee code only, where `codeboy2012` holds the necessary copyright
  or licensing authority; the exact declaration and the 10 documented adapted files are in
  [NOTICE.md](../../../NOTICE.md). The permission is not a general relicensing, leaves third-party
  terms untouched and does not change PwEevee users' GPL-3.0 rights.
- Pixie/Vitrine and the adapted host files remain GPL-3.0; the engine is required and default-on,
  so a build that includes Pixie carries GPL-3.0 obligations (source offer, notices, no further
  restrictions).
- Other vendored parts (MIT, zlib, Apache-2.0/MIT, stb_vorbis, AutoFLEX) keep their own licence
  and notice obligations; the AutoFLEX licence is still unclear.
- Remaining provenance questions (per-file eligibility beyond the documented 10 files, Chroma-era
  file rights, the Pixie 1.5 source delta, AutoFLEX) and the missing complete source/notice bundle
  mean **distribution is not authorized** yet. Nothing here is legal advice.

## Related documents

- [NOTICE.md](../../../NOTICE.md)
- [COMMERCIAL-USE.md](../../../COMMERCIAL-USE.md)
- [Vitrine integration](vitrine-integration.md)
- [Pixie architecture](../architecture/pixie.md)
- [Packaging and installation](../architecture/packaging-and-installation.md)
- [Phase 6 licensing decision](../../../outputs/phase6-licensing-decision.md)
- [Licensing and redistribution review](../../../outputs/licensing-redistribution-review.md)
- [Phase 11 completion report](../../../outputs/phase11-completion-report.md)
- [Phase 7 component inventory](../../../outputs/phase7-component-inventory.md)
