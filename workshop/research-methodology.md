# Research methodology

## 1. Scope and rules

- **Question:** what is legitimately discoverable about Chroma Workshop (categories, formats, previews, metadata, assets, configuration and Spotium integration) from public, unauthenticated sources on 23 December 2026?
- **Targets:** `https://chroma.pw/workshop/shaders`, `/workshop/lyrics`, `/workshop/tab-bar`, `/workshop/lock-screen`, `/workshop/presets`, plus public pages/docs/metadata/assets and related public sources.
- **Constraints:** no auth bypass; no fabricated content; no completeness claim; no redistribution where rights are unclear; no core Spotium changes; no commits/pushes/remote changes/deletions/renames.
- **Environment:** Spotium workspace at `/Users/codeboy2012/Documents/Spotium`, macOS x86_64, date 2026-12-23. All temporary downloads/analysis lived under `/tmp/chroma-ws-probe/`; only research documents/JSON were written into the repo (`workshop/**` and `outputs/phase15-workshop-research-report.md`).

## 2. Pre-task Git safety

Before writing any repo file, branch/HEAD/status were captured read-only into `/tmp/chroma-ws-probe/git_pre_state.json`; the raw status snapshot is archived as [`shared/git-status-before.txt`](shared/git-status-before.txt) with structured metadata in [`shared/git-evidence.json`](shared/git-evidence.json):

- Branch `main`, HEAD `031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716`, remotes `pweevee`, `spotium`, `upstream` (unchanged).
- 416 dirty entries already present in the working tree: ` D` 153, `D ` 1, ` M` 120, `??` 142. These pre-existing changes were preserved; no reset/checkout/rm/stash was used.
- After the archive was written, `git status` and HEAD were recorded again and compared. Raw porcelain snapshots are archived as [`shared/git-status-before.txt`](shared/git-status-before.txt) and [`shared/git-status-after.txt`](shared/git-status-after.txt), with metadata in [`shared/git-evidence.json`](shared/git-evidence.json); the report and `research-index.json` summarise before/after state. New files under `workshop/` and the new report are the only task-created delta. One pre-existing entry, `.agents/skills/README.md`, changed porcelain state from staged `D ` to unstaged ` D` externally; this task ran no `git add`/`reset`/`checkout` and did not touch that path.

## 3. HTTP access probes

- Requests were anonymous (no cookies, no credentials, no session tokens) using `curl` `GET`/`HEAD`; public response headers were saved to `/tmp`, bodies to `/tmp` for parsing/hashing only.
- For each target and auxiliary route, the following were recorded: requested URL, HTTP status, `Location`, final URL if followed, `cache-control`, `content-type`, byte size, SHA-256 of the returned body (where fetched), meta title/description/Open Graph URLs/robots tags.
- **Redirect handling:** a 307 to `/signin` was recorded as *gated*. Final `/signin` was checked separately (200) and its visible controls read. No form was submitted, no code/password entered, no auth endpoint enumerated, no access control bypass attempted.
- **Redirect shell distinction:** the 307 body is a small Next.js redirect/error shell that carries page metadata (title/description/OG). It is logged as redirect-response metadata only. The archive explicitly states Workshop listing content was **not** retrieved.
- **Missing endpoints:** a small set of conventional public paths (`/sitemap.xml`, `/manifest.json`, `/manifest.webmanifest`, `/security.txt`, `/.well-known/security.txt`, `/ads.txt`, `/favicon.ico`, `/llms.txt`, guessed `/CONTRACT.md`) was checked; 404s are recorded. `/CONTRACT.md` was checked because served code comments reference that filename; none was found publicly.
- **Rate/impact:** small number of public static requests and HEAD checks; no load testing, fuzzing of third-party servers, or brute-force enumeration.

## 4. Source discovery

1. **Public pages (`/`, `/terms`, `/privacy`, `/patch`, `/signin`, `/robots.txt`):** parsed visible text, metadata, and Terms/Privacy "last updated" dates (Terms: 30 Nov 2026; Privacy: 22 Dec 2026). Only short attributed excerpts were kept.
2. **Homepage asset URLs:** extracted media/font/OG references from the public HTML and the five redirect shells' OG URLs; unique paths were checked with anonymous `HEAD` (117 rows). `/screenshots/frame.webp` lacked Content-Length and was fetched once by `GET` to obtain size + SHA-256, then discarded. One extra head probe covered `/workshop/bar-frame.webp`. Every 200/404, type and size was recorded with URL, filename, category mapping, attribution/licence notes and provenance. No media/font/OG binaries were stored.
3. **Public client bundles:** all script/styles referenced by public pages and lazy public chunks named inside them were fetched from `https://chroma.pw/_next/static/chunks/` to `/tmp` (44 files: 40 JS + 4 CSS; all HTTP 200), hashed, and inspected statically. Source maps were not fetched/checked. No gated chunk or private endpoint was requested.
4. **Public GitHub:** anonymous GitHub API queries for repo `skopevoj/spoti.pw`, `main` commit, recursive tree, releases (8) and raw README/LICENSE; tree pinned to commit `031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716`. Only facts, release-note summaries and metadata of 10 docs media files were recorded; no repo code/images copied.
5. **External search:** web search was used to look for publicly indexed documentation or Workshop listings. One search-result snippet pointed to a third-party page (`kinkaliyov.xyz`) linking to a Chroma creator profile route; that page was not treated as authoritative and the route only produced the same `/signin` redirect. No indexed Workshop listing content was found as public evidence.

## 5. Evidence classification (used consistently)

| Class | Meaning | Examples | Presentation |
| --- | --- | --- | --- |
| **Access evidence** | Direct HTTP observations | 307/200, sizes, hashes, headers, metadata in redirect shell | `http-evidence.json`, `accessibility-report.md`, category `redirect-metadata.json` |
| **Public documentation / claims** | Statements on accessible public pages or docs | Homepage copy, Terms/Privacy, release notes, redirect title/description | Short quotes/paraphrase with URL and date |
| **Observed client-code evidence** | Rules/strings read in publicly served website JS/CSS or preview markup | Contract 1 validators, prelude summaries, lock CSS engine, preview fields, built-in style names | Category `*-notes.md`, `shared/public-client-evidence.md`; marked observed, not official |
| **Inference** | Schemas/research judgements derived from evidence | `schemas/inferred-*.schema.json`, Spotium feasibility | Separate files with explicit `x-status: inferred-not-official`, evidence and confidence; not labelled official |
| **Inaccessible / unknown** | Information that requires auth, real entries, device/runtime testing or unreleased sources | Workshop listings/entries, bundle formats, API payloads, native renderer | Explicitly listed as not retrieved/unknown; no guessing |

No page-name-only invention was allowed. For example, the `/workshop/presets` title says "Equalizer, reverb and effects"; the detailed keys are only included because public preview code contains descriptors for them, and are labelled preview/settings-model evidence, not an official preset bundle schema.

## 6. Format analysis method

- **Static reading of minified public JS:** embedded template strings (WGSL preludes), validators, error messages, constants and default objects were inspected. Summaries list manifest fields, guards, limits, defaults, entry points, prelude data groups, bindings and named elements. No prelude source or built-in CSS is copied into the repo.
- **Cross-checks:** where possible, facts were cross-checked across chunks — e.g. shader validator in `2h482blayqju-.js` against bar preview helpers in `2mqzgohxbzyv5.js`; lock engine/built-ins in `3k6dq3b6admps.js` against homepage showcase ids; audio preview fields across `2mlvwsr4dx1_1.js`, `2mqzgohxbzyv5.js` and `0r6i-14qkii5y.js`; shell actions across `0831hz4_-zhdi.js` and `42jtpx7u5ep63.js`.
- **Rules → schema:** four inferred JSON Schemas were written for shader manifest, lyrics shader manifest, lock style preview input (partial) and audio preset preview/display model (partial). Each declares `x-status`, confidence, evidence URLs + hashes and unknowns. Known gaps (e.g. lyrics manifest byte cap, actual stored audio preset format) are stated rather than filled by invention.
- **Documented vs inferred:** public pages and release notes are described as documented/announced. Contract details are described as observed in public website code. Feasibility and any generalisation are described as inference.
- **Native app:** not available for inspection; app behaviour is not inferred from web preview beyond clearly labelled uncertainty. No compatibility claim is made.

## 7. Asset handling

- Every asset has a metadata record with original URL, filename, type, size, SHA-256 (or `null` + reason), retrieval date, category, attribution/licence, provenance and preservation decision.
- **Preservation rule:** preserve nothing whose licence/permission is unclear or restrictive. Chroma Terms restrict Workshop reuse to Chroma; code is PolyForm Strict 1.0.0; font/media licensing is unclear per file. Result: **0 Chroma binaries/assets preserved**. Temporary `/tmp` copies were never committed.
- **No rename/obscuring:** paths/filenames are unchanged. Only `/workshop/bar-frame.webp` has an explicitly inferred category (from filename/path), not claimed from page context.
- **Hashes:** computed for every fetched public client chunk (44) and the one fetched media file (`/screenshots/frame.webp`), plus response bodies and target shells. Head-only asset rows record `sha256: null` and reason.
- **404s recorded:** `/og/workshop-tab-bar.png` is kept as a 404 record; no placeholder image was created.

## 8. Spotium integration research

- Local inspection was read-only: shader stack files (`tweak/Sources/Shared/Shader/*`, `App/ShaderPages.m`, `Redesigned/Player/PlayerField.x`), tab-bar files (`Redesigned/Navbar/*`, `SGRGlass.m`), lock-screen components (`Shared/LockScreenLyrics/*`, `Shared/LiveActivity/*`, `Shared/LockScreenArtwork/*`), audio effects (`Shared/AudioEffects/*`, `App/AudioEffects*Page.m`), and existing docs (`docs/detailed/architecture/audio-effects.md`, `docs/detailed/research-and-evidence/chroma-parity.md`, `outputs/phase15b-shader-architecture.md`).
- For each category, the analysis records existing components, architecture needed, available inputs, missing dependencies, feasibility, testing requirements, Spotify runtime limits and whether independent implementation is possible. Feasibility is an engineering judgement from source/docs, not a measured result.
- No core code was changed and no harness/device test was run in this pass. Prior docs already note unverified device/audio runtime; that limitation is carried forward.

## 9. Verification and quality review

- All JSON files were validated with Python's JSON parser; required deliverables/paths, directory tree, counts, internal hashes and git pre/post status were checked.
- A single independent audit (`freebuff_auditor`) was run after archive creation; valid findings were corrected and the checks were re-run. It was not spawned a second time.
- No broad Spotium tests were run because no core Spotium code changed.

## 10. Limitations

1. **Gated content:** all five Workshop categories require sign-in; the catalogue, entries, uploads, downloads, comments, profiles and any gated API could not be studied. No completeness is claimed.
2. **No official schema docs:** contracts/validators were reconstructed from minified public site code. Public site code may differ from the native app or future builds.
3. **No real interoperability samples:** no legitimate Chroma bundle was obtained; schemas are inferred and untested against real files.
4. **No device/runtime testing:** Spotium feasibility, Spotify overlay behaviour, lock-screen mechanisms and audio effects were not executed on device.
5. **Dynamic site:** terms/privacy and bundles may change; Privacy was updated 22 Dec 2026, one day before retrieval. All observations are dated 23 Dec 2026 (HTTP dates 08:33–08:55 GMT; 08:34:14–08:34:16 for main pages; 08:55:20 for the extra HEAD; see `shared/http-evidence.json`).
6. **Third-party context was not authoritative:** no third-party page was relied on for Workshop facts.
