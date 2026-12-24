# Phase 6 licensing decision report — GPL-3.0 vs PolyForm Strict

> **Historical record.** This report records the Phase 6 baseline. In Phase 11 the owner approved
> aligning the root `LICENSE` with upstream PwEevee's GPL-3.0 text; the change, scope and remaining
> provenance questions are in `outputs/phase11-completion-report.md` and the Phase 11 addendum (§7)
> of `outputs/licensing-redistribution-review.md`. The findings below are retained as history.

Date: 21 December 2026
Scope: Spotium v4 worktree at `/Users/codeboy2012/Documents/Spotium`, branch `main`,
HEAD `031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716`.

This is an engineering and provenance review of the available repository evidence. It is **not
legal advice** and it does not declare the licensing conflict resolved. No root licence, notice,
attribution or source-file label was changed in Phase 6. Nothing was committed, pushed, published,
tagged, deployed or distributed.

## 1. Verified facts

### 1.1 Root licence and local history

| Fact | Evidence |
|---|---|
| Tracked root `LICENSE` is **PolyForm Strict License 1.0.0** | Required Notice: `Copyright Vojtěch Škopek (https://github.com/skopevoj/spoti.pw)`; SHA-256 `29885bbe8c73cf6a8775f292f6021e74b6661741e0474e514cd3789c0fc92bf3`. `LICENSE` is unmodified in the worktree. |
| The local branch `main` is upstream Chroma history | HEAD `031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716` is in the Chroma repository history (recent commits by Vojtěch Škopek, last base commit 2026-12-03). |
| Upstream switched from GPL-3.0 to PolyForm Strict | Commit `f44abdfd168e1666298f94cf040c7163431ed899` (2026-09-23, Vojtěch Škopek): "chore: the mod is source available under the PolyForm Strict License 1.0.0, contributions need the CLA". Its message says releases up to v0.21.1 stay under GPL-3.0. Prior commit `5fdc2d9` has GPL-3.0 text in `LICENSE`. |
| Merge base of `main` and `pweevee/main` is **after** the PolyForm switch | `f0fd8efd996719b8cf70adb3553be5c687af6b8e` (2026-09-23); `git show f0fd8ef:LICENSE` is PolyForm Strict. `f44abdf` is an ancestor of `main` and of `pweevee/main`. |
| `refs/remotes/pweevee/main` currently carries GPL-3.0 | Tip `84116d8009efad31614cca56208215539abf582c` (CodeBoy2012 Spotium/PwEevee fork); `LICENSE` SHA-256 `3972dc9744f6499f0f9b2dbf76696f2ae7ad8af9b23dde66d6af86c9dfb36986`, identical to Vitrine's GPL-3.0 text. |
| The fork's GPL-3.0 `LICENSE` was added by a later tree replacement | `a3063fb` (2026-09-26) moved the tree into `Spotipw/` and removed root `LICENSE`; `b6285c0` (2026-11-28, "PwEevee 3.5.7-alpha: replace the tree with the current build") added the GPL-3.0 `LICENSE`. `pweevee/main` also tracks `COMMERCIAL-USE.md`, which claims GPL-3.0. No written permission from the Chroma rights holder to relicense Chroma-derived code is present in the workspace. |
| The worktree is a large uncommitted mixture | `HEAD` tracks 278 files under `tweak/Sources`; 350 files are present in the worktree. Total unstaged diff: 231 files changed, 1,785 insertions, 16,708 deletions (includes other directories); plus new untracked files. There is no file-by-file provenance or assignment record showing which tracked files are still Chroma-derived and which were independently rewritten. |
| Workspace licence documents disagree | `README.md` was modified for Spotium branding, but its Licence section still says the source is Chroma under PolyForm Strict and that users may "read the code and use the mod yourself, but not change it, reuse it in other projects or redistribute it". Untracked `COMMERCIAL-USE.md` claims Spotium is GPL-3.0 and says the full GPL text is in `LICENSE`; `LICENSE` is PolyForm Strict, so that statement is false. `CLA.md` is modified to name CodeBoy2012/Spotium as owner; upstream's CLA named Vojtěch Škopek. |

### 1.2 Pixie and Vitrine (GPL-3.0) evidence

| Fact | Evidence |
|---|---|
| Vendored Pixie engine is GPL-3.0 | `vendor/vitrine-pixie/LICENSE` is GPL-3.0, SHA-256 `3972dc9744f6499f0f9b2dbf76696f2ae7ad8af9b23dde66d6af86c9dfb36986`. `scripts/verify-pixie.py` now requires both `PixieExportLicenses/M4A-NOTICES.md` and the full `PixieExportLicenses/GPL-3.0.txt` (>30,000 characters) in a built IPA. |
| Vitrine upstream is GPL-3.0 | `/tmp/vitrine-audit` (read-only audit clone) HEAD `25deb9a6c40ed23696f982c8744a3b7daf0757a8` (`1.0.0-beta.24`); its `LICENSE` is GPL-3.0 with the same SHA-256. Vitrine docs state the last GPL release was 0.21.1 (`c790445`). |
| Pixie's provenance has a gap | `vendor/vitrine-pixie/SOURCE.md` describes a snapshot of Pixie Manager v1.4 based on Vitrine beta.16 (`36d3b38ec39c0b8b696f1d2db026ca9e9939bf14`), evolved from Glongq's EeveeSpotifyReincarnated extension. Target profiles, the builder and test expectations identify the engine as `pixie_version` 1.5. The `patches/vitrine-pixie.patch` and `source-manifest.json` named in `SOURCE.md` are absent from the workspace clone. This does not erase GPL-3.0 status, but the exact v1.5 source delta is not documented. |
| Third-party notices in the engine | `vendor/vitrine-pixie/NativeDownloads/vendor/M4A-NOTICES.md` covers stb_vorbis and is copied into built IPAs. `OfflineLyrics.m` states it comes from EeveeSpotifyReincarnated under GPL. Other engine files may carry additional upstream notices that were not exhaustively re-audited in Phase 6. |
| Spotium host adaptations are marked GPL-3.0 | 14 files under `tweak/Sources` explicitly mention GPL in attribution comments: `Core/SGSpotifyBuild.h`; `Shared/AdBlock/AdNetwork.x`; `Shared/Fonts/{FontImport.m,Fonts.h,Fonts.x,FontsCore.h,FontsCore.m}`; `Shared/Pixie/{OfflineLyrics.x,OfflineLyricsStore.swift,PixieDownloads.h,PixieDownloads.m,PixieNetwork.h,PixieNetwork.m,PlayerDownload.x}`. Additional host files adapted from Vitrine/Pixie (`Shared/Pixie/PixieSettings.m`, `PixieArtistMenu.x`) are functionally part of the same adapted integration even where the GPL word does not appear. Files wired to Pixie without a GPL header (`Shared/Lyrics/KaraokeSource.x`, `Shared/LyricsSources/LyricsSources.{h,m}`, `Shared/Lyrics/Lyrics.h`) are coupled to the engine; their classification is part of the unresolved scope question below. |

### 1.3 Other components

- Root-level tracked files inherited from Chroma remain under PolyForm Strict 1.0.0 unless replaced
  or separately licensed.
- `vendor/audio/` carries its own third-party licences (libbs2b MIT, WDL EEL2 zlib, and the
  eel2-parser component); these were not changed in Phase 6 and must be included in any future
  notice bundle.
- `vendor/vitrine-pixie/NativeDownloads/vendor/M4A-NOTICES.md` covers M4A/vorbis code.
- Other vendored items (for example `vendor/cloudflare-tunnel` and the vendored Flex-decode package)
  retain whatever terms they shipped with; they were not re-audited here and must be checked before
  distribution.
- The compiled Chroma binaries and stock Spotify IPAs are test/reference artifacts only. No Chroma
  binary was used as replacement source in Phase 6.

## 2. Which files are GPL-3.0, and which remain under other terms?

### GPL-3.0 components (verified or directly derived)

1. `vendor/vitrine-pixie/**` — whole vendored engine tree (root `LICENSE` GPL-3.0; individual
   notices preserved; includes `NativeDownloads/vendor` exceptions listed in `M4A-NOTICES.md`).
2. `tweak/Sources/Shared/Fonts/{Fonts.h,Fonts.x,FontImport.m,FontsCore.h,FontsCore.m}` — ported
   from Vitrine `Shared/Fonts` (GPL-3.0, commit `25deb9a…`) in Phase 6.
3. `tweak/Sources/Core/SGSpotifyBuild.h` — ported from Vitrine `Core/SGSpotifyBuild.h` (GPL-3.0)
   in Phase 6.
4. Host adaptation files under `tweak/Sources/Shared/Pixie/` (all files, including
   `PixieDownloads.{h,m}`, `PixieNetwork.{h,m}`, `PixieSettings.m`, `PixieArtistMenu.x`,
   `OfflineLyrics.x`, `OfflineLyricsStore.swift`, `PlayerDownload.x`) — adapted from the
   GPL-3.0 engine/Vitrine host code (14 files carry explicit GPL attribution; the remaining Pixie
   host files are derived from the same GPL sources).
5. Pixie-specific additions in `tweak/Sources/Shared/AdBlock/AdNetwork.x` and the bridges in
   `Shared/Lyrics/KaraokeSource.x`, `Shared/LyricsSources/LyricsSources.{h,m}`,
   `Shared/Lyrics/Lyrics.h` — functionally coupled to the GPL engine; whether every edit is a
   derivative work or a separable interface is an unresolved legal question, so treat them as
   GPL-covered until reviewed.

### Remaining under other licences

- Chroma-derived tracked source and documentation: PolyForm Strict 1.0.0, Copyright Vojtěch
  Škopek, with the Required Notice retained in `LICENSE`. Whether a specific working-tree file is
  still Chroma-derived or has been independently rewritten is **not established** by the available
  evidence.
- `vendor/audio/*`: their existing third-party licences (libbs2b MIT, WDL EEL2 zlib, eel2-parser
  terms).
- `vendor/vitrine-pixie/NativeDownloads/vendor/*`: stb_vorbis and other notices covered by
  `M4A-NOTICES.md`; these are not relicensed by the project root.
- The `pweevee/main` branch's files claim GPL-3.0 through its `LICENSE`, but their actual
  provenance relative to the PolyForm-era Chroma base is unresolved.
- Spotium branding, docs, scripts and newly written tests have no separate licence grant in the
  repository; absent a clear project licence, they fall under the root `LICENSE` by default.

## 3. Combined-work assessment

- Pixie's engine is GPL-3.0. Spotium's host code was adapted from GPL-3.0 Vitrine/Pixie sources
  and compiles into the same tweak dylib and IPA that loads the engine. That is at least a
  derivative/combined work with GPL-3.0 code, so GPL-3.0 section 5 obligations attach to
  distribution of that combined work: the whole work must be conveyed under GPL-3.0, with
  corresponding source, licence text, notices and no further restrictions.
- PolyForm Strict 1.0.0 is not GPL-compatible. It forbids modification, redistribution and reuse
  except for personal/read-only use. A distribution containing PolyForm Strict Chroma-derived code
  under the current root `LICENSE`, alongside GPL-3.0 Pixie/Vitrine code, cannot satisfy both
  licences. Even treating the engine dylib as a separate program would not cure the problem:
  adapted GPL host code is in the host dylib, and PolyForm Strict independently bars redistributing
  the Chroma-derived files at all.
- The repository cannot rely on `COMMERCIAL-USE.md` or on the fork's GPL `LICENSE` as a cure,
  because (a) the root `LICENSE` is still PolyForm Strict and `COMMERCIAL-USE.md` itself states
  that `LICENSE` governs on conflict, (b) `COMMERCIAL-USE.md` falsely says the full GPL text is in
  `LICENSE`, (c) the GPL `LICENSE` was added to the fork after a tree replacement whose rights
  basis is undocumented, and (d) the local worktree's base commit and root `LICENSE` are
  PolyForm Strict.

**Conclusion (conservative, not a legal opinion): distribution of the current worktree or any IPA
built from it is blocked pending rights-holder/legal resolution.** Source-only internal work and
tests do not resolve the conflict and must not be turned into a public build.

## 4. Unresolved questions

1. Did CodeBoy2012/Spotium obtain written permission from Vojtěch Škopek (or whoever holds the
   rights) to relicense Chroma-derived code under GPL-3.0, or was the tree replaced with
   independently owned GPL code? No such evidence is in the workspace.
2. For each tracked file under `tweak/Sources` and the rest of the tree, is it still a derivative
   of Chroma PolyForm code, an independent rewrite, or third-party GPL code?
3. Does the modified `CLA.md` (naming CodeBoy2012/Spotium) conflict with the upstream CLA that
   assigned contributions to Vojtěch Škopek, and what rights does it actually convey?
4. What is the exact Pixie 1.5 source delta relative to the v1.4 snapshot in `SOURCE.md`? Where are
   the missing `patches/vitrine-pixie.patch` and `source-manifest.json`?
5. Can all third-party assets, icons, vendored libraries and build scripts be distributed under
   GPL-3.0 with complete notices?
6. If the project intends any app-store or public binary distribution, separate platform/DRM and
   Spotify-terms issues must be reviewed by counsel; they are outside this report.

## 5. Possible distribution models

| Model | What it requires | Assessment |
|---|---|---|
| **A. No distribution (current state)** | Keep the worktree internal; do not publish, push, tag, publish builds or share IPAs. Continue source-only work. | Only immediately safe option. Does not solve the conflict. |
| **B. GPL-3.0 coherent project (recommended if Pixie stays required)** | Establish ownership/provenance of every file; obtain written authorisation for any remaining Chroma-derived code or replace it; align root `LICENSE`, README, `COMMERCIAL-USE.md`, CLA and notices; ship complete GPL-3.0 text, source offer/build scripts, attribution and M4A notices; legal sign-off. | Coherent with required GPL-3.0 Pixie 1.5 and Vitrine ports, but blocked today by missing Chroma authorisation/provenance and licence-document conflicts. |
| **C. PolyForm Strict / non-GPL distribution** | Remove or replace every GPL-3.0 component: vendored Pixie engine, all adapted host files, ported Fonts, SGSpotifyBuild; obtain separate permission for Pixie if it must stay. | Incompatible with the v4 requirement that Pixie 1.5 is required and default-on. Not recommended. |
| **D. Separate works / aggregation** | Argue the GPL engine is a separate program and keep host adaptations out of GPL scope. | Not safe: host code is adapted from GPL sources and runs in the same process; PolyForm Strict still forbids redistribution of remaining Chroma-derived files. Not recommended without counsel. |

## 6. Required notices for any future GPL-compliant distribution

- Full `GNU GENERAL PUBLIC LICENSE` version 3 text. Phase 6 made the Pixie pipeline embed
  `vendor/vitrine-pixie/LICENSE` as `PixieExportLicenses/GPL-3.0.txt` in built IPAs, and the
  verifier checks both that file and `PixieExportLicenses/M4A-NOTICES.md`.
- `M4A-NOTICES.md` (stb_vorbis and other M4A/vorbis notices).
- Upstream copyright and attribution notices for Pixie, Vitrine, Glongq/EeveeSpotifyReincarnated,
  Chroma/Vojtěch Škopek where Chroma-derived files remain, and third-party libraries (`vendor/audio`
  libbs2b MIT, WDL EEL2 zlib, eel2-parser, and any others found in the final audit).
- Corresponding source and build scripts for the distributed binaries, including any scripts
  needed to rebuild/relink the GPL components (the pipeline has a `retain_relink_sources` path, but
  the current release bundle does not yet offer a complete source archive).
- Clear marking of modifications and a coherent single root licence. If any PolyForm Strict files
  remain, their Required Notice must also remain and counsel must confirm whether distribution is
  possible at all (under the current facts it is not).
- The embedded GPL text is a partial compliance improvement only. It does not cure the PolyForm
  Strict conflict and is not a licence clearance.

## 7. Conservative recommendation

Before any distribution, push, tag, public repository update, or release IPA:

1. Treat the combined repository/IPA as **not distributable**.
2. Perform a file-by-file provenance audit against Chroma PolyForm history and the PwEevee GPL
   tree; record the result.
3. If any Chroma-derived code remains, obtain written permission from the Chroma rights holder or
   replace those files with owned/GPL-compatible code. Reconcile `CLA.md` ownership terms.
4. Recover or re-vendor the exact Pixie 1.5 source with its missing patch/manifest, and audit
   third-party notices.
5. Obtain legal review, then either adopt Model B with a complete GPL-3.0 notice/source bundle or
   abandon Pixie (Model C) if the project chooses PolyForm Strict.
6. Continue source-only, independent work in the meantime without publishing artifacts.

No root licence, attribution or notice was changed, and no distribution was performed.
