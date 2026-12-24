# Assets — metadata inventory only

**No Chroma assets are preserved in this repository.** Every media file, font, Open Graph image and client bundle referenced on the public site is represented by a metadata record with its original URL, type, size where measurable, retrieval date, category, provenance and reuse decision. Licensing is unclear/restrictive (see [`../references/attribution-and-licensing.md`](../references/attribution-and-licensing.md)), so binaries were not copied.

## Files

| File | Records | Contents |
| --- | ---: | --- |
| `asset-inventory.json` | 172 | Canonical combined inventory: all arrays below plus summary counts |
| `homepage-assets.json` | 118 | 117 unique public homepage asset URLs checked by HEAD + one extra probed asset `/workshop/bar-frame.webp`; 117 × HTTP 200, 1 × HTTP 404 |
| `public-client-files.json` | 44 | Public Next.js static chunks fetched and hashed temporarily: 40 JS + 4 CSS |
| `github-public-media.json` | 10 | Selected docs media/screenshots from public GitHub tree at commit `031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716`, metadata-only (not downloaded) |

`asset-inventory.json` is authoritative. The three collection files are convenience snapshots of the same records (`generated_snapshot: true`); if copies ever differ, use `asset-inventory.json`.

## Summary counts

- **Total metadata records:** 172
- **Site assets:** 118 (117 HTTP 200, 1 HTTP 404 — `/og/workshop-tab-bar.png`)
- **Public client files:** 44 (40 `application/javascript`, 4 `text/css`), all HTTP 200, all with size + SHA-256
- **GitHub public docs media metadata:** 10 (WebP; sizes from Git Trees API; SHA-256 not computed because files were not downloaded)
- **Preserved Chroma binaries/source:** 0
- **Records with SHA-256:** 45 (44 client chunks + `/screenshots/frame.webp`)

### Workshop-category mapping

Assets are mapped to `shaders`, `lyrics`, `lock-screen`, `presets`, `audio-presets`, `tab-bar`, `shared` or `homepage-other`. The mapping is an organisational aid, not a claim that homepage assets are Workshop entries. `homepage-other` covers site-wide brand/hero/feature media outside the core Workshop scope (hero, artist clips, compare clips, covers, typography/language tabs, bezels, brand, etc.). The exact counts are in `asset-inventory.json` → `counts_by_category`.

### Notable assets

- **Open Graph images:** `/og/workshop-shaders.png` (370,546 B), `/og/workshop-lyrics.png` (362,945 B), `/og/workshop-lock-screen.png` (438,574 B), `/og/workshop-presets.png` (401,802 B), `/og/workshop.png` (525,973 B) are HTTP 200 PNGs; `/og/workshop-tab-bar.png` (declared in the `/workshop/tab-bar` redirect metadata) is **HTTP 404**.
- **Homepage preview media:** pairs of `.mp4` and `.webp` for lyrics shaders (8), lock styles (5), Frutiger Aero (1), sound effects (1), every-line (1), workshop hub (1), shader editor (1), shader reel (1), and more site-wide.
- **Preset preview frames:** `/workshop/ipod/body-{cobalt,coral,graphite,peach,white}-{360,720}.webp` (10) and `/workshop/ipod/glass-{360,720}.webp` (2).
- **Extra probed asset:** `/workshop/bar-frame.webp` — HEAD 200, 9,816 B, `image/webp`; not referenced in current homepage HTML; category `tab-bar` inferred from URL/filename only.
- **Public client files:** central Workshop-format chunks listed with sizes + SHA-256 in `public-client-files.json` and [`../shared/public-client-evidence.md`](../shared/public-client-evidence.md).

## Record fields (canonical inventory)

Each record includes:

| Field | Meaning |
| --- | --- |
| `id` | Stable archive ID (`homepage:<path>`, `client:<filename>`, `github:<path>`) |
| `original_url` | Exact URL where the asset was observed or hosted |
| `filename` / `path` | Original filename/path (not renamed) |
| `file_type` | MIME type from response headers or metadata (`null` for the 404 record) |
| `size_bytes` | Content-Length / fetched byte size; `null` when 404 or not available from metadata |
| `sha256` / `sha256_note` | SHA-256 when a body was fetched/hashed, otherwise `null` with reason |
| `http_status` / `retrieval_method` | HTTP status and HEAD/GET/API method |
| `retrieved_on` | `2026-12-23` |
| `workshop_category` / `workshop_related` | Organisational category mapping |
| `attribution` / `licensing` | Observed credit and licence/terms note |
| `provenance` | Source description |
| `preserved_in_repo` | `false` for every Chroma asset |
| `redistribution_decision` | Why the binary was not copied |

## Retrieval methods and honesty notes

- **Homepage/site assets:** anonymous `HEAD` on 2026-12-23 (URLs discovered from public homepage HTML and redirect metadata; 117 unique rows from the HEAD batch + one later HEAD probe `/workshop/bar-frame.webp` at 08:55:20 GMT). Only Content-Type/Length/cache headers were read for most; **bodies were not downloaded**, so SHA-256 is `null`.
- `/screenshots/frame.webp` had no Content-Length in HEAD; a GET was performed, size (13,448 B) and SHA-256 (`4ef5220a8c3296b1536a76b927b6336a40545b88f4a73b217454a4d04d697fb1`) were computed, and the body was discarded. It is not preserved in the repo.
- **Public client chunks:** fetched to `/tmp` temporarily, hashed, not copied into the repo. They are not "preserved assets".
- **GitHub docs media:** sizes come from the GitHub Git Trees API at the recorded commit; files were not fetched and no HTTP status/hash is claimed for the media itself.
- **Target/public pages:** response bodies were also not saved in the repo; sizes/SHA-256 are in [`../shared/http-evidence.json`](../shared/http-evidence.json) and category `redirect-metadata.json` files. Page bodies are evidence responses, not counted as assets.

## What was not preserved, and why

All actual media, fonts, CSS, JS, OG images and any Workshop downloads. Reasons:

1. Chroma's Terms restrict Workshop content use to Chroma and prohibit downloading/copying/extracting/passing on.
2. Chroma code is licensed PolyForm Strict 1.0.0; no redistribution permission was found.
3. Individual site asset/font licences are not published per file; when unclear, the archive keeps metadata/source references only.
4. No Workshop entry bundle was accessible anyway (all five target routes redirect to `/signin`).

## Original identity

Filenames and URL paths are kept exactly as observed. No file was renamed to obscure identity. When a category assignment is inferred (only `/workshop/bar-frame.webp`), the record says so explicitly.

## Adding future assets

If later work obtains explicit permission and authorized samples, add a new record (or a new collection file) with URL, filename, file type, size, SHA-256, retrieval date, category, attribution/licence evidence and provenance; keep raw downloads outside Git unless permission clearly allows redistribution. Do not overwrite historical metadata records silently.
