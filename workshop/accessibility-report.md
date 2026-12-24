# Accessibility report

**Research date:** 2026-12-23. **Method:** anonymous HTTP HEAD/GET without credentials or cookies. No authentication bypass was attempted. Full headers/hashes are in [`shared/http-evidence.json`](shared/http-evidence.json) and per-category `redirect-metadata.json` files.

## 1. Bottom line

- **Five of five target Workshop category routes are sign-in gated:** anonymous requests get **HTTP 307** with `location: /signin` and `cache-control: private, no-cache, no-store, max-age=0, must-revalidate`.
- Following redirects same-site lands on `https://chroma.pw/signin` (**HTTP 200**, 17,486 bytes, SHA-256 `1f98511fbdf811318a024d65efd6feeb9b79e2f6014efa5205ec8dbcbdba04bb`, `noindex, nofollow`, `cache-control: no-store`).
- **No Workshop category content, listings, entries, authors, counts, previews, download links or bundles were retrieved.** The 307 response shells contain only page metadata (title, description, Open Graph title/URL/image, robots `noindex, nofollow`). **A sign-in redirect is not evidence that Workshop content was retrieved.**
- Public homepage, Terms, Privacy, Patch, robots.txt, sign-in page, public static client chunks, and the public GitHub repository were accessible. The public static client code revealed format/runtime details for web previews; it is not gated Workshop content and is not preserved in the repo.

## 2. Target routes (anonymous GET)

All five redirect body titles/descriptions are metadata from the **307 redirect shell**, not content of the gated page.

| Target URL | HTTP | Location | Final URL / status | Redirect body bytes / SHA-256 | Title / description in 307 shell | OG image check | Workshop content retrieved? |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `https://chroma.pw/workshop/shaders` | 307 | `/signin` | `https://chroma.pw/signin` 200 | 12,529 / `58e66c653a18159e9bb27090a62c00e0a71e84914780a964a9daa2d75498036b` | `Shaders · Workshop · Chroma` / `Backgrounds for the player that move with the music.` | `/og/workshop-shaders.png` 200 PNG 370,546 B | **No** |
| `https://chroma.pw/workshop/lyrics` | 307 | `/signin` | same 200 | 12,425 / `290dd9620d6a458baa27a22275112ffdb305d9309a67ab09b9c6c179a699df7c` | `Lyrics · Workshop · Chroma` / `How the lyrics look as they are sung.` | `/og/workshop-lyrics.png` 200 PNG 362,945 B | **No** |
| `https://chroma.pw/workshop/tab-bar` | 307 | `/signin` | same 200 | 12,850 / `c35ccaca65ea6fb11fb98f03757b722fd11e71a084bf3345fe344b17b89a69cd` | `Tab bar · Workshop · Chroma` / `Shaders drawn in the tab bar's glass, behind it, on it or in front, moving with the music and the taps.` | `/og/workshop-tab-bar.png` **404** | **No** |
| `https://chroma.pw/workshop/lock-screen` | 307 | `/signin` | same 200 | 12,483 / `b98540d5b7dd1e312d395ab33d20d1e13f1a0d3143d961c87aa9bcf2fb67b626` | `Lock screen · Workshop · Chroma` / `How lyrics look on the lock screen.` | `/og/workshop-lock-screen.png` 200 PNG 438,574 B | **No** |
| `https://chroma.pw/workshop/presets` | 307 | `/signin` | same 200 | 12,607 / `4fa550d4b67754de5948dabcb0b926e57ae90027c7f854654fa33746470f6fce` | `Presets · Workshop · Chroma` / `Equalizer, reverb and effects, with every file they bring listed.` | `/og/workshop-presets.png` 200 PNG 401,802 B | **No** |

The tab-bar OG asset returning 404 is recorded as an observation; no reason is assumed.

## 3. Auxiliary gated/public routes

| URL | HTTP | Location / final | Bytes | Notes |
| --- | --- | --- | ---: | --- |
| `https://chroma.pw/workshop` | 307 | `/signin` → 200 | 12,431 (307 shell); 17,486 (signin) | Title `Workshop · Chroma`; description `Shaders, lyrics shaders, tab bar shaders, lock screen styles and sound presets that people make for Chroma.`; OG `/og/workshop.png` 200 PNG 525,973 B. No Workshop content retrieved |
| `https://chroma.pw/workshop/u/listener-f21773` | 307 | `/signin` → 200 | 13,264 (307 shell); 17,486 (signin) | Creator-profile route tested from an external search-result lead. 307 shell carries generic site meta (title `Workshop · Chroma`, OG `/og.png`); profile content not retrieved |
| `https://chroma.pw/signin` | 200 | — | 17,486 | Title `Sign in · Chroma`; controls below; `x-robots-tag: noindex, nofollow`; not authenticated |
| `https://chroma.pw/signin?step=password` | 200 | — | 18,043 | Text `With the password set on your account page.`; button `Sign in`; link `Get a code instead`; not authenticated |

### Sign-in controls observed (not used)

- `/signin`: heading `Sign in`; text `A code goes to your e-mail. The first sign-in creates the account.`; button `Send code`; link `Use a password instead`.
- `/signin?step=password`: heading `Sign in`; text `With the password set on your account page.`; button `Sign in`; link `Get a code instead`.

**No e-mail, code, password or other credentials were submitted. No account was created.** Authentication is required to access the Workshop routes; that requirement was respected.

## 4. Accessible public pages

| URL | HTTP | Bytes | SHA-256 | Last updated (page) / notes |
| --- | ---: | ---: | --- | --- |
| `https://chroma.pw/` | 200 | 273,040 | `ed99a394637f5246b002c40c190d77ef83e5dcdae1a7dc952b6af6c0baa4ec18` | Public homepage; showcase names, copy, links, asset references |
| `https://chroma.pw/terms` | 200 | 54,614 | `884f2592e344f0c1290aa297188e3297ecf0034a5d22e7d8e2638c445168359c` | Last updated **30 November 2026** |
| `https://chroma.pw/privacy` | 200 | 56,530 | `2a3e6f0b1f98dcd63646a34654029ff4a952278a4e429e6abe97a84baa1110e7` | Last updated **22 December 2026** |
| `https://chroma.pw/patch` | 200 | 49,230 | `a6b438e0977d71d4eff4921e5fd37f51a0e035643b62b8803167a99b51770599` | Public patch notes; not a primary format source in this pass |
| `https://chroma.pw/robots.txt` | 200 | 1,248 | `8fa3036c68bfcbd32365f6225d24333264093b7cd38d306e106b4dbdc934fd5b` | Content-signal comments only; no crawl directives or sitemap link |

HTTP dates for these responses: 2026-12-23 08:34:14–08:34:16 GMT. Bodies were parsed/hashed in `/tmp` and not preserved in the repo; short quotes are in [`shared/page-text-excerpts.md`](shared/page-text-excerpts.md).

## 5. Missing or unavailable endpoints (HTTP 404)

- `https://chroma.pw/og/workshop-tab-bar.png` — OG image declared in the tab-bar redirect shell (all other Workshop OG images are 200).
- `https://chroma.pw/sitemap.xml` — no public sitemap found.
- `https://chroma.pw/manifest.json`, `/manifest.webmanifest`
- `https://chroma.pw/security.txt`, `/.well-known/security.txt`
- `https://chroma.pw/ads.txt`, `/favicon.ico`
- `https://chroma.pw/llms.txt`
- `https://chroma.pw/CONTRACT.md` — guessed public path prompted by CONTRACT.md comments in public shader JS; no public copy located there.

## 6. Public assets and static code (accessible, not Workshop entries)

- **Public homepage/asset URLs:** 117 unique homepage URLs checked by HEAD (116 × HTTP 200, 1 × HTTP 404: `/og/workshop-tab-bar.png`) plus one extra HEAD probe of `/workshop/bar-frame.webp` (HTTP 200). Inventory total: **118 site-asset records (117 × 200, 1 × 404)**. Types: images/videos/fonts (WebP, MP4, PNG, WOFF2, WOFF). Only `/screenshots/frame.webp` (13,448 B, SHA-256 `4ef5220a8c3296b1536a76b927b6336a40545b88f4a73b217454a4d04d697fb1`) was fetched and hashed; all other bodies were not downloaded. None preserved. See [`assets/asset-inventory.json`](assets/asset-inventory.json) for exact counts.
- **Public client chunks:** 44 files (40 JS + 4 CSS) from `https://chroma.pw/_next/static/chunks/` fetched to `/tmp`: all HTTP 200; sizes/SHA-256 in [`assets/public-client-files.json`](assets/public-client-files.json). These exposed contract/preview code for shaders, lyrics shaders, lock-screen styles and audio presets. They are publicly served website code, not gated Workshop content. Not preserved.
- **Public GitHub `skopevoj/spoti.pw`:** accessible; `main` at commit `031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716` (2026-12-03T11:37:57Z); 699 tree entries / 595 blobs; 8 releases; README/LICENSE public. README says public source is older (0.22.0/0.23.0-beta) with newer versions private. No Workshop implementation/schemas in the tree. Docs media listed metadata-only (10 records, not downloaded).

## 7. Explicitly inaccessible information

The following could **not** be retrieved or verified:

1. Any actual Workshop listing page per category: shader entries, lyrics shader entries, tab bar shader entries, lock screen styles, audio presets; titles, authors, descriptions, counts, categories/filters, charts, hearts, dates, screenshots/previews for real entries.
2. Any Workshop entry detail page, creator profile content, upload flow, publish status, download URLs, package/bundle files, preview source code or asset files for entries.
3. Any gated API/network payloads or server-action responses. (Client JS only yielded action names; they were not called.)
4. Workshop search/browse data, comments/reviews if any, moderation/version history.
5. Official publicly published Chroma schemas, API reference, compatibility declarations, or complete `CONTRACT.md` documentation (none located).
6. `/og/workshop-tab-bar.png` (404) and the contents of all non-fetched asset binaries (metadata only; licensing unclear).
7. Native Chroma app runtime behaviour, real lock-screen mechanism, native shader/preset format/export, performance/benchmark data, and all private GitHub source.
8. Any device/Spotify-runtime verification of Spotium integration (not part of remote access; no tests run).

## 8. Interpretation rules

- A 307 with metadata is **evidence of a gated URL and its declared description/image**, not of gated content.
- Homepage previews and built-in definitions in public client JS are **showcase/web-preview evidence**, not Workshop entries.
- No authentication, cookies, paid account, private APIs, scraping behind sign-in or bypass of access controls was used; no entries were fabricated to fill gaps.
- Completeness is neither claimed nor implied.
