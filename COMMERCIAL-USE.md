# Licensing, authorized successor status and commercial use

**Status: root licence is GPL-3.0; Spotium is the authorized successor to PwEevee; distribution is
still not authorized.** This file is an engineering record, not legal advice. It was last updated
after the Phase 11 owner-approved GPL-3.0 root alignment and a review of the PwEevee README
authorized-successor declaration. The exact declaration wording and the full scope are in
[NOTICE.md](NOTICE.md); the provenance classification is in
[docs/detailed/licensing-and-provenance/third-party-components.md](docs/detailed/licensing-and-provenance/third-party-components.md) and
[outputs/licensing-redistribution-review.md](outputs/licensing-redistribution-review.md) §8.

## Authorized successor to PwEevee

The PwEevee README publicly declares Spotium the authorized successor and grants an additional
permission. The declaration was added in PwEevee commit
[`2c8494ce1bc66baac672149524b42986f4b8ea6e`](https://github.com/codeboy2012/PwEevee/commit/2c8494ce1bc66baac672149524b42986f4b8ea6e)
on 20 December 2026. It is present in the PwEevee README at HEAD
`1c58f499b4e4566588814f6627eceb1c4fc06c34` and the local `pweevee/main` ref
`84116d8009efad31614cca56208215539abf582c`. The authoritative README wording is:

> **Spotium is an authorized successor project to PwEevee.** The copyright holder, `codeboy2012`, grants Spotium additional permission to use, copy, modify, adapt, and distribute eligible PwEevee code under Spotium's applicable licensing terms, notwithstanding the GNU General Public License version 3.
>
> This additional permission applies only to code for which `codeboy2012` holds the necessary copyright or licensing authority. Third-party contributions, dependencies, and components remain subject to their respective licences and obligations. Existing rights granted to PwEevee users under the GNU GPL-3.0 remain unchanged.

Scope:

- The permission covers **eligible PwEevee code only** — code for which `codeboy2012` holds the
  necessary copyright or licensing authority. The README declaration is project-level; it does not
  itself prove ownership of any individual file.
- It does **not** relicense or reduce the rights of third-party contributions, dependencies and
  components. They remain under their own licences and obligations.
- Existing GPL-3.0 rights granted to PwEevee users remain unchanged. This is an additional
  permission, not a general relicensing, waiver or restriction of PwEevee releases.
- It is not a blanket licence for the Spotium tree. Chroma/upstream `spoti.pw` lineage files whose
  rights are not established, Taurus/Taurus-identical material, and anything else `codeboy2012`
  does not control are outside its scope.

## What the repository says now

- The tracked root [LICENSE](LICENSE) is the **GNU General Public License version 3.0** (GPL-3.0):
  674 lines, 35,149 bytes, SHA-256
  `3972dc9744f6499f0f9b2dbf76696f2ae7ad8af9b23dde66d6af86c9dfb36986`. It is byte-identical to the
  verified upstream `codeboy2012/PwEevee` `LICENSE` at commit
  `1c58f499b4e4566588814f6627eceb1c4fc06c34` and to `vendor/vitrine-pixie/LICENSE`.
- [NOTICE.md](NOTICE.md) records the additional permission, its exact wording, the scope limits, the
  code categories and the open provenance questions. It supplements the root licence and does not
  replace it.
- Newly developed Spotium code is distributed under GPL-3.0 unless a file or component states
  another licence. Contributions are accepted under [CLA.md](CLA.md). Known inherited PwEevee code
  that current records identify as owner-authorized is credited to PwEevee and used under the
  additional permission; the current Spotium terms are also GPL-3.0.
- `vendor/vitrine-pixie/` (the required Pixie Download Manager 1.5 engine), ported Vitrine modules
  (`tweak/Sources/Shared/Fonts/`, `tweak/Sources/Core/SGSpotifyBuild.h`,
  `tweak/Sources/Shared/ListeningStats/`, `tweak/Sources/Shared/Player/KeyCommands.*`) and the
  adapted Pixie host files are **GPL-3.0** under their own terms and keep their attribution
  headers and notices. They are third-party components; the successor permission does not cover or
  relicense them.
- Other vendored components keep their own licences (see the table below). Their notices were not
  removed or relicensed.
- The earlier Phase 5–6 reports (`outputs/licensing-redistribution-review.md` §1–6 and
  `outputs/phase6-licensing-decision.md`) correctly record the PolyForm Strict state at that time.
  They remain history; the Phase 11 addendum and §8 of the licensing review, plus
  `outputs/phase11-completion-report.md`, record the alignment and successor review.
- The compiled Chroma 1.2.0/1.3.0 reference IPAs and kit remain compiled-only artifacts from a
  PolyForm Strict lineage. Neither the root alignment nor the successor permission grants rights
  to reuse or redistribute them. Tracked files inherited from the Chroma/upstream `spoti.pw`
  lineage need a per-file provenance review before redistribution.
- Source-header review: `tweak/Sources` and `extension` contain no PolyForm Strict header; adapted
  Vitrine files keep their GPL-3.0 attribution; the 10 adapted PwEevee files start with
  `Reused from PwEevee 3.6.2 (owner-authorized; see LOCKED-FEATURE-IMPORT-PLAN.md)`; newly
  developed Spotium files generally have no per-file licence header. The in-app Licenses page
  names Spotium's GPL-3.0 licence and keeps the libbs2b and WDL notices; it is not an exhaustive
  component list. No source header was changed by this review.

## How the code categories are licensed

| Category | Licence / status | Evidence and handling |
|---|---|---|
| Newly developed Spotium code | GPL-3.0 under the root `LICENSE` unless a file states otherwise | Spotium-specific app, UI, scripts, docs and tests written by `codeboy2012` and contributors under the CLA. No blanket claim is made that every unmarked file has had a separate ownership audit. |
| Inherited PwEevee code where `codeboy2012` holds the necessary rights | PwEevee GPL-3.0 provenance; distributed in Spotium under Spotium's applicable terms (currently GPL-3.0), relying on the additional permission where needed | 10 documented adapted files: `AudioEffectsPresets.{h,m}`, `AudioEffectsPresetsPage.m`, `SGDSPBalance.m`, `AutoEq.m` and `LyricsTranslation.{h,m}`, `CloudTranslation.{h,m}`, `SavedTranslations.m`. Their headers and `docs/detailed/historical-development-reports/SPOTIUM-IMPLEMENTATION-RECORD.md` record the reuse. PwEevee users keep GPL-3.0 rights. |
| Other PwEevee, Taurus or Taurus-identical material | Not eligible under the successor permission | 407 PwEevee↔Taurus byte-identical files were recorded in the earlier audit; no reliable licence resolves Taurus. Held and excluded. |
| Third-party GPL-3.0 components | Their own GPL-3.0 terms; not relicensed by the successor permission | Pixie Download Manager / Vitrine-Pixie engine, Vitrine-adapted host files, EeveeSpotify lineage. Keep licences and attribution headers. |
| Third-party permissive or unclear components | Their own terms | libbs2b (MIT), WDL EEL2 (zlib-style), stb_vorbis (MIT option), Cloudflare Quick Tunnel (MIT OR Apache-2.0), AutoEq data (MIT, runtime), AutoFLEX (no licence file). |
| Chroma / upstream `spoti.pw` lineage and reference artifacts | Rights not individually established; compiled Chroma binaries are PolyForm Strict reference only | Do not copy or redistribute the compiled Chroma artifacts or claim their rights under the root alignment or successor permission. |
| Spotify, Apple, Shazam and external tools | Their own terms | Not licensed or distributed by Spotium. |

## Remaining unresolved provenance questions

1. Per-file ownership and eligibility for inherited PwEevee code beyond the 10 documented files:
   the public declaration sets the scope but does not confirm ownership file by file.
2. Which tracked files descend from the Chroma/upstream `spoti.pw` lineage and whether the
   shared-ownership basis covers any of them; the compiled Chroma artifacts are not covered.
3. The exact Pixie 1.5 source delta relative to the v1.4 snapshot in
   `vendor/vitrine-pixie/SOURCE.md` (`patches/vitrine-pixie.patch` and `source-manifest.json` are
   absent).
4. The licence of the optional AutoFLEX inspector package (it ships no licence file).
5. A complete third-party notice and corresponding-source bundle plus any legal review needed
   before distribution.

Until those are resolved and an accepted buildable foundation exists, **do not distribute, push,
tag, publish or release builds**. Selling or relicensing the combined tree is not authorized by
this document, and this file grants no rights.

## Third-party material and where it lives

| Material | Licence | Location | Notes |
|---|---|---|---|
| Chroma / upstream tweak lineage | Rights not individually established; compiled Chroma binaries are PolyForm Strict reference only | tracked history/source and `out/` reference IPAs/kit | Root GPL-3.0 alignment and successor permission do not relicense this lineage; see [NOTICE.md](NOTICE.md) |
| PwEevee (upstream predecessor) | GPL-3.0; additional permission for eligible owner-controlled code (see [NOTICE.md](NOTICE.md)) | upstream `codeboy2012/PwEevee`; 10 adapted files listed above | PwEevee's third-party components remain under their own terms |
| Pixie Download Manager 1.5 | GPL-3.0 | `vendor/vitrine-pixie/` | Engine licence in `vendor/vitrine-pixie/LICENSE`; built IPAs embed `PixieExportLicenses/GPL-3.0.txt` |
| Vitrine-adapted host files | GPL-3.0 | `tweak/Sources/Shared/Pixie/`, `Shared/ListeningStats/`, `Shared/Player/KeyCommands.*`, `Shared/Fonts/`, `Core/SGSpotifyBuild.h` | Attribution headers must stay |
| EeveeSpotify lineage | GPL-3.0 upstream; no copy in the current tree | — | Earlier vendor path no longer exists; references remain in architecture history |
| libbs2b | MIT | `vendor/audio/libbs2b/` | `COPYING` kept |
| WDL EEL2 | zlib-style | `vendor/audio/wdl/` | `LICENSE` kept |
| stb_vorbis | MIT option | inside `vendor/vitrine-pixie/NativeDownloads/vendor/` | Notice in `M4A-NOTICES.md` |
| cloudflare-quick-tunnel-rs v0.3.1 + Spotium wrapper | MIT OR Apache-2.0; wrapper MIT | `vendor/cloudflare-tunnel/` | Upstream licences and third-party notices kept |
| AutoFLEX inspector | package ships no licence file | `vendor/com.hopeless.autoflex_0.0.1_iphoneos-arm.deb` | Optional FLEX build inspector; not part of the release tweak |
| AutoEq headphone data | MIT | fetched at runtime by `Shared/AudioEffects/AutoEq.m` | Attribution in source |

Pixie's earlier vendor directory and the former extension/Downloads directory do not exist; Pixie
now lives in `vendor/vitrine-pixie/` plus `tweak/Sources/Shared/Pixie/`. See
[Third-party components](docs/detailed/licensing-and-provenance/third-party-components.md) for the complete map.

## What distribution would require

Distribution requires a complete corresponding-source offer for the GPL-3.0 work, preservation of
`NOTICE.md` and all third-party notices, resolution of the provenance questions above, any needed
legal review, and an accepted buildable Spotium/Chroma foundation. The root GPL-3.0 licence and
the successor permission do not supply missing authorized build inputs, clear third-party
provenance or relicense excluded material. Until then, **do not distribute, push, tag, publish or
release builds**. This file grants no rights.
