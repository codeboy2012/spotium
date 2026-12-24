# Licensing and Redistribution Review — Chroma 1.3.0 Reconstruction

**Date:** 21 December 2026
**Scope:** Licensing and redistribution assessment for rebuilding Spotium v4 from Chroma 1.3.0, reusing the supplied kit, re-branding Chroma, and integrating PwEevee/Spotium code.
**Nature:** Engineering provenance/licence review from files in the workspace. It is not legal advice. No licence text was modified in Phase 5. Sections 1–6 are the historical Phase 5 assessment; the Phase 11 addendum (§7) records the owner-approved root GPL-3.0 alignment, and §8 records the verified PwEevee README authorized-successor declaration, scope and provenance classification.

## 1. Verdict

**Reconstructing and redistributing a Spotium v4 IPA built from the compiled Chroma 1.3.0 artifacts is not licensed by any grant in this workspace.** No such IPA was built. The primary blockers are:

1. The workspace root `LICENSE` is **PolyForm Strict License 1.0.0** with `Required Notice: Copyright Vojtěch Škopek (https://github.com/skopevoj/spoti.pw)`. Its copyright licence permits noncommercial/personal use but **excludes distributing the software and making changes or new works based on the software**. Re-branding, modifying, repackaging, or redistributing the compiled Chroma code/resource delta is outside that grant absent separate permission.
2. **No Chroma source licence, written permission, or redemption/authorization document** exists in the workspace. The compiled Chroma 1.2.0/1.3.0 IPAs and kit contain no licence file or source.
3. The kit itself has **no patcher, decoder, or licence** for protection profile 1; 42 icon payloads are high-entropy blobs whose declared hashes do not verify. Without the decoder and permission, the payloads cannot be safely extracted or redistributed.
4. `COMMERCIAL-USE.md` in the dirty worktree says Spotium is GPL-3.0 and refers to `LICENSE`, but the actual `LICENSE` file is PolyForm Strict. That pre-existing conflict was not created or resolved here; it cannot be relied on as a GPL grant for the upstream Chroma code.
5. Chroma Plus/account/cloud features depend on **chroma.pw** services and remote entitlement checks. No service agreement, API contract, or right to operate/bypass those services is provided; disabling or spoofing remote checks is prohibited by the task and unsafe.

## 2. Provenance and licence register

| Material | Evidence | Licence / permission status | Permitted handling in this task |
|---|---|---|---|
| Workspace Spotium repository | `LICENSE` (PolyForm Strict 1.0.0, Required Notice Vojtěch Škopek); `README.md` credits; dirty `COMMERCIAL-USE.md` claiming GPL-3.0 | `LICENSE` governs repository text; forbids distributing/modifying/new works outside personal/noncommercial scope. Conflict with `COMMERCIAL-USE.md` is pre-existing and unresolved. | Preserve existing files, notices, and worktree; do not relicense upstream Chroma code. |
| Chroma 1.3.0 reference IPA (`out/chroma-1.3.0.ipa`) | 1,033 files, compiled `spotifyglass.dylib` + compiled helpers/extensions + 206 icon PNGs; no source/licence inside; audit says private-release lineage | Compiled-only artifact from the spoti.pw / Chroma lineage; no written permission to copy, modify, re-brand, or redistribute. PolyForm Strict terms (if applicable) prohibit distribution and derivative works. | Inspect and hash only; preserve untouched; **do not copy binaries/assets into a release, repackage, or re-brand**. |
| Chroma 1.2.0 reference IPA (`out/chroma-1.2.0.ipa`) and kit (`out/spoti.pw-1.2.0-kit.zip`) | Compiled kit + IPAs; no source; `kit.json` protection profile 1; 54 kit files | Same compiled lineage; kit has no licence, patcher, or decoder. Icon blobs' declared hashes do not match packaged bytes. | Inventory/hash/compare only; preserve untouched. Kit is also the wrong version/target for a 1.3.0 reconstruction. |
| PwEevee/Chroma variant IPA (`~/Desktop/PwEevee UI's/chroma-1.3.0-pweevee.ipa`) | Same members as C13 except main dylib hash/size; no PwEevee classes/strings per binary audit | Same Chroma compiled lineage; no extra permission. | Reference comparison only; not an integrated successor; do not redistribute. |
| Clean Spotify bases (`~/Downloads/SpotifyIPAs/...`) | Decrypted Spotify 9.2.4 / 9.2.8 IPAs supplied by the user | Spotify AB and third-party rights; not licensed by Spotium/PwEevee; not distributed here. | Used only as local comparison/build bases per existing workflow; do not redistribute. |
| Chroma source | Public repo HEAD `031be5d` is 0.22.0-era; `v1.2.0` tag points to 0.22.0 commit `425d68b`; no Chroma 1.2/1.3 source in workspace or refs | Only the 0.22.0 base source is present, under the repository licence; it is not the 1.3.0 implementation and gives no rights to the compiled 1.3.0 delta. | Preserve existing source; do not present 0.22.0 base as Chroma 1.3.0. |
| PwEevee 3.6.2 / upstream successor README | `LICENSE` is GPL-3.0 (SHA-256 `3972dc97…`, same as Spotium root). README commit [`2c8494ce1bc66baac672149524b42986f4b8ea6e`](https://github.com/codeboy2012/PwEevee/commit/2c8494ce1bc66baac672149524b42986f4b8ea6e) (20 December 2026) adds the Spotium authorized-successor declaration, verified in the raw README at PwEevee HEAD `1c58f499b4e4566588814f6627eceb1c4fc06c34` and local `pweevee/main` `84116d8009efad31614cca56208215539abf582c`; the sibling `~/Documents/PwEevee-main` snapshot predates it | GPL-3.0 applies to PwEevee. The README grants Spotium additional permission for **eligible** PwEevee code only, where `codeboy2012` holds the necessary copyright or licensing authority; third-party contributions, dependencies and components keep their own terms; existing GPL-3.0 rights of PwEevee users remain unchanged. It is not a general relicensing. | Eligible owner-controlled PwEevee files may be used and distributed under Spotium's applicable terms; preserve PwEevee credit/notices. Current 10 adapted files are documented as owner-authorized; no other PwEevee file is claimed as eligible. See §8 and [NOTICE.md](../NOTICE.md). |
| PwEevee↔Taurus identical files / Taurus 0.60.5 | Prior records: 407 files byte-identical; Taurus README claims GPL-3.0 but LICENSE is PolyForm Strict 1.0.0; unresolved contradiction | No reliable licence for copying Taurus or Taurus-identical files; PwEevee owner grant does not cover them. Model weights (Vitrine Sing) have no verified licence. | Held/excluded; no Taurus or identical files copied. |
| EeveeSpotify vendored / Pixie Download Manager / autoflex | PwEevee README/COMMERCIAL-USE: EeveeSpotify and Pixie are third-party GPL-3.0; autoflex ships no licence file | Third-party terms; not owned by PwEevee; not covered by owner grant. | Excluded; not copied. |
| PwEevee owner-authorized files already adapted in Spotium | `SPOTIUM-IMPLEMENTATION-RECORD.md`: 10 files — `AudioEffectsPresets.{h,m}`, `AudioEffectsPresetsPage.m`, `SGDSPBalance.m`, `AutoEq.m` and `LyricsTranslation.{h,m}`, `CloudTranslation.{h,m}`, `SavedTranslations.m`; current files differ from PwEevee bytes and start with a PwEevee owner-authorized header | Owner-authorized per existing provenance records and the README declaration; PwEevee GPL-3.0 provenance must be preserved where distributed; the additional permission does not erase third-party terms or change Chroma/Taurus rights. | Preserve existing files and provenance comments; do not extend the claimed eligible set to Chroma binaries or other PwEevee/Taurus files. |
| `vendor/audio` (libbs2b, WDL/EEL2, eel2-parser) | Prior plan: libbs2b MIT (Boris Mikhaylov); WDL/EEL2 zlib-style (Cockos/Nullsoft); eel2-parser spoti.pw code | Third-party licences remain in place; no relicensing by PwEevee grant. | Not modified in this pass; keep notices. |
| `vendor/cloudflare-tunnel` | Existing Spotium Rust static lib; build uses prebuilt libs (cargo/rustc absent here) | Repository's existing vendored component; third-party licence terms travel with it. | Not modified; no new redistribution. |
| AutoEq data | Runtime download from GitHub/jsDelivr; MIT (Jaakko Pasanen) per prior audit | MIT; download only, not bundled | Preserve attribution; no data bundled. |
| Easy/Chroma icons and artwork | Chroma-branded icon families (`ChromaGlass`, `ChromaGlassLight`, `ChromaLiquid`, `DiscoChroma`, `DiscoChromaPrism`, `SpotifyChroma`), 41 icon blobs, previews, Chroma logo assets | No separate licence; part of Chroma compiled artifact; Spotium branding replaces user-facing Chroma artwork with approved Spotium artwork (supplied by project), but Chroma artwork cannot be reused/re-distributed absent permission. | Do not copy Chroma icon binaries/artwork; keep attribution when Chroma functionality is rebranded. |
| Chroma Plus / account / server / models | Compiled endpoint strings (`chroma.pw`, `/api/app/...`), Plus/account pages, model download references; no server/model files or licence in workspace | chroma.pw service and model weights have their own terms, none granted here; no right to bypass entitlement checks. | Preserve gates intact if a future authorized build is made; do not call services or fake entitlement; models not downloaded/bundled. |
| Shazam / Apple services / Spotify marks | ShazamKit framework + Shazam service; Apple frameworks; Spotify app/icons | Third-party terms (Apple, Spotify, Shazam); not licensed by Spotium/PwEevee. | Existing platform usage only; no new redistribution claims. |
| Cloud translation providers / third-party APIs | PwEevee/Spotium `CloudTranslation.m`; providers (Gemini, OpenAI, etc.) | Provider terms/quotas; API keys must stay in Keychain and never be committed/exported. | Already implemented in Spotium source; no keys/data present; no calls made in this pass. |
| SpotifyGlass/MobileSubstrate/bundle identifiers | `spotifyglass.dylib`, `com.spotify.client`, extension IDs | Compatibility identifiers; not trademark licence. | Keep internal identifiers where compatibility requires; do not present builds as official Spotify/Chroma. |

## 3. Redistribution requirements if a future reconstruction is authorized

To make a Spotium v4 IPA redistributable, the project must establish all of the following before release:

1. **Chroma permission/source licence**: a written grant or source licence from the Chroma rights holder permitting modification, re-branding, and redistribution of the Chroma 1.3.0 implementation, helper dylibs, extensions, icons/artwork, strings, and any models/assets—on terms compatible with Spotium's distribution model. If the grant covers compiled binaries only, it must explicitly permit derivative compiled builds and re-branding; otherwise source/relink rights are required.
2. **Kit decoder/patcher rights**: authorization to use protection profile 1's decoder/patcher and icon payloads; without it the 42 icon blobs cannot be verified or rebuilt.
3. **Service and model terms**: separate permission/compliance for chroma.pw cloud features, shader compile, ambient downloads, translation/logo/cover sharing, and any voice/stem/timing models. Do not ship or call them if terms do not allow it; do not remove Plus/auth gates.
4. **Attribution and notices**: retain the upstream PolyForm/required notice and Chroma developer copyright/attribution in source, documentation, and UI credits; retain third-party notices (libbs2b MIT, WDL/EEL2, AutoEq MIT, Cloudflare tunnel, PwEevee GPL-3.0 provenance, EeveeSpotify/Pixie if ever distributed). Spotium branding must not erase original Chroma attribution.
5. **License compatibility for Spotium/PwEevee code**: keep PwEevee GPL-3.0 notices and document owner-authorized adaptations; do not apply the PwEevee successor permission to third-party or Taurus-identical material; resolve the workspace `LICENSE` vs `COMMERCIAL-USE.md` conflict before distributing a GPL-claimed build.
6. **Spotify/Apple/Shazam compliance**: do not redistribute Spotify's app or proprietary assets; distribute only a patch/tweak as permitted by the project's existing model and user-supplied IPA.

## 4. What this pass changed and did not change

- **No licence file, CLA, README licensing text, or commercial-use policy was edited.**
- **No Chroma binary, icon, extension, source, or model was copied, extracted into the repository, repackaged, or distributed.** Temporary analysis files were kept outside the repository and removed.
- **No Chroma endpoint, account, model server, or entitlement check was contacted or modified.**
- New audit/harness files and reports are documentation/verification artifacts; they do not relicense any third-party component. `scripts/branding-audit.py` received narrow allow-rules so its legacy-branding scan classifies these audit/harness references as historical/not shipped.

## 5. Phase 5 addendum — Pixie 1.5, Vitrine and Spotium provenance (21 December 2026)

| Component / adapted work | Upstream and source | Licence | Phase 5 use | Restrictions |
|---|---|---|---|---|
| Pixie engine 1.5 | `codeboy2012/vitrine` @ `25deb9a6c40ed23696f982c8744a3b7daf0757a8`, `vendor/vitrine-pixie` (Glongq/Vitrine-Pixie; evolved from EeveeSpotifyReincarnated) | GPL-3.0 (`vendor/vitrine-pixie/LICENSE`) | Vendored unchanged except build-identity label, About footer and new integration note; compiled as `SpotifyAudioProbe.dylib` | GPL-3.0 source/licence/notice obligations; `PixieExportLicenses/M4A-NOTICES.md` (stb_vorbis MIT option, Apple system AAC) embedded in IPA |
| Vitrine host adaptations | Vitrine @ `25deb9a…` (`Shared/Pixie/*`, `AdNetwork.x` blocks, `PlayerDownload.x`, offline lyrics) | GPL-3.0 | Adapted into Spotium host files with attribution comments and `vendor/vitrine-pixie/SPOTIUM-INTEGRATION.md` | GPL-3.0 obligations apply to these adapted files |
| Spotium host additions | Spotium repository | Root tracked LICENSE is **PolyForm Strict 1.0.0**; untracked `COMMERCIAL-USE.md` claims GPL-3.0 | New `Shared/Pixie/PixieSettings.m`, `PixieNetwork.*`, `PixieArtistMenu.x`, pipeline/verifier/tests | **Unresolved combined-distribution conflict**: distributing Pixie/Vitrine GPL-3.0 code with a PolyForm Strict-licensed repository needs an explicit owner/legal licence decision. Root LICENSE was not edited. |
| stb_vorbis | Sean Barrett, via Pixie vendor | MIT option text in `M4A-NOTICES.md` | Ogg decoding in engine | Keep `M4A-NOTICES.md` in built IPA (`verify-pixie.py` checks). |
| Chroma 1.3.0 / 1.2.0 kit | `skopevoj/spoti.pw` (Chroma) | Upstream notice; compiled-only payload; kit protected icon blobs | Read-only forensic reference only | No Chroma binary/asset was copied or injected; no Chroma server/entitlement contacted. |
| Taurus 0.60.6, PwEevee Pixie 1.2, EeveePrebuilt Pixie 1.4 IPAs | local read-only references | upstream notices (not re-licensed) | Evidence only (`outputs/phase5-ipa-inventory.json`) | Not modified, renamed, deleted or reused as Spotium engines/assets. |

No root licence file, git history, remotes, signing configuration or secrets were changed in Phase 5.

## 6. Phase 6 addendum — licensing decision (21 December 2026)

Phase 6 re-verified the licensing conflict against git history and produced the dedicated decision
report `outputs/phase6-licensing-decision.md`. Key updates, without changing any licence or notice:

- The local `main` history (`031be5d…`) descends from upstream Chroma's `f44abdf` switch to
  **PolyForm Strict 1.0.0**; the merge base with `pweevee/main` (`f0fd8ef…`) already has the
  PolyForm Strict `LICENSE`. `pweevee/main` carries a GPL-3.0 `LICENSE` added after the
  2026-11-28 tree replacement (`b6285c0`), but no written Chroma-owner permission is in the
  workspace. `LICENSE` at the root of this worktree is unmodified PolyForm Strict; `README.md`
  still states PolyForm Strict, while untracked `COMMERCIAL-USE.md` claims GPL-3.0 and incorrectly
  says the full GPL text is in `LICENSE`. `CLA.md` has been modified to name CodeBoy2012/Spotium.
- `vendor/vitrine-pixie/**`, the adapted `Shared/Pixie/**`, ported `Shared/Fonts/**` and
  `Core/SGSpotifyBuild.h` are GPL-3.0 (14 host files carry explicit GPL attribution; more are
  adapted from the same GPL sources). Combining these with PolyForm Strict Chroma-derived code
  under the current root licence is not a coherent distribution.
- The pipeline now embeds the full GPL-3.0 text alongside `M4A-NOTICES.md`
  (`PixieExportLicenses/GPL-3.0.txt`, verified by `verify-pixie.py`). This is a partial compliance
  improvement only; it does not resolve the conflict, does not provide corresponding source and is
  not licence clearance.
- **Decision:** distribution, push, tag, publishing or release builds remain blocked pending
  rights-holder/legal resolution and a file-by-file provenance audit. Source-only work continues.
  See `outputs/phase6-licensing-decision.md` for verified facts, affected files, distribution
  models, required notices and the conservative recommendation.

## 7. Phase 11 addendum — root GPL-3.0 alignment (22 December 2026)

The owner explicitly approved aligning Spotium's root project licence with the upstream PwEevee
repository's GPL-3.0 licence because the projects share ownership. This addendum records the
change, its scope and the remaining provenance questions. It is not legal advice.

### 7.1 Upstream verification

- Upstream: `https://github.com/codeboy2012/PwEevee.git`, `HEAD`
  `1c58f499b4e4566588814f6627eceb1c4fc06c34`; the `LICENSE` file was fetched from
  `https://raw.githubusercontent.com/codeboy2012/PwEevee/HEAD/LICENSE`.
- Identity: **GNU GENERAL PUBLIC LICENSE, Version 3, 29 June 2007** — the unmodified GNU GPL-3.0
  text: 674 lines, 35,149 bytes, SHA-256
  `3972dc9744f6499f0f9b2dbf76696f2ae7ad8af9b23dde66d6af86c9dfb36986`. It matches the local
  `refs/remotes/pweevee/main` blob (`84116d8…`) and `vendor/vitrine-pixie/LICENSE` byte-for-byte.
- No extra copyright line or modification notice is prepended to the verbatim licence text;
  attribution stays in `README.md`, source headers and third-party notices.

### 7.2 Change and scope

- `LICENSE` (root): replaced the PolyForm Strict 1.0.0 text (`29885bbe…`) with the verified
  GPL-3.0 text (`3972dc97…`). This is the only licence-text change.
- `tweak/Sources/App/About/Licenses.m`: the in-app "Spotium" licence row now reads
  "GNU General Public License v3.0" instead of "PolyForm Strict License 1.0.0".
- Maintained documentation updated for the root GPL-3.0 position while keeping the remaining
  provenance questions visible: `README.md`, `COMMERCIAL-USE.md`,
  `docs/research/third-party-components.md`, `docs/research/vitrine-integration.md`,
  `docs/architecture/pixie.md`, `docs/architecture/packaging-and-installation.md`,
  `docs/development/building.md`, `docs/development/release-process.md`,
  `docs/development/repository-structure.md`, `docs/development/adding-a-feature.md`,
  `docs/user/known-issues.md`, `docs/user/pixie-download-manager.md`,
  `docs/user/getting-started.md`, `docs/development/testing.md`, `docs/README.md`, `CHANGELOG.md`
  and `vendor/vitrine-pixie/SPOTIUM-INTEGRATION.md`.
- Not changed: `vendor/vitrine-pixie/LICENSE` and every other third-party licence file; individual
  source-file copyright and licence headers; attribution comments; compiled Chroma reference
  artifacts; Git history, remotes and branches.
- Historical records retained as written (they describe the earlier PolyForm Strict state):
  `outputs/phase6-licensing-decision.md` (a Phase 11 note was added at the top),
  `outputs/phase5-completion-report.md`, `outputs/phase8-repository-audit.md`,
  `outputs/phase9-build-pipeline-audit.md`, `outputs/phase10-completion-report.md`,
  `docs/research/phase5-progress-log.md`, `docs/research/phase6-progress-log.md`,
  `docs/research/pixie/pixie-implementation-and-provenance.md`,
  `docs/research/pixie/ipa-and-artifact-inventory.md`,
  `docs/research/pixie/pixie-integration-architecture.md`,
  `docs/research/vitrine/vitrine-porting-status.md`,
  `docs/research/vitrine/vitrine-source-audit.md`, `LOCKED-FEATURE-IMPORT-PLAN.md` and
  `SPOTIUM-IMPLEMENTATION-RECORD.md`.

### 7.3 Remaining unresolved provenance questions

1. Which tracked files are still Chroma-derived outside the owner's rights, if any. The earlier
   history's root licence was PolyForm Strict, and the compiled Chroma 1.2.0/1.3.0 artifacts remain
   compiled-only under that lineage.
2. The exact Pixie 1.5 source delta relative to the v1.4 snapshot in
   `vendor/vitrine-pixie/SOURCE.md` (`patches/vitrine-pixie.patch` and `source-manifest.json` are
   absent).
3. The optional AutoFLEX inspector (`vendor/com.hopeless.autoflex_0.0.1_iphoneos-arm.deb`) has no
   licence file.
4. No complete corresponding-source/notice bundle exists yet; legal review is needed before
   distribution.

**Result:** the root licence and the maintained licensing documentation agree on GPL-3.0. The
root/engine licence conflict recorded in Phase 6 is resolved at the licence level, but this
alignment does not relicense third-party or uncertain-provenance code. Distribution remains not
authorized until the provenance questions, the notice/source bundle and an accepted buildable
foundation are addressed. The canonical IPA blocker is unchanged by this alignment. See §8 for
the authorized-successor scope.

## 8. Authorized successor status and scope (22 December 2026)

This section supplements §7 and records the owner-provided PwEevee README declaration. It is an
engineering record, not legal advice.

### 8.1 Verified source and licence texts

- Authoritative PwEevee README: <https://raw.githubusercontent.com/codeboy2012/PwEevee/HEAD/README.md>
  (HEAD `1c58f499b4e4566588814f6627eceb1c4fc06c34`) and the local
  `refs/remotes/pweevee/main:README.md` (tip `84116d8009efad31614cca56208215539abf582c`). The
  declaration was added in commit
  [`2c8494ce1bc66baac672149524b42986f4b8ea6e`](https://github.com/codeboy2012/PwEevee/commit/2c8494ce1bc66baac672149524b42986f4b8ea6e)
  on 20 December 2026 (README only, +4/−1 lines). The local `~/Documents/PwEevee-main/README.md`
  snapshot predates the commit and does not contain the declaration.
- Exact PwEevee README wording (also in [NOTICE.md](../NOTICE.md) and
  [COMMERCIAL-USE.md](../COMMERCIAL-USE.md)):

  > **Spotium is an authorized successor project to PwEevee.** The copyright holder, `codeboy2012`, grants Spotium additional permission to use, copy, modify, adapt, and distribute eligible PwEevee code under Spotium's applicable licensing terms, notwithstanding the GNU General Public License version 3.
  >
  > This additional permission applies only to code for which `codeboy2012` holds the necessary copyright or licensing authority. Third-party contributions, dependencies, and components remain subject to their respective licences and obligations. Existing rights granted to PwEevee users under the GNU GPL-3.0 remain unchanged.

- Licence verification: PwEevee `LICENSE` is GPL-3.0, 674 lines, 35,149 bytes, SHA-256
  `3972dc9744f6499f0f9b2dbf76696f2ae7ad8af9b23dde66d6af86c9dfb36986`. Spotium root `LICENSE`
  matches those bytes exactly, and `vendor/vitrine-pixie/LICENSE` matches too. Root `LICENSE`
  stays verbatim GPL-3.0; [NOTICE.md](../NOTICE.md) records the additional permission and
  provenance limits. It supplements, and does not replace, the root licence.

### 8.2 How the permission applies

- **Eligibility is limited.** The permission applies only to PwEevee code for which
  `codeboy2012` holds the necessary copyright or licensing authority. The README statement is
  project-level and does not by itself prove ownership of any individual file.
- **Owner authority evidence:** the README declaration; the CLA §2.1–2.3 (contributors assign
  copyright or grant an exclusive licence where assignment is not possible, and the owner may
  license the Project under any terms) for contributors who accepted it; the owner's own work;
  and existing provenance records. The CLA does not prove every file's ownership. The plan
  recorded 14 permission-eligible candidates; 10 adapted files were imported and are documented as
  owner-authorized in `SPOTIUM-IMPLEMENTATION-RECORD.md` and their headers. Four P9 candidates
  were not imported because that group needs Taurus-identical core files and unlicensed model
  weights.
- **Newly developed Spotium code:** distributed under root GPL-3.0 unless a file or component
  states another licence; contributions are under the CLA. No blanket per-file legal audit is
  claimed.
- **Inherited PwEevee code:** keeps PwEevee GPL-3.0 provenance. In Spotium it is used and
  distributed under Spotium's applicable terms (currently GPL-3.0), relying on the additional
  permission where needed. Preserve PwEevee credit and GPL notices. Existing GPL-3.0 rights of
  PwEevee users remain unchanged; the permission is not a general relicensing, waiver or
  restriction of PwEevee releases and does not act retroactively.
- **Third-party material:** not relicensed by the root alignment or successor permission.
  PwEevee's third-party list and Spotium's map agree: EeveeSpotify (GPL-3.0), Pixie/Vitrine
  (GPL-3.0), WDL/EEL2 (zlib-style), libbs2b (MIT), Cloudflare Quick Tunnel (MIT OR Apache-2.0),
  stb_vorbis (MIT option), AutoEq data (MIT, runtime) and AutoFLEX (no licence file). Spotify,
  Apple, Shazam and build tools keep their own terms.
- **Excluded / held:** Chroma/upstream `spoti.pw` lineage files whose rights are not established,
  compiled Chroma IPAs/kit (PolyForm Strict reference only), Taurus and 407 PwEevee↔Taurus
  identical files, unlicensed model weights, and anything else `codeboy2012` does not control.

### 8.3 Provenance classification (summary)

- **Newly developed Spotium code** — GPL-3.0 under root `LICENSE`; contributions under the CLA.
- **Documented inherited PwEevee files (10)** — `AudioEffectsPresets.{h,m}`,
  `AudioEffectsPresetsPage.m`, `SGDSPBalance.m`, `AutoEq.m`; `LyricsTranslation.{h,m}`,
  `CloudTranslation.{h,m}`, `SavedTranslations.m`. These are owner-authorized per existing
  provenance records; preserve PwEevee credit and GPL-3.0 notices. `AutoEq.m` also carries the
  MIT notice for AutoEq data.
- **Other PwEevee / Taurus-identical** — not eligible; held and excluded.
- **Third-party GPL-3.0** — Pixie/Vitrine engine and adapted host files, EeveeSpotify lineage;
  own terms, not relicensed.
- **Third-party permissive or unclear** — libbs2b (MIT), WDL (zlib-style), stb_vorbis (MIT),
  Cloudflare tunnel (MIT OR Apache-2.0), AutoEq (MIT data), AutoFLEX (no licence file).
- **Chroma / upstream `spoti.pw` lineage and compiled artifacts** — rights unresolved; compiled
  Chroma reference artifacts remain PolyForm Strict reference only.

The detailed map is in `docs/research/third-party-components.md`; the practical status is in
`COMMERCIAL-USE.md`; the root notice is `NOTICE.md`.

### 8.4 Consistency review

- Root `LICENSE` was not edited: it remains the verified GPL-3.0 text matching PwEevee and
  `vendor/vitrine-pixie/LICENSE`.
- `README.md`, `COMMERCIAL-USE.md`, `CONTRIBUTING.md`, `docs/README.md`,
  `docs/research/third-party-components.md`, `docs/research/verification-status.md` and this report
  were updated; root `NOTICE.md` was added. Earlier blanket wording in `README.md`,
  `COMMERCIAL-USE.md` and `third-party-components.md` that treated the Chroma/upstream lineage as
  root-GPL-relicensed was narrowed; `COMMERCIAL-USE.md` no longer uses shared ownership as a
  blanket basis; the older PwEevee row here that said the declaration was not directly inspected
  was corrected after reading the authoritative README.
- Source-header review: `tweak/Sources` and `extension` contain no PolyForm Strict header. 17
  adapted Vitrine files keep GPL-3.0 attribution headers; the 10 PwEevee-adapted files start
  with the PwEevee owner-authorized reuse header; 30 files mention upstream adaptation/credits.
  Newly developed Spotium files generally have no per-file licence header. The in-app Licenses
  page (`tweak/Sources/App/About/Licenses.m`) names Spotium's GPL-3.0 licence and keeps the
  libbs2b and WDL notices; it is not an exhaustive list of every bundled component. No source
  header or UI was changed by this review.
- Records reviewed: root `LICENSE`, PwEevee README and `COMMERCIAL-USE.md`, `CLA.md`,
  `CONTRIBUTING.md`, `README.md`, `SPOTIUM-IMPLEMENTATION-RECORD.md`, `LOCKED-FEATURE-IMPORT-PLAN.md`,
  `vendor/vitrine-pixie/SOURCE.md`, third-party licence files and source headers.
- Automated checks: `scripts/validate-docs.py` verifies the root GPL-3.0 hash and
  `vendor/vitrine-pixie/LICENSE` equality, requires the exact successor wording in `NOTICE.md` and
  `COMMERCIAL-USE.md`, checks the README License section references `NOTICE.md` and the successor
  status, and rejects contradictory root-PolyForm or blanket-relicensing phrases in maintained
  docs. `harness/phase11/test_phase11.py` adds successor wording, scope-limit, provenance,
  header and third-party-notice checks (9 tests total). Check results: `sh harness/phase11/test.sh`
  9/9 OK; `python3 scripts/validate-docs.py` OK (41 maintained files, 41 required files, 85
  feature IDs); `sh harness/phase8/test.sh` OK; `sh harness/regression/test.sh` 7,372 checks, 0
  failures; `sh harness/vitrine/test.sh` 5/5 OK; `sh harness/branding/test.sh` 0 failures;
  `sh scripts/check-layers.sh` and feature-matrix `--check` OK.

### 8.5 Remaining uncertainties

1. Per-file ownership and eligibility for inherited PwEevee code beyond the 10 documented files;
   the public declaration sets the scope but does not confirm ownership file by file.
2. Which tracked files descend from the Chroma/upstream `spoti.pw` lineage and whether any
   shared-ownership basis covers them; compiled Chroma artifacts are not covered.
3. The exact Pixie 1.5 source delta relative to the v1.4 snapshot in
   `vendor/vitrine-pixie/SOURCE.md` (`patches/vitrine-pixie.patch` and
   `source-manifest.json` are absent).
4. The licence of the optional AutoFLEX inspector
   (`vendor/com.hopeless.autoflex_0.0.1_iphoneos-arm.deb`).
5. A complete corresponding-source/notice bundle and legal review before distribution.
6. The canonical Spotify 9.2.4 foundation blocker from §4 is unchanged.

**Result:** the authorized-successor declaration is verified and documented, and the root,
documentation, notices and current source headers are consistent with it within the limits of
available evidence. The permission does not relicense third-party or uncertain-provenance code.
Distribution remains not authorized until the uncertainties above, the foundation prerequisite
and the notice/source bundle are resolved.

## 9. Phase 12 addendum — provenance-aware foundation inventory (22 December 2026)

Phase 12 inspected additional source/artifact lineages for foundation reconstruction. **No licence,
notice, source attribution or third-party file was changed, and nothing new was imported into the
source tree.** The root GPL-3.0 `LICENSE` (`3972dc97…`), `NOTICE.md` (`c76663ae…`), Pixie licence
and all third-party notices remain as recorded in §7–§8. This is an engineering record, not legal
advice.

- **PwEevee source/history:** the local `~/Documents/PwEevee-main` snapshot (530 `tweak/Sources`
  files, 75 extension files, GPL-3.0) was inventoried read-only. It contains Sing/Karaoke/DSP/
  Canvas/Look pieces but no Chroma Hub/ShaderStore/LockStyle/Recap/Theme/Recognition source. The
  local README lacks the authorized-successor declaration (the remote README has it); no PwEevee
  files were imported in Phase 12. Any future import still needs per-file owner-authority evidence
  beyond the 10 already documented files.
- **Taurus source/artifacts:** `~/Documents/taurus-main` (0.60.5; 499 `tweak/Sources` files, 68
  extension files) was inspected read-only. Its `LICENSE` starts with `Required Notice: Copyright
  Vojtěch Škopek…` while its README claims GPL-3.0 and a built-in-Premium fork — an unresolved
  contradiction. Byte-identical PwEevee/Taurus files do not prove common ownership. No Taurus file
  or artifact was imported, and its licence claim is not relied on.
- **Public Chroma source and compiled artifacts:** the public tree is the 0.22.0-era `spoti.pw`
  source under PolyForm Strict 1.0.0 from 0.50 onward; the `v1.2.0`/`v0.50.0` tags point to
  `425d68b` (0.22.0). Chroma 1.2.0 (9.2.4) and 1.3.0 (9.2.8) IPAs are compiled-only; the 1.2.0 kit
  has 0 source files and 42 protected icon blobs whose declared hashes do not verify. No Chroma
  source licence, decoder or redistribution permission is present. None of these binaries or
  assets are used as a source substitute or injected. The new opt-in source contract rejects
  PolyForm source headers and known Chroma reference dylib hashes in `tweak/Sources`/`extension`.
- **Vitrine/Pixie provenance:** `vendor/vitrine-pixie` (364 files, ~3.09 MB, GPL-3.0) remains the
  source for Pixie 1.5 engine and host integration; `SOURCE.md` says the snapshot derives from a
  v1.4 baseline, while `patches/vitrine-pixie.patch`, `source-manifest.json` and the upstream
  Vitrine commit `25deb9a6…` are absent locally. This delta/provenance gap is still open; Phase 12
  changed no Pixie/Vitrine source or notices. Pixie remains mandatory and default-on; the source
  contract and fixtures reject missing Pixie sources and no-Pixie candidates.
- **Build-time mechanical checks:** `scripts/verify-preflight.py` and
  `scripts/verify-source-foundation.py` now check the root GPL-3.0 hash, Pixie licence equality,
  NOTICE successor wording/scope phrases and required notice files. These checks guard against
  accidental licence/notice removal; they do not establish redistribution rights or legal
  clearance. **Distribution remains unauthorized**, and the canonical IPA blocker is unchanged.
  See `outputs/phase12-completion-report.md` for the full evidence and limits.
