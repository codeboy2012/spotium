# Attribution and licensing

**Research date:** 23 December 2026. **Not legal advice.** This document records public-site terms/licence findings and the archive's conservative reuse policy.

## 1. Summary policy

- **No Chroma code, binaries, media, fonts, CSS/JS bundles or extracted binaries are redistributed in this repository.** The archive contains metadata, checksums, factual summaries and short attributed quotations.
- Chroma's public terms restrict use of Workshop items to Chroma and prohibit downloading, copying, extracting for use elsewhere, or passing them on. Chroma's code is under **PolyForm Strict License 1.0.0**. No permission to redistribute was found.
- Site/Workshop asset licensing beyond those statements is unclear; when rights are unclear, this archive preserves descriptive metadata and source URLs only.
- Named creators on the homepage (e.g. Brodes, Lush, Darkk, Chroma) keep whatever rights they have; being showcased publicly is not a redistribution licence.

## 2. Sources and attribution

| Source | Attribution observed | Licence / terms observed | Archive treatment |
| --- | --- | --- | --- |
| `https://chroma.pw/` pages, copy, showcase previews | Chroma; homepage names creators per item | Chroma Terms; site asset licensing not stated file-by-file | Short quotes, metadata, URLs, sizes, checksums; no media/code copied |
| `https://chroma.pw/terms` | Chroma | Last updated **30 November 2026** | Short attributed excerpts only |
| `https://chroma.pw/privacy` | Chroma | Last updated **22 December 2026** | Paraphrase/short excerpts only |
| Public site chunks under `https://chroma.pw/_next/static/chunks/` | Chroma | Terms state Chroma code is PolyForm Strict 1.0.0 | Fetched temporarily to `/tmp`, hashed, **not copied**; summaries only |
| Public GitHub `skopevoj/spoti.pw` (commit `031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716`) | README/licence Required Notice names **Vojtěch Škopek** / Chroma | **PolyForm Strict License 1.0.0** | Repo facts, release notes, tree metadata; no code or docs images copied |
| Public GitHub docs media (10 metadata records) | Chroma / Vojtěch Škopek | PolyForm Strict 1.0.0 | Metadata from Git Trees API only; files not downloaded |
| Third-party external page `kinkaliyov.xyz` (search result snippet only) | Third-party creator | Unknown; not inspected | Not used as evidence; mentioned only as the lead that prompted probing a creator profile route |

## 3. Chroma Terms — Workshop-related excerpts

URL: `https://chroma.pw/terms` (retrieved 2026-12-23; HTTP 200; 54,614 bytes; SHA-256 `884f2592e344f0c1290aa297188e3297ecf0034a5d22e7d8e2638c445168359c`; page states last updated 30 November 2026).

Short exact excerpts (context paraprhased, quotations marked):

- The Workshop clause covers "shaders, lyrics shaders, lock screen styles and audio presets".
- Creators keep ownership of what they send and grant Chroma a licence; Chroma may keep, show, send, promote and change the content. Deleting content stops Chroma offering it.
- For everyone else: **"Everyone else may use it only in Chroma. They may not download, copy or extract it to use it anywhere else, or pass it on."**
- Acceptance: **"Sending something for review, or publishing a preset, means you accept this."**
- Code licence: Chroma code is under **PolyForm Strict 1.0.0**, with a restriction on redistributing the code or modified versions.

**Implication for this archive:** the redirect shells, homepage metadata, preview media and public JS/CSS are not copied into the repository. Entries could not be accessed, and no attempt was made to download or extract Workshop content. The public client JS was inspected only as necessary for research, in `/tmp`, with no redistribution.

## 4. Chroma Privacy Policy — Workshop-related notes

URL: `https://chroma.pw/privacy` (retrieved 2026-12-23; HTTP 200; 56,530 bytes; SHA-256 `2a3e6f0b1f98dcd63646a34654029ff4a952278a4e429e6abe97a84baa1110e7`; page states last updated **22 December 2026**).

Paraphrase of relevant points:

- The app version-checks downloaded shaders, lyrics shaders and lock screen styles against `chroma.pw`.
- Audio presets and AutoEq lists are downloaded from `chroma.pw`.
- Shared audio presets in Library are reported to `chroma.pw`.

These statements document that the app contacts Chroma for Workshop content and reporting. They do not grant format or redistribution rights. The exact policy wording should be re-read before any integration that contacts Chroma services.

## 5. GitHub repository and PolyForm Strict notice

Public repository: `https://github.com/skopevoj/spoti.pw` (default branch `main`, inspected commit `031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716`, dated 2026-12-03T11:37:57Z).

- README states the public source corresponds to older versions (0.22.0 / 0.23.0-beta) and that newer versions are developed privately.
- LICENSE is **PolyForm Strict License 1.0.0** with Required Notice naming **Copyright Vojtěch Škopek**. That licence allows use but not redistribution of the software or modified versions except as the licence permits; it is not an open-source licence.
- The repository tree at the inspected commit contains 699 entries / 595 blobs, app code and docs; no Workshop implementation or JSON schemas were found.
- Public releases (8 tags observed via GitHub API) include notes that older versions added Workshop features (e.g. v0.51.0-beta.1 mentions Workshop in Mod Settings; v1.0.0-beta.1 lock screen styles; v1.2.0 tab bar shaders and Spotify 9.2.4). Release notes are high-level claims, not format documentation.

No GitHub repo code, screenshots, docs images or release binaries were copied into this archive.

## 6. Asset handling and checksums

- **Preserved Chroma binaries/assets:** **0**. See [`../assets/README.md`](../assets/README.md) and [`../assets/asset-inventory.json`](../assets/asset-inventory.json).
- **Asset metadata records:** 172 total — 118 public site/asset records (117 HTTP 200 + 1 HTTP 404), 44 public client files (40 JS + 4 CSS), and 10 public GitHub docs media metadata records.
- **Checksums recorded:** all 44 fetched client files and `/screenshots/frame.webp`; target/public page response hashes in HTTP evidence; metadata-only site assets have `sha256: null` because their binaries were not downloaded. `/screenshots/frame.webp` was fetched once to determine size/hash, then discarded and not stored.
- **Original filenames and URLs:** kept unchanged in metadata; nothing was renamed or obscured. The single extra probed asset `/workshop/bar-frame.webp` is recorded with an explicit note that its category hint is inferred from the filename/URL.
- **No fabricated assets or schemas:** where a URL returned 404 (notably `/og/workshop-tab-bar.png`) it is recorded as 404; inferred formats are labelled inferred in [`../schemas/`](../schemas/README.md).

## 7. Reuse guidance

1. Treat every Chroma URL, code chunk, image, font, video and potential Workshop item as protected/unclear until explicit permission exists.
2. Do not use this archive as a source of Chroma code or assets for Spotium builds.
3. Facts and format summaries may inform clean-room design, but do not copy WGSL prelude code, CSS bodies, built-in style CSS, or media.
4. Before any integration that downloads, caches, converts or shares Chroma content, obtain legal review and authorization from Chroma, and check the current Terms/Privacy pages (they change; the Privacy page was updated one day before retrieval).
