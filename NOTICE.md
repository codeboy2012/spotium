# Spotium licensing notice

This file records the licensing arrangement for the Spotium repository. It explains the root
[LICENSE](LICENSE), the PwEevee authorized-successor declaration and the limits of that permission.
It is an engineering record, not legal advice.

## Authorized successor to PwEevee

Spotium is the authorized successor project to [PwEevee](https://github.com/codeboy2012/PwEevee).
The PwEevee README records the copyright holder's additional permission. The declaration was
added in PwEevee commit
[`2c8494ce1bc66baac672149524b42986f4b8ea6e`](https://github.com/codeboy2012/PwEevee/commit/2c8494ce1bc66baac672149524b42986f4b8ea6e)
on 20 December 2026. It is present in the PwEevee README at HEAD
`1c58f499b4e4566588814f6627eceb1c4fc06c34` and in the local `pweevee/main` ref
`84116d8009efad31614cca56208215539abf582c`. The exact wording from the PwEevee README is:

> **Spotium is an authorized successor project to PwEevee.** The copyright holder, `codeboy2012`, grants Spotium additional permission to use, copy, modify, adapt, and distribute eligible PwEevee code under Spotium's applicable licensing terms, notwithstanding the GNU General Public License version 3.
>
> This additional permission applies only to code for which `codeboy2012` holds the necessary copyright or licensing authority. Third-party contributions, dependencies, and components remain subject to their respective licences and obligations. Existing rights granted to PwEevee users under the GNU GPL-3.0 remain unchanged.

Source: <https://raw.githubusercontent.com/codeboy2012/PwEevee/HEAD/README.md>. The local
`~/Documents/PwEevee-main/README.md` snapshot predates this declaration and does not contain it.

### Scope of the additional permission

- **Eligible PwEevee code only.** The permission covers PwEevee code for which `codeboy2012` holds
  the necessary copyright or licensing authority. The README declaration is a project-level
  statement; it does not by itself prove ownership of any individual file.
- **No automatic relicensing of third-party material.** Third-party contributions, dependencies
  and components stay under their own licences and obligations. The permission does not relicense
  them or reduce their terms.
- **GPL-3.0 rights stay intact.** Existing rights granted to PwEevee users under GPL-3.0 remain
  unchanged. This is an additional permission, not a general relicensing, waiver or restriction
  of PwEevee releases.
- **Not a blanket licence for the whole tree.** The permission does not cover Chroma/upstream
  `spoti.pw` lineage files whose rights are not established, Taurus or Taurus-identical files, or
  any other material `codeboy2012` does not control.

## Root licence and code categories

The root [LICENSE](LICENSE) is the verbatim **GNU General Public License version 3.0** (GPL-3.0)
text: 674 lines, 35,149 bytes, SHA-256
`3972dc9744f6499f0f9b2dbf76696f2ae7ad8af9b23dde66d6af86c9dfb36986`. It is byte-identical to
upstream PwEevee's `LICENSE` and `vendor/vitrine-pixie/LICENSE`. This notice supplements the root
licence; it does not replace it.

| Category | Licence / status | Notes |
|---|---|---|
| Newly developed Spotium code | GPL-3.0 under the root `LICENSE`, unless a file or component states another licence | Contributed under the [CLA](CLA.md) (assignment, or exclusive licence where assignment is not possible, plus the owner's right to license under any terms). Keep copyright notices where present. |
| Inherited PwEevee code where `codeboy2012` holds the necessary rights | PwEevee GPL-3.0 provenance; used and distributed in Spotium under Spotium's applicable terms (currently root GPL-3.0), relying on the additional permission where needed | Credit PwEevee and keep its GPL-3.0 notices. PwEevee users keep their GPL-3.0 rights to PwEevee releases. The 10 documented adapted files are listed below. |
| Other PwEevee, Taurus or Taurus-identical material | Not eligible under the successor permission | Ownership/provenance is not established (407 PwEevee↔Taurus identical files recorded in the Phase 5/6 audit). Held and excluded; not imported. |
| Third-party GPL-3.0 components | Their own GPL-3.0 terms; not relicensed by the root alignment or successor permission | Pixie Download Manager / Vitrine-Pixie engine, Vitrine-adapted host files and EeveeSpotify lineage. Keep their headers, licence files and notices. |
| Third-party permissive or unclear components | Their own terms | libbs2b (MIT), WDL EEL2 (zlib-style), stb_vorbis (MIT option), Cloudflare Quick Tunnel (MIT OR Apache-2.0; Spotium wrapper MIT), AutoEq data (MIT, fetched at runtime) and AutoFLEX (package ships no licence file). |
| Chroma / upstream `spoti.pw` lineage and compiled reference artifacts | Rights not individually established; compiled Chroma IPAs/kit remain PolyForm Strict reference only | The root GPL-3.0 alignment and successor permission do not establish rights in this lineage or its compiled artifacts. Do not copy or redistribute them without separate permission. |
| Spotify, Apple, Shazam and build tools | Their own terms | Not licensed by Spotium or PwEevee. |

### Documented inherited PwEevee files

Current provenance records identify 10 adapted PwEevee 3.6.2 files as owner-authorized:

- `tweak/Sources/Shared/AudioEffects/AudioEffectsPresets.h`
- `tweak/Sources/Shared/AudioEffects/AudioEffectsPresets.m`
- `tweak/Sources/Shared/AudioEffects/AudioEffectsPresetsPage.m`
- `tweak/Sources/Shared/AudioEffects/SGDSPBalance.m`
- `tweak/Sources/Shared/AudioEffects/AutoEq.m`
- `tweak/Sources/Shared/LyricsTranslation/LyricsTranslation.h`
- `tweak/Sources/Shared/LyricsTranslation/LyricsTranslation.m`
- `tweak/Sources/Shared/LyricsTranslation/CloudTranslation.h`
- `tweak/Sources/Shared/LyricsTranslation/CloudTranslation.m`
- `tweak/Sources/Shared/LyricsTranslation/SavedTranslations.m`

Each file starts with `Reused from PwEevee 3.6.2 (owner-authorized; see LOCKED-FEATURE-IMPORT-PLAN.md)`.
`docs/detailed/historical-development-reports/SPOTIUM-IMPLEMENTATION-RECORD.md` records their integration. This list is based on the existing
provenance records; it is not a new per-file legal ownership audit. `AutoEq.m` also carries the
MIT notice for AutoEq data, which is fetched at runtime and not bundled. No other PwEevee file is
claimed as eligible by this notice. Four additional P9 candidates in the plan were not imported
because the group needs Taurus-identical core files and unlicensed model weights.

## Individual headers and third-party notices

- Adapted Vitrine files keep their `GPL-3.0` attribution headers. Adapted PwEevee files keep the
  `Reused from PwEevee 3.6.2 (owner-authorized; see LOCKED-FEATURE-IMPORT-PLAN.md)` header. No
  `tweak/Sources` or `extension` file carries a PolyForm Strict header. Newly developed Spotium
  source files generally have no per-file licence header; the root `LICENSE` and this notice
  govern them unless a file states otherwise.
- Third-party licence files are preserved: `vendor/vitrine-pixie/LICENSE`,
  `vendor/audio/libbs2b/COPYING`, `vendor/audio/wdl/LICENSE`,
  `vendor/cloudflare-tunnel/upstream/LICENSE-APACHE`,
  `vendor/cloudflare-tunnel/upstream/LICENSE-MIT` and
  `vendor/vitrine-pixie/NativeDownloads/vendor/M4A-NOTICES.md`. The in-app Licenses page
  (`tweak/Sources/App/About/Licenses.m`) embeds these texts verbatim and lists Spotium's GPL-3.0
  notice plus every bundled third-party library with a tracked licence file: Pixie/Vitrine-Pixie
  (GPL-3.0), libbs2b (MIT), WDL EEL2 (zlib), stb_vorbis (M4A notices) and Cloudflare Quick Tunnel
  (upstream MIT and Apache-2.0). The Spotium C ABI wrapper for the Cloudflare tunnel is MIT
  (`vendor/cloudflare-tunnel/Cargo.toml`, `README.md`); no separate wrapper licence file is tracked,
  so the page shows the upstream files. Deliberate exclusions from the page are the optional
  debug-only AutoFLEX package (not in the standard build), AutoEq data (fetched at runtime, not
  bundled), and Apple/Spotify system libraries and build tools.
- Do not remove or alter copyright notices, attribution headers or third-party licence files.

## Open provenance questions

1. Per-file ownership and eligibility for inherited PwEevee code beyond the 10 documented files.
   The public declaration sets the scope but does not confirm ownership file by file.
2. Rights in tracked files inherited from the Chroma/upstream `spoti.pw` lineage.
3. The exact Pixie 1.5 source delta relative to the v1.4 snapshot in
   `vendor/vitrine-pixie/SOURCE.md` (`patches/vitrine-pixie.patch` and `source-manifest.json` are
   absent).
4. The licence of the optional AutoFLEX inspector
   (`vendor/com.hopeless.autoflex_0.0.1_iphoneos-arm.deb`).
5. A complete corresponding-source/notice bundle and legal review before distribution.

Distribution is not authorized while these questions and the canonical foundation blocker remain.
See [COMMERCIAL-USE.md](COMMERCIAL-USE.md),
[docs/detailed/licensing-and-provenance/third-party-components.md](docs/detailed/licensing-and-provenance/third-party-components.md) and the
[licensing review](outputs/licensing-redistribution-review.md) (§8).
