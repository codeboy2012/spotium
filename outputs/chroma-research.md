# Chroma 1.3.0 — Research Report

**Date:** 21 December 2026
**Subject:** Chroma 1.3.0 (official public sources + local compiled reference artifacts) with Chroma 1.2.0 as the public baseline
**Status of this document:** Research and specification only. No app source, build configuration, IPA, verification gate or Git history was changed for this research. Runtime behaviour of Chroma and of Spotium was **not** verified; runtime must be verified on a device in a later task.
**Companion files (all in `outputs/`):**

| File | Purpose |
|---|---|
| `chroma-research.md` | This report: sources, method, findings, full feature catalog |
| `chroma-feature-inventory.json` | Machine-readable inventory of all 85 features (canonical data) |
| `chroma-feature-matrix.md` | Chroma 1.3.0 vs Spotium / PwEevee comparison, conflicts, unique features |
| `chroma-1.3.0-vs-1.2.0.md` | Differences between 1.3.0 and 1.2.0, missing components, conflicts |
| `chroma-dependencies.md` | Frameworks, extensions, services, APIs, subscription requirements |
| `chroma-screenshot-index.md` | 56 prepared real-device rows (capture pending) with visual-reference evidence status/refs annotated |
| `chroma-unknowns.md` | Unanswered questions, uncertain behaviour, missing evidence |
| `chroma-reconstruction-roadmap.md` | Planning-only implementation roadmap |
| `chroma-ui-specification.md` | Phase 2/3: navigation hierarchy, 80-screen inventory, UI control catalogue, visual design system, screenshot matching, Phase 3 visual tokens/components (§9) |
| `chroma-component-architecture.md` | Phase 2: components, dependencies, provenance, feature-to-component map, C12→C13 diff, kit icon analysis |
| `chroma-source-analysis.md` | Phase 2: public repository source findings, 85-feature applicability, issues/PRs, limits |
| `spotium-v4-architecture-proposal.md` | Phase 2: proposed modular architecture, ownership, boundaries, compatibility strategy |
| `spotium-v4-gap-analysis.md` | Phase 2: 85-feature v4 statuses, sub-capabilities, five readiness matrices, blockers |
| `spotium-v4-test-plan.md` | Phase 2: 22 static, 41 runtime, 20 visual planned tests |
| `chroma-evidence-register.json` | Phase 2/3/4: 26-source register, 44 visual references (`CH-VR-001..044`), per-feature evidence index and `ipa_forensics` component records (CH-IPC-001..016) |
| `docs/research/chroma/chroma-ipa-forensics.md` | Phase 4: Desktop IPA inventory, extraction verification, component/tweak identification, Mach-O metadata, variant comparison, xkvm review |
| `outputs/ipa-forensics/` | Phase 4: extracted trees (`<variant>/`), per-variant full manifests (`manifests/`), `component-index.json`, `extraction-verification.json` |
| `chroma-screen-hierarchy.json` | Phase 2/3: structured 80-screen hierarchy with feature IDs, visual refs and pending real-device statuses |

**Directory decision:** The eight requested `chroma-*` files are in `outputs/`, not `docs/`. Existing Chroma research artifacts already live in `outputs/`, and `scripts/branding-audit.py` explicitly allows Chroma-named reports in `outputs/` while a new `docs/` file containing "Chroma" would fail the branding audit. Existing reports are preserved unchanged.

---

## 1. Research status and confidence definitions

These are **research statuses**, not implementation statuses. Each feature in `chroma-feature-inventory.json` has one status, a confidence value, a version scope and evidence items.

| Research status | Meaning | Count |
|---|---|---:|
| `DOCUMENTED` | Confirmed by official documentation, official release notes, or authoritative artifact evidence (compiled Chroma reference binary, plists, extracted strings). | 46 |
| `OBSERVED` | Visible in a genuine official demonstration on the chroma.pw homepage, including 31 official demo clips in the Desktop folder (byte-identical to live media, Phase 3). **No user-supplied real-device screenshots exist yet**, so OBSERVED still means "official homepage demonstration saw the UI", not device testing or a real-device screenshot review. Local WebP stills never upgrade to OBSERVED. | 34 |
| `INFERRED` | Reasonably inferred from available evidence (keys, class names, short release-note lines) but not directly confirmed. | 2 |
| `UNKNOWN` | Insufficient information to establish behaviour. No whole feature was assigned UNKNOWN because uncertain candidates were kept in `chroma-unknowns.md` rather than invented as features. | 0 |
| `CONFLICTING` | Sources disagree; the disagreement is recorded, not resolved. | 3 |
| **Total** | | **85** |

**Confidence:** `High` = direct official copy and/or authoritative artifact evidence without a material contradiction found (39 features). `Medium` = evidence exists, but a Plus gate hook, server behaviour, exact scope or a secondary detail is unresolved, or the evidence is static analysis only (46 features). `Low` was not used for features; vague candidates were left in `chroma-unknowns.md`.

**Spotify compatibility rule:** A feature's Spotify compatibility is written only where known. Version support is never assumed to carry across Spotify versions. C13 targets Spotify 9.2.8; public 1.2.0 and the 1.2.0 kit target Spotify 9.2.4. Private Spotify hooks in a 9.2.4 build are not evidence that the same hooks exist in 9.2.8.

---

## 2. Source register

| ID | Source | URL / path | Date | What it supports | Limits / caution |
|---|---|---|---|---|---|
| S1 | Chroma official homepage | https://chroma.pw/ | Accessed 2026-12-21 | Feature sections and names; "Built and tested on Spotify 9.2.4"; Plus vs Premium wording; official demonstrations | Marketing copy, not a spec; demo shows UI but not all settings |
| S2 | Chroma Terms | https://chroma.pw/terms | Page says last updated 2026-11-30 (search index showed 2026-11-20); accessed 2026-12-21 | Plus billing (Patreon monthly, Ko-fi year paid once / paid once), 14-day offline check, no refunds in stated cases, project can stop, AutoMix needs Spotify Premium, PolyForm Strict licence, no unlocking/ads/downloads, audio processed on phone | Marketing/legal text; not technical spec |
| S3 | Chroma Privacy | https://chroma.pw/privacy | Last updated 2026-12-11; accessed 2026-12-21 | Daily check, crash and problem reports, account data, Plus network features list, lyric sources named, lyrics timing sharing, Discord linking, crawler/analytics note, contact address | Still lists animated covers and artist logos under Plus network features, which conflicts with the public 0.51.0 free copy; server internals not described |
| S4 | Chroma Patcher | https://chroma.pw/patch | Accessed 2026-12-21 | Public patcher offers "Chroma 1.2.0 for Spotify 9.2.4"; browser-local patching | No 1.3.0 offer on this page at access time |
| S5 | skopevoj/spoti.pw README | https://github.com/skopevoj/spoti.pw | Accessed 2026-12-21; repo created 2026-09-07 | Project description, iOS 26+ redesign, iOS 16.1+ native look, Spotify 9.2.4, no IPA distributed, 0.22.0/0.23.0-beta source notice, PolyForm Strict, ten languages, credits | README describes the project generally, not 1.3.0 |
| S6 | skopevoj/spoti.pw Releases | https://github.com/skopevoj/spoti.pw/releases | Accessed 2026-12-21 | Latest public release v1.2.0 (3 Dec 2026); earlier releases 0.18.0–1.0.0-beta.2; v1.2.0 notes; **no v1.3.0 release** | Public releases lag the local C13 build |
| S7 | CHANGELOG.md | https://github.com/skopevoj/spoti.pw/blob/main/CHANGELOG.md | Accessed 2026-12-21 | File ends at 0.22.0 | Stale; not a source for 1.3.0 |
| S8 | Chroma 1.3.0 reference IPA (C13) | `out/chroma-1.3.0.ipa` | Inspected 2026-12-21 (read-only) | Compiled main dylib 1.3.0-beta.4; 174,006,779 bytes; SHA-256 `23b7fa30…a2ed29`; Spotify 9.2.8 (920802985); 1,070 classes; 22 1.3.0 What's New entries; plists, frameworks, strings, extensions | Compiled binary evidence is strong for *presence* of UI/classes/copy and weak for exact runtime behaviour; no source code |
| S9 | Chroma 1.2.0 IPA and 1.2.0 kit (C12) | `out/chroma-1.2.0.ipa`; `out/spoti.pw-1.2.0-kit.zip` | Inspected 2026-12-21 (read-only) | Chroma 1.2.0 on Spotify 9.2.4; 906 classes; dylib 15,251,296 bytes; kit 54 members; package contents and hashes | Kit is not a 1.3.0 implementation |
| S10 | Workspace audit and reconstruction reports | `CHROMA-PLUS-FEATURE-AUDIT.md`; `outputs/chroma-pweevee-compatibility-matrix.md`; `outputs/chroma-1.3.0-component-preservation-report.md`; `outputs/chroma-1.3.0-component-inventory.json`; `outputs/chroma-foundation-audit.md`; `LOCKED-FEATURE-IMPORT-PLAN.md` | 20–21 Dec 2026 | Prior evidence: 48 restricted rows, 34 Plus-gated features, endpoints, class/component diffs (230 expected C13 Chroma components = 225 added + 5 changed stock), kit comparisons, conflict register | Prior analysis reused as secondary evidence; its facts were cross-checked where possible |
| S11 | Third-party AltStore release | https://github.com/wyatt-poole/altstore-repository/releases/tag/chroma-1.3.0-beta.1-spotify-9.2.4-build30 | Published 2026-12-08 | Shows a third-party "Chroma 1.3.0-beta.1 for Spotify 9.2.4" build exists | Conflicts with C13 (beta.4, Spotify 9.2.8); not an official Chroma channel; not inspected |
| S12 | Chroma on Patreon (public post index) | https://www.patreon.com/cw/chromapw | Accessed 2026-12-21 | Public post titles: "Chroma 0.50 and Plus are out" (Oct 4), 0.51.0 (Oct 14), 1.0.0 (Oct 31), 1.1.0 (Nov 19), 1.2.0 (Dec 3); Phase 2 addition: index also lists "Chroma 1.3.0 is out" (Dec 17; see S20) | Post bodies are locked; not accessed |
| S13 | Stringers.io article | https://stringers.io/en/github/gh_skopevoj__spoti.pw.html | 2026-11-06; accessed 2026-12-21 | Context on the public repository | Secondary, auto-generated style; not used for feature claims |
| S14 | In-app What's New strings (meta source) | `about.whats_new.*` keys extracted from C13 and C12 main dylib | Inspected 2026-12-21 | 159 What's New key families; 22 entries for 1.3.0; 23 for 1.2.0; 1.3 release-note copy quoted throughout | Extracted as key/title/message triples; one 1.3 entry (`about.whats_new.1_3_0_alpha_1.games.message`) is missing from the extraction |
| S15 | Chroma Live page | https://chroma.pw/live | Accessed 2026-12-21 | Landing page exists; without a full session link it only shows "This link is incomplete" | Live session contents not observable without a phone session |
| S16 | Chroma Workshop page | https://chroma.pw/workshop | Accessed 2026-12-21 | Workshop/store web page exists | Sign-in required; not bypassed |
| S17 | skopevoj/spoti.pw Issues | https://github.com/skopevoj/spoti.pw/issues | Accessed 2026-12-21 | 70 open issues; user reports #256 Sing quality catch-up, #250 glass lyrics, #251 Canvas unsupported countries | User reports are unverified; not official statements |
| S18 | Reddit r/sideloaded user thread | https://www.reddit.com/r/sideloaded/comments/1ycsgoh?sort=new | 2026-12-04 | User crash report context | Anecdotal; unverified |
| S19 | Spotium / PwEevee workspace evidence | `tweak/Sources`; `outputs/Spotium-v4-test.ipa`; `docs/tweaks.md`; sibling `../PwEevee-main` (3.6.2) | Accessed 2026-12-21 | Comparison side of the matrix: current Spotium source (335 files, test IPA classes 142, 73 icons, 6 appex, Spotify 9.2.4, 0 Plus gates) and PwEevee-main 3.6.2 (530 files, Spotify 9.2.4) | Static source/artifact inspection only; Spotium additions unverified at runtime |
| S20 | Patreon post title "Chroma 1.3.0 is out" (Phase 2 addition) | https://www.patreon.com/chromapw/posts/chroma-1-3-0-is-178526044 | Dated 2026-12-17 in Patreon index/sitemap; accessed 2026-12-21 | First-party public title announcing 1.3.0; consistent with the local 1.3.0-beta.4 build | Body locked; no feature details, target Spotify version or install link visible; not accessed |
| S21 | skopevoj/spoti.pw history, tags, AGENTS.md, LICENSE, CLA (Phase 2) | https://github.com/skopevoj/spoti.pw/commits/main; /tags; /blob/main/AGENTS.md; /blob/main/LICENSE; /blob/main/CLA.md | Accessed 2026-12-21 | Public source stops at 0.22.0 base; private repo makes releases; tags v1.2.0 etc. point to `425d68b`; PolyForm Strict from 0.50; GPL-3.0 up to 0.21.1; CLA assigns copyright | Public snapshot only; not 1.3.0 |
| S22 | Public source files at skopevoj/spoti.pw main (Phase 2) | https://github.com/skopevoj/spoti.pw/tree/main/tweak/Sources; /extension; /.github/workflows; /scripts; raw `tweak/Makefile` | Accessed 2026-12-21 | File/class/function map for base lyrics, audio effects, speed/pitch, haptics, tab bar, pages, lock screen, Live Activity, updates, backup, build/CI | 0.22-era only; no Hub/Shaders/Sing/Stage/AutoMix/Plus/Local Files/Recaps/recognition/Safari extension |
| S23 | Community ecosystem listings (Phase 2) | AltStore listing S11; https://github.com/samj-exe/taurus; https://github.com/codeboy2012/PwEevee; Reddit threads S18 | Accessed 2026-12-21 | Community builds/discussion context; taurus describes itself as a Chroma alternative | Not official; not authoritative; artifacts not inspected |
| S24 | Desktop reference folder 'PwEevee UI's' — visual evidence intake (Phase 3) | `~/Desktop/PwEevee UI's/` (51 files, 980,285,926 B): 31 MP4 official homepage clips, 13 WebP device-framed stills, 5 IPA variants, 1 kit ZIP, `.DS_Store` | Accessed 2026-12-21; clip downloads recorded 2026-12-18 | 44 visual references `CH-VR-001..044`: 31 clips SHA-256-equal to live `https://chroma.pw/media/home/rest/*`; 13 stills 600×1227 with no origin metadata; artifact fingerprints | Local reference; stills provenance unconfirmed (U-25); clips demonstrate UI only, not runtime/build; IPAs not executed; source is mixed/unverified |
| S25 | Desktop IPA payloads 'PwEevee UI's' — IPA forensics extraction (Phase 4) | `/Users/codeboy2012/Desktop/PwEevee UI's/` (5 IPAs: `9tmvx3.ipa`, `chroma-1.3.0.ipa`, `chroma-1.3.0-no-duo.ipa`, `chroma-1.3.0-only-duo.ipa`, `chroma-1.3.0-pweevee.ipa`) | Extracted 2026-12-21 (read-only) | 4,871 extracted files (739 + 4×1,033), 0 extraction errors/symlinks/extra files; 16 component records CH-IPC-001..016; host weak-load wiring; standard/no-duo/only-duo payload byte-identical to C13; pweevee branding-only main dylib; 9tmvx3 = legacy Taurus 0.60.6 / Spotify 9.1.90 | Static only; no IPA executed/re-signed/repackaged; runtime loading and feature behaviour unverified; compiled components not licensed for reuse; U-30 provenance open |
| S26 | xkvm-ios-injector repository source review (Phase 4) | https://github.com/blessed0x/xkvm-ios-injector | Accessed 2026-12-21 | Repository exists (MIT, created 2026-08-22, single commit `5d768662dc` 2026-09-13, 4 stars, 0 forks/issues, not archived, no GitHub releases); pure-Go macOS-primary tool; extract collects all dylib/framework/bundle/appex but flattens to basename and does not preserve full paths; has injection/decrypt/device operations beyond extraction | Source/API inspection only; no binary/script downloaded or executed; extraction not used (manual `ditto` + manifests chosen) |

**Version-date note (updated by Phase 2):** Official pages, public releases and the patcher accessed on 21 Dec 2026 still present **1.2.0 for Spotify 9.2.4** as the latest public install. Phase 2 additionally found a first-party Patreon post title **"Chroma 1.3.0 is out" dated 2026-12-17** (S20); its body is locked and no public GitHub release, changelog, install offer, target version or source was found. The local reference IPA C13 is a **1.3.0-beta.4** build for **Spotify 9.2.8**. A third-party AltStore release advertises a 1.3.0-beta.1 build for Spotify 9.2.4. These remain recorded as unresolved/conflicting; see `chroma-unknowns.md` U-01 and U-02.

---

## 3. Method

1. Read every official page that was publicly accessible (homepage, terms, privacy, patch, live, workshop) and recorded what each page states, its date, and what it does not state.
2. Read the public GitHub repository README, releases and CHANGELOG; recorded that public releases stop at v1.2.0.
3. Inspected the local reference IPAs and kit read-only: Info.plists, app extensions, linked frameworks (`otool -L` on temporary copies, since deleted), class lists, in-app What's New strings, settings keys and endpoint strings. Temporary files were kept in `/tmp`; reference hashes were verified unchanged.
4. Cross-checked all claims against prior workspace reports and recorded conflicts instead of choosing a side.
5. Created one canonical 85-feature inventory (IDs `CH-<area>-<nn>`) and generated the catalog below from it so that the Markdown and JSON cannot drift apart.
6. Did not sign in, did not bypass paywalls/authentication/locked content, did not download or redistribute Chroma binaries, did not run Chroma.
7. Compared against current Spotium source and the sibling PwEevee-main snapshot in `chroma-feature-matrix.md`; no runtime parity is claimed from class or file names.

**What "1.3.0" means in this report:** unless stated otherwise, "1.3.0" = the compiled reference C13 (`out/chroma-1.3.0.ipa`, main dylib version 1.3.0-beta.4, Spotify 9.2.8). "1.2.0" = public 1.2.0 release notes + C12 (`out/chroma-1.2.0.ipa` / kit, Spotify 9.2.4). Statements derived only from C13 are labelled so.

---

## 4. Key findings by area

### 4.1 Main interface and navigation (21 features)

- Chroma 1.3.0 has a redesigned interface with a Music-app-like player, pages and tab bar, on top of a native (iOS 16.1+) look option (S1, S5, S8). Classes and copy show an extensive page set: Home, Search, Library, Liked Songs, playlist, album, artist, profile, queue/Up Next, settings, plus a Welcome tour and app-language page.
- The **Chroma Hub** replaced the earlier Workshop store UI (public 0.51.0-beta.1 Workshop → 1.1.0-beta.3 Hub; 1.3.0 "takes the look of the store on chroma.pw" and adds **Shared by You**) (S8, S10). The Hub is Plus-gated. Workshop still exists as the web store at chroma.pw/workshop (sign-in required, not inspected).
- **Search/discovery conflict (CH-MI-05):** C13 contains Hub/Workshop/settings search classes and `hub.search` strings, while C13 copy also says **"Search isn't available yet. Each kind's list can still search."** Sources disagree on whether search is live in 1.3.0; recorded as `CONFLICTING` and U-03. Hub searching is separately described as a Plus feature ("Searching chroma.pw comes with Chroma Plus.").
- 1.3.0 additions from the in-app notes: Liked Songs blue look, Chroma Hub/Shared by You, Home & tab bar changes (top-pick shelves, shortcut tiles leaving Liquid Glass, glass colour for tab bar/mini player), artists and albums rows/large covers/photo and cover sources, search in playlists (beta.2), and a Player design change.
- Many interface features are free (tab bar, its editor and the mini player became free for everyone in 1.2.0; tab-bar shaders remain Plus). Several interface features credit Chroma Plus explicitly; where the exact gate hook was not isolated, the feature is marked Medium and listed in `chroma-unknowns.md`.
- The iPhone Duo layout and iPad layout are documented by in-app notes (CH-MI-17, CH-MI-18); exact layouts and build gating were not visually reviewed.

### 4.2 Appearance and customization (17 features)

- **Themes (1.3.0):** a new Themes page with a **light theme** for the redesign and album/playlist/artist pages coloured from their covers "the way the Music app does it". Copy: "Applying it comes with Plus." Exact scope of theme editing/creation is unresolved (Medium).
- **Looks (1.3.0 beta.2, Plus):** hold the picture at the top of an artist or album page to pick a Look others made ("a picture, a logo and an effect together"), heart liked Looks or make your own. C13 has Looks classes and `/api/app/looks/*` endpoints; copy says "Sharing Looks is paused for now. Your design stays on this phone." Earlier sources: the homepage lists "Looks", C13 release note "Looks come with Plus."
- **Logo effects:** present in compiled Chroma (C13 stores + `/api/app/logo-shaders/compile` per prior audit). The prior audit cites both C12 and C13 evidence for logo effects, so whether they first shipped in 1.2.0 or 1.3.0 is unresolved (U-13). Personal logos and the logo editor are 1.2.0 features; sharing/community logos are Plus.
- **Shaders:** player, tab-bar, lyrics, logo and shared shader stores exist in compiled Chroma. 1.3.0 adds **HDR shaders** that can shine brighter than white in the player and around the tab bar, with Plus ("Shaders come with Plus."). The homepage also documents a browser shader editor and on-device debugging. No standalone `.metal`/`.metallib` files were found in the IPA; shaders are compiled/server-connected (S10).
- **Animated covers/artwork:** personal animated covers, Canvas/artist clips and lock-screen artwork are free per public copy; sharing covers/clips and browsing shared ones is Plus (1.2.0 beta.3; Terms; account copy). 1.3.0 "Artists and albums" lets users choose where artist photos and album covers come from and in which order.
- **Lock-screen styles** are Plus-gated (1.0.0-beta.1 note; C13 copy "Sign in with Plus to use lock screen styles."). **Fonts:** local app-wide font choice plus Workshop fonts (Plus).
- **Alternate app icons:** C12 and C13 have 41 phone/iPad icon entries and 206 `SGAppIcon` PNG assets (164 frames + 42 previews); 1.2.0 added the Disco icon in eleven colours; the current Spotium build has 73 different icons; the kit's 42 packaged icon blobs match 0 of 42 of the kit's own declared hashes (protected payload with no decoder in the kit), and the kit's icon blobs do not match C13 (S10).
- **Plus/free conflicts from public sources (still open):** the 0.51.0 free-for-everyone note (vibrations, line meanings) and personal animated covers/artist logos versus the current privacy page, which still lists animated covers, artist logos and others as Plus network features; the homepage does not mark speed/pitch as Plus while the prior audit groups them with Plus-gated audio effects. The precise gates are in `chroma-dependencies.md` and `chroma-unknowns.md` U-12.

### 4.3 Music and playback (14 features)

- **Audio effects engine** (Plus in C12/C13): Graphic EQ, bass boost, compander, convolver, reverb, balance for each output, output control, ViPER DDC files and effect scripts, per-output and per-song settings, a files library, presets (Chroma presets Warm/Bass/Vocal/Electronic/Late night; community presets) and **AutoEq** headphone corrections. 0.50.0 notes introduced presets/AutoEq; 1.2.0 beta.1 added per-output left/right balance. C13 copy: "Plus is required to use audio effects.", "Presets come with Plus", "Shared presets come with Plus".
- **Speed, pitch and reverb:** speed without pitch change, pitch without tempo change, "Pitch follows speed", a Reverb slider, per-song/per-output settings and "hold either side of the cover plays faster". The homepage describes these as sound changes made on the phone and does **not** mark them Plus; the prior Plus audit groups them with the Plus-gated audio-effects row. Scope unresolved (Medium).
- **Sing** (Plus, iOS 18+ per prior audit): on-device voice removal/vocal control with a downloadable voice model; 1.3.0 beta.1 adds separate models for **Sing along** and the **Stem mixer**, each shown by cleanliness/speed, with **Studio** as the cleanest; beta.4 lets the song play while Sing gets ready and then fade into the mix, and opens the stem mixer and Stage from a button at the bottom of the player.
- **Stem mixer** (Plus, part of Sing/Stage): C13 adds per-stem faders and a stem-mixer model. **Stem list conflict (CH-MP-10):** the 1.1.0-beta.3 in-app note names vocals, drums, bass and melody; the prior audit lists voice, drums, bass, guitar, piano and melody/other per-stem faders. Recorded `CONFLICTING`, U-06.
- **Stage (1.3.0 alpha.4, Plus):** hear a song's instruments around the listener in a club, concert hall or arena; drag instruments; with AirPods the band stays in place as the head turns. C13 strings show Stage > Spatial, Venue, Head tracking, Bring back in front after, Room, Sing and Model; some audio effects are paused while Stage is on. The homepage lists "Spatial voice — The voice stays in front of you", which is related but not fully separable from Stage in public copy.
- **AutoMix:** automatic beat-matched transitions between songs on playlists, albums and radio, with Apple Music-style transition options (curve effects, DJ loops, spinbacks, stops, artwork moving with the mix, transition previews) and a crossfade fallback. **Requires Spotify Premium only** ("AutoMix needs Spotify Premium. It works only while the Spotify account signed in has Premium."; Terms: never writes a plan change; legacy Plus-era flag unresolved). Helper dylibs `SpotifyGlassAutoMix.dylib`, `SpotifyGlassAutoMix26.dylib` and `SpotifyGlassAppGroups.dylib` are byte-identical across C12, C13 and the 1.2.0 kit (S10); they link weak private `_SonicKit_MusicKit` / `_SonicKit_MusicKit_Packages`.
- **Local files:** Your Files page, ratings, import of local audio (WAV in 1.2.0), artist/album/folder pages, Edit Info, lyrics saved in local files and imported LRC, animated covers offline, Find Tags/Suggest Tags (Plus offers). C13 also carries the stock Spotify 9.2.8 `LocalFilesShareExtension.appex` (not a Chroma-built extension; absent from 9.2.4).
- **Sleep timer:** duration/end-of-track/end-of-album options, fade, Live Activity timer control, Siri/Shortcuts action; Shortcuts copy says "the sleep timer needs Plus". In-app timer gate not isolated.
- **Vibrations / Music Haptics:** free since 0.51.0; Controls, Music Haptics with "Follows" (Everything/Beat/Bass), and 1.3.0 **Tab bar taps** on the Vibrations page.
- **Volume and device:** a volume slider for this iPhone or the Connect device, a devices button that shows what plays (1.2.0) and must not be confused with output-specific audio-effect controls; 1.3.0 beta.4 adds an option to show Apple's device icon for AirPods/HomePod/Mac beside Spotify's icons.

### 4.4 Lyrics and singing (10 features)

- **Word-by-word karaoke** is a core free feature with multiple lyric sources, per-song source picker/timing shift, offline lyrics, language/translation tools, Genius line meanings, pronunciation (furigana, romanised Korean), right-to-left layout and lock-screen lyrics.
- **Lyrics source conflict (CH-LS-02):** homepage says "Five sources"; the privacy page names four direct sources (Musixmatch, LRCLIB, Genius, Spicy Lyrics); 1.0.0-beta.1 notes add KuGou and QQ Music. Recorded `CONFLICTING`, U-05.
- **Translation:** community Musixmatch translations or the user's own Google Gemini API key (privacy page: lyric lines and the user's own API key go to Google). Chroma does not appear to provide a bundled translation key. Live Activity translation option exists in C13.
- **Imported lyrics:** Import / Paste Lyrics / Remove Imported Lyrics rows plus a lock-marked Plus row; exact gated action unresolved (Medium).
- **1.3.0 additions (beta.2):**
  - **Automatic lyric timing and Sync and Share (Plus):** "With Plus, your iPhone can time a song's lyrics word by word while it plays and share the timing, so others get it too." Settings: Time Lyrics Automatically, Listen From Each Song's Start, Word Timing Model, and Sync and Share; a model must be downloaded. Privacy page: "the app sends the song ID, the timed lyrics and the account to chroma.pw… the timing is then given to others without the name on it. No audio is sent." C13 has `SGRLyricsTimingPiece`, `SGRTimingLook`, `SGWaveSync`, `SGSongSync`, `SGAlignModelLoader` and `/api/app/lyrics-timing/*` endpoints.
  - **Rhyme highlighting (Plus, English only):** "Words that rhyme in English songs can get a soft colour, one for each rhyme. Turn it on with Highlight rhymes on the Lyrics page. It comes with Plus." Backed by `/api/app/rhymes/dictionary` per prior audit.
- **Lock-screen lyrics** are listed under "With Plus" in account/offer lists but no direct gate hook was isolated (Medium). **Landscape lyrics/player** is Plus-gated in Chroma ("Turn sideways is Never or no Plus") and has the same class name as Spotium's independent landscape feature.

### 4.5 Discovery and additional features (7 features)

- **Music Recognition (Shazam), 1.3.0 alpha.1, Plus:** waveform button on Search or its own tab; lyrics follow the music; every try is kept in **Previous Finds**. C13 settings strings: Listen Now, Previous Finds, Play from Here Automatically, Synced Lyrics After a Match, Sync Lyrics Automatically, Haptic on Match, Save Recordings on This iPhone, Delete Recordings After, Delete All Recordings. ShazamKit framework is linked and Shazam endpoints (`amp.shazam.com`) appear in strings.
- **Ambient sounds** (Plus): scenes and individual sounds (C13 keys: Cabin, Cafe, Library, Rainy night, Seaside; Distant bells, Creek, Flight, Meadow, Quiet voices, Page turns, City rain, Rain on glass, Light rain, Sea wind) mixed beside or instead of music, with My mix, timer, Download all, Lower during loud music, Sleep timer fade, Home card, Switch in the player, Pause for podcasts. Catalog/files come from chroma.pw.
- **Recaps:** weekly/monthly/yearly listening story recaps with archive, poster cards, calendar/streak/time-of-day cards, announcements and Play as recap. Copy: "Weekly and monthly recaps come with Plus. The yearly one is free." Yearly-free exception is copy-based, not a traced branch.
- **Listening stats:** local (on-device) top artists/songs/albums, streaks, hours, period scrub, comparison and "Import Spotify data" (Spotify export import). C13 notes prompt users to unzip large archives in Files.
- **Playlist games (1.3.0 alpha.1):** six games on a playlist — Guess the Cover, Finish the Lyric, Pairs, Cover Puzzle, Guess the Song, Order by Year — with best scores, board sizes, streaks, timers and a "With Music" mode for Finish the Lyric (needs Sing/Plus). The alpha.1 games What's New message is missing from the extraction; rules are only partly documented.
- **Podcasts and audiobooks (1.2.0):** show pages, episode player with skip 15, speed, sleep timer, chapters, transcript and queue; a switch can hide podcasts/audiobooks from Home and Search.
- **AI content marker** (INFERRED): one release-note line plus C13 `ai_content.settings.title`; badges in Search and on artist pages. Data source and exact behaviour are unknown.

### 4.6 Extensions and integrations (11 features)

- **Open in Chroma (new in 1.3.0 beta.1):** Safari web extension `SpotifyGlassLinks.appex`, bundle ID `com.spotify.client.links`, principal class `SGLinksHandler`, minimum iOS 16.0, manifest v3, content script on `open.spotify.com`, `spotify.app.link`, `spotify-alternate.app.link`. Not in the 1.2.0 kit. Spotium has its own source-built extension with the same bundle ID/principal class → conflict.
- **Live Activity:** `SpotifyGlassLiveActivity.appex` in C12 and C13, bundle ID `com.spotify.client.liveactivity`, executable `SpotifyGlassLiveActivity`, minimum iOS 17.0. Three views per 0.50.0 notes: Lyrics (line being sung plus next), Queue (Up Next), Controls (control menu with Chroma's sleep timer). C13 appex binary 492,048 bytes vs C12 492,016 bytes; prior audit counted 9 action metadata entries in the kit vs 10 in C13 (exact metadata diff in `outputs/chroma-1.3.0-component-preservation-report.md`). Spotium has its own Live Activity extension with the same bundle/executable identity → conflict.
- **Siri, Shortcuts, Action Button, Control Center (Plus):** 0.50–1.3 notes and host App Intents metadata (nine `SG*` host actions in C13 per prior audit: `SGLiveActivityActionIntent`, `SGLikeSongIntent`, `SGNextTrackIntent`, `SGPlayPauseIntent`, `SGPlayQueuedTrackIntent`, `SGPreviousTrackIntent`, `SGRecognizeSongIntent`, `SGSingIntent`, `SGSleepTimerIntent`). Copy: "This needs Chroma Plus."; "the sleep timer needs Plus". Control Center controls were claimed for iOS 18 in 1.0.0-beta.1 notes; no separate ControlWidget code was identified in prior workspace inspection.
- **Web Player / Chroma Live (Plus):** open a browser live view of what the phone plays — cover, word-by-word lyrics, animated artwork — with link/code/QR sharing, who can open/control, page layout, lyrics text size, Up Next and Visualizer background. It does **not** stream audio ("the sound stays on the phone"). Uses chroma.pw `/api/app/live/*`. Spotium's LAN Web Player (port 8787) is a different feature with a similar `SGWebPlayer*` prefix → conflict.
- **Problem reports and crash reports:** shake to report, prompt after screenshot/screen recording, trim recording (1.2.0), crash reports sent at next launch, "Ask what happened after a crash", Your reports with status/replies; account needed for problem reports; up to five recordings/day and 90-day retention per C13/privacy copy. Shazam and ReplayKit/MetricKit frameworks are linked.
- **Updates and What's New:** daily check on chroma.pw (at most every six hours) with GitHub fallback per privacy page; What's New sheet/row; 1.0.0-beta.4 note says iOS 18+ can build, sign and install a new version from the user's Spotify on the phone. Public releases and patcher still show 1.2.0 for 9.2.4, so the 1.3.0 update channel is unclear (U-01).
- **Settings backup/export/import/reset:** cloud backup/restore is Plus (privacy page; 1.2.0 backup includes downloaded presets); local export/import/reset to a file exists in Account settings. C13 endpoints include `/api/app/settings-backup`.
- **Discord linking:** optional; stores Discord user ID, username and display name; Discord bot gives the Plus role while Plus is on and keeps names current; unlink deletes them; server boosters can get a gift code (one a month) through the bot. Evidence: privacy page only.
- **Hardware keyboard:** Command-Up/Down changes volume; iPad keyboard can play, skip, open lyrics and switch tabs.
- **AirPods/head gestures (Plus):** double nod likes the song, head shake skips; "Teach your gestures", sensitivity, chime on activation, try/preview, double-tap player zones. C13 classes `SGHeadGestureWatcher`, `SGHeadTrainSheet`, `SGHeadTrySheet`; uses CoreMotion. Spotium has an independent free implementation → conflict.
- **Compatibility guards (INFERRED):** unsupported Spotify version, EeveeSpotify unsupported, LiveContainer limits (Live Activity and Sing), Live Activities off/not drawn, "This copy has no Live Activity". Exact trigger logic not isolated.

### 4.7 Account and subscription (5 features)

- **Account:** optional chroma.pw account (e-mail sign-in code that expires after use, or password) used for Plus, settings backup, problem reports, Hub/Workshop and device management. Devices are tracked by key/name/model/iOS/Chroma version/install ID; sign-in/device/Plus changes are logged for one year (privacy page).
- **Chroma Plus:** a paid membership for Chroma's own features and servers, sold via Patreon (monthly) or Ko-fi (year paid once, code redeemable within 30 days; at times a Ko-fi "Plus paid once" with no end date per the privacy page). Offline use works for up to 14 days between checks (Terms); no refunds in stated cases; the project may stop at any time. The Account page shows Plus as a tilting pass; C12/C13 gate features behind `plusLocked` ("Part of Plus", lock rows, needs-Plus messages). **34 audited Plus-gated features** in the prior audit (103 call sites in C13, 94 in C12), while the 85 inventory groups them differently (20 whole-feature Plus, 19 mixed/unresolved, 1 Premium-only, 1 purchase, 44 free).
- **Plus vs Spotify Premium:** they are separate. AutoMix is the only feature found that requires Spotify Premium and not Chroma Plus; Chroma Plus never unlocks Spotify Premium features, and no Premium spoofing/unlocking was found (Terms: no unlocking, no ad removal, no downloads).
- **Support/donate sheet:** "Enjoying Chroma?" sheet (C13 string); 0.21.1 notes mention offering the donate sheet after the first tour and supporting on Ko-fi.
- **Privacy/usage controls:** Share anonymous usage, Send crash reports, Ask what happened after a crash, Shake to report a problem, Privacy & tips page; daily-check data described in the privacy page.

### 4.8 Conflicts recorded (summary)

| ID | Conflict | Where |
|---|---|---|
| CH-MI-05 | Hub search classes/strings exist, but copy says "Search isn't available yet" | `chroma-unknowns.md` U-03 |
| CH-LS-02 | Homepage "Five sources" vs privacy four named sources vs notes adding KuGou/QQ Music | U-05 |
| CH-MP-10 | Stem list: 1.1 note (vocals, drums, bass, melody) vs prior audit/C13 (adds guitar, piano, other) | U-06 |
| Versioning | Public 1.2.0/9.2.4 latest; C13 beta.4/9.2.8; AltStore beta.1/9.2.4; no official 1.3.0 notes | `chroma-1.3.0-vs-1.2.0.md` §7, U-01/U-02 |
| Plus scope | Privacy page still lists animated covers/artist logos under Plus network features; homepage doesn't mark speed/pitch; account vs in-app gates differ in places | `chroma-dependencies.md` §5, U-12 |
| Plus gate hooks | Several Plus features lack an isolated `plusLocked` hook (lock-screen lyrics, recognition, imported lyrics action, sleep timer, Find Tags) | U-09 |
| AutoMix flag | Current copy says Spotify Premium only; compiled binary has a legacy Plus-era account/remote-config flag | U-10 |
| Lyrics source count | See CH-LS-02 | U-05 |
| 1.3 games note | `about.whats_new.1_3_0_alpha_1.games.message` missing/misaligned in extraction | U-07 |

---

## 5. Feature catalog

The catalog below is generated from `chroma-feature-inventory.json` (85 features). Each entry records all 12 requested fields plus ID, research status, confidence, version scope and introduction evidence. Settings, interactions and limitations are recorded only as far as sources support them; unresolved points are repeated in `chroma-unknowns.md`.

**Evidence locators:** public sources are cited with URLs. Local reference artifacts and prior workspace reports (S8, S9, S10, S14, S19) are cited by workspace-relative path, because Chroma 1.3.0 has no public source or release notes and no public URL exists for some 1.3.0-only claims; no URL is invented for them. All 11 `OBSERVED` features cite the official homepage URL (S1). Each JSON evidence item also has `locator` and `locator_kind` fields (`url` or `local_path`).

### Main interface and navigation

#### CH-MI-01 — Redesigned UI (Liquid Glass look)

- **Research status:** `OBSERVED` · **Confidence:** High · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** Documented through public 0.22.0-1.2.0 releases; present in C12 and C13
- **Visual evidence (Phase 3):** `OFFICIAL_DEMO_OBSERVED` — CH-VR-001, CH-VR-015, CH-VR-004, CH-VR-017, CH-VR-042, CH-VR-029, CH-VR-006, CH-VR-041. Official clips may support OBSERVED; local stills are supplementary only; no runtime verification.

- **Subscription requirement:** Free

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Chroma's own iOS 26 Liquid Glass redesign of Spotify's screens, separate from the native look. Public README says the redesign needs iOS 26+, while Spotify's own look with Chroma extras runs on iOS 16.1+.

- **Purpose:** Rebuilds the look and navigation of the app around Apple Music-style layouts.

- **Location:** Appearance > Redesigned look; applies across the app

- **User interaction:** Pick the look, then restart Spotify when prompted (the two looks are never active together).

- **Settings:** Redesigned look; Redesign restart alert; Untested-on-this-iOS warning

- **Dependencies:** iOS 26+ Liquid Glass / UIGlassEffect for the redesign; Private Spotify view hooks

- **Limitations:** Needs iOS 26+ for the full redesign per public docs; Built/tested versions differ: 1.2.0 on Spotify 9.2.4, C13 beta.4 on Spotify 9.2.8; No runtime verification in this research

- **Evidence:** [S5] README: 'The redesign | iOS 26+' and iOS 16.1+ for Spotify's own look — https://github.com/skopevoj/spoti.pw | [S1] Homepage 'Redesigned Spotify for iOS' and before/after comparison — https://chroma.pw/ | [S8] C13 main dylib: redesign classes (1,070 named classes) and settings.redesigned_ui strings — out/chroma-1.3.0.ipa | [S6] v1.2.0 release notes — https://github.com/skopevoj/spoti.pw/releases

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-MI-02 — Native look with Chroma extras

- **Research status:** `DOCUMENTED` · **Confidence:** High · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** Documented by 0.18.0-0.22.0 public releases and 1.2.0 in-app notes; present in C12 and C13
- **Visual evidence (Phase 3):** `SUPPLEMENTARY` — CH-VR-001. Official clips may support OBSERVED; local stills are supplementary only; no runtime verification.

- **Subscription requirement:** Free

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Spotify's own screens with Chroma features that do not draw on the redesign: privacy, lyrics sources, gestures, blocked artists, flags, Vibrations, speed/pitch, Live Activity and other extras. Public README gives iOS 16.1+ as the floor.

- **Purpose:** Keep Spotify's familiar interface while adding Chroma's behaviour and extras.

- **Location:** Look switch (off); native settings pages under Chroma Settings

- **User interaction:** Use Spotify normally; look-dependent pages (e.g. native-only Now playing bar, Queue & devices, Home & Library) appear only in this look.

- **Settings:** Spotify's own settings pages; Native-only pages: Now playing bar, Queue & devices, Home & Library, Glass lyrics

- **Dependencies:** iOS 16.1+ floor per public README; Private Spotify hooks and flags

- **Limitations:** Not the redesigned look; feature set differs from the redesign; Runtime unverified

- **Evidence:** [S5] README: 'Spotify's own look, with Chroma's extras | iOS 16.1+' — https://github.com/skopevoj/spoti.pw | [S6] v0.18.0-v0.22.0 and v1.2.0 release notes — https://github.com/skopevoj/spoti.pw/releases | [S8] C13 strings native.player.*, native.home.*, native.navbar.* — out/chroma-1.3.0.ipa | [S10] CHROMA-PLUS-FEATURE-AUDIT.md rows 36-45 (look-dependent gates) — CHROMA-PLUS-FEATURE-AUDIT.md; outputs/chroma-pweevee-compatibility-matrix.md; outputs/chroma-1.3.0-component-preservation-report.md; outputs/chroma-1.3.0-component-inventory.json; outputs/chroma-foundation-audit.md; LOCKED-FEATURE-IMPORT-PLAN.md

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-MI-03 — Chroma Settings (grouped, searchable, live previews)

- **Research status:** `OBSERVED` · **Confidence:** High · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** Public releases 0.50.0, 1.0.0-beta.1, 1.1.0-beta.4; present in C12 and C13
- **Visual evidence (Phase 3):** `OFFICIAL_DEMO_OBSERVED` — CH-VR-001, CH-VR-004, CH-VR-015, CH-VR-013, CH-VR-014, CH-VR-030, CH-VR-007, CH-VR-042, CH-VR-044, CH-VR-022, CH-VR-036, CH-VR-040, CH-VR-006, CH-VR-041, CH-VR-037. Official clips may support OBSERVED; local stills are supplementary only; no runtime verification.

- **Subscription requirement:** Free

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Chroma's settings hub, renamed from Mod Settings to Chroma Settings, grouped by the part of the app it changes, with search, pictures/previews beside look choices and an Account page for backup, export, reset and membership.

- **Purpose:** Make hundreds of Chroma options discoverable and show what a setting changes.

- **Location:** Chroma Settings root, opened from Spotify's settings, the side drawer or a tab-bar action depending on build; Account subpage

- **User interaction:** Browse grouped pages, search (documented in 1.0.0-beta.1), preview look choices, open Account pages.

- **Settings:** Grouped settings pages; Settings search; Pictures/previews beside look switches; Account page (website, licenses, tour, backup/export/reset); Part of Plus banner and locked rows

- **Dependencies:** Settings/SGPage-style framework inside Chroma dylib; Look-dependent page selection

- **Limitations:** Page availability depends on look and iOS version; Exact page list differs between 1.2.0 and 1.3.0-beta.4; Runtime unverified

- **Evidence:** [S8] about.whats_new.1_0_0_beta_1.chroma_settings.message; 1_1_0_beta_4.settings.message; 0_50_0.chroma_settings.message; C13 settings.root.* keys — out/chroma-1.3.0.ipa | [S10] CHROMA-PLUS-FEATURE-AUDIT.md row 12/13/44 and Section 4.1 (plus gates and pages) — CHROMA-PLUS-FEATURE-AUDIT.md; outputs/chroma-pweevee-compatibility-matrix.md; outputs/chroma-1.3.0-component-preservation-report.md; outputs/chroma-1.3.0-component-inventory.json; outputs/chroma-foundation-audit.md; LOCKED-FEATURE-IMPORT-PLAN.md

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-MI-04 — Chroma Hub and Workshop store

- **Research status:** `OBSERVED` · **Confidence:** High · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** Workshop added in 0.51.0-beta.1; replaced by Chroma Hub in 1.1.0-beta.3; expanded in 1.3.0 (C13)

- **Subscription requirement:** Chroma Plus

- **Spotify compatibility:** Spotify 9.2.8 (C13, 1.3.0-beta.4); Hub/Workshop strings and uploads listed for both 1.2.0 and 1.3.0 in prior audit

- **Description:** Community hub and store for shared player/tab-bar/lyrics shaders, lock-screen styles, audio presets, fonts and headphone corrections. Chroma Hub adds news, latest release, Rising/Trending/New this week shelves, maker pages, item detail pages, Shared by You and item search; it comes with Plus.

- **Purpose:** Let people share, find and install content made for Chroma without leaving the app.

- **Location:** Chroma Hub (entered from settings); item detail, maker and search screens; Workshop shelves were the earlier pre-1.1 form

- **User interaction:** Browse shelves and categories, open an item to preview/install/like, open maker profiles, manage Shared by You; 1.3 adds detail/maker/search screens.

- **Settings:** Kind filters: Player shader, Tab bar shader, Lyrics shader, Lock screen style, Audio preset; Sort/filter; Liked/Favourites; Shared by You (live/pending review)

- **Dependencies:** chroma.pw account and server APIs: /api/app/shaders/*, /api/app/lyrics-shaders/*, /api/app/lockscreen/*, /api/app/workshop/* (detail, home, item, people, search), /api/app/me/shared; Plus entitlement

- **Limitations:** Hub browsing and downloads are Plus-gated in compiled code; Search copy says 'Search isn't available yet. Each kind's list can still search.' (see CH-MI-05); Item content and server state were not inspected behind sign-in; Exact 1.3 gate hooks for detail/maker/search only partly isolated

- **Evidence:** [S1] Homepage: 'Chroma Hub — Everything people share, in the app'; Workshop sharing list — https://chroma.pw/ | [S8] C13: hub.* keys, SGHubPageController/SGHubDetail/SGHubMaker/SGHubSearch classes; about.whats_new.1_1_0_beta_3.chroma_hub and 1_3_0_alpha_1.hub messages — out/chroma-1.3.0.ipa | [S8] about.whats_new.0_51_0_beta_1.workshop.message; 1_0_0_beta_2.workshop_shelves.message — out/chroma-1.3.0.ipa | [S10] CHROMA-PLUS-FEATURE-AUDIT.md row 1; LOCKED-FEATURE-IMPORT-PLAN.md disposition row 1 — CHROMA-PLUS-FEATURE-AUDIT.md; outputs/chroma-pweevee-compatibility-matrix.md; outputs/chroma-1.3.0-component-preservation-report.md; outputs/chroma-1.3.0-component-inventory.json; outputs/chroma-foundation-audit.md; LOCKED-FEATURE-IMPORT-PLAN.md

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-MI-05 — Hub, Workshop and settings search/discovery

- **Research status:** `CONFLICTING` · **Confidence:** Medium · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** Search UI present in 1.3.0 (C13); settings search documented in 1.0.0-beta.1; store filters in C13

- **Subscription requirement:** Chroma Plus (Hub search)

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Ways to find features and shared content: Chroma Settings search, store sort/filter, and the 1.3 Hub search. Compiled 1.3 copy says Hub search is not available yet while Hub search classes/endpoints exist, so the current availability conflicts with its presence.

- **Purpose:** Help users find settings and Workshop/Hub content.

- **Location:** Chroma Settings search field; Hub/Workshop search; store filter menu

- **User interaction:** Type in Settings search; sort/filter a store list; try Hub search (copy reports it is unavailable in the inspected build).

- **Settings:** Settings search; Sort and filter (store); Kind list search; Hub search screen (1.3, reported unavailable)

- **Dependencies:** Hub server /api/app/workshop/search; Chroma Settings search index

- **Limitations:** Hub search copy: 'Search isn't available yet. Each kind's list can still search.' (C13); Server-side availability not inspectable

- **Evidence:** [S8] C13 copy 'Search isn't available yet. Each kind's list can still search.', hub.search.plus.message; settings.store_kit.filter_menu.label; about.whats_new.1_0_0_beta_1.chroma_settings.message (search) — out/chroma-1.3.0.ipa | [S10] CHROMA-PLUS-FEATURE-AUDIT.md row 1 (Partial: Hub search unavailable) and Section 6 item 12 — CHROMA-PLUS-FEATURE-AUDIT.md; outputs/chroma-pweevee-compatibility-matrix.md; outputs/chroma-1.3.0-component-preservation-report.md; outputs/chroma-1.3.0-component-inventory.json; outputs/chroma-foundation-audit.md; LOCKED-FEATURE-IMPORT-PLAN.md

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-MI-06 — Tab bar and mini player

- **Research status:** `OBSERVED` · **Confidence:** High · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** Chroma tab bar/editor documented by 1.0.0-beta.2 onward and 1.2.0; free for everyone in 1.2.0; present in C13
- **Visual evidence (Phase 3):** `OFFICIAL_DEMO_OBSERVED` — CH-VR-042, CH-VR-041, CH-VR-017, CH-VR-001, CH-VR-015, CH-VR-004, CH-VR-040, CH-VR-036, CH-VR-029, CH-VR-003, CH-VR-044. Official clips may support OBSERVED; local stills are supplementary only; no runtime verification.

- **Subscription requirement:** Free (tab bar, editor and mini player since 1.2.0); tab-bar shaders are Plus

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Music-app-style glass tab bar and mini player: choose tabs and their order, mini-player controls/parts, whether the bar shrinks on scroll, fade/blur sliders, animated depth/swipe song changes, glass colour, Apple-style icons and light tab taps (1.3).

- **Purpose:** Make the main navigation and glanceable playback feel like the Music app.

- **Location:** Tab bar > tab editor and Tab Bar Options; mini-player capsule; visible on every main screen

- **User interaction:** Drag to reorder tabs, tap to show/hide, choose mini-player controls, pick tab icons/labels, tune fade/blur and glass colour, toggle animated song changes.

- **Settings:** Animated song changes; Mini Player options (artist naming, square cover, controls); Hide labels; Glass Colour; Apple-style icons; Fade and blur sliders; Tab bar shrinks on scroll

- **Dependencies:** Redesign layer and private tab-bar hooks; 1.3 adds tab-bar shaders (Plus) and tab taps (Vibrations page)

- **Limitations:** Tab bar/editor/mini player free since 1.2.0; shaders around the bar remain Plus; Look-specific: the native look has its own Navbar page; Runtime unverified

- **Evidence:** [S1] Homepage 'The app you know, rebuilt' comparison and Tabs: 'Any page, any icon' — https://chroma.pw/ | [S6] v1.2.0 release notes: tab bar and mini player free; v0.50.0, v1.0.0-beta.2 release notes — https://github.com/skopevoj/spoti.pw/releases | [S8] about.whats_new.1_2_0.free_tab_bar.message; 1_2_0_beta_3.tab_bar.message; 1_2_0_beta_4.tab_bar.message; 1_3_0_beta_1.mini_player.message; 1_3_0_alpha_4.tab_taps.message; C13 redesign.navbar.* keys — out/chroma-1.3.0.ipa | [S10] CHROMA-PLUS-FEATURE-AUDIT.md row 26 (shared tab-bar shaders) — CHROMA-PLUS-FEATURE-AUDIT.md; outputs/chroma-pweevee-compatibility-matrix.md; outputs/chroma-1.3.0-component-preservation-report.md; outputs/chroma-1.3.0-component-inventory.json; outputs/chroma-foundation-audit.md; LOCKED-FEATURE-IMPORT-PLAN.md

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-MI-07 — Add a tab and tab icons

- **Research status:** `OBSERVED` · **Confidence:** High · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** Documented by 0.23.0-beta and 0.50.0 public releases; present in C12 and C13
- **Visual evidence (Phase 3):** `OFFICIAL_DEMO_OBSERVED` — CH-VR-042, CH-VR-041. Official clips may support OBSERVED; local stills are supplementary only; no runtime verification.

- **Subscription requirement:** Free

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Add a tab is a sheet with a name, a link and an icon picked from Spotify's glyphs or SF Symbols; Spotify's own tabs can take a custom name, icon or SF Symbol and the tab bar has actions such as Mod Settings, Search with Keyboard, Devices, Song Info, Recently Played and more.

- **Purpose:** Let any page or spotify: link live on the tab bar.

- **Location:** Tab bar page > Add a tab; tab editing sheet

- **User interaction:** Enter a name and link, pick a glyph or SF Symbol, reorder or remove added tabs; revert to Spotify's icon/name.

- **Settings:** Add a tab sheet; Spotify glyphs or SF Symbols; Tab actions; Custom tab name/icon; Reset to Spotify's icon and name

- **Dependencies:** Spotify link dispatcher; Encore/SF Symbols glyph sets

- **Limitations:** Spotify's own tabs can be hidden but not removed; Some tab actions may depend on the active look; Runtime unverified

- **Evidence:** [S6] v0.23.0-beta: 'Add a tab is a sheet with a name, a link and an icon picked from Spotify's glyphs or SF Symbols'; v0.50.0 release notes — https://github.com/skopevoj/spoti.pw/releases | [S8] C13 redesign.navbar.action.* and redesign.navbar.editor.* keys — out/chroma-1.3.0.ipa | [S10] LOCKED-FEATURE-IMPORT-PLAN.md and docs/tweaks.md (0.22 source tab editor) — CHROMA-PLUS-FEATURE-AUDIT.md; outputs/chroma-pweevee-compatibility-matrix.md; outputs/chroma-1.3.0-component-preservation-report.md; outputs/chroma-1.3.0-component-inventory.json; outputs/chroma-foundation-audit.md; LOCKED-FEATURE-IMPORT-PLAN.md

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-MI-08 — Home redesign and settings

- **Research status:** `DOCUMENTED` · **Confidence:** High · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** Documented from 0.22.0 through 1.2.0 release notes and 1.3.0 in-app notes; present in C13

- **Subscription requirement:** Free

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Decluttered Home with Music-app-style headings, large title, shortcut tiles on tinted glass, top picks drawn from chosen Home shelves, optional hiding of Friday shelves and podcasts/audiobooks, and optional slowly drifting song colours.

- **Purpose:** Turn Home into a music-first page.

- **Location:** Home; Home & Library / Appearance settings pages

- **User interaction:** Scroll Home; choose which shelves feed Top picks, shortcut styling, Friday shelves and song colours.

- **Settings:** Top picks from any Home shelf; Shortcuts in Liquid Glass; Song colours; Hide Friday shelves; Hide podcasts and audiobooks from Home/Search; Home Gradient (native look); Declutter switches

- **Dependencies:** Redesigned Home layer and private Spotify shelf hooks; Native-look Home gradient

- **Limitations:** Page layout differs between native and redesigned looks; Runtime unverified

- **Evidence:** [S6] v1.2.0 release notes (Search/Home colours); v0.51.0 and v1.0.0-beta.1/2 release notes — https://github.com/skopevoj/spoti.pw/releases | [S8] about.whats_new.1_2_0_beta_4.song_colours.message; 1_3_0_alpha_1.home_tab_bar.message; C13 redesign.home.settings.* keys — out/chroma-1.3.0.ipa | [S19] docs/tweaks.md description of the 0.22-era Redesigned/Home — tweak/Sources; outputs/Spotium-v4-test.ipa; docs/tweaks.md; sibling ../PwEevee-main (3.6.2)

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-MI-09 — Search redesign and settings

- **Research status:** `OBSERVED` · **Confidence:** High · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** Documented by 1.0.0-beta.2 and 1.2.0 public releases and 1.3.0 in-app notes; present in C13
- **Visual evidence (Phase 3):** `OFFICIAL_DEMO_OBSERVED` — CH-VR-017. Official clips may support OBSERVED; local stills are supplementary only; no runtime verification.

- **Subscription requirement:** Free

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Redesigned Browse/Search with category cards on tinted Liquid Glass; search results take the top result's colour, suggest as you type, complete in the search field and show a top-result card; a Search settings page hides short video carousels; 1.3 makes playlist/Liked Songs search open at once and adds Music Recognition access via the waveform button.

- **Purpose:** Make discovery pages look native to the redesign and easier to scan.

- **Location:** Search tab/Browse; Search settings; playlist and Liked Songs search

- **User interaction:** Browse category cards, type to search, use suggestions/completion, open the top result, toggle video carousels.

- **Settings:** Hide video carousels on Search; Search suggestions/completion; Top-result card/colour; Playlist pull-down search option (1.3); Waveform button (Music Recognition, 1.3)

- **Dependencies:** Redesigned Search layer; Search settings page; Music Recognition permission for waveform (1.3)

- **Limitations:** Search-video hiding is a look-dependent switch; Runtime unverified

- **Evidence:** [S6] v1.2.0 release notes: Search results take top result's colour and suggest as you type — https://github.com/skopevoj/spoti.pw/releases | [S8] about.whats_new.1_2_0_beta_4.search.message; 1_3_0_beta_2.playlist_find.message; 1_0_0_beta_2.search.message; C13 redesign.search.* keys — out/chroma-1.3.0.ipa | [S19] docs/tweaks.md description of the 0.22-era Redesigned/Search — tweak/Sources; outputs/Spotium-v4-test.ipa; docs/tweaks.md; sibling ../PwEevee-main (3.6.2)

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-MI-10 — Library redesign and settings

- **Research status:** `DOCUMENTED` · **Confidence:** High · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** Documented from 0.22.0 and 1.2.0 release notes; present in C13

- **Subscription requirement:** Free

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Your Library laid out with a large title, avatar and search/create controls at the trailing edge, Kit-style row artwork, hairline separators, glass search capsules and the option to take the playing song's colours as a slow background. Sort and Mix move onto the playlist ⋯ sheet.

- **Purpose:** Present the user's library in the Music-app layout.

- **Location:** Library tab; Library settings

- **User interaction:** Browse library rows, search inside the library, toggle song colours and other library options.

- **Settings:** Song colours; Library header options; Search capsules; Row artwork style; Library settings

- **Dependencies:** Redesigned Library layer and Spotify's library view model

- **Limitations:** Some rows/flags still belong to Spotify; Runtime unverified

- **Evidence:** [S6] v1.2.0 release notes; v0.50.0/v0.51.0 release notes — https://github.com/skopevoj/spoti.pw/releases | [S8] about.whats_new.1_2_0_beta_4.song_colours.message; C13 settings.root.library.title and redesign.home/library keys — out/chroma-1.3.0.ipa | [S19] docs/tweaks.md description of the 0.22-era Redesigned/Library — tweak/Sources; outputs/Spotium-v4-test.ipa; docs/tweaks.md; sibling ../PwEevee-main (3.6.2)

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-MI-11 — Playlist pages

- **Research status:** `DOCUMENTED` · **Confidence:** High · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** Documented by public 0.22.0-1.2.0 releases and 1.3.0 in-app notes; present in C13

- **Subscription requirement:** Free

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Playlist and Liked Songs pages laid out like the Music app: full-bleed cover dissolving into the page colour, centred title/creator/length, one row of glass controls, track rows on the field; settings for header style, creator, description, Add/Edit/Sort/Mix buttons, full-screen cover, recommended songs and page-title behaviour; 1.3 adds immediate search and pull-down-to-search and playlist games via the ⋯ menu.

- **Purpose:** Give playlists a consistent, cover-led page with practical controls moved to the ⋯ menu.

- **Location:** Playlist page; Playlists settings page; playlist ⋯ menu

- **User interaction:** Open a playlist, use glass controls, pull down to search (option), open ⋯ for Sort/Mix/Games.

- **Settings:** Header style; Creator and collaborators; Description; Add/Edit/Sort/Mix buttons; Full-screen cover; Curation pills/find bar; Recommended songs; Page title in top bar; Pull down to search the playlist (1.3)

- **Dependencies:** Redesigned Playlist layer; Playlist games entry (1.3); Spotify playlist view model

- **Limitations:** Liked Songs is the same page template with its own 1.3 blue look option; Runtime unverified

- **Evidence:** [S8] about.whats_new.1_1_0_beta_4.playlist_pages.message; 1_1_0_beta_2.pages.message; 1_2_0_beta_4.tab_bar.message; 1_3_0_beta_2.playlist_find.message; C13 native.playlist.settings.* keys — out/chroma-1.3.0.ipa | [S6] v1.1.0-beta.2/beta.4 in-app notes; v0.22.0 release notes (find in playlist) — https://github.com/skopevoj/spoti.pw/releases | [S19] docs/tweaks.md description of the 0.22-era Redesigned/Playlist — tweak/Sources; outputs/Spotium-v4-test.ipa; docs/tweaks.md; sibling ../PwEevee-main (3.6.2)

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-MI-12 — Album pages

- **Research status:** `OBSERVED` · **Confidence:** High · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** Documented by public 1.0.0-beta.1 through 1.2.0 releases and 1.3.0 in-app notes; present in C13
- **Visual evidence (Phase 3):** `OFFICIAL_DEMO_OBSERVED` — CH-VR-003, CH-VR-009, CH-VR-010, CH-VR-018, CH-VR-024, CH-VR-028, CH-VR-031, CH-VR-035, CH-VR-039. Official clips may support OBSERVED; local stills are supplementary only; no runtime verification.

- **Subscription requirement:** Free

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Album pages in Music-app layout with full-bleed cover, centred metadata, glass controls, optional CD that slides out of the case and follows tilt/plays the animated cover, header/track settings, album notes, play counts, under-the-tracks cleanup, upcoming-album countdown, and 1.3 cover-source choices.

- **Purpose:** Give albums a clean editorial page with the album's own art in front.

- **Location:** Album page; Albums settings page; artist/album header picture

- **User interaction:** Scroll the album; use glass Play/Shuffle/Add controls; pick CD/header/track options; hold cover/picture for Looks (1.3).

- **Settings:** Header style; CD / With CD cover; Animated cover; Full-screen cover; Track numbers; Album artist on every track; Play count; Album notes; Under the tracks; Cover sources (1.3); Community Looks (1.3); Upcoming album countdown

- **Dependencies:** Redesigned Album layer (Creative Work Platform page); Animated artwork/Canvas/Apple Music sources

- **Limitations:** Some album-page hooks use private Spotify classes; Runtime unverified

- **Evidence:** [S1] Homepage Album comparison — https://chroma.pw/ | [S8] about.whats_new.1_0_0_beta_1/1_1_0_beta_4.album_pages/1_2_0_beta_1.upcoming_albums/1_3_0_alpha_1.artists_albums messages; C13 redesign.album.settings.* keys — out/chroma-1.3.0.ipa | [S6] v1.2.0 release notes: 'Hold an album's cover...' and 'albums not out yet get a countdown' — https://github.com/skopevoj/spoti.pw/releases | [S19] docs/tweaks.md description of the 0.22-era Redesigned/Album — tweak/Sources; outputs/Spotium-v4-test.ipa; docs/tweaks.md; sibling ../PwEevee-main (3.6.2)

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-MI-13 — Artist pages

- **Research status:** `OBSERVED` · **Confidence:** High · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** Documented by 1.0.0-beta.1 through 1.2.0 releases and 1.3.0 in-app notes; present in C13
- **Visual evidence (Phase 3):** `OFFICIAL_DEMO_OBSERVED` — CH-VR-005, CH-VR-008, CH-VR-011, CH-VR-012, CH-VR-019, CH-VR-020, CH-VR-023, CH-VR-032. Official clips may support OBSERVED; local stills are supplementary only; no runtime verification.

- **Subscription requirement:** Free

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Artist pages with a full photo at the top, name over it, liked songs, round Play button, monthly listeners in About, artist pick card, picture sources, logo/name styling and (1.3) albums/singles/compilations in rows of large covers and Community Looks.

- **Purpose:** Present artists as a photo-led Music-app page.

- **Location:** Artist page; Artists settings page

- **User interaction:** Open an artist, play/shuffle, browse releases in rows, hold the picture for Looks (1.3), configure picture sources.

- **Settings:** Picture sources; Animated photo; Name as logo; Round Play button; Liked songs style; Releases in rows (1.3); Community Looks (1.3); About/monthly listeners

- **Dependencies:** Redesigned Artist layer; Artist image/logo/artwork sources

- **Limitations:** Runtime unverified; Changes in 1.3 add rows and picture ordering not present in 1.2.0

- **Evidence:** [S1] Homepage 'Artist pages' section: full photo, name over it, liked songs a tap away — https://chroma.pw/ | [S8] about.whats_new.1_3_0_alpha_1.artists_albums.message; 1_1_0_beta_4.artist_pages.message; 1_0_0_beta_6.artists.message; C13 redesign.artist.settings.* keys — out/chroma-1.3.0.ipa | [S6] v1.2.0 release notes (artist/album pages header layouts) — https://github.com/skopevoj/spoti.pw/releases | [S16] C13 about.whats_new.1_1_0_beta_4/1_2_0 messages — https://chroma.pw/workshop

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-MI-14 — Liked Songs blue look

- **Research status:** `DOCUMENTED` · **Confidence:** Medium · **Applies to:** 1.3.0-beta.4 · **Introduced:** 1.3.0 alpha.1 in-app note (C13)

- **Subscription requirement:** Free (not listed as Plus; compiled gate not isolated)

- **Spotify compatibility:** Spotify 9.2.8 (C13, 1.3.0-beta.4); no 1.2.0 equivalent found

- **Description:** Liked Songs gets an optional blue look of its own, with buttons, filters and search field in Liquid Glass; the shade can be picked or the look turned off on the Liked Songs page.

- **Purpose:** Give the most-used library playlist a distinct visual treatment.

- **Location:** Liked Songs page > Liked Songs settings (C13 copy: 'on the Liked Songs page')

- **User interaction:** Open Liked Songs, pick the shade or turn the blue look off.

- **Settings:** Blue shade picker; Turn off

- **Dependencies:** Redesigned Liked Songs/Playlist layer

- **Limitations:** Exact shade names and gate footprint not inspected; No 1.2.0 equivalent found; Runtime unverified

- **Evidence:** [S8] about.whats_new.1_3_0_alpha_1.liked_songs.message — out/chroma-1.3.0.ipa | [S14] C13 about.whats_new.1_3_0_alpha_1.liked_songs keys — about.whats_new.* keys in out/chroma-1.3.0.ipa main dylib

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-MI-15 — Queue, Up Next and devices button

- **Research status:** `DOCUMENTED` · **Confidence:** High · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** Documented from 1.0.0-beta.2 through 1.3.0 in-app notes; present in C12 and C13
- **Visual evidence (Phase 3):** `SUPPLEMENTARY` — CH-VR-025, CH-VR-029. Official clips may support OBSERVED; local stills are supplementary only; no runtime verification.

- **Subscription requirement:** Free

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Music-app-style queue and device sheets, optional glass panels, Up Next shown in the player in the cover's place, a devices button that shows what plays (e.g. AirPods, HomePod), and 1.3's option to use Apple's device icon while other buttons keep Spotify's.

- **Purpose:** Keep playback context and output choice close to the player.

- **Location:** Player > Queue / Devices; Player page > Music app device icon (1.3)

- **User interaction:** Swipe/open queue or devices from the player, tap an Up Next row to skip to it, toggle Apple device icon.

- **Settings:** Queue as a bottom sheet; Connect as a bottom sheet; Connect sheet from video switcher; Queue flip transition; Play next in context menu; Up Next view; Music app device icon (1.3)

- **Dependencies:** Spotify queue/Connect private classes; MediaPlayer/AVKit device metadata

- **Limitations:** Queue/device panel appearance differs by look/build; Runtime unverified

- **Evidence:** [S8] about.whats_new.1_0_0_beta_2.queue.message; 1_1_0_beta_2.up_next.message; 1_2_0_beta_3.player.message; 1_3_0_beta_4.device_icon.message; C13 native.player.queue_settings.* keys — out/chroma-1.3.0.ipa | [S6] v1.2.0 release notes (devices button shows what plays); v1.0.0-beta.6/beta.7 in-app notes — https://github.com/skopevoj/spoti.pw/releases

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-MI-16 — Profile page

- **Research status:** `DOCUMENTED` · **Confidence:** Medium · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** 1.1.0-beta.1 in-app note (C13)

- **Subscription requirement:** Free

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Your profile shows its picture large, in the Music-app manner.

- **Purpose:** Bring the profile page in line with the redesign.

- **Location:** Profile page (reached from the library/home avatar)

- **User interaction:** Open the profile; the enlarged picture appears at the top.

- **Settings:** Large profile picture

- **Dependencies:** Redesigned profile markup/hooks

- **Limitations:** Only one sentence of public/in-app evidence; no settings listed; Runtime unverified

- **Evidence:** [S8] about.whats_new.1_1_0_beta_1.profile.message — out/chroma-1.3.0.ipa

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-MI-17 — iPad layout

- **Research status:** `DOCUMENTED` · **Confidence:** Medium · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** Documented by 1.0.0-beta.2 and 1.1.0-beta.3 in-app notes; present in C13

- **Subscription requirement:** Free

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** On iPad: a full-screen player with lyrics or queue beside the cover, a capsule mini player with shuffle/repeat/lyrics/queue buttons, album and playlist pages with the cover beside the title, and hardware keyboard shortcuts (play, skip, lyrics, tabs).

- **Purpose:** Use the larger screen for side-by-side player content.

- **Location:** iPad only

- **User interaction:** Open the player full screen, use the side-by-side lyrics/queue, use a hardware keyboard.

- **Settings:** Full-screen iPad player; Side-by-side lyrics/queue; Capsule mini player; Cover-beside-title album/playlist layout; Keyboard shortcuts

- **Dependencies:** UIKit size-class layouts; Hardware keyboard handling

- **Limitations:** iPad-only behavior; not verified on a device in this research; Exact iPad model/iOS requirements not documented

- **Evidence:** [S8] about.whats_new.1_0_0_beta_2.ipad.message and 1_1_0_beta_3.ipad.message — out/chroma-1.3.0.ipa | [S14] C13 in-app release notes — about.whats_new.* keys in out/chroma-1.3.0.ipa main dylib | [S10] prior audit mentions iPad keyboard shortcuts in 1.0.0-beta.2 — CHROMA-PLUS-FEATURE-AUDIT.md; outputs/chroma-pweevee-compatibility-matrix.md; outputs/chroma-1.3.0-component-preservation-report.md; outputs/chroma-1.3.0-component-inventory.json; outputs/chroma-foundation-audit.md; LOCKED-FEATURE-IMPORT-PLAN.md

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-MI-18 — iPhone Duo compatibility

- **Research status:** `DOCUMENTED` · **Confidence:** Medium · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** 1.0.0-beta.7 in-app note (C13); compiled build gate

- **Subscription requirement:** Free (build option)

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** On an iPhone Duo, Chroma can run tabs down the side and fit the player across both displays, with a switch on the Appearance page. Compiled copy says the option is off unless the IPA is built with the Duo option.

- **Purpose:** Support a dual-display iPhone form factor.

- **Location:** Appearance > iPhone Duo compatibility (when available)

- **User interaction:** Enable the Duo layout switch in a Duo-enabled build.

- **Settings:** iPhone Duo compatibility switch

- **Dependencies:** Duo build option at IPA build time; C13 string 'Off in this build: it needs an IPA made with the Duo option'

- **Limitations:** Not available in every build; availability in the inspected 1.3.0-beta.4 IPA is unconfirmed; The 1.3.0-beta.1 third-party release is described for Spotify 9.2.4, not 9.2.8

- **Evidence:** [S8] about.whats_new.1_0_0_beta_7.iphone_duo.message; C13 settings.appearance.duo.title — out/chroma-1.3.0.ipa | [S10] CHROMA-PLUS-FEATURE-AUDIT.md row 46 — CHROMA-PLUS-FEATURE-AUDIT.md; outputs/chroma-pweevee-compatibility-matrix.md; outputs/chroma-1.3.0-component-preservation-report.md; outputs/chroma-1.3.0-component-inventory.json; outputs/chroma-foundation-audit.md; LOCKED-FEATURE-IMPORT-PLAN.md

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-MI-19 — App language

- **Research status:** `OBSERVED` · **Confidence:** Medium · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** Documented by 1.1.0-beta.3 in-app note; public README says Chroma in ten languages
- **Visual evidence (Phase 3):** `OFFICIAL_DEMO_OBSERVED` — CH-VR-022. Official clips may support OBSERVED; local stills are supplementary only; no runtime verification.

- **Subscription requirement:** Free

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Chroma's own text is shown in the user's selected app language; release note says nine more languages were added on an App language page and that anyone can help translate on chroma.pw. Public README says ten languages.

- **Purpose:** Let Chroma's interface text follow the user's language.

- **Location:** Chroma Settings > App language

- **User interaction:** Pick the language for Chroma's own text.

- **Settings:** App language page

- **Dependencies:** Bundled translations in the tweak

- **Limitations:** Number of languages beyond 'ten' and completeness are not documented; Spotify's own text follows Spotify's language separately

- **Evidence:** [S5] README: 'Chroma in ten languages' — https://github.com/skopevoj/spoti.pw | [S8] about.whats_new.1_1_0_beta_3.languages.message; C13 language.settings.title — out/chroma-1.3.0.ipa | [S10] LOCKED-FEATURE-IMPORT-PLAN.md mentions localisation strings — CHROMA-PLUS-FEATURE-AUDIT.md; outputs/chroma-pweevee-compatibility-matrix.md; outputs/chroma-1.3.0-component-preservation-report.md; outputs/chroma-1.3.0-component-inventory.json; outputs/chroma-foundation-audit.md; LOCKED-FEATURE-IMPORT-PLAN.md

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-MI-20 — Welcome tour and first-run experience

- **Research status:** `DOCUMENTED` · **Confidence:** Medium · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** Documented from 0.21.1/0.22.0 through 1.2.0 in-app notes

- **Subscription requirement:** Free

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** A welcome tour that offers Redesigned UI, warns when the redesign is untested on older iOS (if shown there) and can be replayed from the Account/Mod page; a 'new welcome screen' shipped in 1.2.0 along with new icons and glass capsules for Jam/Private session/connection messages.

- **Purpose:** Introduce the look choice and the mod on first launch.

- **Location:** First launch; Account page (tour entry)

- **User interaction:** Follow the tour, choose Redesigned UI, restart if needed; replay it from settings.

- **Settings:** Welcome tour; Redesigned UI offer; Untested-on-this-iOS warning (per public 0.23 notes/prior audit)

- **Dependencies:** SGUIMode redesign availability checks

- **Limitations:** Tour details changed across versions; 1.3.0-beta.4 tour text not fully inspected; Runtime unverified

- **Evidence:** [S8] about.whats_new.1_2_0_beta_1.look.message; 1_1_0_beta_4.settings.message (tour on Account page); C13 update/tour strings — out/chroma-1.3.0.ipa | [S6] v0.23.0-beta release notes (welcome tour text); v0.21.1 release notes (replayed tour) — https://github.com/skopevoj/spoti.pw/releases

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-MI-21 — Page transitions and interface polish

- **Research status:** `OBSERVED` · **Confidence:** Medium · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** Documented by 0.50.0-1.2.0 in-app notes and C13 setting strings
- **Visual evidence (Phase 3):** `OFFICIAL_DEMO_OBSERVED` — CH-VR-017, CH-VR-021, CH-VR-009, CH-VR-010, CH-VR-028, CH-VR-042, CH-VR-040, CH-VR-024, CH-VR-003. Official clips may support OBSERVED; local stills are supplementary only; no runtime verification.

- **Subscription requirement:** Free

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Motion and polish across the redesign: a page grows out of the cover you tap and closes back into it, previously opened pages appear at once, covers blur/dim on scroll, the player closes as the Music app does, controls press/animate with rolling times, a mini-player swipe holds back before skipping, plus C13 options such as Zoom into pages, page title when scrolled, dots instead of checkmarks, plain checkmark, prettier download icons and glass capsules for system states.

- **Purpose:** Make the redesign feel native and responsive.

- **Location:** Throughout the redesigned UI; Appearance page for related switches

- **User interaction:** Tap covers to open pages, scroll pages, press player controls, swipe the mini player.

- **Settings:** Zoom into pages; Page title when scrolled; Dots instead of checkmarks; Plain checkmark; Prettier icons; Glass capsules

- **Dependencies:** Redesign Kit animations and private view hooks

- **Limitations:** Some options shown only in the redesigned look; Specific visual timings are not documented; Runtime unverified

- **Evidence:** [S8] about.whats_new.1_1_0_beta_3.pages.message; 1_0_0_beta_5.pages.message; 1_0_0_beta_3.touch.message; 1_2_0_beta_1.look.message; C13 redesign.appearance.settings.* keys — out/chroma-1.3.0.ipa | [S14] C13 in-app release notes and C13 keys — about.whats_new.* keys in out/chroma-1.3.0.ipa main dylib

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

### Appearance and customization

#### CH-AC-01 — Themes (light theme and page colour themes)

- **Research status:** `DOCUMENTED` · **Confidence:** Medium · **Applies to:** 1.3.0-beta.4 · **Introduced:** 1.3.0 alpha.1 in-app note; new Themes page, theme classes and settings strings in C13
- **Visual evidence (Phase 3):** `OFFICIAL_DEMO_PARTIAL` — CH-VR-001, CH-VR-040, CH-VR-024, CH-VR-039, CH-VR-035, CH-VR-031. Official clips may support OBSERVED; local stills are supplementary only; no runtime verification.

- **Subscription requirement:** Chroma Plus for applying (copy: 'Applying it comes with Plus'); exact scope of editing unresolved

- **Spotify compatibility:** Spotify 9.2.8 (C13, 1.3.0-beta.4); no 1.2.0 equivalent found

- **Description:** A light look for the redesign on a new Themes page, with album, playlist and artist pages coloured from their covers the way the Music app does it; C13 strings show theme editor actions: Dark or light, Page backgrounds, rename, duplicate and edit, delete, reset and preview.

- **Purpose:** Let users switch the redesign between dark and light and tune page colours.

- **Location:** Chroma Settings > Themes; Appearance > Colour theme (C13 key)

- **User interaction:** Open Themes, create/edit a theme, choose dark or light, page backgrounds, preview, apply (Plus).

- **Settings:** Themes page; Colour theme; Dark or light; Page backgrounds; New theme / Rename / Duplicate and edit / Delete theme / Reset theme; Theme preview

- **Dependencies:** Redesign theme classes (SGRTheme*, SGRThemeSession, SGRThemeStrip); Plus entitlement for applying

- **Limitations:** Gate hook for applying not isolated (Medium confidence); Light theme is new in 1.3; no 1.2.0 equivalent found; Runtime unverified

- **Evidence:** [S8] about.whats_new.1_3_0_alpha_1.light_theme.message; 'Applying it comes with Plus.'; settings.themes.title; C13 redesign.appearance.theme.* keys; SGRTheme/SGRThemeSession/SGRThemeStrip/SGRThemePageStrip classes — out/chroma-1.3.0.ipa | [S10] CHROMA-PLUS-FEATURE-AUDIT.md row 6 (Medium; gate not isolated) — CHROMA-PLUS-FEATURE-AUDIT.md; outputs/chroma-pweevee-compatibility-matrix.md; outputs/chroma-1.3.0-component-preservation-report.md; outputs/chroma-1.3.0-component-inventory.json; outputs/chroma-foundation-audit.md; LOCKED-FEATURE-IMPORT-PLAN.md

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-AC-02 — Accent colour

- **Research status:** `OBSERVED` · **Confidence:** High · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** Documented from 0.50.0-1.2.0 in-app notes; present in C12 and C13
- **Visual evidence (Phase 3):** `OFFICIAL_DEMO_OBSERVED` — CH-VR-001. Official clips may support OBSERVED; local stills are supplementary only; no runtime verification.

- **Subscription requirement:** Free

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** A colour picker for the accent used across Chroma's redesign, with an automatic mode that follows the playing cover and album/playlist/artist pages, and keeps the last eight picked colours. An Apple Music-style red and Spotify green are offered alongside custom colours.

- **Purpose:** Personalize the mod's accent colour without changing Spotify's own brand palette.

- **Location:** Appearance page (Colour row); automatic accent option

- **User interaction:** Pick a colour, turn on automatic accent, choose the source (cover/page).

- **Settings:** Accent colour picker (last eight colours); Automatic accent colour; Apple Music red; Spotify green

- **Dependencies:** Redesign Kit accent classes

- **Limitations:** Stored separately from the native look's accent in the source lineage; Runtime unverified

- **Evidence:** [S1] Homepage: 'Accent — Your colour everywhere' — https://chroma.pw/ | [S8] about.whats_new.1_0_0_beta_1.automatic_accent_colour.message; 0_51_0_beta_1.accent_from_the_cover.message; C13 native.appearance.accent.* keys — out/chroma-1.3.0.ipa | [S6] v0.50.0/v0.51.0 release notes — https://github.com/skopevoj/spoti.pw/releases

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-AC-03 — AMOLED and true black

- **Research status:** `DOCUMENTED` · **Confidence:** High · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** Documented by public README/0.22.0 source docs; absent from release-note detail; present in C12 and C13

- **Subscription requirement:** Free

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** An AMOLED background switch for the native look; the redesign is black throughout by design (with its own AMOLED behaviour in the source lineage).

- **Purpose:** Save power and give pure black backgrounds on OLED screens.

- **Location:** Appearance page (native look); redesigned look is always black

- **User interaction:** Turn AMOLED on/off in the native look.

- **Settings:** AMOLED background

- **Dependencies:** Native look background hooks

- **Limitations:** Redesign is always black (switch applies to native look); No 1.3-specific change found

- **Evidence:** [S5] README mentions true black; 0.22 source docs describe AMOLED — https://github.com/skopevoj/spoti.pw | [S8] C13 native.appearance.settings.amoled.title — out/chroma-1.3.0.ipa | [S19] docs/tweaks.md: 'AMOLED (Amoled.x)' native and 'always on' in Redesigned/Kit — tweak/Sources; outputs/Spotium-v4-test.ipa; docs/tweaks.md; sibling ../PwEevee-main (3.6.2)

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-AC-04 — Liquid Glass appearance controls

- **Research status:** `OBSERVED` · **Confidence:** Medium · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** 1.1.0-beta.4 and 1.3.0 in-app notes; C13 strings
- **Visual evidence (Phase 3):** `OFFICIAL_DEMO_OBSERVED` — CH-VR-015, CH-VR-017, CH-VR-001, CH-VR-042. Official clips may support OBSERVED; local stills are supplementary only; no runtime verification.

- **Subscription requirement:** Free

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Appearance lets users choose the kind of Liquid Glass, a tint over it and whether it reacts to touch; album and playlist pages can use a glass header, and the tab bar/mini player can take a glass colour (1.3).

- **Purpose:** Let users tune how strong and responsive the glass surfaces are.

- **Location:** Appearance page; album/playlist header settings; tab bar options

- **User interaction:** Pick glass style/tint/touch reaction, glass header, glass colour.

- **Settings:** Kind of glass; Tint over glass; Touch reaction; Glass header for album/playlist pages; Glass colour for tab bar/mini player (1.3)

- **Dependencies:** iOS 26 UIGlassEffect / fallback paths

- **Limitations:** iOS 26+ required for real Liquid Glass; older iOS falls back (public docs/issue context); Exact option names vary by build

- **Evidence:** [S1] Homepage: 'Glass — How clear the glass is' — https://chroma.pw/ | [S8] about.whats_new.1_1_0_beta_4.liquid_glass.message; 1_3_0_alpha_1.home_tab_bar.message; C13 redesign.appearance/glass keys — out/chroma-1.3.0.ipa | [S6] v1.0.0-beta.6 in-app notes (glass header) — https://github.com/skopevoj/spoti.pw/releases

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-AC-05 — App-wide font

- **Research status:** `OBSERVED` · **Confidence:** High · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** Documented by 0.51.0 release notes/in-app notes and 1.1.0-beta.4 in-app note; C13 strings
- **Visual evidence (Phase 3):** `OFFICIAL_DEMO_OBSERVED` — CH-VR-015, CH-VR-016. Official clips may support OBSERVED; local stills are supplementary only; no runtime verification.

- **Subscription requirement:** Free for local choice; Chroma Plus for Workshop fonts

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** One font for the whole Chroma app, with 31 downloadable fonts in the Workshop (Plus). C13 shows a font store with download status and install prompts.

- **Purpose:** Let users change typography consistently across the design.

- **Location:** Appearance page > Font; Workshop/Hub font store; font detail pages

- **User interaction:** Pick a font; browse the font store and download/install one (Plus).

- **Settings:** Font picker; Workshop fonts; Download/install fonts

- **Dependencies:** chroma.pw /api/app/fonts and font detail endpoints; Plus entitlement for Workshop fonts; CoreText/bundled font handling

- **Limitations:** Workshop fonts are Plus-gated in compiled code; Downloaded fonts require server access; Font licensing not reviewed in this research

- **Evidence:** [S1] Homepage 'Font — One for the whole app' — https://chroma.pw/ | [S5] README: app-wide font — https://github.com/skopevoj/spoti.pw | [S8] about.whats_new.0_51_0_beta_1.fonts.message; 1_1_0_beta_4.settings.message; C13 font.store.plus_locked.label; SGFontStore/SGFontDetail — out/chroma-1.3.0.ipa | [S3] Privacy page lists Workshop/Fonts under Plus network features (Downloads) — https://chroma.pw/privacy | [S10] CHROMA-PLUS-FEATURE-AUDIT.md row 20 — CHROMA-PLUS-FEATURE-AUDIT.md; outputs/chroma-pweevee-compatibility-matrix.md; outputs/chroma-1.3.0-component-preservation-report.md; outputs/chroma-1.3.0-component-inventory.json; outputs/chroma-foundation-audit.md; LOCKED-FEATURE-IMPORT-PLAN.md

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-AC-06 — Alternate app icons

- **Research status:** `OBSERVED` · **Confidence:** High · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** Documented by 1.2.0 release notes and 0.51.0-1.2.0 in-app notes; 41 icons in C12 and C13
- **Visual evidence (Phase 3):** `OFFICIAL_DEMO_OBSERVED` — CH-VR-004. Official clips may support OBSERVED; local stills are supplementary only; no runtime verification.

- **Subscription requirement:** Free (some icons need iOS 26)

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** An App icon picker with Chroma's own icon families (Chroma Glass, Chroma Liquid, Disco Chroma, Arcs and others) including a Disco ball in eleven colours; 1.2.0 adds a fresh welcome screen and app icons. C13 ships 41 alternate icons and a primary SGPrimaryIcon with look DiscoChroma; copy says some icons need iOS 26.

- **Purpose:** Let users change the home-screen icon within the Chroma identity.

- **Location:** Appearance page > App icon > All icons

- **User interaction:** Choose an icon; iOS applies it to the home screen.

- **Settings:** App icon picker; Chroma icon families; Disco icon colours (eleven); All icons list; Needs iOS 26 label for some icons

- **Dependencies:** iOS alternate icon support; 41 alternate icons + 206 SGAppIcon PNG assets in C13; SGPrimaryIconLook=DiscoChroma

- **Limitations:** Some icons require iOS 26 (C13 copy); Icon artwork is Chroma-branded; branding/licensing must be resolved before reuse; Icon payload hashes in the 1.2.0 kit do not match kit.json (prior preservation report)

- **Evidence:** [S8] about.whats_new.1_2_0_beta_4.disco_icon.message; 1_0_0_beta_3.app_icons.message; 1_2_0_beta_1.look.message; C13 about.app_icon.* keys and 'Needs iOS 26' — out/chroma-1.3.0.ipa | [S9] C13/C12 icon inventory in outputs/chroma-1.3.0-component-preservation-report.md — out/chroma-1.2.0.ipa; out/spoti.pw-1.2.0-kit.zip | [S10] CHROMA-PLUS-FEATURE-AUDIT.md and preservation report Section 2.1 — CHROMA-PLUS-FEATURE-AUDIT.md; outputs/chroma-pweevee-compatibility-matrix.md; outputs/chroma-1.3.0-component-preservation-report.md; outputs/chroma-1.3.0-component-inventory.json; outputs/chroma-foundation-audit.md; LOCKED-FEATURE-IMPORT-PLAN.md

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-AC-07 — Player background and cover presentation

- **Research status:** `OBSERVED` · **Confidence:** High · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** Documented by 0.50.0-1.2.0 in-app notes; present in C12 and C13
- **Visual evidence (Phase 3):** `OFFICIAL_DEMO_OBSERVED` — CH-VR-029, CH-VR-016, CH-VR-043, CH-VR-034, CH-VR-038, CH-VR-021, CH-VR-003. Official clips may support OBSERVED; local stills are supplementary only; no runtime verification.

- **Subscription requirement:** Free

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** The redesigned player can use a photo of your own, pure black, Fluid artwork (blurred/warped cover), Animated artwork, or a Visualizer; Auto picks the song's animated artwork or the Visualizer. The cover can fill the screen and C13 adds 'Customise the Cover & Shader' actions and a full-screen cover setting.

- **Purpose:** Make the now-playing screen visually match the song and the user's taste.

- **Location:** Redesigned Player > cover/background sheet (Hold cover) and Player settings

- **User interaction:** Hold the player cover to open one sheet for background, cover and shader; pick a background mode; allow full-screen cover.

- **Settings:** Player background: Photo / Pure black / Auto / Animated / Fluid / Visualizer; Full-screen cover; Customise the Cover & Shader action; Cover & Shader sheet

- **Dependencies:** Redesigned Player layer; Photos picker for custom background; Animated artwork/Visualizer/shaders

- **Limitations:** Depends on look (redesign only); HDR/Virtual features need supported hardware where applicable; Runtime unverified

- **Evidence:** [S8] about.whats_new.1_0_0_beta_1.player_background.message; 1_2_0_beta_3.player.message; C13 redesign.navbar.action.cover_sheet and redesign.player.* keys — out/chroma-1.3.0.ipa | [S6] v0.50.0 and v1.2.0 release notes (Fluid artwork, full-screen cover) — https://github.com/skopevoj/spoti.pw/releases | [S1] Homepage 'Behind the player, a shader' — https://chroma.pw/

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-AC-08 — Animated covers and artwork

- **Research status:** `OBSERVED` · **Confidence:** High · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** Documented by 0.50.0-1.2.0 releases and 1.3.0 cover-source notes; present in C12 and C13
- **Visual evidence (Phase 3):** `OFFICIAL_DEMO_OBSERVED` — CH-VR-009, CH-VR-028, CH-VR-010, CH-VR-026, CH-VR-027. Official clips may support OBSERVED; local stills are supplementary only; no runtime verification.

- **Subscription requirement:** Free for personal animated covers/artwork and Canvas/lock-screen artwork; Chroma Plus for shared covers/clips

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Animated covers (including Apple Music's animated artwork, Spotify Canvas and a CD that slides out of the album case) play in the player, on album pages, in lists, on Home, in Search, on the lock screen and in the now-playing bar/queue. Users can add their own picture or clip and choose the cover source/order.

- **Purpose:** Bring album and artist art to life across the app.

- **Location:** Player, album page, now-playing bar, queue, Home, Library, Search, Lock screen; cover sheet; Albums/Artwork settings

- **User interaction:** Hold a cover to choose what shows (animated cover/own picture or clip/Plus shared cover); toggle animated covers everywhere; configure cover and artwork sources.

- **Settings:** Animated covers everywhere; Cover editor / own picture or clip; Cover sources; Animated photo; Animated cover on the CD; Full-screen cover for tracks without a clip; Artwork sources

- **Dependencies:** Apple Music animated artwork / Canvas sources; chroma.pw /api/app/covers/* for shared covers (Plus); MediaPlayer animated artwork key on iOS 26; Photos/Files pickers

- **Limitations:** Animated lock-screen artwork needs iOS 26 (prior audit row 37); Shared/community covers are Plus; personal animated covers were made free in 0.51.0; Privacy page (11 Dec 2026) still lists animated covers under Plus network features — conflict noted; C13 privacy/account copy; no runtime verification

- **Evidence:** [S1] Homepage 'Covers that move' section (Legends Never Die motion cover, CD) — https://chroma.pw/ | [S5] README 'Covers that move' — https://github.com/skopevoj/spoti.pw | [S8] about.whats_new.1_2_0_beta_3.covers.message; 1_2_0_beta_1.animated_everywhere.message; 1_0_0_beta_1.animated_covers.message; 1_1_0_beta_4.album_pages.message; 1_3_0_alpha_1.artists_albums.message; C13 redesign.album.settings.animated/disc* keys — out/chroma-1.3.0.ipa | [S10] CHROMA-PLUS-FEATURE-AUDIT.md rows 2, 36, 37; Section 5 privacy conflict — CHROMA-PLUS-FEATURE-AUDIT.md; outputs/chroma-pweevee-compatibility-matrix.md; outputs/chroma-1.3.0-component-preservation-report.md; outputs/chroma-1.3.0-component-inventory.json; outputs/chroma-foundation-audit.md; LOCKED-FEATURE-IMPORT-PLAN.md

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-AC-09 — Your own covers, clips and sharing

- **Research status:** `DOCUMENTED` · **Confidence:** Medium · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** Documented by 1.2.0 beta.3 in-app note and Terms; C13 cover classes

- **Subscription requirement:** Free to add personal covers/clips; Chroma Plus for sharing and browsing shared covers/artist clips

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Hold an album's cover to replace it with your own picture or short clip; hold an artist's page to pick an artist clip; with Plus, upload/share a cover and pick covers, clips or artist clips other people shared. Terms require own work/no rights violations, no flashing loops, no offensive content, no text/watermarks/ads, moderation before publishing, takedown on rights request.

- **Purpose:** Personalize covers and share them with the Chroma community.

- **Location:** Album/artist/track cover sheet; shared covers section; Shared by You in Hub

- **User interaction:** Choose a picture/clip from Photos or Files; apply; upload (Plus) and wait for moderation; pick from community covers.

- **Settings:** Cover image/clip picker; Community covers source; Upload/share (Plus); Shared by You status

- **Dependencies:** Photos/Files pickers; chroma.pw /api/app/covers/*; Plus entitlement + moderation

- **Limitations:** Sharing/community access Plus-gated; personal covers free; Moderation and server storage not inspected; Exact lock-screen/artist clip behavior not fully isolated

- **Evidence:** [S2] Terms: 'Covers you share' rules — https://chroma.pw/terms | [S8] about.whats_new.1_2_0_beta_3.covers.message; 'Sharing covers is part of Plus.'; 'Covers others shared, with Plus' — out/chroma-1.3.0.ipa | [S10] CHROMA-PLUS-FEATURE-AUDIT.md row 2 — CHROMA-PLUS-FEATURE-AUDIT.md; outputs/chroma-pweevee-compatibility-matrix.md; outputs/chroma-1.3.0-component-preservation-report.md; outputs/chroma-1.3.0-component-inventory.json; outputs/chroma-foundation-audit.md; LOCKED-FEATURE-IMPORT-PLAN.md

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-AC-10 — Artist and album logos, logo editor, logo effects

- **Research status:** `OBSERVED` · **Confidence:** Medium · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** Logos documented by 1.1.0-beta.4/1.2.0 releases; logo effects present in compiled Chroma (C13; prior audit cites C12 and C13 strings, so 1.2.0 vs 1.3.0 introduction is unresolved); logo sharing Plus
- **Visual evidence (Phase 3):** `OFFICIAL_DEMO_OBSERVED` — CH-VR-005, CH-VR-008, CH-VR-011, CH-VR-012, CH-VR-019, CH-VR-020, CH-VR-023, CH-VR-032, CH-VR-018, CH-VR-024, CH-VR-028, CH-VR-035, CH-VR-039, CH-VR-031, CH-VR-003. Official clips may support OBSERVED; local stills are supplementary only; no runtime verification.

- **Subscription requirement:** Free for personal logos; Chroma Plus for sharing logos, community logos and logo effects (compiled keys; exact gate hooks partly unresolved)

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Artists and albums can show a logo or wordmark in place of their name at the top of the page, chosen from sources or supplied by the user (still or animated image from Photos/Files). A logo editor removes a plain background, trims, recolours and resizes. With Plus, users can share logos (moderated; official artist/album wordmark only) and use community logos. Compiled Chroma includes logo effects (30+ presets per prior audit; C12/C13 evidence, introduction version unresolved) and compiling a user's own WGSL logo shader.

- **Purpose:** Replace plain artist/album titles with a distinctive mark and let users customize its look.

- **Location:** Artist/album page (hold the title/name); Artists/Albums settings > Name as logo / Logo sources; Logo preview/editor; logo effects picker

- **User interaction:** Hold the title/name to add/edit a logo; pick sources; edit background/trim/colour/size; pick an effect or paste own shader (C13); share logos (Plus).

- **Settings:** Title as logo; Name as logo; Logo sources; Logo editor (remove background, trim, colour, resize); Community source (Plus); Effects picker; Your own effect (WGSL + manifest JSON; C13)

- **Dependencies:** Photos/Files pickers; PhotosUI image editing; chroma.pw /api/app/logos/* and /api/app/logo-shaders/*; Metal shader compilation for effects; Plus entitlement + moderation

- **Limitations:** Sharing/community and logo effects are Plus-gated per compiled keys; exact picker gate method not isolated (Medium); Terms restrict shared logos to official wordmarks; moderation applies; Privacy page still lists artist logos under Plus network features (conflict with 0.51 free note); C13 adds logo effects; 30+ preset count is from prior audit, not re-counted here

- **Evidence:** [S2] Terms: 'Logos you share' — https://chroma.pw/terms | [S8] about.whats_new.1_1_0_beta_4.logos.message; 1_2_0_beta_1.own_logos.message; 1_2_0_beta_3.logo_editor.message; C13 redesign.logos.effects.*, redesign.logos.own_shader.*, redesign.album.settings.logos keys — out/chroma-1.3.0.ipa | [S10] CHROMA-PLUS-FEATURE-AUDIT.md rows 3, 5; preservation report Section 2.3 (1.3 additions) — CHROMA-PLUS-FEATURE-AUDIT.md; outputs/chroma-pweevee-compatibility-matrix.md; outputs/chroma-1.3.0-component-preservation-report.md; outputs/chroma-1.3.0-component-inventory.json; outputs/chroma-foundation-audit.md; LOCKED-FEATURE-IMPORT-PLAN.md

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-AC-11 — Looks

- **Research status:** `DOCUMENTED` · **Confidence:** Medium · **Applies to:** 1.3.0-beta.4 · **Introduced:** 1.3.0 beta.2 in-app note; C13 Looks classes/keys and /api/app/looks/* endpoints

- **Subscription requirement:** Chroma Plus

- **Spotify compatibility:** Spotify 9.2.8 (C13, 1.3.0-beta.4); no 1.2.0 equivalent found

- **Description:** A Look is a saved combination of a picture, a logo and an effect for an artist or album page. Hold the picture at the top of an artist or album page to pick Looks others made; heart the ones you like, make your own in a Look editor, and manage your Looks. Sharing Looks is paused server-side; copy says 'Looks come with Plus.'

- **Purpose:** Package an artist/album page's visual identity and share it as one choice.

- **Location:** Artist/album page header picture (Hold) > Community Looks; Looks sheet/editor/tiles; Hub looks

- **User interaction:** Hold the page picture to open the Looks picker; heart a Look; create/edit a Look; share (currently paused).

- **Settings:** Community Looks (artist/album); Looks sheet; Look editor (picture, logo, effect); Heart/like; Your Looks; Make a Look

- **Dependencies:** chroma.pw /api/app/looks/*; Plus entitlement; Picture/logo/effect subsystems

- **Limitations:** Sharing paused: 'Sharing Looks is paused for now. Your design stays on this phone.'; Heart gate calls plusLocked; sharing server state unknown; New in 1.3; no 1.2.0 equivalent

- **Evidence:** [S8] about.whats_new.1_3_0_beta_2.looks.message; 'Looks come with Plus.'; 'Sharing Looks is paused for now...' ; C13 hub.looks.*, redesign.looks.* keys; SGRLookSheet/SGRLookEditor/SGRLookTile classes — out/chroma-1.3.0.ipa | [S10] CHROMA-PLUS-FEATURE-AUDIT.md row 4 (Partial) — CHROMA-PLUS-FEATURE-AUDIT.md; outputs/chroma-pweevee-compatibility-matrix.md; outputs/chroma-1.3.0-component-preservation-report.md; outputs/chroma-1.3.0-component-inventory.json; outputs/chroma-foundation-audit.md; LOCKED-FEATURE-IMPORT-PLAN.md

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-AC-12 — Lock-screen styles

- **Research status:** `OBSERVED` · **Confidence:** Medium · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** Documented by 1.0.0-beta.1 in-app note and C13; Plus-gated
- **Visual evidence (Phase 3):** `OFFICIAL_DEMO_OBSERVED` — CH-VR-026, CH-VR-027. Official clips may support OBSERVED; local stills are supplementary only; no runtime verification.

- **Subscription requirement:** Chroma Plus

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Lyrics on the lock screen can use a style such as Vinyl, Poster, Messages, Polaroid or Stickers, chosen from built-in styles or the Workshop (with fonts), or authored in CSS; a style can show the date and time. The official homepage shows the style names and how the sung line becomes lock-screen artwork.

- **Purpose:** Make lock-screen lyrics expressive and customizable.

- **Location:** Lock screen lyrics settings > style picker; Workshop/Hub lock-screen style store

- **User interaction:** Pick a style, preview it, install shared styles/fonts (Plus), report a style; choose full-screen lyrics vs artwork.

- **Settings:** Lock-screen style picker; Style preview; Shared styles/fonts (Workshop); Custom CSS styles; Report this style; Date/time in style

- **Dependencies:** chroma.pw /api/app/lockscreen/*; Plus entitlement; Lock-screen artwork/lyrics pipeline

- **Limitations:** Plus: 'Sign in with Plus to use lock screen styles.' (C12/C13 copy); Exact built-in per-row gate not isolated (Medium); User-authored CSS flow details not inspected

- **Evidence:** [S1] Homepage 'The lyrics on the lock screen' and 'Lock screen styles': Vinyl, Poster, Messages, Polaroid, Stickers — https://chroma.pw/ | [S8] about.whats_new.1_0_0_beta_1.lock_screen_styles.message; C13 lock_styles.* keys — out/chroma-1.3.0.ipa | [S10] CHROMA-PLUS-FEATURE-AUDIT.md row 19 — CHROMA-PLUS-FEATURE-AUDIT.md; outputs/chroma-pweevee-compatibility-matrix.md; outputs/chroma-1.3.0-component-preservation-report.md; outputs/chroma-1.3.0-component-inventory.json; outputs/chroma-foundation-audit.md; LOCKED-FEATURE-IMPORT-PLAN.md

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-AC-13 — Lyrics looks, text styles and lyric shaders

- **Research status:** `OBSERVED` · **Confidence:** High · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** Lyrics page look documented from 0.50.0; lyric shaders in 1.0.0-beta.3/beta.4 and homepage; present in C13
- **Visual evidence (Phase 3):** `OFFICIAL_DEMO_OBSERVED` — CH-VR-021, CH-VR-016, CH-VR-043, CH-VR-034, CH-VR-038. Official clips may support OBSERVED; local stills are supplementary only; no runtime verification.

- **Subscription requirement:** Free for local lyric styles; Chroma Plus for shared lyrics shaders (Workshop)

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Lyrics display offers six text styles 'from plain to big and bold', a live preview on the Lyrics page, presets, sung-word glow/wave, and lyric shaders (Neon sign, Inferno, Hologram, Chrome, Blueprint, Split-flap, Frost, Liquid gold) behind the lyrics. Shared lyric shaders can be browsed, installed, liked and font-downloaded via the Workshop; a shader plays on its page before download.

- **Purpose:** Let users shape how lyrics look and animate behind the words.

- **Location:** Lyrics page > Style / live preview; Lyrics shader store; player lyric background

- **User interaction:** Open Lyrics page, pick a style/preset, preview, browse/install lyric shaders, keep title and cover while in the player.

- **Settings:** Six lyric styles (plain to big and bold); Lyrics page live preview / presets; Lyrics shaders list (Neon sign, Inferno, Hologram, Chrome, Blueprint, Split-flap, Frost, Liquid gold); Browse shaders / My shaders; Keep title and cover in the player; Shader preview before download

- **Dependencies:** chroma.pw /api/app/lyrics-shaders/*; Plus entitlement for shared lyrics shaders; Metal/WGSL shader renderer

- **Limitations:** Shared lyrics shaders are Plus-gated (direct plusLocked calls in store methods); Built-in shader row gating not fully isolated; Shader names are those shown on the homepage; C13 may include more

- **Evidence:** [S1] Homepage 'Lyrics, word by word' (Six styles) and 'Lyrics shaders' card list — https://chroma.pw/ | [S8] about.whats_new.1_0_0_beta_3.lyrics_looks.message; 1_0_0_beta_4.lyrics_shaders.message; C13 lyrics_shaders.* keys; SGRLyricsShaderStore — out/chroma-1.3.0.ipa | [S10] CHROMA-PLUS-FEATURE-AUDIT.md row 18; preservation report Section 2.3 — CHROMA-PLUS-FEATURE-AUDIT.md; outputs/chroma-pweevee-compatibility-matrix.md; outputs/chroma-1.3.0-component-preservation-report.md; outputs/chroma-1.3.0-component-inventory.json; outputs/chroma-foundation-audit.md; LOCKED-FEATURE-IMPORT-PLAN.md

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-AC-14 — Player shaders, Visualizer and HDR

- **Research status:** `OBSERVED` · **Confidence:** Medium · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** Visualizer documented from 0.51.0 and 1.0.0-beta.2 in-app notes; HDR shaders added in 1.3.0 alpha.1 (C13)

- **Subscription requirement:** Chroma Plus (shaders/Visualizer; account list and 0.51 notes name Visualizer; built-in vs shared row scope unresolved)

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Moving backgrounds behind the player and around the app: built-in player shaders (homepage lists Prism, Ribbons, Caustics, Waterfall, Kinetic Type, Pulse and scenarios such as Frutiger Aero, Campfire, Car Radio, Skywriting, Kinetic Type, Depth), shader pick/shuffle per song, favourites/collections, per-playlist/album shaders, lyrics-in-background shaders (Cut, Poster), and 1.3 HDR shaders that shine brighter than white on HDR screens.

- **Purpose:** Give the player a living background that responds to the music.

- **Location:** Player background/shader picker; Player settings; Visualizer screen; tab bar shaders (separate feature)

- **User interaction:** Pick a shader, shuffle/next shader, heart favourites, assign by playlist/album, toggle HDR on supported screens.

- **Settings:** Player shader picker / Next Shader / Shuffle Shaders; Favourites and collections; Per-playlist/album shader; Lyrics shaders Cut/Poster in Visualizer; HDR shaders (1.3)

- **Dependencies:** Metal/MetalKit shader rendering; chroma.pw /api/app/shaders/*; Plus entitlement

- **Limitations:** Plus gating: account lists name Visualizer; compiled store calls plusLocked; exact built-in-row enforcement not isolated; HDR requires an HDR-capable screen; Shader list is not fully enumerable from public pages; Runtime unverified

- **Evidence:** [S1] Homepage 'Behind the player, a shader' with named shaders and Pick one/Shuffle/Auto; 'Or write your own' — https://chroma.pw/ | [S8] about.whats_new.0_51_0_beta_1.visualizer.message; 1_1_0_beta_3.visualizer.message; 1_0_0_beta_2.lyrics_in_the_visualizer.message; 1_3_0_alpha_1.hdr_shaders.message; C13 visualizer.*, redesign.player.shaders.* keys — out/chroma-1.3.0.ipa | [S10] CHROMA-PLUS-FEATURE-AUDIT.md rows 27, 34 (Medium; gate scope) — CHROMA-PLUS-FEATURE-AUDIT.md; outputs/chroma-pweevee-compatibility-matrix.md; outputs/chroma-1.3.0-component-preservation-report.md; outputs/chroma-1.3.0-component-inventory.json; outputs/chroma-foundation-audit.md; LOCKED-FEATURE-IMPORT-PLAN.md

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-AC-15 — Tab-bar shaders and HDR

- **Research status:** `DOCUMENTED` · **Confidence:** Medium · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** Documented by 1.2.0 release notes; HDR in 1.3.0 alpha.1; present in C13

- **Subscription requirement:** Chroma Plus

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Shaders drawn around the tab bar, with a shared Workshop store and (1.3) HDR versions that can shine brighter than white on HDR screens. The tab bar itself is free; shaders around it remain Plus.

- **Purpose:** Extend the shader system to the bottom navigation.

- **Location:** Tab bar > Shader / Tab Bar Shaders; shader picker; Workshop/Hub

- **User interaction:** Pick a built-in or shared tab-bar shader, preview it, browse/install more.

- **Settings:** Tab Bar Shaders store; Tab bar shader picker; HDR tab-bar shaders (1.3)

- **Dependencies:** Metal/MetalKit rendering; chroma.pw /api/app/shaders/bar/mine; Plus entitlement

- **Limitations:** Plus-gated shared shaders; HDR requires HDR display; Exact catalog not inspected

- **Evidence:** [S8] about.whats_new.1_2_0_beta_4.tab_bar.message; 1_2_0.free_tab_bar.message; 1_3_0_alpha_1.hdr_shaders.message; C13 redesign.navbar.shader.* keys; SGRBarShaderStore — out/chroma-1.3.0.ipa | [S6] v1.2.0 release notes: tab bar free, shaders around the bar Plus — https://github.com/skopevoj/spoti.pw/releases | [S10] CHROMA-PLUS-FEATURE-AUDIT.md rows 26, 27 — CHROMA-PLUS-FEATURE-AUDIT.md; outputs/chroma-pweevee-compatibility-matrix.md; outputs/chroma-1.3.0-component-preservation-report.md; outputs/chroma-1.3.0-component-inventory.json; outputs/chroma-foundation-audit.md; LOCKED-FEATURE-IMPORT-PLAN.md

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-AC-16 — Shader authoring and on-device debugging

- **Research status:** `DOCUMENTED` · **Confidence:** Medium · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** Official homepage documents the browser editor and phone debugging; C13 debug/shader strings

- **Subscription requirement:** Free to author; sharing/downloading through Workshop/Hub follows Plus rules

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** A shader is code: the official site shows writing a shader (WGSL) in a browser editor with a live phone preview, publishing it to the Workshop, and debugging on the phone (frame, timing, every variable the shader receives; tilt and motion values change as the phone moves; performance console with GPU mean/slowest ms, fps, draw scale). C13 shows manifest JSON, WGSL source and 'It doesn't compile' / line errors for own logo effects.

- **Purpose:** Let advanced users build and debug their own shaders for Chroma.

- **Location:** Browser editor (chroma.pw) with phone preview; Workshop publish; logo editor > Your own effect (C13)

- **User interaction:** Write WGSL + manifest JSON, connect a phone for live preview/debug, inspect GPU timings and variables, publish to the Workshop.

- **Settings:** WGSL source editor; manifest.json; Live phone preview; Variables/performance console; Publish; Your own effect (logo shader, C13)

- **Dependencies:** WebKit/JavaScriptCore for in-app shader debug views; Metal rendering; chroma.pw shader debug bridge; Workshop upload

- **Limitations:** The public homepage shows the editor UI but does not give the editor URL or technical spec; Device-debug transport/protocol not documented publicly; 'Needs a newer Chroma' manifest gate exists for some Workshop content; No runtime test

- **Evidence:** [S1] Homepage 'Or write your own' and 'Debug it on the phone' sections (jewel-case.wgsl, manifest.json, live variables/console) — https://chroma.pw/ | [S8] C13 redesign.logos.own_shader.* keys and shader_debug.* strings — out/chroma-1.3.0.ipa | [S10] CHROMA-PLUS-FEATURE-AUDIT.md Section 4.4 item 5 ('Needs a newer Chroma') — CHROMA-PLUS-FEATURE-AUDIT.md; outputs/chroma-pweevee-compatibility-matrix.md; outputs/chroma-1.3.0-component-preservation-report.md; outputs/chroma-1.3.0-component-inventory.json; outputs/chroma-foundation-audit.md; LOCKED-FEATURE-IMPORT-PLAN.md

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-AC-17 — Small appearance and interface options

- **Research status:** `OBSERVED` · **Confidence:** Medium · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** Documented across 0.50.0-1.2.0 in-app notes and C13 keys
- **Visual evidence (Phase 3):** `OFFICIAL_DEMO_OBSERVED` — CH-VR-001, CH-VR-015, CH-VR-004, CH-VR-042. Official clips may support OBSERVED; local stills are supplementary only; no runtime verification.

- **Subscription requirement:** Free

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** A group of smaller options: dots instead of checkmarks, a plain checkmark, prettier download badges (small translucent circle like the explicit mark), Zoom into pages, page title when scrolled, moving bars on the playing song's number/cover, glass capsules for Jam/Private session/connection states, and an upcoming-album countdown.

- **Purpose:** Fine-tune details of the interface without adding new workflows.

- **Location:** Appearance, Album/Playlist/Home pages and Library rows

- **User interaction:** Toggle each option in the relevant settings page.

- **Settings:** Dots instead of checkmarks; Plain checkmark; Prettier icons; Zoom into pages; Page title when scrolled; Playing-row indicator; Upcoming album countdown; Glass capsules

- **Dependencies:** Redesign Kit view hooks

- **Limitations:** Some options exist only in the redesigned look; Exact list differs by version; C13 is the authority for 1.3; Runtime unverified

- **Evidence:** [S8] C13 redesign.appearance.settings.{added_dots,plain_checkmark,prettier_icons,page_zoom,bar_title} keys; about.whats_new.0_51_0_beta_1.plain_checkmark.message; 1_0_0_beta_1.prettier_icons.message; 1_2_0_beta_3.playing_row.message; 1_2_0_beta_1.upcoming_albums.message; 1_2_0_beta_1.look.message — out/chroma-1.3.0.ipa

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

### Music and playback

#### CH-MP-01 — Audio effects engine and controls

- **Research status:** `OBSERVED` · **Confidence:** High · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** Audio effects engine documented by 0.20.0/0.22.0 public releases and homepage; presets/AutoEq added in 0.50.0; Plus-gated in C12/C13
- **Visual evidence (Phase 3):** `OFFICIAL_DEMO_OBSERVED` — CH-VR-013, CH-VR-014, CH-VR-006, CH-VR-007, CH-VR-030. Official clips may support OBSERVED; local stills are supplementary only; no runtime verification.

- **Subscription requirement:** Chroma Plus

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** A real-time audio effects chain on Spotify's own playback: effect master switch, Graphic EQ, bass boost, compander, convolver, reverb, left/right balance for each output, output control, ViPER DDC files and effect scripts, per-output presets. Homepage: 'Effects EQ, bass boost, compander, convolver', 'Audio effects run on the app's own audio', speed/pitch and EQ curve.

- **Purpose:** Let users tune the sound of Spotify playback on the phone without downloading or exporting audio.

- **Location:** Chroma Settings > Audio effects (Effects page); Graphic EQ editor; player reverb; per-output controls

- **User interaction:** Turn effects on/off, drag the EQ curve, adjust effect sliders, choose files/outputs/presets, reset all effects.

- **Settings:** Effects master switch; Graphic EQ / drag curve; Bass boost; Compander; Convolver; Reverb; Balance per output; Output control; Per-output and per-song settings; Reset all effects

- **Dependencies:** AudioToolbox / AVFAudio output unit hooks; Accelerate framework; AAC/AVFoundation audio pipeline; Local effect files; chroma.pw presets/AutoEq (Plus network); Plus entitlement

- **Limitations:** Compiled Chroma gates the Effects page/engine with plusLocked; 'Plus is required to use audio effects.' Exact per-control behaviour without Plus was not tested; Privacy page lists only network-backed presets/AutoEq under Plus features that go through chroma.pw; Spotify audio hooks are version-sensitive; No runtime verification

- **Evidence:** [S1] Homepage 'Speed, pitch and sound': Effects, EQ, AutoEq, Presets, Spatial voice — https://chroma.pw/ | [S2] Terms: audio effects, speed/pitch and Sing work on the sound as it plays; Chroma never sends audio anywhere — https://chroma.pw/terms | [S8] about.whats_new.0_50_0.reverb/audio_presets; 1_2_0_beta_1.balance.message; C13 SGDSP* classes and audio_effects.* keys — out/chroma-1.3.0.ipa | [S10] CHROMA-PLUS-FEATURE-AUDIT.md row 21; preservation report — CHROMA-PLUS-FEATURE-AUDIT.md; outputs/chroma-pweevee-compatibility-matrix.md; outputs/chroma-1.3.0-component-preservation-report.md; outputs/chroma-1.3.0-component-inventory.json; outputs/chroma-foundation-audit.md; LOCKED-FEATURE-IMPORT-PLAN.md

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-MP-02 — Audio effect files (DDC, impulse responses, scripts)

- **Research status:** `OBSERVED` · **Confidence:** Medium · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** Audio effects files documented in 0.20.0 public release notes (card per effect with file library); Plus-gated in C12/C13
- **Visual evidence (Phase 3):** `OFFICIAL_DEMO_OBSERVED` — CH-VR-013, CH-VR-006. Official clips may support OBSERVED; local stills are supplementary only; no runtime verification.

- **Subscription requirement:** Chroma Plus

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Import and manage effect files: ViPER DDC files, convolver impulse responses and effect scripts, in an Audio effects files library with a document picker.

- **Purpose:** Extend the built-in effects with user-provided or downloaded correction/effect files.

- **Location:** Audio effects > Files library; document picker; Graphic EQ editor

- **User interaction:** Open the file library, import a DDC/impulse response/script, apply it to the relevant effect.

- **Settings:** DDC files library; Impulse responses / convolver files; Scripts library; Import file picker

- **Dependencies:** Files/document picker; Audio effects engine; Plus entitlement

- **Limitations:** Compiled C12/C13 files page methods call plusLocked; exact per-file gating not dynamically tested; No file format spec in public docs; Runtime unverified

- **Evidence:** [S6] v0.20.0 release notes: 'Audio effects in Mod Settings... a card per effect with its sliders, curve or file library' — https://github.com/skopevoj/spoti.pw/releases | [S8] C13 audio_effects.library.ddc.title; audio_effects.files.needs_plus.message; SGDSPFilesPage — out/chroma-1.3.0.ipa | [S10] CHROMA-PLUS-FEATURE-AUDIT.md row 22 — CHROMA-PLUS-FEATURE-AUDIT.md; outputs/chroma-pweevee-compatibility-matrix.md; outputs/chroma-1.3.0-component-preservation-report.md; outputs/chroma-1.3.0-component-inventory.json; outputs/chroma-foundation-audit.md; LOCKED-FEATURE-IMPORT-PLAN.md

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-MP-03 — Audio presets and preset library

- **Research status:** `OBSERVED` · **Confidence:** High · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** Presets documented from 0.50.0; Workshop preset library in 0.51.0; Plus-gated in C12/C13
- **Visual evidence (Phase 3):** `OFFICIAL_DEMO_OBSERVED` — CH-VR-030. Official clips may support OBSERVED; local stills are supplementary only; no runtime verification.

- **Subscription requirement:** Chroma Plus

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Curated Chroma sound presets (homepage cards: Warm, Bass, Vocal, Electronic, Late night), community/shared presets, per-output presets, a Library of presets in the Workshop, saving current effects as a new preset, updating a preset and publishing it to the community.

- **Purpose:** Give users one-tap sound settings and a way to share their own.

- **Location:** Audio effects > Presets; Preset store; Workshop Library; 'Save as preset'; preset menus

- **User interaction:** Load a preset, save current settings as a new preset, update/like/unlike/publish presets, browse community presets.

- **Settings:** Chroma presets; Presets Library; New preset / Save as preset; Update with current settings; Publish / Not published; Liked presets; Community presets; Like count

- **Dependencies:** chroma.pw /api/app/audio/{mine,community,community/*,files/*,presets/%ld}; preset library feed; Audio effects engine; Plus entitlement

- **Limitations:** Presets and shared presets are Plus-gated in compiled code ('Presets come with Plus', 'Shared presets come with Plus'); No public preset list was inspected; Runtime unverified

- **Evidence:** [S1] Homepage 'Sound presets Warm, Bass, Vocal, Electronic, Late night' and 'Presets — From other people, one tap' — https://chroma.pw/ | [S8] about.whats_new.0_51_0_beta_1.audio_presets.message; C13 audio_effects.store.* keys; SGDSPPresetStore/SGDSPPresetTile/SGDSPPresetsCell/SGDSPMyPreset — out/chroma-1.3.0.ipa | [S10] CHROMA-PLUS-FEATURE-AUDIT.md row 23 — CHROMA-PLUS-FEATURE-AUDIT.md; outputs/chroma-pweevee-compatibility-matrix.md; outputs/chroma-1.3.0-component-preservation-report.md; outputs/chroma-1.3.0-component-inventory.json; outputs/chroma-foundation-audit.md; LOCKED-FEATURE-IMPORT-PLAN.md

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-MP-04 — AutoEq headphone corrections

- **Research status:** `OBSERVED` · **Confidence:** High · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** 0.50.0 in-app note (audio presets and AutoEq corrections for headphones); homepage; Plus-gated in C12/C13
- **Visual evidence (Phase 3):** `OFFICIAL_DEMO_OBSERVED` — CH-VR-007, CH-VR-013, CH-VR-006. Official clips may support OBSERVED; local stills are supplementary only; no runtime verification.

- **Subscription requirement:** Chroma Plus

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** A headphone model list with AutoEq corrections: choosing a model applies its GraphicEQ correction; the headphone list syncs from chroma.pw (etag/endpoint) and sits beside Presets on the Audio effects page.

- **Purpose:** Correct headphone frequency response for common models.

- **Location:** Audio effects > Headphones list; Graphic EQ correction

- **User interaction:** Search/pick a headphone model and apply its correction.

- **Settings:** Headphones list; Headphone model search; Apply AutoEq correction

- **Dependencies:** AutoEq correction data via chroma.pw (/api/app/audio/headphones/, /api/audio/headphones); Audio effects Graphic EQ engine; Plus entitlement; AutoEq project credit (MIT) per README credits

- **Limitations:** Headphone list methods call plusLocked in C12/C13; Server list/etag not inspected; Runtime unverified

- **Evidence:** [S1] Homepage 'AutoEq — Correction for your headphones' — https://chroma.pw/ | [S5] README credits: headphone corrections come from AutoEq — https://github.com/skopevoj/spoti.pw | [S8] about.whats_new.0_50_0.audio_presets.message; 0_50_0? 'Headphones sits next to Presets'; C13 SGDSPHeadphoneList — out/chroma-1.3.0.ipa | [S10] CHROMA-PLUS-FEATURE-AUDIT.md row 24 — CHROMA-PLUS-FEATURE-AUDIT.md; outputs/chroma-pweevee-compatibility-matrix.md; outputs/chroma-1.3.0-component-preservation-report.md; outputs/chroma-1.3.0-component-inventory.json; outputs/chroma-foundation-audit.md; LOCKED-FEATURE-IMPORT-PLAN.md

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-MP-05 — Speed, pitch and reverb

- **Research status:** `DOCUMENTED` · **Confidence:** Medium · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** Documented from 0.50.0 in-app notes and 0.51.0 release notes; homepage; gated with the audio effects page in compiled Chroma
- **Visual evidence (Phase 3):** `SUPPLEMENTARY` — CH-VR-038. Official clips may support OBSERVED; local stills are supplementary only; no runtime verification.

- **Subscription requirement:** Chroma Plus per compiled Chroma gate (audit row 21; exact per-control scope unresolved)

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Change playback speed while keeping pitch, or change pitch and keep tempo; Pitch follows speed plays faster and higher together like a record; a Reverb slider joins speed and pitch in the player's ⋯ menu; per-song/per-output settings and 'hold either side of the cover plays faster until the finger lifts'.

- **Purpose:** Practise, sing or remix playback without changing the track or downloading it.

- **Location:** Player ⋯ menu > Speed and pitch / Reverb; Audio effects page; per-song/per-output settings

- **User interaction:** Open the player ⋯ menu, adjust speed/pitch/reverb sliders, toggle Pitch follows speed, hold the cover sides to play faster temporarily.

- **Settings:** Speed slider; Pitch slider; Pitch follows speed; Reverb slider; Per-song speed/pitch/reverb; Hold to play faster

- **Dependencies:** Apple time-and-pitch audio unit / AVAudioEngine hooks; Audio effects engine; Spotify audio pipeline

- **Limitations:** Homepage does not mark Speed/pitch as Plus, but the prior audit includes them in the Plus-gated audio-effects row; exact Plus-off behavior is unresolved; User issue #256 reports a Sing best-quality catch-up problem on iPhone 15 Pro; unrelated to speed but shows model performance can vary; No runtime verification

- **Evidence:** [S1] Homepage 'Slow a song down and it stays in key, or change the key and keep the tempo' — https://chroma.pw/ | [S8] about.whats_new.0_50_0.reverb; 1_0_0_beta_1.per_song_and_per_output.message; C13 speed/pitch keys — out/chroma-1.3.0.ipa | [S6] v0.51.0 release notes: 'Speed and pitch has a Pitch follows speed switch' — https://github.com/skopevoj/spoti.pw/releases | [S10] CHROMA-PLUS-FEATURE-AUDIT.md row 21; LOCKED-FEATURE-IMPORT-PLAN.md — CHROMA-PLUS-FEATURE-AUDIT.md; outputs/chroma-pweevee-compatibility-matrix.md; outputs/chroma-1.3.0-component-preservation-report.md; outputs/chroma-1.3.0-component-inventory.json; outputs/chroma-foundation-audit.md; LOCKED-FEATURE-IMPORT-PLAN.md

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-MP-06 — Per-song and per-output settings

- **Research status:** `OBSERVED` · **Confidence:** Medium · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** 1.0.0-beta.1 in-app note (C13)
- **Visual evidence (Phase 3):** `OFFICIAL_DEMO_OBSERVED` — CH-VR-013, CH-VR-007, CH-VR-006. Official clips may support OBSERVED; local stills are supplementary only; no runtime verification.

- **Subscription requirement:** Likely part of Chroma Plus audio effects (unresolved)

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** A song can keep its own speed, pitch and reverb; AirPods, CarPlay and the speaker each keep their own audio preset and lyrics delay.

- **Purpose:** Remember different listening setups without reconfiguring every time.

- **Location:** Audio effects/output settings; Lyrics delay per output

- **User interaction:** Set speed/pitch/reverb on a track and save; assign presets and lyric delay to each output.

- **Settings:** Per-song speed/pitch/reverb; Per-output audio preset; Per-output lyrics delay

- **Dependencies:** Audio route/output detection; Audio effects engine

- **Limitations:** One-line in-app evidence only; exact UI and gate not inspected; Plus scope unresolved; Runtime unverified

- **Evidence:** [S8] about.whats_new.1_0_0_beta_1.per_song_and_per_output.message — out/chroma-1.3.0.ipa

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-MP-07 — Volume and output controls

- **Research status:** `OBSERVED` · **Confidence:** Medium · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** 0.51.0 and 1.2.0/1.3.0 in-app notes; C13 audio effect output strings
- **Visual evidence (Phase 3):** `OFFICIAL_DEMO_OBSERVED` — CH-VR-013, CH-VR-006. Official clips may support OBSERVED; local stills are supplementary only; no runtime verification.

- **Subscription requirement:** Free (not listed as Plus)

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** A volume slider can sit under the redesigned player's controls for this iPhone or the Connect device playing; a devices button/icon shows the current output (1.2.0, 1.3.0) and must not be confused with output-specific audio-effect controls.

- **Purpose:** Adjust loudness in the player and see/choose where playback goes.

- **Location:** Redesigned player controls; device button; Audio effects output controls

- **User interaction:** Drag the volume slider for the local or Connect device; tap the device button.

- **Settings:** Volume slider (this iPhone / Connect device); Device button; Apple device icon (1.3)

- **Dependencies:** Spotify Connect device APIs; MediaPlayer/AVKit

- **Limitations:** Volume control behavior with Connect devices not runtime-verified; Audio effects per-output controls are separate

- **Evidence:** [S8] about.whats_new.0_51_0_beta_1.volume.message; 1_2_0_beta_3.player.message; 1_3_0_beta_4.device_icon.message — out/chroma-1.3.0.ipa | [S6] v0.51.0 release notes (volume slider); v1.2.0 release notes (devices button) — https://github.com/skopevoj/spoti.pw/releases

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-MP-08 — AutoMix

- **Research status:** `DOCUMENTED` · **Confidence:** Medium · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** 0.51.0 release notes/in-app notes; Apple Music transitions in 1.0.0-beta.7; helper dylibs identical in C12 and C13

- **Subscription requirement:** Spotify Premium (not Chroma Plus; works with Premium with or without Plus; crossfade fallback also requires Premium)

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Automatic transitions between songs on playlists, albums and radio: beat-matched mixes or a crossfade fallback, with Apple Music-style transitions (curve effects, DJ loops, spinbacks, stops, artwork moving with the mix, transition previews) and settings for transitions in the progress bar/queue. Terms say Chroma reads the account's Premium state, never writes a plan change, and AutoMix never works for a Free account.

- **Purpose:** Blend consecutive tracks for continuous listening.

- **Location:** AutoMix settings/status page; player and queue transitions; preview page

- **User interaction:** Enable AutoMix, choose transition style and curve/DJ options, preview a transition; only available while the signed-in Spotify account has Premium.

- **Settings:** AutoMix status/switch; Transitions in the progress bar; Transitions in the queue; Artwork moves with the mix; Transition previews; Curve effects / DJ loops / spinbacks / stops

- **Dependencies:** SpotifyGlassAutoMix.dylib and SpotifyGlassAutoMix26.dylib (byte-identical across C12, C13 and the 1.2.0 kit); Spotify Premium playback session; Private _SonicKit_MusicKit / _SonicKit_MusicKit_Packages weak frameworks (otool -L); chroma.pw /api/app/me for account state; remote config at spoti.pw/automix/remote-config

- **Limitations:** Off for Spotify Free accounts, with or without Plus; Compiled binary carries a legacy Plus-era account/remote-config flag (spotipw.account.automix, spotifyglass.automix.granted) whose role is unresolved; 0.51.0 release notes originally labelled AutoMix Plus; current terms say Spotify Premium only; No runtime verification

- **Evidence:** [S1] Homepage: 'AutoMix needs Spotify Premium. It works only while the Spotify account signed in has Premium.' — https://chroma.pw/ | [S2] Terms: AutoMix blends using the app's own mixing; crossfade fallback only with Premium; never changes plan — https://chroma.pw/terms | [S8] about.whats_new.0_51_0_beta_1.automix; 1_0_0_beta_7.automix/transitions; C13 SGAMX* classes and automix strings — out/chroma-1.3.0.ipa | [S10] CHROMA-PLUS-FEATURE-AUDIT.md row 35 and Section 4.5; preservation report Section 2.1 (helper hashes) — CHROMA-PLUS-FEATURE-AUDIT.md; outputs/chroma-pweevee-compatibility-matrix.md; outputs/chroma-1.3.0-component-preservation-report.md; outputs/chroma-1.3.0-component-inventory.json; outputs/chroma-foundation-audit.md; LOCKED-FEATURE-IMPORT-PLAN.md | [S6] v0.51.0 release notes label AutoMix (Plus); v1.0.0-beta.7 in-app notes — https://github.com/skopevoj/spoti.pw/releases

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-MP-09 — Sing

- **Research status:** `DOCUMENTED` · **Confidence:** Medium · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** Sing documented from 0.23.0-beta/0.50.0 in-app notes and homepage; expanded in 1.3.0 beta.1/beta.4 (model choices, stage button)
- **Visual evidence (Phase 3):** `LOCAL_REFERENCE_PARTIAL` — CH-VR-034, CH-VR-037, CH-VR-036. Official clips may support OBSERVED; local stills are supplementary only; no runtime verification.

- **Subscription requirement:** Chroma Plus

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Sing lowers/removes vocals on the phone so the user can sing along. A microphone button toggles Sing and the vocal/instrument mix; 1.3 lets the song play while Sing gets ready and then fade into the mix, adds separate models for Sing along and the Stem mixer (Studio cleanest) shown by quality/speed, lets users pick/remove models on the iPhone, and opens the stem mixer and Stage from a button at the bottom of the player. Copy: 'Sing comes with Plus.'

- **Purpose:** Turn Spotify playback into a sing-along/karaoke session using on-device voice processing.

- **Location:** Redesigned player lyrics/microphone control; Sing settings/model store; player bottom button (1.3); Stage

- **User interaction:** Tap the microphone or Sing control to download a model and enable Sing; adjust vocal volume; pick a model; open stem mixer/Stage.

- **Settings:** Sing switch / microphone; Vocal volume; Download voice model / Remove voice model; Model for Sing along; Model for Stem mixer; Models on this iPhone; Ignore memory warnings; Download over cellular confirmation

- **Dependencies:** CoreML framework; On-device voice model downloaded from chroma.pw (device-bound expiring links per privacy page; earlier public release notes mention huggingface.co/Darkkos/spoti-sing); Audio capture/playback pipeline; Plus entitlement; iOS 18+ per prior audit

- **Limitations:** Plus: 'Sing's voice model comes with Plus.' / 'Sing comes with Plus.'; iOS 18+ and a compatible audio source (prior audit); unsupported in LiveContainer (C13 strings); LiveContainer warning; model download needs network and storage; User issue #256 (16 Dec 2026) reports the best-quality mode says it cannot catch up on an iPhone 15 Pro — user-reported, unverified; No runtime verification

- **Evidence:** [S1] Homepage: effects, speed and Sing change the sound as it plays on the phone; 'Sing and Stage' in Plus notes — https://chroma.pw/ | [S3] Privacy: Sing voice model downloads through device links that expire; no audio sent — https://chroma.pw/privacy | [S8] about.whats_new.0_50_0.sing; 0_51_0_beta_1.sing; 1_3_0_beta_1.sing_models.message; 1_3_0_beta_4.sing.message; C13 redesign.lyrics.sing.* keys — out/chroma-1.3.0.ipa | [S10] CHROMA-PLUS-FEATURE-AUDIT.md row 7; preservation report Sections 1.2/2.1 — CHROMA-PLUS-FEATURE-AUDIT.md; outputs/chroma-pweevee-compatibility-matrix.md; outputs/chroma-1.3.0-component-preservation-report.md; outputs/chroma-1.3.0-component-inventory.json; outputs/chroma-foundation-audit.md; LOCKED-FEATURE-IMPORT-PLAN.md | [S17] Issue #256 title (user report) — https://github.com/skopevoj/spoti.pw/issues

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-MP-10 — Stem mixer

- **Research status:** `CONFLICTING` · **Confidence:** Medium · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** 0.50.0/1.1.0-beta.3 in-app notes; 1.3.0 adds separate models and per-stem faders (C13)

- **Subscription requirement:** Chroma Plus (part of Sing/Stage)

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Splits a song into stems and gives a mixer in the player to set how loud each stem is. The 1.1.0-beta.3 note names vocals, drums, bass and melody; the prior static audit lists voice, drums, bass, guitar, piano and melody/other per-stem faders. C13 adds stem fader classes and a separate 'Model for Stem mixer'.

- **Purpose:** Let users remix a song by instrument stem during Sing or Stage.

- **Location:** Sing pill / long press microphone > stem mixer; player faders; Stage controls

- **User interaction:** Open the stem mixer, drag per-stem faders, choose a stem-mixer model (1.3).

- **Settings:** Per-stem faders; Model for Stem mixer (1.3); Stem mixer opened from Sing pill/long press/player button

- **Dependencies:** Sing voice/stem separation models; CoreML; Plus entitlement; Audio pipeline

- **Limitations:** Stem list differs between sources (1.1 note: vocals, drums, bass, melody; prior audit/C13: adds guitar, piano, other) — needs confirmation; Depends on Sing/models; performance varies by iPhone; No runtime verification

- **Evidence:** [S8] about.whats_new.1_1_0_beta_3.stem_mixer.message; 1_3_0_beta_1.sing_models.message; 1_3_0_beta_4.sing.message; C13 SGRStageFader/SGStemSeparator/SGSingController classes and redesign.stage.stem.* keys — out/chroma-1.3.0.ipa | [S10] CHROMA-PLUS-FEATURE-AUDIT.md row 8 (lists voice, drums, bass, guitar, piano, melody/other); LOCKED-FEATURE-IMPORT-PLAN.md row 8 — CHROMA-PLUS-FEATURE-AUDIT.md; outputs/chroma-pweevee-compatibility-matrix.md; outputs/chroma-1.3.0-component-preservation-report.md; outputs/chroma-1.3.0-component-inventory.json; outputs/chroma-foundation-audit.md; LOCKED-FEATURE-IMPORT-PLAN.md

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-MP-11 — Stage and spatial voice

- **Research status:** `OBSERVED` · **Confidence:** High · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** Spatial voice/sing spatial in 0.50.0 era; Stage added in 1.3.0 alpha.4 and linked from 1.3.0 beta.4 (C13)
- **Visual evidence (Phase 3):** `OFFICIAL_DEMO_OBSERVED` — CH-VR-036, CH-VR-037. Official clips may support OBSERVED; local stills are supplementary only; no runtime verification.

- **Subscription requirement:** Chroma Plus

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Stage places a song's instruments around the listener in a club, concert hall or arena; users drag instruments where they like, and with AirPods the band stays in place as the head turns. C13 settings list Stage > Spatial, Venue, Head tracking, Bring back in front after, Room, Sing and Model; copy says 'Stage comes with Plus.' and some audio effects are paused while Stage is on (Graphic EQ, ViPER DDC and Output control still apply). Homepage also lists 'Spatial voice — The voice stays in front of you'.

- **Purpose:** Create an immersive spatial mix for singing and listening.

- **Location:** Stage settings/page; player Stage button (1.3); spatial scene/renderer; Spatial voice controls

- **User interaction:** Pick a venue, drag instruments in the scene, enable head tracking with AirPods, adjust room/bring-back timing.

- **Settings:** Stage on/off; Spatial; Venue (club, concert hall, arena); Head tracking; Bring back in front after; Room; Sing; Model; Instrument positions

- **Dependencies:** AirPods/Beats head tracking (CoreMotion); Sing and stem separation; Spatial audio renderer; Plus entitlement

- **Limitations:** Plus: 'Stage comes with Plus.'; Some audio effects paused while Stage is on (C12/C13 string); Requires Sing/models and supported headphones for head tracking; Homepage 'Spatial voice' and 1.3 'Stage' are related but their exact feature boundary is not fully documented; No runtime verification

- **Evidence:** [S1] Homepage 'Spatial voice — The voice stays in front of you' — https://chroma.pw/ | [S8] about.whats_new.1_3_0_alpha_4.stage.message; 1_3_0_beta_4.sing.message; audio_effects.stage_held.label; C13 SGStageVenue/SGRSpatialVoiceScene/SGRSpatialVoiceRenderer classes — out/chroma-1.3.0.ipa | [S10] CHROMA-PLUS-FEATURE-AUDIT.md row 9 — CHROMA-PLUS-FEATURE-AUDIT.md; outputs/chroma-pweevee-compatibility-matrix.md; outputs/chroma-1.3.0-component-preservation-report.md; outputs/chroma-1.3.0-component-inventory.json; outputs/chroma-foundation-audit.md; LOCKED-FEATURE-IMPORT-PLAN.md

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-MP-12 — Local files and Your Files

- **Research status:** `DOCUMENTED` · **Confidence:** Medium · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** Local files documented from 0.50.0; Your Files pages in 1.1.0-beta.1; WAV/playback and extras in 1.2.0; C12/C13 classes

- **Subscription requirement:** Free for local files features; Chroma Plus for Find Tags / Suggest Tags (plus-offer keys; gate hook not isolated)

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Local files in Chroma: Your Files page, ratings, import of local audio (including WAV in 1.2.0), artist/album/folder pages styled like the redesign, Edit Info for title/artist/album/cover, lyrics saved in local files and imported LRC, animated covers kept offline, suggested tags, Find Tags/Suggest Tags (Plus), and a stock Spotify 9.2.8 LocalFilesShareExtension in C13.

- **Purpose:** Make a user's own audio files first-class in the redesigned app.

- **Location:** Your Files page / Local Files; track Edit Info; Add files; folder/album/artist pages

- **User interaction:** Import files, edit info/tags, play local songs, open artist/album/folder pages, look up or suggest tags (Plus).

- **Settings:** Your files page; Add files; Edit Info (title, artist, album, cover); Ratings; Find Tags; Suggest Tags; Download animated covers; Clear cached covers and photos; Local lyrics / imported LRC

- **Dependencies:** LocalFilesShareExtension.appex (stock Spotify 9.2.8 extension; absent from 9.2.4/1.2.0); Documents/Files pickers; SQLite3 (C13 links libsqlite3); Local metadata/artwork lookup; Plus for tag offers

- **Limitations:** Find Tags/Suggest Tags are Plus offers in compiled copy; the exact gate hook was not isolated; The prior audit lists Find Tags/Suggest Tags among 1.3 additions but its row evidence cites both C12 and C13 strings — introduction version unresolved; LocalFilesShareExtension is stock 9.2.8, not a Chroma-built extension; No runtime verification

- **Evidence:** [S8] about.whats_new.0_50_0.local_files; 1_0_0_beta_5.your_files; 1_1_0_beta_1.your_files; 1_2_0_beta_1.more.message (WAV); C13 redesign.local_files.*, local_files.settings.*, SGLocal* classes — out/chroma-1.3.0.ipa | [S10] CHROMA-PLUS-FEATURE-AUDIT.md rows 29, 30; preservation report Sections 2/2.1 (stock LocalFilesShareExtension) — CHROMA-PLUS-FEATURE-AUDIT.md; outputs/chroma-pweevee-compatibility-matrix.md; outputs/chroma-1.3.0-component-preservation-report.md; outputs/chroma-1.3.0-component-inventory.json; outputs/chroma-foundation-audit.md; LOCKED-FEATURE-IMPORT-PLAN.md

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-MP-13 — Sleep timer

- **Research status:** `DOCUMENTED` · **Confidence:** Medium · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** 0.50.0 Live Activity and podcast sleep timer; Shortcuts sleep timer in 1.0.0-beta.1; C12/C13 strings/classes
- **Visual evidence (Phase 3):** `SUPPLEMENTARY` — CH-VR-025. Official clips may support OBSERVED; local stills are supplementary only; no runtime verification.

- **Subscription requirement:** Mixed/unclear: Shortcuts copy says the sleep timer needs Plus; in-app timer gate not isolated

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Stops playback after a timer: options include a duration/end-of-track/end-of-album, a fade, and control from the Live Activity and Siri/Shortcuts.

- **Purpose:** Let users fall asleep or leave playback without waking to stop it manually.

- **Location:** Player/queue timer controls; Live Activity Timer tab; Shortcuts/Siri action

- **User interaction:** Set a timer, choose when it ends/fades, cancel it; use the Shortcuts action or Live Activity timer control.

- **Settings:** Sleep timer duration; End of track/album; Fade; Live Activity timer controls; Shortcuts/Siri sleep timer action

- **Dependencies:** SPTSleepTimer/private Spotify player state (per prior plan); Live Activity (ActivityKit); App Intents (Shortcuts); Plus for the Shortcuts action per copy

- **Limitations:** Shortcuts copy says 'the sleep timer needs Plus'; no separate Plus gate was found for the in-app timer — scope unresolved; Exact timer options in 1.3 C13 were not exhaustively enumerated; No runtime verification

- **Evidence:** [S8] about.whats_new.1_0_0_beta_1.siri_and_shortcuts (sleep timer); 1_2_0_beta_4.podcasts (sleep timer); 0_50_0.live_activity; C13 SGSleepTimerIntent/SGSleepTimerWatch/SGSleepLength classes — out/chroma-1.3.0.ipa | [S10] CHROMA-PLUS-FEATURE-AUDIT.md rows 12, 48; LOCKED-FEATURE-IMPORT-PLAN.md rows 5, 6, 48 — CHROMA-PLUS-FEATURE-AUDIT.md; outputs/chroma-pweevee-compatibility-matrix.md; outputs/chroma-1.3.0-component-preservation-report.md; outputs/chroma-1.3.0-component-inventory.json; outputs/chroma-foundation-audit.md; LOCKED-FEATURE-IMPORT-PLAN.md

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-MP-14 — Vibrations and Music Haptics

- **Research status:** `OBSERVED` · **Confidence:** High · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** Documented by 0.50.0 and 0.51.0 in-app notes; free since 0.51.0; tab-bar taps in 1.3.0 alpha.4
- **Visual evidence (Phase 3):** `OFFICIAL_DEMO_OBSERVED` — CH-VR-044. Official clips may support OBSERVED; local stills are supplementary only; no runtime verification.

- **Subscription requirement:** Free (since 0.51.0)

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Haptic feedback for controls and Music Haptics that play along with the song: strength for controls (taps) and Music Haptics, a Follows choice (Everything, Beat, Bass), plus 0.50 notes that Music Haptics keep going in the background/lock screen via iOS Music Haptics; 1.3 adds Tab bar taps on the Vibrations page.

- **Purpose:** Let users feel the music and controls on supported iPhones.

- **Location:** Chroma Settings > Vibrations (Controls, Music Haptics, Tab bar taps in 1.3)

- **User interaction:** Turn Controls/Music Haptics/tab bar taps on/off, set strengths, choose what Music Haptics follows.

- **Settings:** Controls switch and strength; Music Haptics switch and strength; Follows: Everything / Beat / Bass; Tab bar taps (1.3); Chime on activation (head gestures)

- **Dependencies:** Core Haptics framework; Audio output analyzer/render callback; Supported iPhone haptics hardware

- **Limitations:** Free since 0.51.0 (was Plus before); Music Haptics needs supported hardware; does not play while Spotify is not the active app (prior source docs); No runtime verification

- **Evidence:** [S8] about.whats_new.0_51_0_beta_1.free_for_everyone.message (Vibrations free); 0_50_0.music_haptics; 1_3_0_alpha_4.tab_taps.message; C13 haptics/vibrations keys — out/chroma-1.3.0.ipa | [S6] v0.51.0 release notes: Vibrations no longer need Plus — https://github.com/skopevoj/spoti.pw/releases | [S10] CHROMA-PLUS-FEATURE-AUDIT.md Section 4.6; preservation report — CHROMA-PLUS-FEATURE-AUDIT.md; outputs/chroma-pweevee-compatibility-matrix.md; outputs/chroma-1.3.0-component-preservation-report.md; outputs/chroma-1.3.0-component-inventory.json; outputs/chroma-foundation-audit.md; LOCKED-FEATURE-IMPORT-PLAN.md

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

### Lyrics and singing

#### CH-LS-01 — Word-by-word lyrics and karaoke

- **Research status:** `OBSERVED` · **Confidence:** High · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** Public releases 0.18.0-1.2.0; homepage demo; present in C12 and C13
- **Visual evidence (Phase 3):** `OFFICIAL_DEMO_OBSERVED` — CH-VR-021, CH-VR-016, CH-VR-043, CH-VR-034, CH-VR-038. Official clips may support OBSERVED; local stills are supplementary only; no runtime verification.

- **Subscription requirement:** Free

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Apple Music-style lyrics where each word lights up as it is sung, surrounding lines blur, tapping a line jumps there, lines timed line-by-line take word timing from another source when available, the sung word glows and held words rise; the player shows the lyrics under the cover/in the lyrics page, with sync to Spotify's playback.

- **Purpose:** Make lyric reading and singing follow the music at word level.

- **Location:** Redesigned player lyrics, full-screen Lyrics page, karaoke view; lock screen/Live Activity (separate entries)

- **User interaction:** Play a song with lyrics; follow the highlighted word; tap a line to seek; hold a line for Meaning, Copy and Share.

- **Settings:** Karaoke/word-by-word display; Tap line to seek; Hold line: Meaning, Copy, Share; Word timing merge from another source; Lyrics in the player

- **Dependencies:** Lyrics timing engine and external lyric sources; Private Spotify player clock hooks; TTML/word-timing parsing

- **Limitations:** Runtime unverified; Quality depends on available word-timed lyrics; Source count conflict is tracked in CH-LS-02

- **Evidence:** [S1] Homepage 'Lyrics, word by word': each word lights up, lines blur, tap a line to jump; Compare demo — https://chroma.pw/ | [S5] README 'Lyrics, word by word' — https://github.com/skopevoj/spoti.pw | [S8] about.whats_new.1_2_0_beta_3.lyrics.message; 0_50_0.lyrics_look.message; C13 SGRKaraokeView/SGRKaraokeWord classes — out/chroma-1.3.0.ipa | [S6] v0.18.0/v0.22.0/v1.2.0 release notes — https://github.com/skopevoj/spoti.pw/releases

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-LS-02 — Lyrics sources and source picker

- **Research status:** `CONFLICTING` · **Confidence:** Medium · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** Lyrics sources documented from 0.18.0-1.2.0 releases; hold-to-pick in 1.2.0; present in C12 and C13

- **Subscription requirement:** Free (per-song source switching; Imported Lyrics is separate and Plus-gated)

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Lyrics come from several external sources (Musixmatch, LRCLIB, Genius, Spicy Lyrics and others depending on version/build), asked in a user-ordered list and merged into the best answer. Hold the lyrics button to pick the song's source and shift its timing; lyrics stay on the iPhone for offline listening. The homepage says 'Five sources'; privacy lists four direct lyric sources; 1.0.0-beta.1 notes add KuGou and QQ Music, and 0.23.0-beta notes Spicy Lyrics via its Developer Platform with the user's own key.

- **Purpose:** Get the best available lyrics and word timing for each track, even where Spotify has none.

- **Location:** Lyrics page > source list; hold lyrics button (source + timing); Lyrics sources settings page

- **User interaction:** Reorder/enable sources, hold the lyrics button to pick a source for the song, shift timing, keep lyrics offline.

- **Settings:** Lyrics sources order; Per-song source picker; Timing shift; Offline lyrics; Spicy Lyrics developer key

- **Dependencies:** Musixmatch; LRCLIB; Genius; Spicy Lyrics; Apple Music TTML provider path (BiniLyrics/Unison in 0.22 source); KuGou/QQ Music (1.0 beta.1 note); Network access

- **Limitations:** Source count conflict: homepage 'Five sources'; privacy names four direct sources (Musixmatch, LRCLIB, Genius, Spicy Lyrics); 1.0.0-beta.1 notes add KuGou and QQ Music; exact 1.3 provider list not enumerated; Some sources need keys/network and can change terms at any time; Privacy: lyrics requests go from the phone to the chosen source; No runtime verification

- **Evidence:** [S1] Homepage 'Five sources' — https://chroma.pw/ | [S3] Privacy: 'Lyrics: the sources you turn on (Musixmatch, LRCLIB, Genius, Spicy Lyrics) receive the song being looked up.' — https://chroma.pw/privacy | [S8] about.whats_new.1_0_0_beta_1.lyrics.message (KuGou/QQ Music; offline listening); 1_2_0_beta_3.lyrics.message; C13 SGRSources / lyrics source keys — out/chroma-1.3.0.ipa | [S6] v0.23.0-beta release notes (Spicy Lyrics via Developer Platform key); v0.18.0-v1.2.0 release notes — https://github.com/skopevoj/spoti.pw/releases | [S9] 0.22 source docs list BiniLyrics, Unison, SGTTML, Musixmatch, NetEase, LrcLib — out/chroma-1.2.0.ipa; out/spoti.pw-1.2.0-kit.zip

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-LS-03 — Lyrics translation

- **Research status:** `DOCUMENTED` · **Confidence:** High · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** 0.50.0 in-app note; homepage; privacy page; present in C12 and C13
- **Visual evidence (Phase 3):** `LOCAL_REFERENCE_PARTIAL` — CH-VR-043, CH-VR-016, CH-VR-034. Official clips may support OBSERVED; local stills are supplementary only; no runtime verification.

- **Subscription requirement:** Free (Gemini requires the user's own API key; Musixmatch community translation)

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Translate lyrics under each line into a chosen language, from Musixmatch's community or, with the user's own Gemini key, any song on a tap; C13 also shows a Live Activity translation option; 0.51 fixed hiding Translate for a song already in the target language.

- **Purpose:** Help users understand lyrics in other languages.

- **Location:** Lyrics page > translation controls; Lyrics page target language; Live Activity alignment/translation option

- **User interaction:** Pick a translation language, tap Translate (Gemini key) or use community translations; see translations under each line.

- **Settings:** Translation language; Translate button; Gemini API key; Translation under the line (Live Activity)

- **Dependencies:** Musixmatch community translations; Google Gemini API with user key; Network access

- **Limitations:** Privacy: 'Translate with Gemini: the lyrics lines and your own API key go to Google.'; No evidence that Chroma provides a bundled translation key; The Spotium on-device translation placeholder is separate and not verified; Runtime unverified

- **Evidence:** [S1] Homepage 'Translated — Any language, under each line' — https://chroma.pw/ | [S3] Privacy 'Straight from your phone' (Gemini key) — https://chroma.pw/privacy | [S8] about.whats_new.0_50_0.lyrics_translation.message; live_activity.settings.translation.title — out/chroma-1.3.0.ipa | [S6] v0.51.0 release notes (Translate hidden for song already in target language) — https://github.com/skopevoj/spoti.pw/releases

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-LS-04 — Pronunciation, romanisation and right-to-left lyrics

- **Research status:** `DOCUMENTED` · **Confidence:** High · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** 0.20.0/1.0.0-beta.1 in-app notes; homepage; README; present in C12 and C13

- **Subscription requirement:** Free

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Show Pronunciation for lyrics in most scripts, with furigana readings over kanji, romanised Korean in Latin letters, and correct right-to-left layout for Arabic and Hebrew (including sung direction and Live Activity). The homepage lists Furigana, Romanised Korean and right-to-left as lyric features.

- **Purpose:** Make non-Latin lyrics readable and correctly laid out.

- **Location:** Lyrics page > Show Pronunciation; lyrics rendering on the page, player, lock screen and Live Activity

- **User interaction:** Toggle Show Pronunciation; choose Hangul/Hanzi handling for Japanese and Chinese; read right-to-left lyrics.

- **Settings:** Show Pronunciation; Furigana over kanji; Romanised Korean; Right-to-left layout

- **Dependencies:** Lyrics timing/pronunciation data; CoreText/UIKit text layout

- **Limitations:** Coverage depends on the pronunciation data available for the song/script; Exact setting names for every script not enumerated; Runtime unverified

- **Evidence:** [S1] Homepage: Furigana, Romanised Korean, Right to left Arabic and Hebrew — https://chroma.pw/ | [S5] README: Translations under each line, romanised or furigana lines, RTL scripts — https://github.com/skopevoj/spoti.pw | [S8] about.whats_new.1_0_0_beta_1.pronunciation.message — out/chroma-1.3.0.ipa | [S6] v0.20.0 release notes (pronunciation); v1.0.0-beta.1 in-app notes — https://github.com/skopevoj/spoti.pw/releases

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-LS-05 — Line meanings (Genius)

- **Research status:** `DOCUMENTED` · **Confidence:** High · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** 0.22.0 in-app note and 0.51.0 free-for-everyone note; homepage; present in C12 and C13

- **Subscription requirement:** Free (since 0.51.0)

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Tap a lyric line to see the Genius annotation/meaning: a bubble for the artist's own explanation and an underline for other annotated lines, opened in a sheet; hold a line offers Meaning, Copy and Share.

- **Purpose:** Explain lyric references without leaving the song.

- **Location:** Lyrics page > line meaning bubble/underline > meaning sheet; hold-line menu

- **User interaction:** Tap or hold an annotated line to read its meaning.

- **Settings:** Line meanings (Genius annotations); Meaning sheet; Hold line: Meaning, Copy, Share

- **Dependencies:** Genius annotation data/network; Lyrics line rendering

- **Limitations:** Free since 0.51.0 (previously Plus); Only lines with Genius annotations have meanings; Runtime unverified

- **Evidence:** [S1] Homepage: 'Genius — The annotation for the line you tap' — https://chroma.pw/ | [S8] about.whats_new.0_51_0_beta_1.free_for_everyone.message; 0_50_0/0_22_0 notes; C13 line meanings keys — out/chroma-1.3.0.ipa | [S6] v0.22.0 release notes (line meanings from Genius); v0.51.0 release notes — https://github.com/skopevoj/spoti.pw/releases

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-LS-06 — Lock-screen lyrics

- **Research status:** `OBSERVED` · **Confidence:** Medium · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** 0.50.0 in-app note and Lock screen settings; homepage; Plus per account list; sample clips
- **Visual evidence (Phase 3):** `OFFICIAL_DEMO_OBSERVED` — CH-VR-026, CH-VR-027. Official clips may support OBSERVED; local stills are supplementary only; no runtime verification.

- **Subscription requirement:** Chroma Plus per account 'With Plus' and offer lists (no direct plusLocked hook isolated; Medium)

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Full-screen synchronized lyrics on the lock screen as a choice beside animated artwork/cover; the line being sung can become the lock-screen artwork in a chosen style, change even with the phone locked, and show as a clip per line. Settings include replacing the artist name with lyrics, full-screen cover for tracks without a clip, and lyrics background.

- **Purpose:** Let users read and sing lyrics without unlocking the phone.

- **Location:** Lock screen; Lock screen settings > Artwork or lyrics; style picker; artwork sources page

- **User interaction:** Choose lyrics or artwork mode, select a style, toggle full-screen lyrics/cover options; the lock screen follows playback.

- **Settings:** Artwork or lyrics mode; Replace artist name with lyrics; Full-screen cover for tracks without a clip; Lyrics background; Lock screen style; Artwork sources

- **Dependencies:** MediaPlayer now-playing artwork keys; Lock-screen artwork/lyrics rendering pipeline; Lock-screen styles; Plus entitlement (account list; gate hook not isolated)

- **Limitations:** Plus listed in account/offer lists but no direct lock-screen-lyrics gate or needs-Plus copy was isolated (Medium); Animated lock-screen artwork needs iOS 26 (prior audit); static/full-screen lyrics behavior on older iOS unclear; Lock-screen styles are Plus; No runtime verification

- **Evidence:** [S1] Homepage 'The lyrics on the lock screen' and Live Activity line in Dynamic Island — https://chroma.pw/ | [S8] about.whats_new.0_50_0.lock_screen; about.whats_new.1_3_0_beta_2.word_timing (lock screen context); C13 lock_screen_lyrics.settings.enabled.title; account.features.lock_screen_lyrics.label — out/chroma-1.3.0.ipa | [S10] CHROMA-PLUS-FEATURE-AUDIT.md rows 17, 19, 37; Section 6 item 5 — CHROMA-PLUS-FEATURE-AUDIT.md; outputs/chroma-pweevee-compatibility-matrix.md; outputs/chroma-1.3.0-component-preservation-report.md; outputs/chroma-1.3.0-component-inventory.json; outputs/chroma-foundation-audit.md; LOCKED-FEATURE-IMPORT-PLAN.md

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-LS-07 — Landscape lyrics and player (Turn sideways)

- **Research status:** `OBSERVED` · **Confidence:** High · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** 0.50.0 in-app note; 1.2.0 release notes label landscape player Plus; homepage demo; C13 class
- **Visual evidence (Phase 3):** `OFFICIAL_DEMO_OBSERVED` — CH-VR-021. Official clips may support OBSERVED; local stills are supplementary only; no runtime verification.

- **Subscription requirement:** Chroma Plus

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Turn the phone sideways while lyrics are up for a dedicated landscape screen: big lines across the width with controls that hide until touched (or cover beside lyrics / cinema view), with options for what turns under 'Turn sideways'.

- **Purpose:** Give lyrics a wide, distraction-free layout when the phone is rotated.

- **Location:** Rotate the phone in the player/lyrics; Player settings > Turn sideways

- **User interaction:** Rotate the device; tap to reveal controls; choose Turn sideways options.

- **Settings:** Turn sideways options (Never / lyrics / cover beside lyrics / cinema view); Auto-hiding controls; Landscape player layout

- **Dependencies:** iOS interface orientations; Landscape player controller; Plus entitlement

- **Limitations:** Plus: 'Turn sideways is Never or no Plus' (C12/C13 copy); Compiled classes carry same name SGRLandscapeLyricsController as Spotium's independent landscape feature (conflict for Spotium merge); Runtime unverified

- **Evidence:** [S1] Homepage 'Turn it sideways': big lines across the width, controls only when you touch — https://chroma.pw/ | [S8] about.whats_new.0_50_0.landscape_lyrics.message; 1_2_0_beta_4.landscape.message ('With Plus...') — out/chroma-1.3.0.ipa | [S6] v1.2.0 release notes: landscape player (Plus) — https://github.com/skopevoj/spoti.pw/releases | [S10] CHROMA-PLUS-FEATURE-AUDIT.md row 15; compatibility matrix conflict register — CHROMA-PLUS-FEATURE-AUDIT.md; outputs/chroma-pweevee-compatibility-matrix.md; outputs/chroma-1.3.0-component-preservation-report.md; outputs/chroma-1.3.0-component-inventory.json; outputs/chroma-foundation-audit.md; LOCKED-FEATURE-IMPORT-PLAN.md

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-LS-08 — Imported lyrics

- **Research status:** `DOCUMENTED` · **Confidence:** Medium · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** 1.1.0-beta.4 in-app note; C12/C13 import rows; Plus-locked row

- **Subscription requirement:** Chroma Plus (Medium: lock-marked row; exact gated action unresolved)

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Import your own lyrics for any song (Import / Paste Lyrics / Remove Imported Lyrics), and a local file shows lyrics saved in it; the lyrics sources sheet contains import rows, with a lock-marked row showing a Plus label.

- **Purpose:** Let users supply lyrics where sources fail or for local/custom tracks.

- **Location:** Lyrics sources sheet > import rows; own-lyrics picker; local-file lyrics

- **User interaction:** Import a lyrics file, paste lyrics, remove imported lyrics; local files show embedded lyrics.

- **Settings:** Import; Paste Lyrics; Remove Imported Lyrics; Local-file saved lyrics

- **Dependencies:** Files/document picker; Local lyrics storage; Plus entitlement

- **Limitations:** Compiled copy has both a lock-marked import row using Plus and unlocked Import/Paste/Remove strings; precise action blocked by Plus needs confirmation (Medium); No public documentation of file format(s); Runtime unverified

- **Evidence:** [S8] about.whats_new.1_1_0_beta_4.lyrics.message; C13 redesign.player.lyrics_sources.import.* keys; importRows/alignRows xrefs to Plus/lock.fill — out/chroma-1.3.0.ipa | [S10] CHROMA-PLUS-FEATURE-AUDIT.md row 28; Section 6 item 8 — CHROMA-PLUS-FEATURE-AUDIT.md; outputs/chroma-pweevee-compatibility-matrix.md; outputs/chroma-1.3.0-component-preservation-report.md; outputs/chroma-1.3.0-component-inventory.json; outputs/chroma-foundation-audit.md; LOCKED-FEATURE-IMPORT-PLAN.md

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-LS-09 — Automatic lyric timing and Sync and Share

- **Research status:** `DOCUMENTED` · **Confidence:** Medium · **Applies to:** 1.3.0-beta.4 · **Introduced:** 1.3.0 beta.2 in-app note; C13 timing classes/endpoints; privacy notice

- **Subscription requirement:** Chroma Plus

- **Spotify compatibility:** Spotify 9.2.8 (C13, 1.3.0-beta.4); no 1.2.0 equivalent found

- **Description:** With Plus, the iPhone can time a song's lyrics word by word while it plays and share the timing so others get it too. Settings/copy: Time Lyrics Automatically, Listen From Each Song's Start, Word Timing Model, and Sync and Share in the lyrics sources sheet; a timing model downloads separately. Privacy says the app sends the song ID, timed lyrics and account to chroma.pw; the timing is then given to others without the user's name and no audio is sent.

- **Purpose:** Create missing word-level timing automatically and share it.

- **Location:** Lyrics page > Time Lyrics Automatically; lyrics sources sheet > Sync and Share; model download prompt

- **User interaction:** Turn on automatic timing, download the timing model, listen from a song's start, tap Sync and Share to share computed timing.

- **Settings:** Time Lyrics Automatically; Listen From Each Song's Start; Word Timing Model / Download the timing model; Sync and Share; Alignment row (locked with Plus)

- **Dependencies:** On-device timing/alignment model download; chroma.pw /api/app/lyrics-timing/*; Plus entitlement; Lyrics source data

- **Limitations:** Plus-gated (1.3 What's New and locked row); Timing model must be downloaded; accuracy not documented; Privacy confirms timing data is shared through chroma.pw; no audio sent; No runtime verification

- **Evidence:** [S8] about.whats_new.1_3_0_beta_2.word_timing.message; C13 SGRLyricsTimingPiece/SGRTimingLook/SGWaveSync/SGSongSync/SGAlignModelLoader classes; /api/app/lyrics-timing endpoints — out/chroma-1.3.0.ipa | [S3] Privacy 'Lyrics timing' section — https://chroma.pw/privacy | [S10] CHROMA-PLUS-FEATURE-AUDIT.md row 31 — CHROMA-PLUS-FEATURE-AUDIT.md; outputs/chroma-pweevee-compatibility-matrix.md; outputs/chroma-1.3.0-component-preservation-report.md; outputs/chroma-1.3.0-component-inventory.json; outputs/chroma-foundation-audit.md; LOCKED-FEATURE-IMPORT-PLAN.md

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-LS-10 — Rhyme highlighting

- **Research status:** `DOCUMENTED` · **Confidence:** Medium · **Applies to:** 1.3.0-beta.4 · **Introduced:** 1.3.0 beta.2 in-app note; C13 rhyme classes/endpoint

- **Subscription requirement:** Chroma Plus

- **Spotify compatibility:** Spotify 9.2.8 (C13, 1.3.0-beta.4); no 1.2.0 equivalent found

- **Description:** Words that rhyme in English songs can get a soft colour, one for each rhyme; turn it on with Highlight rhymes on the Lyrics page. Copy: 'It comes with Plus.' Prior audit found rhyme classes/endpoint /api/app/rhymes/dictionary.

- **Purpose:** Help users see rhyme groups while reading or singing lyrics.

- **Location:** Lyrics page > Highlight rhymes; karaoke word rendering

- **User interaction:** Turn on Highlight rhymes; rhyming words within a lyric are tinted with matching soft colours.

- **Settings:** Highlight rhymes

- **Dependencies:** Rhyme dictionary service (/api/app/rhymes/dictionary); Karaoke word view; Plus entitlement

- **Limitations:** English songs only (1.3 What's New); Plus-gated; No bundled dictionary found; server-backed; No runtime verification

- **Evidence:** [S8] about.whats_new.1_3_0_beta_2.rhymes.message; C13 SGRKaraokeWord tintRhyme/SGRKaraokeView rhymesArrived classes; /api/app/rhymes/dictionary — out/chroma-1.3.0.ipa | [S10] CHROMA-PLUS-FEATURE-AUDIT.md row 32 — CHROMA-PLUS-FEATURE-AUDIT.md; outputs/chroma-pweevee-compatibility-matrix.md; outputs/chroma-1.3.0-component-preservation-report.md; outputs/chroma-1.3.0-component-inventory.json; outputs/chroma-foundation-audit.md; LOCKED-FEATURE-IMPORT-PLAN.md

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

### Discovery and additional features

#### CH-DA-01 — Music Recognition (Shazam)

- **Research status:** `DOCUMENTED` · **Confidence:** Medium · **Applies to:** 1.3.0-beta.4 · **Introduced:** 1.3.0 alpha.1 in-app note; C13 recognition classes/settings; ShazamKit linkage

- **Subscription requirement:** Chroma Plus

- **Spotify compatibility:** Spotify 9.2.8 (C13, 1.3.0-beta.4); no 1.2.0 equivalent found

- **Description:** Find the song playing nearby with the waveform button on Search or a tab of its own. Its lyrics follow the music, and every try is kept in Previous Finds. C13 settings strings list Listen Now, Previous Finds, Play from Here Automatically, Synced Lyrics After a Match, Sync Lyrics Automatically, Haptic on Match, Save Recordings on This iPhone, Delete Recordings After and Delete All Recordings; prior audit links ShazamKit and Shazam endpoints (amp.shazam.com). Copy starts 'With Plus, find the song playing nearby...'.

- **Purpose:** Identify music playing around the user and continue into Spotify/lyrics.

- **Location:** Search > waveform button; Music Recognition tab/screen; Previous Finds; Settings > Music Recognition

- **User interaction:** Tap the waveform, allow microphone access, listen, get a match or no-match, open Previous Finds, adjust auto-play/lyrics/recording options.

- **Settings:** Listen Now; Previous Finds; Play from Here Automatically; Synced Lyrics After a Match; Sync Lyrics Automatically; Haptic on Match; Save Recordings on This iPhone; Delete Recordings After; Clear Previous Finds; Delete All Recordings

- **Dependencies:** ShazamKit framework; Microphone permission; Shazam service (amp.shazam.com strings); Recommendation matching via Shazam; Plus entitlement

- **Limitations:** Individual Plus gate hook for recognition was not isolated (Medium); Microphone access can be denied; no-match and offline states exist (C13 strings); Recordings are saved locally only if enabled; No runtime verification

- **Evidence:** [S8] about.whats_new.1_3_0_alpha_1.music_recognition.message; C13 song_recognition.* keys; SGSongRecognitionController/SGRecognizeSongIntent classes — out/chroma-1.3.0.ipa | [S10] CHROMA-PLUS-FEATURE-AUDIT.md row 33; Section 2.1 (ShazamKit linkage and amp.shazam.com) — CHROMA-PLUS-FEATURE-AUDIT.md; outputs/chroma-pweevee-compatibility-matrix.md; outputs/chroma-1.3.0-component-preservation-report.md; outputs/chroma-1.3.0-component-inventory.json; outputs/chroma-foundation-audit.md; LOCKED-FEATURE-IMPORT-PLAN.md

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-DA-02 — Ambient sounds

- **Research status:** `DOCUMENTED` · **Confidence:** Medium · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** 1.0.0-beta.5 in-app note; C13 Ambient classes, keys and chroma.pw endpoints; Plus-gated

- **Subscription requirement:** Chroma Plus

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Ambient mixes rain, fire, the sea and more into what you hear, beside your music or instead of it, from the player, a Home card or its own page. C13 strings show scenes (Cabin, Cafe, Library, Rainy night, Seaside) and sounds (Distant bells, Creek, Flight, Meadow, Quiet voices, Page turns, City rain, Rain on glass, Light rain, Sea wind) plus timer and settings (Download all, Lower during loud music, Sleep timer fade, Home card, Switch in the player, Pause for podcasts).

- **Purpose:** Add background ambience to listening or replace music with calm soundscapes.

- **Location:** Chroma Settings > Ambient sounds page; Ambient Home card; player switch; ambient mini player

- **User interaction:** Open Ambient sounds, start a scene/sound or mix, run beside/instead of music, set timer, download the library.

- **Settings:** Scene/sound library; My mix; Timer; Download all; Lower during loud music; Sleep timer fade; Home card; Switch in the player; Pause for podcasts

- **Dependencies:** chroma.pw /api/app/ambient/catalog and /api/app/ambient/file/; Plus entitlement; Audio mixing pipeline; Account/sign-in for library fetch

- **Limitations:** Plus: 'Plus required', 'Part of Chroma Plus'; library fetch checks plusLocked; Requires network to fetch catalog/files; offline states exist; No runtime verification

- **Evidence:** [S8] about.whats_new.1_0_0_beta_5.ambient.message; C13 ambient.* keys and SGAmbient* classes; plus copy 'Plus required' — out/chroma-1.3.0.ipa | [S10] CHROMA-PLUS-FEATURE-AUDIT.md row 10; Section 4.2 — CHROMA-PLUS-FEATURE-AUDIT.md; outputs/chroma-pweevee-compatibility-matrix.md; outputs/chroma-1.3.0-component-preservation-report.md; outputs/chroma-1.3.0-component-inventory.json; outputs/chroma-foundation-audit.md; LOCKED-FEATURE-IMPORT-PLAN.md

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-DA-03 — Recaps

- **Research status:** `DOCUMENTED` · **Confidence:** Medium · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** 1.1.0-beta.1 in-app note; C12/C13 Recap/Stats classes and keys; Plus for weekly/monthly

- **Subscription requirement:** Chroma Plus for weekly and monthly recaps; yearly recap free (per copy)

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Weekly, monthly and yearly recaps play the user's listening as a shareable story; a new one waits at the top of Chroma Settings and past ones stay in Listening stats. C13 strings show recap archive, Weekly/Monthly/Yearly Recap, poster cards ('Chroma Recap'), calendar/streak/time-of-day cards, announcements and 'Play as recap'.

- **Purpose:** Turn listening history into a periodic, shareable story.

- **Location:** Chroma Settings top/Recaps; Listening stats > recaps archive; recap story screens

- **User interaction:** Open a ready recap, page through story cards, share; browse past recaps in the archive; enable recap announcements/autoplay.

- **Settings:** Weekly Recap; Monthly Recap; Yearly Recap; All recaps archive; Announce recaps; Play as recap; Share story/poster

- **Dependencies:** Local listening history (SQLite per prior audit); Share sheet; Plus for weekly/monthly; yearly free per copy

- **Limitations:** Copy: 'Weekly and monthly recaps come with Plus. The yearly one is free.'; Yearly-free exception is based on copy, not a traced conditional branch (prior audit); No runtime verification

- **Evidence:** [S8] about.whats_new.1_1_0_beta_1.recaps.message; C13 recap.* keys; SGRecapStoryController/SGStatsPageController — out/chroma-1.3.0.ipa | [S10] CHROMA-PLUS-FEATURE-AUDIT.md row 14; Section 6 item 14 — CHROMA-PLUS-FEATURE-AUDIT.md; outputs/chroma-pweevee-compatibility-matrix.md; outputs/chroma-1.3.0-component-preservation-report.md; outputs/chroma-1.3.0-component-inventory.json; outputs/chroma-foundation-audit.md; LOCKED-FEATURE-IMPORT-PLAN.md

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-DA-04 — Listening stats

- **Research status:** `OBSERVED` · **Confidence:** High · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** 0.50.0 in-app note (local counts, Spotify export import); 1.0.0-beta.3 and 1.1.0-beta.1 stats notes
- **Visual evidence (Phase 3):** `OFFICIAL_DEMO_OBSERVED` — CH-VR-040. Official clips may support OBSERVED; local stills are supplementary only; no runtime verification.

- **Subscription requirement:** Free

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Listening stats counted on the iPhone: top artists, songs and albums open a chart for the period showing how each moved; stats take the colour of the top artist's cover, step through weeks/months/years with a scrub bar, show streaks and hours listened, compare periods, and can import Spotify's own export ('Import Spotify data').

- **Purpose:** Give users private, on-device listening statistics.

- **Location:** Listening stats / Stats pages; Import Spotify data sheet; Chroma Settings top

- **User interaction:** View charts for a period, scrub weeks/months/years, import Spotify data, compare periods.

- **Settings:** Top artists/songs/albums charts; Period scrub (weeks/months/years); Streaks and hours; Comparison vs previous periods; Import Spotify data; Recap archive links

- **Dependencies:** Local listening history (SQLite in C12/C13); Spotify data export import (file/folder picker)

- **Limitations:** Local/on-device only per prior analysis (no server backend); Spotify export format handling not specified publicly; User issue context notes larger imports can fail in-app (C13 copy says unzip in Files for large archives); No runtime verification

- **Evidence:** [S8] about.whats_new.0_50_0.listening_stats; 1_0_0_beta_3.listening_stats; 1_1_0_beta_1.listening_stats; C13 stats.* keys and stats.import.sheet.title — out/chroma-1.3.0.ipa | [S10] CHROMA-PLUS-FEATURE-AUDIT.md row 14; compatibility matrix row 14 — CHROMA-PLUS-FEATURE-AUDIT.md; outputs/chroma-pweevee-compatibility-matrix.md; outputs/chroma-1.3.0-component-preservation-report.md; outputs/chroma-1.3.0-component-inventory.json; outputs/chroma-foundation-audit.md; LOCKED-FEATURE-IMPORT-PLAN.md

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-DA-05 — Playlist games

- **Research status:** `DOCUMENTED` · **Confidence:** Medium · **Applies to:** 1.3.0-beta.4 · **Introduced:** 1.3.0 alpha.1 in-app note; C13 SGGame* classes and playlist_games.* strings

- **Subscription requirement:** Free; 'With Music' mode requires Sing and therefore Chroma Plus

- **Spotify compatibility:** Spotify 9.2.8 (C13, 1.3.0-beta.4); no 1.2.0 equivalent found

- **Description:** Six games played on a playlist: Guess the Cover, Finish the Lyric, Pairs, Cover Puzzle, Guess the Song and Order by Year. C13 strings show best scores, board sizes, streaks, timers, score/points, per-game results and a 'With Music' mode for Finish the Lyric; the playlist ⋯ menu has a Games entry. The 1.3 playlist games note title is present in C13, but its message text was not recoverable from the extracted strings.

- **Purpose:** Add replayable listening games built from a playlist's songs and covers.

- **Location:** Playlist ⋯ menu > Games; each game's board/results screen

- **User interaction:** Pick a playlist, open Games, choose one of six games; Finish the Lyric can use music via Sing (Plus).

- **Settings:** Games menu; Guess the Cover; Finish the Lyric (with music mode); Pairs; Cover Puzzle (board size); Guess the Song; Order by Year; Best on This Playlist

- **Dependencies:** Playlist track/cover metadata; Lyrics/line data for Finish the Lyric; Sing + Plus for With Music mode; Audio snippet playback for Guess the Song

- **Limitations:** Exact game rules and entry conditions are only partly documented (titles/strings); some gameplay is inferred from labels; Finish the Lyric 'With Music' needs Sing/Plus and a model; The 1.3 alpha.1 games message was missing/misaligned in extracted strings; No runtime verification

- **Evidence:** [S8] C13 playlist_games.* keys (six game titles) and redesign.playlist.menu.games.title; SGGame* classes; about.whats_new.1_3_0_alpha_1.games.title — out/chroma-1.3.0.ipa | [S10] CHROMA-PLUS-FEATURE-AUDIT.md and compatibility matrix ('SGGame* (six games) and SGCoverGame; free, With Music requires Sing/Plus') — CHROMA-PLUS-FEATURE-AUDIT.md; outputs/chroma-pweevee-compatibility-matrix.md; outputs/chroma-1.3.0-component-preservation-report.md; outputs/chroma-1.3.0-component-inventory.json; outputs/chroma-foundation-audit.md; LOCKED-FEATURE-IMPORT-PLAN.md

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-DA-06 — Podcasts and audiobooks

- **Research status:** `DOCUMENTED` · **Confidence:** High · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** 1.2.0 release notes and 1.2.0-beta.4 / 1.0.0-beta.5 in-app notes; present in C13

- **Subscription requirement:** Free

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Podcasts join the redesign: a show page with cover and newest episode on Play, and an episode player with skip 15, speed, sleep timer, chapters, transcript and queue. A switch can take podcasts and audiobooks off Home and Search; ambient sounds can pause for podcasts.

- **Purpose:** Bring Spotify's spoken-word content into the redesigned look.

- **Location:** Show pages, episode pages and episode player; Home & Library / Search settings switches

- **User interaction:** Open a show/episode, play with skip 15/speed/chapters/transcript/queue; hide podcasts/audiobooks from Home/Search.

- **Settings:** Redesigned podcast pages; Episode player (skip 15, speed, sleep timer, chapters, transcript, queue); Hide podcasts and audiobooks from Home/Search; Pause ambient for podcasts

- **Dependencies:** Spotify podcast/episode data and playback; Private show/episode page hooks

- **Limitations:** Redesign-only look; availability depends on Spotify's podcast catalog/region; Transcript availability depends on Spotify; No runtime verification

- **Evidence:** [S5] README: podcasts in the redesign, with show and episode pages and an episode player — https://github.com/skopevoj/spoti.pw | [S6] v1.2.0 release notes: Podcasts in the redesign — https://github.com/skopevoj/spoti.pw/releases | [S8] about.whats_new.1_2_0_beta_4.podcasts.message; 1_0_0_beta_5.home_and_search.message; C13 redesign.podcast.settings.pages.title — out/chroma-1.3.0.ipa

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-DA-07 — AI content marker

- **Research status:** `INFERRED` · **Confidence:** Medium · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** 1.1.0-beta.2 in-app note; C13 ai_content settings string

- **Subscription requirement:** Free

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** A new AI content page can mark AI artists with a badge in Search and on their pages. Only a one-line release note and a C13 settings string (ai_content.settings.title) were found.

- **Purpose:** Label artists identified as AI-generated so listeners can recognize them.

- **Location:** AI content settings page; badges in Search and artist pages

- **User interaction:** Open the AI content page/settings and enable marking; badges appear in Search and on artist pages.

- **Settings:** AI content page; Mark AI artists with a badge

- **Dependencies:** AI artist metadata source (not documented)

- **Limitations:** Behavior, data source, coverage and whether the page is a settings toggle or informational page are inferred from sparse copy; No public documentation found; No runtime verification

- **Evidence:** [S8] about.whats_new.1_1_0_beta_2.ai_content.message; C13 ai_content.settings.title — out/chroma-1.3.0.ipa

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

### Extensions and integrations

#### CH-EI-01 — Open in Chroma Safari web extension

- **Research status:** `DOCUMENTED` · **Confidence:** High · **Applies to:** 1.3.0-beta.4 · **Introduced:** 1.3.0 beta.1 in-app note; SpotifyGlassLinks.appex present in C13 only

- **Subscription requirement:** Free

- **Spotify compatibility:** Spotify 9.2.8 (C13, 1.3.0-beta.4); no 1.2.0 equivalent found

- **Description:** A Safari web extension, 'Open in Chroma', lets Spotify links opened in Safari open in the Chroma-patched app instead of the web player. C13's appex (com.spotify.client.links, principal class SGLinksHandler, minimum iOS 16.0) has a WebExtension manifest v3 that injects content.js at document_start on open.spotify.com, spotify.app.link and spotify-alternate.app.link.

- **Purpose:** Send Spotify web links to the installed app.

- **Location:** iOS Settings > Safari > Extensions > Open in Chroma; triggered from Safari on supported Spotify links

- **User interaction:** Enable the extension in Safari, then open a Spotify web link; the extension routes it to the app.

- **Settings:** Safari extension enablement

- **Dependencies:** Safari web extension (NSExtensionPointIdentifier com.apple.Safari.web-extension); Bundle ID com.spotify.client.links; Content script and icons; JavaScript/WebKit host

- **Limitations:** Not present in the 1.2.0 kit (new in 1.3); User must enable the extension in Safari; The Spotium source tree has an independently built Links appex with the same bundle ID/principal class (merge conflict for Spotium v4); No runtime verification

- **Evidence:** [S8] about.whats_new.1_3_0_beta_1.safari.message; C13 IPA SpotifyGlassLinks.appex Info.plist and manifest.json; content.js (1,886 bytes) — out/chroma-1.3.0.ipa | [S10] preservation report Section 2/2.1; compatibility matrix conflict register (SGLinksHandler/com.spotify.client.links) — CHROMA-PLUS-FEATURE-AUDIT.md; outputs/chroma-pweevee-compatibility-matrix.md; outputs/chroma-1.3.0-component-preservation-report.md; outputs/chroma-1.3.0-component-inventory.json; outputs/chroma-foundation-audit.md; LOCKED-FEATURE-IMPORT-PLAN.md

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-EI-02 — Live Activity

- **Research status:** `DOCUMENTED` · **Confidence:** High · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** 0.50.0 release notes/in-app notes; Live Activity appex present in C12 and C13; iOS 17+
- **Visual evidence (Phase 3):** `LOCAL_REFERENCE_PARTIAL` — CH-VR-025, CH-VR-026, CH-VR-027. Official clips may support OBSERVED; local stills are supplementary only; no runtime verification.

- **Subscription requirement:** Free (lock-screen lyrics within it may be Plus per account list)

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** A Live Activity on the lock screen and in the Dynamic Island with one of three views: the line being sung with the next under it (Lyrics), tracks up next (Queue), or a control menu (Controls) that includes the mod's own sleep timer. C13's appex com.spotify.client.liveactivity has 10 action metadata entries; 0.50 notes say it carries cover colours and a progress bar, translates lyrics and reaches Apple Watch, CarPlay and StandBy.

- **Purpose:** Show now-playing lyrics, queue and controls on the lock screen and Dynamic Island.

- **Location:** Chroma Settings > Live Activity (switch and Lyrics / Queue / Control menu views); lock screen and Dynamic Island

- **User interaction:** Enable the Live Activity and pick a view; use its buttons / queue / timer without opening the app.

- **Settings:** Live Activity switch; View: Lyrics / Queue / Control menu; Sleep timer controls; Colours/Alignment/Translation settings (C13 strings)

- **Dependencies:** ActivityKit, WidgetKit, SwiftUI, AppIntents (otool -L on appex); iOS 17+ (appex MinimumOSVersion 17.0); SpotifyGlassLiveActivity.appex bundle ID com.spotify.client.liveactivity

- **Limitations:** iOS 17+ only (prior audit row 45); Does not work inside LiveContainer (C13 string); Same extension bundle ID/executable as Spotium's independent Live Activity (merge conflict); User reports of lock-screen/installation issues exist (e.g. GitHub issue #208 on lock-screen lyrics) but are unverified; No runtime verification

- **Evidence:** [S5] README: Live Activity with the controls, the queue or a sleep timer — https://github.com/skopevoj/spoti.pw | [S8] about.whats_new.0_50_0.live_activity.message; C13 live_activity.* keys; appex Info.plist (min iOS 17.0) — out/chroma-1.3.0.ipa | [S10] CHROMA-PLUS-FEATURE-AUDIT.md row 45; preservation report Section 2.1 (Live Activity executable/metadata sizes and hashes) — CHROMA-PLUS-FEATURE-AUDIT.md; outputs/chroma-pweevee-compatibility-matrix.md; outputs/chroma-1.3.0-component-preservation-report.md; outputs/chroma-1.3.0-component-inventory.json; outputs/chroma-foundation-audit.md; LOCKED-FEATURE-IMPORT-PLAN.md

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-EI-03 — Siri, Shortcuts, Action Button and Control Center

- **Research status:** `DOCUMENTED` · **Confidence:** Medium · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** 1.0.0-beta.1 in-app note; host App Intents metadata in C12/C13; Plus-gated

- **Subscription requirement:** Chroma Plus

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Siri, Shortcuts, the Action button and (on iOS 18) Control Center actions can like, play/pause, skip, start Sing, set the sleep timer and (1.3) recognize a song; 1.0.0-beta.1 notes say 'with Control Center controls on iOS 18'. Prior audit found nine host SG actions in C13 metadata, including SGLikeSongIntent, SGPlayPauseIntent, SGNextTrackIntent, SGPreviousTrackIntent, SGLiveActivityActionIntent, SGPlayQueuedTrackIntent, SGRecognizeSongIntent, SGSingIntent, SGSleepTimerIntent.

- **Purpose:** Let users control or query Chroma/Spotify from system surfaces without opening the app.

- **Location:** Shortcuts app, Siri, Action Button, Control Center; Chroma Settings > Shortcuts bridge status (per audit)

- **User interaction:** Add a Shortcut or assign an Action Button/Control; run actions for like/play/skip/Sing/sleep timer/recognition.

- **Settings:** App Intents / Shortcuts actions; Action Button; Control Center controls (iOS 18); Siri phrases

- **Dependencies:** AppIntents framework; App Intents metadata merged into the host app; Plus entitlement

- **Limitations:** Plus copy: 'This needs Chroma Plus.'; 'the sleep timer needs Plus'; Exact per-action Plus coverage and Control Center details not fully enumerated; C13 host metadata differs from the 1.2.0 kit (9 actions in kit, more/different in C13); No runtime verification

- **Evidence:** [S8] about.whats_new.1_0_0_beta_1.siri_and_shortcuts.message; C13 SG*Intent names per prior audit — out/chroma-1.3.0.ipa | [S10] CHROMA-PLUS-FEATURE-AUDIT.md rows 12, 48; preservation report Section 2.1 — CHROMA-PLUS-FEATURE-AUDIT.md; outputs/chroma-pweevee-compatibility-matrix.md; outputs/chroma-1.3.0-component-preservation-report.md; outputs/chroma-1.3.0-component-inventory.json; outputs/chroma-foundation-audit.md; LOCKED-FEATURE-IMPORT-PLAN.md

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-EI-04 — Web Player (Chroma Live)

- **Research status:** `OBSERVED` · **Confidence:** Medium · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** 1.0.0-beta.1/1.0.0-beta.3 in-app notes; homepage; chroma.pw/live; Plus-gated

- **Subscription requirement:** Chroma Plus

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Open a browser-based live view of what the phone is playing: cover, word-by-word lyrics and animated artwork, with link/code sharing, a QR code and settings for who can open/control, page layout, lyrics size, Up Next and a Visualizer background. The phone opens a live session, streams state and pushes library/playback updates; the homepage says the sound stays on the phone and control from the browser works only if allowed. Copy: Web Player status 'Needs Plus'.

- **Purpose:** Show and optionally control the phone's Spotify playback on a laptop or TV browser.

- **Location:** chroma.pw/live via a shared link; Chroma Settings > Web Player page

- **User interaction:** Open a live session on the phone, share the link/QR code, view lyrics/artwork in a browser, allow control if desired.

- **Settings:** Web Player link/code/QR sharing; Who can open; Who can control; Page layout; Lyrics text size; Up Next; Visualizer background; New link

- **Dependencies:** chroma.pw /api/app/live/{open,stream,push,library,close} and /live page; Crypto/streaming classes (SGWebPlayerCrypto, SGWebPlayerWatch, etc.); Plus entitlement; Account/session backend

- **Limitations:** Plus: 'Needs Plus'; Not audio streaming: homepage says the sound stays on the phone; chroma.pw/live without a full link only shows 'This link is incomplete'; Spotium's LAN Web Player (port 8787) is a different feature with a similar SGWebPlayer* prefix; No runtime verification

- **Evidence:** [S1] Homepage 'On any screen': laptop/TV shows what your phone is playing, sound stays on the phone, control only if you allow it — https://chroma.pw/ | [S8] about.whats_new.1_0_0_beta_1.web_player.message; 1_0_0_beta_3.web_player.message; web_player.settings.* keys; C13 SGWebPlayer* classes — out/chroma-1.3.0.ipa | [S15] chroma.pw/live landing text — https://chroma.pw/live | [S10] CHROMA-PLUS-FEATURE-AUDIT.md row 11; compatibility matrix conflict register — CHROMA-PLUS-FEATURE-AUDIT.md; outputs/chroma-pweevee-compatibility-matrix.md; outputs/chroma-1.3.0-component-preservation-report.md; outputs/chroma-1.3.0-component-inventory.json; outputs/chroma-foundation-audit.md; LOCKED-FEATURE-IMPORT-PLAN.md

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-EI-05 — Problem reports and crash reports

- **Research status:** `DOCUMENTED` · **Confidence:** High · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** 1.0.0-beta.1/1.2.0 in-app notes; privacy page (11 Dec 2026); C13 bug report keys

- **Subscription requirement:** Free (crash reports/usage controls); problem reports need a chroma.pw account

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Crash reports: when Spotify crashes with Chroma, iOS's report is sent at next launch (unless Send crash reports is off); a crash prompt can ask what the user was doing. Problem reports: with Shake to report enabled or after a screenshot/screen recording, Chroma can send a report with text, device/health details, screen layout (text replaced by length), settings values, optional screenshot and a screen recording (trimmed before sending); Your reports shows status/replies and lets users add details. Privacy page lists five recordings/day max, 90-day retention for screenshots/layouts/recordings, and account requirement for problem reports.

- **Purpose:** Give users an easy, privacy-described path to report crashes and problems.

- **Location:** Shake the phone to report; prompt after screenshot/recording; Chroma Settings > Report a problem / Your reports / crash prompt

- **User interaction:** Shake or accept the report prompt, review and choose attachments, write details, send signed in; view status/replies.

- **Settings:** Shake to report a problem; Ask what happened after a crash; Crash reports on/off; Screenshot; Screen layout; Settings; Screen recording + Trim recording; Your reports / Add details

- **Dependencies:** ReplayKit (screen recording); MetricKit (crash/diagnostics per otool -L); chroma.pw report endpoints; Account sign-in for problem reports; Screenshots/recording/layout generation

- **Limitations:** Problem reports require sign-in; upload limit five recordings/day per C13 copy; Screenshot/recording can contain anything on screen; privacy page warns users; Data retention and processors described in privacy page; No runtime verification

- **Evidence:** [S3] Privacy 'Crash reports', 'Problem reports', 'The daily check' — https://chroma.pw/privacy | [S8] about.whats_new.1_0_0_beta_1.problem_reports.message; 1_0_0_beta_2.your_reports.message; 1_2_0_beta_2.trim_recording.message; 1_2_0_beta_4.report; C13 about.bug_report.* keys — out/chroma-1.3.0.ipa | [S6] v1.2.0 release notes: problem report offered after a screenshot or screen recording — https://github.com/skopevoj/spoti.pw/releases

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-EI-06 — In-app updates and What's New

- **Research status:** `DOCUMENTED` · **Confidence:** Medium · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** 1.0.0-beta.4 in-app note; homepage patcher/update context; privacy daily check; C13 What's New/updater keys

- **Subscription requirement:** Free

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Chroma checks chroma.pw once a day (at most every six hours) for a new release, shows a What's New sheet after an update and a What's New/Updates row in settings, and the privacy page says the update check falls back to GitHub when chroma.pw does not answer. The 1.0.0-beta.4 note says that on iOS 18 and later the Version row under the account can build the new version from the user's Spotify, sign it with the user's certificate and install it on the iPhone.

- **Purpose:** Keep the app updated and tell users what changed.

- **Location:** Chroma Settings > What's New/Updates; first launch after an update; account Version row

- **User interaction:** Open What's New, run Check now; on iOS 18+ optionally update on-device (per release note).

- **Settings:** What's New sheet/row; Update check; Check now; Tell me when one is out (public 0.23 notes context); On-device update/Version row (iOS 18+)

- **Dependencies:** chroma.pw update endpoint + GitHub fallback; Install/signing pipeline for on-device update; User's signing certificate

- **Limitations:** On-device update claim is only one release note; implementation not verified; Public GitHub releases/patcher still show 1.2.0 (accessed 21 Dec 2026) while the local C13 IPA is a 1.3.0 beta.4 build; update channel behavior for 1.3 is unclear; Daily check sends non-identifying usage data unless Share anonymous usage is off (privacy page); No runtime verification

- **Evidence:** [S3] Privacy 'The daily check' (update check, GitHub fallback, install ID, Share anonymous usage) — https://chroma.pw/privacy | [S8] about.whats_new.1_0_0_beta_4.updates.message; C13 about.whats_new/updater keys — out/chroma-1.3.0.ipa | [S4] Patcher still lists Chroma 1.2.0 for Spotify 9.2.4 — https://chroma.pw/patch | [S6] Public releases list latest v1.2.0 — https://github.com/skopevoj/spoti.pw/releases

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-EI-07 — Settings backup, export, import and reset

- **Research status:** `DOCUMENTED` · **Confidence:** Medium · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** 1.0.0-beta.1 in-app note (settings backup); 1.1.0-beta.4 account page; 1.2.0 backup includes presets; Plus for cloud backup

- **Subscription requirement:** Free for local export/import/reset; Chroma Plus for cloud backup/restore

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Back up Chroma settings to the signed-in chroma.pw account and restore them on a new install (Plus; privacy page says switches/choices, device name and Chroma version, no sign-in/keys/tokens); 1.2.0 notes say the backup brings downloaded audio presets along. Chroma Settings > Account also exposes local export to a file, import from a file and settings reset; C13 strings show backup/restore/import/export titles and alerts.

- **Purpose:** Move settings and presets between installs and recover from mistakes.

- **Location:** Chroma Settings > Account > Backup and reset; Export/Import settings; Reset all settings

- **User interaction:** Enable cloud backup, restore, export/import a settings file, reset all settings.

- **Settings:** Back up settings to your account; Restore from backup; Export to a file; Import from a file; Reset all settings

- **Dependencies:** chroma.pw /api/app/settings-backup; preference domain pw.chroma.settings-backup; Plus entitlement for cloud backup; Files picker for local export/import

- **Limitations:** Cloud backup Plus per privacy page and 1.0.0-beta.1 notes; no separate local plusLocked hook isolated for the backup row (Medium); Privacy page conflict: it still includes settings backup under Plus network features (consistent with Plus cloud, but local export/import are separate); No runtime verification

- **Evidence:** [S3] Privacy 'Your account' and 'Plus features that go through chroma.pw' (Settings backup) — https://chroma.pw/privacy | [S8] about.whats_new.1_0_0_beta_1.settings_backup.message; 1_1_0_beta_4.account.message; 1_2_0_beta_1.more.message (presets); C13 about.backup_reset/export_settings/import_settings keys — out/chroma-1.3.0.ipa | [S10] CHROMA-PLUS-FEATURE-AUDIT.md row 13 — CHROMA-PLUS-FEATURE-AUDIT.md; outputs/chroma-pweevee-compatibility-matrix.md; outputs/chroma-1.3.0-component-preservation-report.md; outputs/chroma-1.3.0-component-inventory.json; outputs/chroma-foundation-audit.md; LOCKED-FEATURE-IMPORT-PLAN.md

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-EI-08 — Discord account linking

- **Research status:** `DOCUMENTED` · **Confidence:** Medium · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** Privacy page only (11 Dec 2026); no in-app release-note detail found

- **Subscription requirement:** Free to link; ties to Chroma Plus role/gift

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Linking Discord is optional: chroma.pw keeps the Discord user ID, username and display name, and the Discord bot gives that user the Plus role while Plus is on and keeps names current. Unlinking deletes them; server boosters can get a gift code (one a month) through the bot.

- **Purpose:** Connect Plus membership and community status to the Chroma Discord server.

- **Location:** Account linking flow on chroma.pw/account or Discord (exact in-app location not documented)

- **User interaction:** Link/unlink Discord from the account flow; Plus role updates automatically; boosters ask the bot for a gift code.

- **Settings:** Link Discord; Unlink Discord; Plus role sync; Booster gift code

- **Dependencies:** Patreon/Ko-fi Plus status; Discord bot and server; chroma.pw account

- **Limitations:** User-facing flow not documented in app release notes; only privacy page evidence; The public GitHub repo lists the Discord server as a community channel; No runtime verification

- **Evidence:** [S3] Privacy 'Plus and Patreon' (Linking Discord is optional...) — https://chroma.pw/privacy | [S5] README community Discord link — https://github.com/skopevoj/spoti.pw

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-EI-09 — Hardware keyboard shortcuts

- **Research status:** `DOCUMENTED` · **Confidence:** Medium · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** 1.0.0-beta.2 (iPad keyboard) and 1.0.0-beta.4 (Command up/down volume) in-app notes; C13 keyboard settings string

- **Subscription requirement:** Free

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** With a hardware keyboard, Command-Up and Command-Down change volume; on iPad a keyboard can play, skip, open lyrics and switch tabs like the Music app.

- **Purpose:** Make Chroma controllable with a physical keyboard.

- **Location:** iPad/hardware keyboard while Spotify is active; keyboard shortcuts settings (C13)

- **User interaction:** Use Command-Up/Down for volume; on iPad use playback/lyrics/tab shortcuts.

- **Settings:** Command-Up / Command-Down volume; iPad play/skip/lyrics/tabs shortcuts; Keyboard shortcuts settings

- **Dependencies:** UIKit hardware keyboard handling

- **Limitations:** Requires a connected hardware keyboard/iPad; Full shortcut list not documented publicly; No runtime verification

- **Evidence:** [S8] about.whats_new.1_0_0_beta_4.keyboard.message; 1_0_0_beta_2.ipad.message; C13 keyboard.settings.shortcuts.title — out/chroma-1.3.0.ipa

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-EI-10 — AirPods gestures and head gestures

- **Research status:** `DOCUMENTED` · **Confidence:** High · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** 0.50.0 in-app note; C13 gesture classes/keys; Plus-gated

- **Subscription requirement:** Chroma Plus

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** With AirPods in, head gestures can control playback: a double nod likes the song and a shake of the head skips it; Chroma learns them from how the user moves ('Teach your gestures'), with sensitivity, chime on activation and try/preview screens. Gestures also cover double-tap zones on the player. Head tracking also powers Stage with AirPods.

- **Purpose:** Let users control songs hands-free with head movements and AirPods.

- **Location:** Chroma Settings > Gestures; Head gestures / Teach your gestures / Try AirPods gestures screens

- **User interaction:** Train nods/shakes, set sensitivity/chime, try the gesture, assign double-tap player zones.

- **Settings:** Double tap the player zones; Head gestures on/off; Teach your gestures; Try a nod and a shake; Sensitivity; Chime on activation; Forget learned gestures

- **Dependencies:** CoreMotion framework (CMHeadphoneMotionManager); Supported AirPods/Beats; Motion & Fitness permission; Plus entitlement

- **Limitations:** Plus-gated: Gestures page methods call plusLocked; Needs supported AirPods/Beats and Motion & Fitness; Teach/training UI exists in C13; behavior and accuracy not runtime-verified; No runtime verification

- **Evidence:** [S8] about.whats_new.0_50_0.airpods_gestures.message; C13 gestures.* keys and SGHeadGestureWatcher/SGHeadTrainSheet/SGHeadTrySheet classes — out/chroma-1.3.0.ipa | [S10] CHROMA-PLUS-FEATURE-AUDIT.md row 16 — CHROMA-PLUS-FEATURE-AUDIT.md; outputs/chroma-pweevee-compatibility-matrix.md; outputs/chroma-1.3.0-component-preservation-report.md; outputs/chroma-1.3.0-component-inventory.json; outputs/chroma-foundation-audit.md; LOCKED-FEATURE-IMPORT-PLAN.md

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-EI-11 — Compatibility guards and environment checks

- **Research status:** `INFERRED` · **Confidence:** Medium · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** C13 strings; prior audit/lock plan; Spotify-version checks noted in public 0.23.0-beta fixes

- **Subscription requirement:** Free

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Messages/guards for unsupported environments: Spotify version not supported ('Spotify %@ isn't supported'), EeveeSpotify unsupported, running inside LiveContainer (Live Activity and Sing do not work there), Live Activities off for Spotify or not drawn, and 'This copy has no Live Activity'. Public 0.23.0-beta notes also mention warning when Spotify is not the version the mod is made for and when EeveeSpotify is injected.

- **Purpose:** Tell users when the app/environment cannot support Chroma cleanly.

- **Location:** Shown when the relevant incompatibility or feature is encountered (alerts/rows; exact triggers partly inferred)

- **User interaction:** Read the alert/message; follow its advice (supported Spotify version, disable conflicting mod, leave LiveContainer).

- **Settings:** Compatibility alerts/messages

- **Dependencies:** Runtime environment detection; Spotify version/bundle checks; LiveContainer/EeveeSpotify detection (inferred)

- **Limitations:** Exact trigger logic for each guard was not isolated; status INFERRED; Whether any guard blocks features beyond showing a message is unclear; No runtime verification

- **Evidence:** [S8] C13 about.compatibility.*, about.live_activity.* strings; C13 copy 'Off in this build...' — out/chroma-1.3.0.ipa | [S6] v0.23.0-beta release notes: say when EeveeSpotify is injected; say when Spotify isn't the version the mod is made for — https://github.com/skopevoj/spoti.pw/releases | [S10] CHROMA-PLUS-FEATURE-AUDIT.md row 47; LOCKED-FEATURE-IMPORT-PLAN.md — CHROMA-PLUS-FEATURE-AUDIT.md; outputs/chroma-pweevee-compatibility-matrix.md; outputs/chroma-1.3.0-component-preservation-report.md; outputs/chroma-1.3.0-component-inventory.json; outputs/chroma-foundation-audit.md; LOCKED-FEATURE-IMPORT-PLAN.md

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

### Account and subscription

#### CH-AS-01 — Chroma account and sign-in

- **Research status:** `DOCUMENTED` · **Confidence:** High · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** Documented by privacy page and 1.0.0-beta.1/1.1.0-beta.4/1.2.0 in-app notes; C13 account strings

- **Subscription requirement:** Free (account is optional; Plus needs one)

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** An optional Chroma account (e-mail + sign-in code, or a password) used for Plus, settings backup, problem reports, Workshop/Hub history and device management. The privacy page says sign-in codes are sent by e-mail and expire after use; devices are tracked (key, name, model, iOS/Chroma version, install ID, added/last seen) and sign-in/device/Plus changes are logged for a year.

- **Purpose:** Provide identity, Plus entitlement and cloud-backed features.

- **Location:** Chroma Settings > Account; chroma.pw account/sign-in pages

- **User interaction:** Sign in with e-mail code or password, view membership status/pass, manage devices, sign out.

- **Settings:** Email sign-in; Use a password instead; Account page (email, membership, devices); Manage on chroma.pw; Sign out

- **Dependencies:** chroma.pw account/auth endpoints (/api/app/auth/verify, /api/app/me, /api/app/devices/, /api/app/signout, /api/app/handoff); Keychain for device key; E-mail delivery service

- **Limitations:** Account is optional for general use, but Plus and several server features need it; Account data and retention are described in the privacy page; server implementation not inspected; No runtime verification

- **Evidence:** [S3] Privacy 'Your account', 'Plus and Patreon', 'The daily check' — https://chroma.pw/privacy | [S8] about.whats_new.1_0_0_beta_1.settings_backup; 1_1_0_beta_4.account; C13 account.* keys — out/chroma-1.3.0.ipa | [S10] CHROMA-PLUS-FEATURE-AUDIT.md Section 4.2-4.3 — CHROMA-PLUS-FEATURE-AUDIT.md; outputs/chroma-pweevee-compatibility-matrix.md; outputs/chroma-1.3.0-component-preservation-report.md; outputs/chroma-1.3.0-component-inventory.json; outputs/chroma-foundation-audit.md; LOCKED-FEATURE-IMPORT-PLAN.md

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-AS-02 — Chroma Plus membership and pass

- **Research status:** `DOCUMENTED` · **Confidence:** High · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** Documented by terms (30 Nov 2026), privacy (11 Dec 2026), Patreon posts and C12/C13 gate strings; Plus launched in 0.50.0

- **Subscription requirement:** Paid Chroma membership (Patreon monthly or Ko-fi year/one-time); not Spotify Premium

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Chroma Plus is a membership for Chroma's own features and servers. Terms describe Patreon monthly membership, a Ko-fi year paid once (365 days, code redemption within 30 days), and at times a Ko-fi 'Plus paid once' with no end date; the app checks Plus with chroma.pw from time to time and works offline for up to 14 days between checks. The Account page shows Plus as a pass that tilts and catches the light; C12/C13 gate 34 audited features behind Plus. Plus never replaces or unlocks Spotify Premium.

- **Purpose:** Fund Chroma's development and server features and control access to Plus features.

- **Location:** Chroma Settings > Account (pass, membership, Get Plus/Pay once/I already have Plus); Plus banners/locked rows across settings

- **User interaction:** Buy/manage Plus via Patreon or Ko-fi, redeem a code, sign in and view pass/status; locked features show Part of Plus/locked rows.

- **Settings:** Plus pass/status; Get Plus / Pay once / I already have Plus; Patreon/Ko-fi links and code redemption; Offline up to 14 days; Part of Plus banners/locked rows

- **Dependencies:** Patreon membership or Ko-fi code; chroma.pw account and entitlement checks; Local pass/account preference keys; Network check at least every 14 days offline allowance

- **Limitations:** Terms: no refunds for year/paid-once in stated cases; project can stop at any time; No Plus gate removal/bypass is permitted; 34 audited Plus-gated features; some gate hooks are not isolated (prior audit) and several are server-controlled (Hub search, Looks sharing); Exact signature/validation of the pass was not reverse-engineered; No runtime verification

- **Evidence:** [S2] Terms 'Plus', 'Fair use' (PolyForm Strict), no refunds, 14 days offline — https://chroma.pw/terms | [S3] Privacy 'Plus and Patreon' (Patreon/Ko-fi/Discord) — https://chroma.pw/privacy | [S12] Patreon public post titles: 'Chroma 0.50 and Plus are out' (Oct 4 2026), 0.51.0 (Oct 14), 1.0.0 (Oct 31), 1.1.0 (Nov 19), 1.2.0 (Dec 3) — https://www.patreon.com/cw/chromapw | [S8] C13 account.offer.* / account.pay_once / account.pass.* keys and plusLocked strings; about.whats_new.1_0_0_beta_2.plus_pass.message — out/chroma-1.3.0.ipa | [S10] CHROMA-PLUS-FEATURE-AUDIT.md Sections 1, 3, 4 (34 Plus features); Section 6 — CHROMA-PLUS-FEATURE-AUDIT.md; outputs/chroma-pweevee-compatibility-matrix.md; outputs/chroma-1.3.0-component-preservation-report.md; outputs/chroma-1.3.0-component-inventory.json; outputs/chroma-foundation-audit.md; LOCKED-FEATURE-IMPORT-PLAN.md

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-AS-03 — Account management, devices and data rights

- **Research status:** `DOCUMENTED` · **Confidence:** Medium · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** Privacy page (data held, deletion, rights) and C13 account strings

- **Subscription requirement:** Free

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Manage the Chroma account: view devices (this iPhone, seen time, device limit alert), membership, Manage on chroma.pw; the privacy page lists data kept (email, hashed password, devices, Plus status/gift codes, sign-in/device/Plus log, problem reports), deletion on request (removes account/devices/log), and rights to ask/ correct/delete/object via contact@chroma.pw.

- **Purpose:** Give users control over their account, devices and stored data.

- **Location:** Chroma Settings > Account (devices/check again); chroma.pw account pages; contact e-mail for rights

- **User interaction:** View/refresh devices and Plus status; open chroma.pw to manage; request account deletion or data rights by e-mail.

- **Settings:** Device list (this iPhone, seen); Device limit alert; Check again; Manage on chroma.pw; Account/data deletion (via site or contact)

- **Dependencies:** chroma.pw account/database; E-mail delivery service; GitHub private issue tracker copy for problem reports (per privacy page)

- **Limitations:** Web account management pages behind sign-in were not accessed; Response times/processes beyond the privacy page not inspected; No runtime verification

- **Evidence:** [S3] Privacy 'Your account', 'Problem reports', 'Your rights', 'Who else handles data' — https://chroma.pw/privacy | [S8] C13 account.device.*, account.check_again, account.manage, account.device_limit.alert keys — out/chroma-1.3.0.ipa | [S10] CHROMA-PLUS-FEATURE-AUDIT.md Section 4.2 — CHROMA-PLUS-FEATURE-AUDIT.md; outputs/chroma-pweevee-compatibility-matrix.md; outputs/chroma-1.3.0-component-preservation-report.md; outputs/chroma-1.3.0-component-inventory.json; outputs/chroma-foundation-audit.md; LOCKED-FEATURE-IMPORT-PLAN.md

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-AS-04 — Support and donations

- **Research status:** `DOCUMENTED` · **Confidence:** Medium · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** 0.21.1 GitHub release notes (donate sheet after tour/support on Ko-fi); C13 donate sheet string

- **Subscription requirement:** Free (optional donations)

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** A donate/support sheet ('Enjoying Chroma?') offered after the tour or from settings, linking to the project's support page (Ko-fi per public release notes); Plus purchases are separate.

- **Purpose:** Let users support the project financially outside Plus.

- **Location:** Donate sheet (post-tour or settings entry)

- **User interaction:** Open the donate sheet and follow the support link.

- **Settings:** Donate sheet; Support on Ko-fi (0.21.1 note)

- **Dependencies:** External donation page (Ko-fi per 0.21.1 release notes); chroma.pw

- **Limitations:** Not described in current public terms beyond Plus; exact current entry points not documented; No runtime verification

- **Evidence:** [S8] C13 donate.sheet.title ('Enjoying Chroma?') — out/chroma-1.3.0.ipa | [S6] v0.21.1 release notes: 'offer the donate sheet after the first tour'; 'support the project on Ko-fi' — https://github.com/skopevoj/spoti.pw/releases

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

#### CH-AS-05 — Privacy and usage controls

- **Research status:** `DOCUMENTED` · **Confidence:** High · **Applies to:** 1.2.0, 1.3.0-beta.4 · **Introduced:** Privacy page (11 Dec 2026) and 0.51.0/GitHub issues; prior audit mentions Privacy & tips page

- **Subscription requirement:** Free

- **Spotify compatibility:** Spotify 9.2.4 (Chroma 1.2.0) and Spotify 9.2.8 (Chroma 1.3.0-beta.4); public docs (accessed 2026-12-21) target Spotify 9.2.4

- **Description:** Controls for Chroma's own data collection and reporting: Share anonymous usage (daily check install ID/versions/device/install method/language/feature flags/lyrics sources), Send crash reports (with settings numbers and loaded add-on names; 90-day retention), Ask what happened after a crash, Shake to report a problem, and privacy/tips pages that also explain telemetry-blocking/tips in the source lineage.

- **Purpose:** Let users control what Chroma sends and learn about privacy.

- **Location:** Chroma Settings > Privacy & tips / Privacy & clutter (per source/audit), crash prompt

- **User interaction:** Turn usage sharing/crash reports/crash question/shake-to-report on or off; read privacy/tips pages.

- **Settings:** Share anonymous usage; Send crash reports; Ask what happened after a crash; Shake to report a problem; Privacy & tips page

- **Dependencies:** chroma.pw update/crash endpoints; Umami analytics on the website only (cookieless; per privacy page); iOS crash reports

- **Limitations:** Privacy page describes what is collected; toggles' exact in-app labels/locations partly from prior audit/source lineage and may differ in 1.3; Screenshot/recording reports can contain private screen content; the privacy page warns users; No runtime verification

- **Evidence:** [S3] Privacy 'The daily check', 'Crash reports', 'Problem reports', 'This website' — https://chroma.pw/privacy | [S8] about.whats_new.1_0_0_beta_1.problem_reports.message; C13 privacy keys; prior audit settings.root.privacy_clutter.title — out/chroma-1.3.0.ipa | [S10] CHROMA-PLUS-FEATURE-AUDIT.md Section 3.3 rows 38-45 (privacy settings context) — CHROMA-PLUS-FEATURE-AUDIT.md; outputs/chroma-pweevee-compatibility-matrix.md; outputs/chroma-1.3.0-component-preservation-report.md; outputs/chroma-1.3.0-component-inventory.json; outputs/chroma-foundation-audit.md; LOCKED-FEATURE-IMPORT-PLAN.md

- **Screenshot references:** none yet (pending; see chroma-screenshot-index.md)

---

## 6. Screenshot integration

No real-device screenshots have been supplied yet. `chroma-screenshot-index.md` now has **56 rows** (Phase 2: 53; Phase 3 added CH-SS-054 App language, CH-SS-055 Listening stats, CH-SS-056 Spatial voice). Every row stays `PENDING_SCREENSHOT` for real-device capture; separately the index annotates **visual-reference** availability from the Desktop folder (S24): 25 rows have reference evidence (14 `EVIDENCE_FOUND`, 10 `PARTIAL_EVIDENCE`, 1 `SUPPLEMENTARY_EVIDENCE`) and 31 are `NOT_FOUND`. No interface is marked as observed from a real-device screenshot. Storage for later screenshots: `docs/research/chroma/screenshots/` (created empty) with IDs `CH-SS-###`; the branding audit has a narrow allowlist for `docs/research/chroma/` only. Phase 3 visual references use stable IDs `CH-VR-001..044` in `chroma-evidence-register.json`; 31 official clips upgraded 23 features to `OBSERVED`; local stills never do. When real-device screenshots arrive, update inventory `screenshot_refs`/`evidence`, the hierarchy, unknowns, matrix and roadmap, and add analysis in `docs/research/chroma/chroma-ui-evidence-analysis.md` rather than creating parallel documents.

---

## 7. Research limitations

1. **No official Chroma 1.3.0 release, changelog or post exists in public sources accessed on 21 Dec 2026.** 1.3.0 knowledge comes from the local C13 compiled beta.4 IPA (strings, keys, plists, classes, linked frameworks), the 22 in-app 1.3.0 What's New entries, prior workspace binary audits, one third-party AltStore beta.1 listing and official pages that describe 1.2.0-era behaviour. 1.3.0 specifics in official copy (if any) were not available.
2. **No Chroma source code** (1.2.0 or 1.3.0) exists in the workspace or public repo; the compiled kit is 1.2.0 only and only 5 of its 54 members match C13. Server behaviour (Hub search, Looks, timing sharing, ambient catalog, live sessions, passes, manifests) was not inspected or tested.
3. **No sign-in, no paywall bypass:** chroma.pw/workshop, chroma.pw account pages, chroma.pw/live sessions, Patreon post bodies and Plus-locked in-app interfaces were not accessed. Plus features are described from public copy, terms/privacy and compiled strings, not from use.
4. **No runtime verification:** Chroma was not installed or executed; Spotium was not compared at runtime; the test IPA targets Spotify 9.2.4, not 9.2.8. No feature parity is claimed from class/file names.
5. **Visual review is official-demo/reference only:** OBSERVED items rest on official chroma.pw demonstrations (including the 31 verified Desktop clips) and, for non-OBSERVED features, unconfirmed local stills; they are not real-device Chroma 1.3.0 screenshots. Device scale/point measurements, Plus/free states, light mode, iPad/Duo, error/loading states, navigation paths and runtime behaviour must be confirmed later with real-device screenshots.
6. **Static extraction limits:** one 1.3.0 games message is missing; some settings strings were not exhaustively enumerated (e.g., every sleep-timer/Stage control); gate hooks could not be isolated for several Plus features; the 103 `plusLocked` call sites were mapped to 34 audited features, not to all 85 inventory IDs.
7. **Third-party and user reports** (AltStore listing, GitHub issues, Reddit) are unverified and recorded as such.
8. **Evidence locators:** all public sources are cited by URL. Claims that exist only in compiled C13, C12 or prior workspace reports cite workspace-relative local paths (S8, S9, S10, S14, S19) instead of a URL; no public link is invented for 1.3.0-only evidence.

**Related:** `chroma-unknowns.md` lists every open question with an ID; `chroma-dependencies.md` lists frameworks, services and subscription constraints; `chroma-reconstruction-roadmap.md` translates the gaps into planning-only work packages.

---

## 8. Phase 2 update and correction record (21 December 2026)

Phase 2 performed a second public research pass, a deeper read-only artifact analysis (C13/C12/kit) and a Spotium source read, and added eight companion documents. No feature ID changed; the inventory remains 85 features.

### 8.1 Corrections to Phase 1 statements

| ID | Document | Prior statement | Corrected / added statement | Evidence |
|---|---|---|---|---|
| C-01 | `chroma-research.md` §2/§7; `chroma-1.3.0-vs-1.2.0.md`; `chroma-unknowns.md` U-01; `chroma-reconstruction-roadmap.md` | "No 1.3.0 Patreon post found" / "no official public 1.3.0 announcement" | A first-party public Patreon post title **"Chroma 1.3.0 is out"** exists, dated 2026-12-17 in the index. Body locked; no public release notes, GitHub release, changelog, install offer or target version. Public patcher still offers 1.2.0/9.2.4. | S20, S4, S6, S21 |
| C-02 | `chroma-research.md` §7; `chroma-dependencies.md`; `chroma-1.3.0-vs-1.2.0.md`; U-08 | Icon hash mismatch "cause not established" | Cause narrowed: extraction/truncation ruled out (sizes match declared for all 41 icon blobs; clean zip), standard compression/encoding ruled out (high-entropy blobs, no magic), 11/11 non-icon integrity hashes match. All 42 icon checks (41 blobs + package) fail; IV/format=2/protection profile=1 point to protected payload bytes whose manifest hashes describe the decoded/payload representation or are otherwise not stored-ciphertext hashes. Not proven without decoding; payloads were not decoded. | Kit revalidation in `chroma-component-architecture.md` §4 |
| C-03 | `chroma-screenshot-index.md` | Proposed folder `docs/research/screenshots/`; 42 rows; status `PENDING` | Folder changed to **`docs/research/chroma/screenshots/`** (created, empty); rows expanded to **53** (added CH-SS-043..053 to cover the 14 previously unmapped features); statuses use `PENDING_SCREENSHOT` (all 53). | User Phase 2 instruction; coverage check 85/85 |
| C-04 | `chroma-feature-matrix.md`; new gap analysis | Matrix statuses `EXISTS_IN_CHROMA/PARTIAL/...`; some shared/partial code could look close to implemented | Phase 2 uses stricter statuses: **0 `VERIFIED_IMPLEMENTED`**, 6 `IMPLEMENTED_UNVERIFIED`, 22 `PARTIAL`, 9 `MISSING`, 12 `CONFLICT`, 29 `BLOCKED`, 7 `UNKNOWN`. No runtime/device evidence exists for any Spotium feature. | `spotium-v4-gap-analysis.md` §1–2 |
| C-05 | Existing `outputs/test-results.md` vs `outputs/Spotium-v4-test.ipa` | Test results list 155,270,194 bytes / SHA-256 `2ded030d…`; Phase 1 docs cite file 155,270,196 bytes / SHA-256 `9a613853…` | Recorded as a document/artifact inconsistency to verify with the project owner; the actual file on disk was rechecked as 155,270,196 bytes / `9a613853…`. No artifact was changed. | Stat/shasum check; prior reports |
| C-06 | `chroma-dependencies.md` / `chroma-1.3.0-vs-1.2.0.md` | C13 endpoint list partial | Phase 2 extracted the fuller C13 `/api/app/*` family list (ambient, audio, bugs, covers, discs, fonts, live, lockscreen, logos, looks, lyrics-shaders, lyrics-timing, rhymes, shader-images, shaders, sing/model, workshop, etc.) and the 23 C13-only `/api` paths relative to C12. Still string evidence, not tested contracts. | S8; `chroma-component-architecture.md` §3.1 |
| C-07 | `chroma-1.3.0-vs-1.2.0.md` | Class count net +164 (906→1,070); 1.3.0 public availability "no Patreon post" | Measured class delta: **+190 added, −26 removed** (net +164); unique `spotifyglass.*` keys 658→731 (+73); new C13-only `/api` paths 23; public availability now notes the Patreon title (C-01). | S8/S9 re-analysis |
| C-08 | `chroma-source-analysis.md` (new) | Phase 1 treated public repo as 0.22.0/0.23.0-beta base | Confirmed and expanded: tags v1.2.0/v1.0.0-beta.x/v0.51.0/v0.50.0 all point to `425d68b` (0.22.0); functional commits stop around 2026-10-05; public source has no Hub/Shaders/Sing/Stage/AutoMix/Plus/Local Files/Recaps/recognition/Safari extension; licence PolyForm Strict from 0.50, GPL-3.0 only up to 0.21.1; CLA assigns copyright. | S21, S22 |

### 8.2 Additions that do not change the 85 features

- 78-screen hierarchy in `chroma-screen-hierarchy.json`; 53 screenshot rows cover all 85 features. All paths are `INFERRED_UNCONFIRMED`; 14 screens have official homepage-demo evidence only; no screen has a real screenshot.
- 23-source evidence register (`chroma-evidence-register.json`): 16 first-party and 7 third-party sources; 58 features cite a public URL, 27 cite only local artifacts/prior reports.
- Public source detail: 85-feature applicability table, base file/class/function map, issues/PRs and community reports.
- Component detail: 225 added (including 206 icon PNGs, 10 Links files, 5 Live Activity files, 4 dylibs), 5 changed stock, 48 removed (46 Watch + 2 ZIP metadata); full 190 added and 26 removed class lists; C13 endpoint list; kit revalidation.
- Kit revalidation confirms 11/11 non-icon integrity hashes match; 0/42 icon hashes match (protected payload; see C-02).
- Stricter v4 gap analysis with sub-capabilities and five readiness matrices; architecture proposal; test plan (22 static, 41 runtime, 20 visual tests; all planned/blocked, none executed).

---

## 9. Phase 2 validation summary (21 December 2026)

- JSON validity: all JSON documents under `outputs/` parse; `chroma-evidence-register.json` and `chroma-screen-hierarchy.json` added and validated.
- Feature IDs: inventory 85 unique valid IDs; matrix 85 rows; research catalog 85 entries; gap analysis 85 rows; hierarchy references all 85; test plan static/runtime/visual rows reference all 85 feature IDs; evidence register indexes all 85.
- Evidence/uncertainty: every inventory feature has evidence; non-URL evidence flagged as local path; explicit unknowns U-01..U-24.
- Screenshots: 53 rows, all `PENDING_SCREENSHOT`; 0 received; 0 analysed; screenshot folder empty (no fake/empty images).
- Version claims: public pages/patcher/GitHub still 1.2.0 for Spotify 9.2.4; C13 is 1.3.0-beta.4 for 9.2.8; Patreon title "Chroma 1.3.0 is out" (S20); third-party beta.1/9.2.4 listing remains unverified.
- Runtime claims: 0 features `VERIFIED_IMPLEMENTED`; every test row actual result is `NOT RUN`.
- Existing gates/scripts: `scripts/verify-foundation.py`, `scripts/verify-reconstruction.py`, `scripts/pipeline.sh`, `scripts/branding-audit.py`, harness files were not modified. Read-only checks only; no build/sign/install/git operation.

---

## 10. Phase 3 visual evidence intake update and correction record (21 December 2026)

Phase 3 inspected the user's Desktop folder `/Users/codeboy2012/Desktop/PwEevee UI's` read-only and reconciled 44 visual references against the existing research set. It added S24, 44 visual references (`CH-VR-001..044`), 2 screens, 3 screenshot rows and 5 unknowns. **No feature ID changed (85); no implementation or runtime claim changed.**

### 10.1 What was found

- Folder: 51 files, 0 subdirectories, 980,285,926 bytes (934.87 MiB): 31 `.mp4`, 13 `.webp`, 5 `.ipa`, 1 `.zip`, 1 `.DS_Store`.
- 31 MP4 clips (720×1566, 30 fps, no audio, total duration ≈243.9 s) are SHA-256-identical to live `https://chroma.pw/media/home/rest/*` official homepage media. One frame seek in `lock-screen-chroma.mp4` failed at ~6.23 s; 8/9 frames decoded and the clip was analysed from those. No other decode failures.
- 13 WebP stills (600×1227; 11 unique after `album-1.webp`=`album.webp`, `sing-1.webp`=`sing.webp`) have no origin metadata and 0/38 match current remote webp posters; provenance is unconfirmed (U-25). They never upgrade a feature to OBSERVED.
- 5 Desktop IPA variants and one kit ZIP were fingerprint-only: `chroma-1.3.0.ipa`=`chroma-1.3.0-no-duo.ipa` (`84ddd866…`, 174,006,779 B, Spotify 9.2.8, differs from workspace C13 `23b7fa30…`), `chroma-1.3.0-only-duo.ipa` (`e2590cd8…`), `chroma-1.3.0-pweevee.ipa` (`8c69b6bb…`), `9tmvx3.ipa` (`6928cdfd…`, Spotify 9.1.90) and `spoti.pw-1.2.0-kit.zip` (identical to workspace kit `b40cc2d6…`). None executed; canonical reference unresolved (U-26).
- New screens `CH-SCR-079` Spatial voice settings and `CH-SCR-080` Audio preset detail; new rows `CH-SS-054` App language, `CH-SS-055` Listening stats, `CH-SS-056` Spatial voice. Total screens 80, rows 56; real-device captures remain 0.
- Research status upgrades (23): CH-MI-01, CH-MI-03, CH-MI-07, CH-MI-09, CH-MI-12, CH-MI-19, CH-MI-21, CH-AC-02, CH-AC-04, CH-AC-05, CH-AC-06, CH-AC-07, CH-AC-10, CH-AC-17, CH-MP-01, CH-MP-02, CH-MP-04, CH-MP-06, CH-MP-07, CH-MP-11, CH-MP-14, CH-LS-06, CH-DA-04.
- New counts: 34 `OBSERVED`, 46 `DOCUMENTED`, 2 `INFERRED`, 3 `CONFLICTING`, 0 `UNKNOWN`. Visual evidence: 31 `OFFICIAL_DEMO_OBSERVED`, 1 `OFFICIAL_DEMO_PARTIAL`, 4 `SUPPLEMENTARY`, 3 `LOCAL_REFERENCE_PARTIAL`, 46 `NONE`; 39 features have visual refs (35 official clips, 26 local stills, 4 local-only).
- Screenshot rows: 25 have visual reference evidence (14 `EVIDENCE_FOUND`, 10 `PARTIAL_EVIDENCE`, 1 `SUPPLEMENTARY_EVIDENCE`), 31 `NOT_FOUND`. Screens: 24 have visual refs (19 `EVIDENCE_FOUND`, 3 `SUPPLEMENTARY_EVIDENCE`, 2 `PARTIAL_EVIDENCE`), 56 `NOT_FOUND`. Paths: 72 `INFERRED_UNCONFIRMED`, 5 `PARTIALLY_OBSERVED`, 2 `OBSERVED` (CH-SCR-034, CH-SCR-080), 1 `OBSERVED_INLINE` (CH-SCR-035). Evidence register: 24 sources (16 first-party, 8 third-party; 18 URL, 6 local path).

### 10.2 Corrections and additions to earlier statements

| ID | Document(s) | Prior / absent statement | Phase 3 correction / addition | Evidence |
|---|---|---|---|---|
| C-09 | `chroma-research.md` §2/§7; `chroma-ui-specification.md`; `chroma-screenshot-index.md`; `chroma-unknowns.md` U-15 | Visual review pending; 53 rows; 78 screens; 11 OBSERVED | Desktop visuals found and inspected: 44 refs (31 official clips SHA-256-verified, 13 unconfirmed stills); 80 screens; 56 rows; 34 OBSERVED (23 upgraded); 25 rows with visual evidence; 0 real-device screenshots. | S24; `CH-VR-001..044`; `docs/research/chroma/chroma-ui-evidence-analysis.md` |
| C-10 | `chroma-evidence-register.json`; `chroma-feature-inventory.json`; `chroma-feature-matrix.md`; `chroma-ui-specification.md` | 23 sources; no visual references; features 69 DOCUMENTED / 11 OBSERVED | S24 added; 44 visual references; per-feature `visual_evidence`; 23 features upgraded to OBSERVED via official clips only; local stills never upgrade. | S24; `visual_evidence` blocks |
| C-11 | `chroma-screen-hierarchy.json`; `chroma-screenshot-index.md` | 78 screens; 53 rows | Added `CH-SCR-079` Spatial voice settings, `CH-SCR-080` Audio preset detail; added `CH-SS-054`, `CH-SS-055`, `CH-SS-056`; added visual status/ref fields; path statuses updated for observed transitions. | CH-VR-022, 030, 036, 037, 040, 004, 007, 015, 021 |
| C-12 | `chroma-ui-specification.md`; `chroma-unknowns.md` U-20 | Font choice implied a separate Fonts page (CH-SCR-035) | `font.mp4` shows font cards inline on Appearance (San Francisco, New York, SF Mono, SF Rounded, More fonts) plus Liquid Glass controls; CH-SCR-035 renamed `Font picker (inline…)`, path `OBSERVED_INLINE`; separate Fonts page unconfirmed. `font.webp` is lyrics/player showing the applied serif font, not a settings page. | CH-VR-015, 016 |
| C-13 | `chroma-unknowns.md` U-08; icon count prior 41 | C13 has 41 alternate icons / 42 preview names; no UI count | `app-icons.mp4` shows picker `All icons 35` and 15 names; C13 compiled count remains 41 alternates / 42 previews. Discrepancy recorded (U-08); protected payload not decoded. | CH-VR-004 |
| C-14 | `chroma-ui-specification.md`; U-13/U-27 | Spatial voice/Stage boundary unclear | Official clip shows a distinct `Spatial voice` settings page (orbit preview, switch, Distance/Room/Back in front After/Instruments width); parent, relation to Stage and Plus gate unknown (U-27); new screen/row rather than merging into CH-SCR-047. | CH-VR-036, 037 |
| C-15 | `chroma-unknowns.md` U-16/U-28; CH-MP-05 visual evidence | `speed-pitch.webp` expected to show speed/pitch | File shows a Liked Songs player with a circular glass overlay and no speed/pitch controls; meaning unknown (U-28); CH-MP-05 visual status `SUPPLEMENTARY` only. | CH-VR-038 |
| C-16 | `chroma-unknowns.md` U-29; Live Activity evidence | Queue/timer panel not previously described | `live-activity.webp` shows a lower Queue pill + timer icon panel; identity (Chroma Live Activity vs system/other app) unresolved, green accent differs from official red; lock-screen lyrics clip confirms only one style. | CH-VR-025, 026, 027 |
| C-17 | `chroma-unknowns.md` U-26; version scope | Desktop IPA contents unknown | Five IPA variants fingerprinted; `chroma-1.3.0.ipa`=`no-duo` differs from workspace C13 (same size, different hash); `9tmvx3.ipa` is Spotify 9.1.90; kit identical to workspace 1.2.0 kit. No execution, no change to C13 reference. | S24 artifacts; §10.1 |
| C-18 | S24/U-25 | Local stills provenance unstated | 13 WebP stills have no origin metadata and 0/38 hash-match current official posters; classified as local reference only, never OBSERVED or reusable assets. | S24; CH-VR-002..044 |

**Important gaps unchanged:** no real-device screenshots; no runtime/DSP/audio/network/Plus entitlement verification; no light mode, iPad/Duo, onboarding, error/loading states, dialogs/context menus, Dynamic Island or Plus/free gate UI; v4 statuses remain 0/6/22/9/12/29/7; no app source, IPA, signing, gate or Git history changed.

---

## 11. Phase 3 validation summary (21 December 2026)

- **JSON:** every `outputs/*.json` file parses; no JSON syntax errors.
- **Identifiers:** 85 unique feature IDs (sequential per area); 80 unique screens (`CH-SCR-001..080`, sequential); 56 unique screenshot rows (`CH-SS-001..056`, sequential); 44 unique visual references (`CH-VR-001..044`, sequential; 2 exact duplicates linked); 24 unique sources (`S1..S24`); main unknowns `U-01..U-24` plus new `U-25..U-29` (updates table intentionally re-references existing IDs). No reused IDs.
- **Mappings:** every screen/row/visual-ref/feature reference resolves; register ↔ inventory ↔ hierarchy ↔ screenshot index mappings are bidirectional and consistent; every VR's screens/rows/features exist; `analysis_status` all `NOT_STARTED`, capture status all `PENDING_SCREENSHOT`; 0 real-device screenshots; screenshots folder empty.
- **Cross-document consistency:** inventory vs matrix (85 rows; 23 research statuses updated; compatibility counts 34/6/22/4/12/7 unchanged); inventory vs research catalog (85 entries, status lines synchronised, 39 visual-evidence lines added); gap analysis (85 rows; v4 counts 0/6/22/9/12/29/7 unchanged); UI spec (80 screens, 56 rows); test plan references updated to 56 rows/80 screens; unknown references resolve; Markdown tables checked for column consistency; local paths checked.
- **Evidence counts:** 39 features with visual refs (31 `OFFICIAL_DEMO_OBSERVED`, 1 `OFFICIAL_DEMO_PARTIAL`, 4 `SUPPLEMENTARY`, 3 `LOCAL_REFERENCE_PARTIAL`, 46 `NONE`); 35 cite official clips, 26 cite local stills, 4 local-only; 25 rows with reference evidence (14 `EVIDENCE_FOUND`, 10 `PARTIAL_EVIDENCE`, 1 `SUPPLEMENTARY_EVIDENCE`), 31 `NOT_FOUND`; 24 of 80 screens with visual refs (19/3/2), 56 `NOT_FOUND`; paths 72/5/2/1.
- **Scripts/gates:** `python3 scripts/branding-audit.py --quiet` → exit **0**; `python3 scripts/verify-reconstruction.py` → exit **5**, `BLOCKED — no Chroma 1.3.0 foundation for Spotium v4` (expected, unchanged; read-only); `python3 scripts/verify-foundation.py out/chroma-1.3.0.ipa` → exit **5**, verified Chroma 1.3.0 compiled-only foundation, integration blocked (expected, unchanged). No validation rule was weakened or edited.
- **Preservation:** reference hashes rechecked unchanged: C13 `out/chroma-1.3.0.ipa` 174,006,779 B `23b7fa30…`; C12 `out/chroma-1.2.0.ipa` 168,720,658 B `7648319a…`; kit `out/spoti.pw-1.2.0-kit.zip` 118,084,424 B `b40cc2d6…`; test IPA `outputs/Spotium-v4-test.ipa` 155,270,196 B `9a613853…`. All 51 Desktop files re-hashed unchanged. No source, extension, icon, build, signing, gate, commit, push or tag operation was performed in Phase 3.
- **Limits:** 0 real-device screenshots; 0 runtime-verified features; local WebP stills provenance unconfirmed; no light mode/iPad/onboarding/error/Plus-gate visuals; no audio/network tests. `docs/research/chroma/chroma-ui-evidence-analysis.md` §7 lists confidence and non-claims.

---

## 12. Phase 4 IPA forensics update and correction record (21 December 2026)

All five Desktop IPAs were independently extracted read-only with `ditto -x -k` and verified file-by-file; xkvm was reviewed from source only and not used. Full report: `docs/research/chroma/chroma-ipa-forensics.md`; machine-readable detail: `outputs/ipa-forensics/component-index.json` (CH-IPC-001..016), `outputs/ipa-forensics/manifests/*.json` (739/1,033 files each), `outputs/ipa-forensics/extraction-verification.json` and `outputs/chroma-evidence-register.json` (`ipa_forensics`; S25/S26).

- **Extraction:** 5 IPAs, 4,871 regular files, 0 errors, 0 mismatches, 0 extra files, 0 symlinks; only implicit parent directories were added (1 for `9tmvx3`, 7 per Chroma-named variant).
- **Variant findings:** `chroma-1.3.0.ipa` and `chroma-1.3.0-no-duo.ipa` are byte-identical ZIP containers; `chroma-1.3.0-only-duo.ipa` has an identical payload to standard/C13 with 7 ZIP entry timestamps 30 s later; `chroma-1.3.0-pweevee.ipa` is identical to C13 in 1,032/1,033 files and differs only in the main dylib's two embedded WebP banners/lettering and signature (CH-IPC-009); `9tmvx3.ipa` is legacy **Taurus 0.60.6 / Spotify 9.1.90**, not Chroma 1.3.0.
- **Reference equality:** Desktop standard/no-duo/only-duo payloads are file-for-file byte-identical to workspace C13 (`out/chroma-1.3.0.ipa`); the ZIP containers differ only in 7 timestamps. No Desktop Chroma-named variant matches C12, the 1.2.0 kit main dylib or the Spotium test IPA main dylib.
- **Tweak/components:** 16 stable component records (8 Chroma 1.3.0 components, 1 PwEevee variant, 5 legacy Taurus records, 2 third-party/legacy helper/runtime records). Host weak-loads `@rpath/spotifyglass.dylib` and `@rpath/SpotifyGlassAppGroups.dylib`; WidgetExtension weak-loads AppGroups; no standalone filter plist; AutoMix helpers are referenced by string (`_SonicKit_MusicKit`/`_SonicKit_MusicKit_Packages`) and not `LC_LOAD_DYLIB` of host/main dylib. All inspected Mach-O files have `cryptid = 0`.
- **Legacy/out-of-parity:** 9tmvx3 adds `SpotifyAudioProbe.dylib` (SAP/Taurus native Downloads engine), ElleKit 1.1.3 as `CydiaSubstrate.framework`, `TaurusOpenSpotify.appex`, older Live Activity/AppGroups helpers and 8 icon alternates. Downloads/AudioProbe is confirmed as a legacy PwEevee/Taurus-only capability outside the 85-feature Chroma parity set.
- **Unknowns:** U-26 partially resolved (payload identity and variant classification confirmed; authority/authorization and release status remain open); new U-30 records 9tmvx3 and PwEevee-variant provenance. U-08/U-17/U-01/U-02 updates are in `chroma-unknowns.md`.
- **No status changes:** research statuses remain 34 `OBSERVED`, 46 `DOCUMENTED`, 2 `INFERRED`, 3 `CONFLICTING`; v4 statuses remain 0/6/22/9/12/29/7; runtime-verified features remain **0**. No source, build, signing, extension, icon, gate or Git change; no commit/push/tag; compiled components not licensed for reuse.

## 13. Phase 4 validation summary (21 December 2026)

- JSON validation for all `outputs/ipa-forensics/*.json`, `outputs/ipa-forensics/manifests/*.json` and `outputs/chroma-evidence-register.json` passed; 26 sources (S1..S26), 85 features, 44 visual references unchanged apart from the documented S25/S26 and `ipa_forensics` additions.
- Component IDs CH-IPC-001..016 are unique; every component's `original_ipa`/paths and `member_hashes_in` resolve; every `related_feature_ids` entry resolves to an existing feature and all 85 features are mapped; all occurrence hashes match extracted files; extraction verification reports 0 errors; Desktop 51-file and reference artifact hashes match initial values.
- `python3 scripts/branding-audit.py --quiet` → exit 0; `python3 scripts/verify-reconstruction.py` → exit 5 (expected BLOCKED, read-only); `python3 scripts/verify-foundation.py out/chroma-1.3.0.ipa` → exit 5 (expected compiled-only foundation blocked). A narrow `historical_reference` allow-rule was added to `scripts/branding-audit.py` for `outputs/ipa-forensics/` extracted evidence (the audit's prescribed rule mechanism, matching prior allow-rules for `outputs/chroma-*`; product-source checks, self-tests and all other gates are unchanged). No other validation rule was edited or weakened.
- No original Desktop file, reference IPA/kit/test IPA, application source, tweak source, extension, icon, build/signing configuration, gate or Git history/remote was changed; no commit, push, tag, rebuild, re-sign, install or repackage was performed.
