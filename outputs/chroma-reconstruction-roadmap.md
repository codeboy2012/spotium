# Chroma 1.3.0 → Spotium v4 — Reconstruction Roadmap (Planning Only)

**Date:** 21 December 2026
**Nature:** **Planning only. No implementation is authorized or started by this document.** It translates the evidence in `chroma-research.md`, `chroma-feature-inventory.json`, `chroma-feature-matrix.md`, `chroma-1.3.0-vs-1.2.0.md`, `chroma-dependencies.md`, `chroma-screenshot-index.md` and `chroma-unknowns.md` into ordered work packages, prerequisites, exit criteria and risks.
**Hard constraints (apply to every phase):**
- Do not modify tweak source, app behaviour, build scripts, configuration, dependencies, Chroma components, the reconstruction gate, IPAs, signing or Git history for this research task.
- Do not copy compiled Chroma code, resources, icons or server content into Spotium unless the user supplies authorization and the project's replacement/evidence process is followed. The 1.2.0 kit is **not** a 1.3.0 implementation.
- Do not weaken, bypass, remove, spoof or reimplement Chroma Plus gates, server checks or Spotify Premium checks. Do not unlock Spotify features, remove ads or download tracks.
- Do not claim runtime parity from class, file or preference names. Runtime must be verified on a signed device in a later task.
- Do not build, sign, install, generate or modify an IPA until the user explicitly asks for that step.
- Start implementation only after research and screenshot review are complete (user instruction).

## 1. Current position

| Fact | State |
|---|---|
| Feature inventory | 85 features in 7 areas, each with status, confidence, subscription field and evidence |
| Research statuses | 46 `DOCUMENTED`, 34 `OBSERVED` (official homepage demo/clips only), 2 `INFERRED`, 3 `CONFLICTING`, 0 `UNKNOWN` (Phase 3: 23 features upgraded via official clips) |
| Screenshots | 0 real-device screenshots received; 56 rows prepared and pending (`PENDING_SCREENSHOT`); folder `docs/research/chroma/screenshots/` is empty. Visual references: 44 Desktop files inspected (31 official clips, 13 unconfirmed stills; 2 duplicates); 25 rows have visual reference evidence (14 `EVIDENCE_FOUND`, 10 `PARTIAL_EVIDENCE`, 1 `SUPPLEMENTARY_EVIDENCE`), 31 `NOT_FOUND`; 24 of 80 screens have visual refs |
| Chroma 1.3.0 materials | Compiled C13 beta.4 IPA only (reference, unchanged); no source, no kit |
| Supplied kit | 1.2.0 / Spotify 9.2.4; 5 of 54 members match C13; not usable as a 1.3.0 base |
| Spotium baseline | 9.2.4 source (335 files; 142 classes in test IPA), unverified on 9.2.8, 0 Chroma Plus gates |
| Matrix snapshot (85 IDs) | 34 `EXISTS_IN_CHROMA`, 22 `PARTIAL`, 12 `CONFLICT`, 7 `UNKNOWN`, 6 `SHARED`, 4 `MISSING_IN_SPOTIUM` (+ Spotium-only features listed separately) |
| Reconstruction gate | Existing gate (`scripts/verify-reconstruction.py`) is unchanged; no candidate IPA exists; status from prior work remains BLOCKED (exit 5) |

## 2. Prerequisites and inputs (must be in place before any build work)

| # | Prerequisite | Needed for | If missing |
|---|---|---|---|
| P-1 | **Authorized Chroma 1.3.0 source or kit + written permission** for the target build (beta.4 / stable; Spotify 9.2.8) | Any faithful reconstruction of compiled-only features, AutoMix helpers, extensions, icon payload, Plus gates, server contracts | Stop after Phase 0. Do not copy C13 binaries or fabricate substitutes and call it parity |
| P-2 | **Resolution of the 1.3.0 version/target question** (U-01, U-02): which Spotify version(s), which 1.3.0 build is the reference | Base IPA, hook compatibility, test matrix | Treat C13 beta.4 / 9.2.8 as the only confirmed target for planning; keep 9.2.4 out of parity claims |
| P-3 | **Real-device screenshots of Chroma 1.3.0** mapped in `chroma-screenshot-index.md` | Confirming UI, labels, navigation, free/Plus states, resolving U-03/U-05/U-06/U-07/U-09/U-12/U-13/U-15/U-16/U-19/U-20 | UI work packages stay unverified; research status stays DOCUMENTED/OBSERVED(official clips only) until real-device captures exist |
| P-4 | **Clean Spotify 9.2.8 base IPA matching the project's allowed inputs** and a working build/signing setup | Compiling and running any candidate | Planning only |
| P-5 | **Signed test device** (plus optionally a Chroma Plus account and a Spotify Premium account, used legitimately without bypass) | Runtime verification of Plus/Premium gates, playback, audio, extensions | Static checks only; no runtime claims |
| P-6 | **Server-side agreements/access** for chroma.pw-backed features (Hub, Looks, timing sharing, Ambient catalog, Live, Themes, recognition, rhymes, logo-shader compile, account/Plus, backup, updates) | Any server-backed feature beyond the local UI shell | Mark those features `MISSING_IN_SPOTIUM`/blocked; do not stub and call parity |
| P-7 | **Licence/provenance clearance** for every reused PwEevee/Taurus/third-party file (only the ten owner-authorized adapted PwEevee files are currently in Spotium) | Spotium/PwEevee integration group | Keep held/excluded modules out |
| P-8 | **Existing project validation preserved** (reconstruction gate, branding audit, harness tests, reference hashes) | Every phase exit | Phase cannot exit |

**Stop conditions (halt and report, do not work around):** no authorized 1.3.0 materials when reaching a compiled-only item; a request or temptation to disable a gate; missing server access; unsigned/unverifiable build; gate or branding failure that cannot be fixed legitimately; any need to alter reference artifacts or Git history.

## 3. Phases and work packages

Each work package lists the feature IDs (`chroma-feature-inventory.json`), dependencies, exit criteria and verification method. Feature IDs marked `EXISTS_IN_CHROMA`/`MISSING_IN_SPOTIUM`/`PARTIAL`/`CONFLICT` in `chroma-feature-matrix.md` indicate current Spotium coverage before work starts.

### Phase 0 — Research close-out (current deliverable; no app changes)

| Package | Scope | Deliverable | Exit criteria | Verification |
|---|---|---|---|---|
| WP-0.1 | Finalise this eight-file research set | `outputs/chroma-*` docs | All 8 files exist, JSON valid, IDs/counts consistent, branding audit passes, reference hashes unchanged, app source untouched | Automated consistency check; `git status`; `shasum -a 256` on reference artifacts |
| WP-0.2 | Screenshot intake | Updated `chroma-screenshot-index.md` | User provides screenshots; each mapped row filled from the image; statuses updated only where visually supported | Review of index rows; unknowns marked answered |
| WP-0.3 | Open-question review | Updated `chroma-unknowns.md` | User/maintainer answers or accepts U-01, U-02, U-04, U-18; UI questions resolved from screenshots | Traceable citations in docs |
| WP-0.4 | Planning confirmation | This roadmap reviewed by user | User confirms target (1.3.0 beta.4 / Spotify 9.2.8) and next step | Written user approval before Phase 1 |
| WP-0.5 | Desktop visual evidence intake and reconciliation (Phase 3, completed 21 Dec 2026) | Updated screenshot index (56 rows), 80-screen hierarchy, 85-feature visual evidence, 24-source register, unknowns U-25..U-29, UI spec §9, gap analysis §11, new analysis doc | Desktop folder inspected read-only; 44 visual files mapped (`CH-VR-001..044`); JSON valid, IDs/mappings consistent; no runtime/implementation claims | Validation checks and preservation confirmation (see `docs/research/chroma/chroma-ui-evidence-analysis.md`) |

**Phase 0 exit gate:** research complete and screenshots reviewed (or their absence explicitly accepted); no implementation started before this.

### Phase 1 — Authorization, baseline inputs and design lock

| Package | Feature IDs | Work | Depends on | Exit criteria | Verification |
|---|---|---|---|---|---|
| WP-1.1 | All | Obtain P-1/P-2 materials; record hashes, licence/permission terms, allowed use | WP-0.4 | Written authorization and artifacts stored per project rules; 1.3.0 source/kit baseline identified | Inventory of authorized inputs with hashes |
| WP-1.2 | All | Build/obtain clean Chroma 1.3.0 + Spotify 9.2.8 baseline per project process | WP-1.1 | Baseline reproduces C13 reference component inventory (230 expected Chroma components = 225 added + 5 changed stock, 7 extensions, helper dylibs, icon payload) as classified in `outputs/chroma-1.3.0-component-preservation-report.md` | Component/hash reconciliation against `outputs/chroma-1.3.0-component-inventory.json`; existing gate run honestly |
| WP-1.3 | All | Freeze label/copy/settings dictionary from screenshots + authorized source (replace string-based guesses) | WP-0.2, WP-1.1 | Settings/label glossary for 85 IDs; conflicts U-03/U-05/U-06/U-07/U-09/U-12/U-13/U-19/U-20 closed or explicitly outstanding | Review against screenshots and strings |

### Phase 2 — Core interface and settings parity

| Package | Feature IDs | Work | Depends on | Exit criteria | Verification |
|---|---|---|---|---|---|
| WP-2.1 | CH-MI-01, 02, 03, 07, 08, 09, 10, 11, 12, 13, 15, 16, 17, 18, 19, 20, 21 | Preserve/verify redesigned UI, native look, settings, Home, Search, Library, playlist/album/artist/profile pages, queue/devices, iPad/iPhone Duo layouts, app language, welcome tour, animations | WP-1.2 | Baseline UI features present and render on 9.2.8; 1.3 changes (Liked Songs blue look CH-MI-14, playlist search CH-MI-11, artists/albums rows and sources CH-MI-12/13, player drawing CH-MI-21) match screenshots | Real-device visual comparison against screenshot index rows CH-SS-001, 009, 010, 035, 036, 037, 038, 042; existing gate; no class-name-only claims |
| WP-2.2 | CH-MI-06, CH-MI-07, CH-AC-15 | Tab bar, editor, mini player, tab-bar shaders/HDR, tab bar taps link (CH-MP-14) | WP-2.1 | Free tab bar/editor/mini player behave as 1.3.0; shader/HDR gated by Plus; tap option present | Screenshots CH-SS-008; runtime with/without Plus |
| WP-2.3 | CH-AC-01, 02, 03, 04, 05, 06, 07, 17 | Themes/light theme, accent, AMOLED, Liquid Glass controls, app fonts, alternate icons, player background, small appearance options | WP-2.1 | Theme/light behaviour matches copy and screenshots; Plus gate on applying preserved; 41 icon looks preserved | Screenshots CH-SS-005/009/038; gate; runtime free vs Plus |
| WP-2.4 | CH-AC-08, 09, 10, 11, 12, 13, 14, 16 | Animated covers/artwork, own covers/clips/sharing, logos/logo editor/effects, Looks, lock-screen styles, lyric looks/shaders, player shaders/Visualizer/HDR, shader authoring | WP-1.1, WP-2.3, server access for sharing/Looks/logo compile | Local cover/logo/shader features work; Plus gates preserved; server features work only if access is authorized, else reported blocked | Screenshots CH-SS-006/007/011/019; runtime; no fake server |

### Phase 3 — Lyrics, singing aids and timing

| Package | Feature IDs | Work | Depends on | Exit criteria | Verification |
|---|---|---|---|---|---|
| WP-3.1 | CH-LS-01, 02, 03, 04, 05 | Karaoke word display, lyrics sources/picker, translation (Musixmatch + user Gemini key), pronunciation/romanization/RTL, Genius line meanings | WP-1.2; resolved U-05 | Source sheet, word timing merge, translation, pronunciation, meanings match 1.3.0; source order/defaults documented | Screenshots CH-SS-019/020/021/022; runtime network/offline |
| WP-3.2 | CH-LS-06, CH-LS-07, CH-AC-13 | Lock-screen lyrics, landscape player, lyric looks/looks settings, lock-screen styles integration | WP-2.4, WP-3.1 | Lock-screen lyrics/landscape layouts match 1.3.0; Plus gates preserved; no conflict with Spotium additions (WP-6.x) | Screenshots CH-SS-007/024/025; runtime |
| WP-3.3 | CH-LS-08, 09, 10 | Imported lyrics, automatic word timing/Sync and Share, rhyme highlighting | WP-3.1, server access for timing/rhymes, timing model | Imported lyrics and any Plus-gated action match evidence (U-19); word timing model and Sync and Share work with authorized server; rhymes English-only | Screenshots CH-SS-021/023; runtime with/without Plus; server contract test |

### Phase 4 — Audio, playback and singing (music)

| Package | Feature IDs | Work | Depends on | Exit criteria | Verification |
|---|---|---|---|---|---|
| WP-4.1 | CH-MP-01, 02, 03, 04, 05, 06, 07 | Audio effects engine/controls, effect files, presets, AutoEq, speed/pitch/reverb, per-song/per-output settings, volume/output controls | WP-1.2; resolved U-12/U-16 | Effects, files, presets, AutoEq, speed/pitch behave on 9.2.8; Plus gates preserved; free/Plus scope documented | Screenshots CH-SS-012/013/014/015; audio measurements/device listening; runtime |
| WP-4.2 | CH-MP-08 | AutoMix with byte-identical helper dylibs, Spotify Premium gating | WP-1.2; resolved U-10 | Transitions and crossfade behavior match reference; Premium-only restriction preserved; no legacy flag misuse | Runtime with Spotify Premium (with/without Plus), without Premium; helper hash checks |
| WP-4.3 | CH-MP-09, 10, 11 | Sing, stem mixer, Stage/spatial voice, 1.3 model choices (Sing along/Stem mixer, Studio), player bottom button, fade-in while preparing | WP-1.2; device models; Plus/Gemini keys per copy | Sing/stems/Stage work with authorized models on supported iOS/device; Plus gates preserved; stem list matches screenshots (U-06) | Screenshots CH-SS-016/017; runtime on device with/without Plus; model download flow |
| WP-4.4 | CH-MP-12, 13, 14 | Local files (Your Files, tags, stock share extension), sleep timer, Vibrations/Music Haptics/Tab bar taps | WP-1.2; resolved U-19 | Local files behaviour matches 1.3.0; stock 9.2.8 extension preserved; timer options/fade work; haptics/taps match settings | Screenshots CH-SS-018/025/039; runtime |

### Phase 5 — Discovery, extra features and extensions

| Package | Feature IDs | Work | Depends on | Exit criteria | Verification |
|---|---|---|---|---|---|
| WP-5.1 | CH-DA-01, 02, 03, 04, 05, 06, 07 | Music Recognition, Ambient sounds, Recaps, Listening stats, Playlist games, Podcasts/audiobooks, AI content marker | WP-1.2; server access (recognition history, ambient catalog), resolved U-07/U-20 | Each feature matches 1.3.0 UI and behaviour; local stats remain local; Plus gates preserved; games rules confirmed | Screenshots CH-SS-026–030, 042; runtime |
| WP-5.2 | CH-EI-01, 02, 03, 10 | Open in Chroma Safari extension, Live Activity (3 views + actions), Shortcuts/Action Button/Control Center, AirPods/head gestures | WP-1.2; devices (AirPods, iOS 17/18) | Extensions compiled to 1.3.0 behavior with correct bundle IDs/actions; Live Activity views/actions match; Shortcut actions and Plus states match; gestures train/use works | Screenshots CH-SS-025/031/033/041; device runtime; extension plist/metadata check |
| WP-5.3 | CH-EI-04 | Chroma Live Web Player | Server access to `/api/app/live/*`, Plus | Phone opens session; browser shows lyrics/cover/artwork; who-can-open/control settings work; no audio streamed | Screenshot CH-SS-032; cross-device browser test; runtime |
| WP-5.4 | CH-EI-05, 06, 08, 09, 11 | Problem/crash reports, updates/What's New, Discord linking, hardware keyboard, compatibility guards | WP-1.2; account backend; resolved U-01 | Reports flow as documented; update check/What's New works; Discord link flow seen; keyboard shortcuts and guards behave as evidence allows | Screenshots CH-SS-034/042; runtime; network observation with consent |

### Phase 6 — Account, Chroma Plus and privacy

| Package | Feature IDs | Work | Depends on | Exit criteria | Verification |
|---|---|---|---|---|---|
| WP-6.1 | CH-AS-01, 02, 03, 04, 05 | Account/sign-in, Plus membership/pass, devices/data rights, support sheet, privacy/usage controls | WP-1.2; authorized chroma.pw backend access and payment links | Account, pass display, device management, Plus checks and privacy toggles match reference; **all Plus gates enforced, none bypassed**; 14-day offline behavior preserved | Screenshots CH-SS-002/034; runtime signed-out/account/Plus; gate call-site audit (103 in C13 reference) |
| WP-6.2 | CH-EI-07 | Settings backup/export/import/reset | WP-6.1 | Cloud backup/restore (Plus) and local export/import/reset match reference, including presets in backup | Runtime; data comparison; screenshots CH-SS-001/002 |

### Phase 7 — Spotium / PwEevee integration (additive features and conflict resolution)

Do this only after the Chroma 1.3.0 baseline and phases above are stable. Integrate **one group at a time in source**, recompiling for 9.2.8, with the conflict register in `chroma-feature-matrix.md` §5 as the checklist.

| Order | Group | Feature IDs / modules | Conflict to resolve first | Exit criteria | Verification |
|---|---|---|---|---|---|
| 7.1 | Branding and attributions | All user-facing copy/artwork; CH-AC-06 icons | `SGPrimaryIconLook`/icon IDs/branding vs Chroma 41-look system | Approved Spotium branding applied where required; Chroma attribution, licences, third-party credits, all 41 looks and internal IDs preserved | Branding audit; icon/gate manifest; screenshots |
| 7.2 | Extensions unified | CH-EI-01, CH-EI-02, CH-EI-03, CH-MP-13, CH-LS-07, CH-EI-10 | Links appex, Live Activity appex, `SG*` vs `Spotium*` App Intents, `SGSleep*` vs `SleepTimer`, `SGRLandscapeLyricsController`, `SGHead*` | One Links appex, one Live Activity appex, one App Intents set, one sleep timer, one landscape controller, one head-gesture system; Chroma gates preserved unless user explicitly changes them | Build + plist/metadata diff; device runtime; screenshots |
| 7.3 | Audio/DSP merge | CH-MP-01–04 | `SGDSP*` engine/preset store | One DSP engine with Chroma features + owner-authorized PwEevee presets/AutoEq/balance; no duplicate classes; Plus gates preserved | Compile/link check; runtime audio tests; gate |
| 7.4 | Lyrics additions | CH-LS-02, 03, 04, 08 | Translation providers/saved translations; imported LRC; Romanise/delay | Chroma lyrics/translation/timing preserved; Spotium LRC provider, saved translations, romanization, delay integrated additively; no claim of on-device translation | Runtime and screenshots |
| 7.5 | Local Files merge | CH-MP-12 | `SGLocal*`/`SGRLocal*` tags/library vs Spotium browser/import | One Local Files implementation preserving Chroma tags/share/stock extension and Spotium browser/import/LRC; no duplicate hooks | Compile; runtime import/tag/share tests |
| 7.6 | Web Player separation | CH-EI-04 + Spotium LAN Web Player | `SGWebPlayer*` prefix/keys/entry points | Chroma Live preserved; Spotium LAN Web Player works as a distinct feature with disambiguated classes/keys; both settings entries exist | Compile; cross-device tests; no notification collisions |
| 7.7 | Privacy/AdBlock additive | CH-AS-05 + Spotium AdBlock/Privacy | Settings pages/keys | Spotium adblock/privacy pages integrated without touching Chroma Plus, account or server checks | Runtime; static hook audit on 9.2.8 |
| 7.8 | Covers/artwork/lock styles/fonts/visualizer holds | CH-AC-05, 08–14 | PwEevee held modules (not owner-cleared/9.2.8-unverified) | No held PwEevee module imported unless cleared; Chroma implementation preserved | Licence/ownership check; compile; runtime |
| 7.9 | Optional additions (held) | Alpha index, Connect/Concerts, haptics extras, navigation extras, motion extras | PwEevee-only modules | Only individually approved, cleared, 9.2.8-tested additions; otherwise remain held/excluded | Decision record; tests per addition |

### Phase 8 — Verification against Chroma, gate and release readiness

| Package | Work | Depends on | Exit criteria | Verification |
|---|---|---|---|---|
| WP-8.1 | Run existing reconstruction gate against the candidate build | Phases 1–7 | Candidate passes `scripts/verify-reconstruction.py --candidate …` with every component classified preserved/replaced-with-evidence/justified removal; no gate weakening | Gate output recorded; exit status 0 |
| WP-8.2 | Real-device runtime verification on Spotify 9.2.8 | Signed device, accounts (used legitimately) | Every feature has runtime evidence or is explicitly listed as blocked/unsupported; free vs Plus vs Premium behavior confirmed | Device test record mapped to feature IDs and screenshot IDs |
| WP-8.3 | Screenshot comparison and documentation refresh | WP-8.2 | Research docs updated with observed screenshots/runtime results; conflicts closed or recorded; no parity claim beyond evidence | Updated `chroma-screenshot-index.md`, `chroma-unknowns.md`, inventory, matrix, research |
| WP-8.4 | Release readiness | User instruction | Only on explicit user request; signing/release steps are outside this planning document | User approval |

## 4. Conflict-resolution order (must be settled before dependent work)

1. **Version/target and authorization** (U-01, U-02, U-04) — nothing compiled-only can start before these.
2. **Extension identities** (Links appex, Live Activity appex, App Intents, sleep timer) — decide one source-built extension each, preserving Chroma actions and gates.
3. **Core engine identities** (`spotifyglass.dylib`, `SGDSP*`, `SGLocal*`, `SGWebPlayer*`, `SGRLandscapeLyricsController`, `SGHead*`, `SGLook*`) — rename/namespace or merge deliberately before adding features.
4. **Icon/branding identity** (`SGAppIcon*`/`SGPrimaryIconLook`/`SGPrimaryIcon` vs Spotium icons/branding) — replacement records and attribution.
5. **Server-gated features** (Hub/Looks/timing/Ambient/Live/Themes/logo compile/recognition/rhymes/account/Plus) — must use authorized server access or remain blocked; no fake parity.
6. **Gating decisions for merged Spotium features** (head gestures free vs Plus, landscape free vs Plus, sleep timer Plus scope, DSP Plus scope) — explicit, documented, consistent with Chroma terms; never bypass.
7. **Held PwEevee modules** — keep out unless licence, ownership and 9.2.8 compatibility are separately cleared.

## 5. Risk register

| Risk | Likelihood / impact | Mitigation |
|---|---|---|
| No authorized Chroma 1.3.0 source/kit or permission | High / blocks most features | Keep Phase 0 planning; request materials/permission; never copy compiled code |
| Spotify 9.2.8 private-hook mismatches with 9.2.4-based Spotium code and PwEevee files | High / breakage, crashes | Baseline on 9.2.8 first; verify each hook; runtime tests; do not assume compatibility |
| Server-backed features unavailable or entitlement checks unverified | High / feature gaps | Treat as blocked until authorized server access; do not stub or bypass |
| Accidental gate removal or plan spoofing during merge | Medium / policy and legal violation | Gate call-site audit before each merge; code review; no edits to account/Plus/Premium checks |
| Class/symbol collisions (`SGDSP*`, `SGLocal*`, `SGWebPlayer*`, `SGHead*`, `SGSing*`, `SGRLandscapeLyricsController`) | High / link errors, wrong behaviour | Resolve in order §4; one implementation per class; compile/link checks |
| Extension identity duplicates (Links, Live Activity) | High / install failure or wrong widget | One source-built extension each; manifest/plist checks; device install test |
| Icon/branding conflict with Chroma's 41 looks and attribution | Medium / branding-audit failure or lost looks | Preserve IDs/looks; replacement manifest; branding audit; attribution retained |
| Model/licence problems for Sing, stems, word timing, AutoMix, PwEevee modules | Medium–High / legal risk | Authorized models/helpers only; keep held modules out; record provenance |
| Static-only assumptions become false at runtime | High / false parity claims | Screenshot review + runtime verification on device before parity claims; gate |
| Reference artifacts or gate accidentally modified | Low / serious process violation | Read-only reference use; recheck SHA-256 and `git status`; never edit gate |

## 6. Definition of done for "Chroma 1.3.0 parity"

A feature counts toward parity only when: (1) an authorized baseline source/component exists, (2) it is present in a candidate build that passes the existing reconstruction gate, (3) it is verified at runtime on Spotify 9.2.8 against real Chroma 1.3.0 evidence including real-device screenshots from `chroma-screenshot-index.md`, (4) its subscription gate matches Chroma's documented behaviour without bypass, and (5) unresolved conflicts/unknowns are either closed or explicitly listed as unsupported with user agreement. Until then, its matrix status remains `EXISTS_IN_CHROMA`, `PARTIAL`, `CONFLICT`, `UNKNOWN` or `MISSING_IN_SPOTIUM` as recorded, and no parity is claimed.

## 7. Explicit non-actions for this task

This roadmap does **not** authorize or perform: tweak source edits, app behaviour changes, build script/configuration/dependency changes, Chroma component replacement or removal, reconstruction-gate edits, IPA generation/modification, signing/installation, Git commits/pushes/tags/releases, validation weakening, or invented source/binary components. **No implementation starts until the research and screenshot review are complete and the user gives a new instruction.**


---

## 8. Phase 2 addendum (21 December 2026)

Phase 2 added the deeper technical/visual specification set and did not change the roadmap's planning-only status or constraints. New and updated inputs:

| Input | Use in this roadmap |
|---|---|
| `chroma-ui-specification.md`, `chroma-screen-hierarchy.json` | Phase 2 snapshot (superseded by §9: 80 screens, 56 rows): 78-screen hierarchy, all paths inferred; 53 screenshot rows (CH-SS-001..053) cover all 85 features; screenshots folder is `docs/research/chroma/screenshots/` (empty). |
| `chroma-component-architecture.md` | Component ownership/provenance, C12→C13 measured deltas (+190/−26 classes; 731/658 keys; 23 new `/api` paths), kit icon revalidation (11/11 non-icon match; 0/42 icon mismatch, protected payload not decoded). Strengthens WP-1.1/WP-1.2/Phase 7/8 inputs. |
| `chroma-source-analysis.md` | Public source is 0.22.0/0.23.0-beta only; tags v1.2.0 etc. point to `425d68b`; no 1.3.0 source. Confirms P-1 and the base-vs-1.3 separation for all phases. |
| `spotium-v4-architecture-proposal.md` | Proposed module ownership, compatibility strategy, extension lifecycle, PwEevee preservation rules, gating decisions to settle before Phase 2/7. |
| `spotium-v4-gap-analysis.md` | Stricter v4 statuses (0 `VERIFIED_IMPLEMENTED`; 6 `IMPLEMENTED_UNVERIFIED`; 22 `PARTIAL`; 9 `MISSING`; 12 `CONFLICT`; 29 `BLOCKED`; 7 `UNKNOWN`), sub-capabilities, five readiness matrices, blockers list. |
| `spotium-v4-test-plan.md` | 22 static, 41 runtime, 20 visual planned tests; all actual results `NOT RUN`; every feature covered. Used in Phase 8 and each phase exit. |
| `chroma-evidence-register.json` | Phase 2: 23-source traceability register (now 24 with S24, §9); all claims cite S-IDs or local paths. |

**Corrections carried into this roadmap (details in `chroma-research.md` §8):** Patreon public title "Chroma 1.3.0 is out" (index date 17 Dec 2026; body locked) exists; screenshot folder is `docs/research/chroma/screenshots/` and rows are 53; icon mismatch cause narrowed; stricter v4 statuses; test-plan has 0 verified features. U-01/U-02/U-04/U-11 remain open; no implementation may start until authorization, screenshots and user instruction exist.

**Added open decisions before Phase 1/2:** (1) Chroma 1.3.0 authorization/source; (2) Spotify target 9.2.8 vs 9.2.4; (3) gating choices for merged Spotium features (head gestures, landscape, sleep timer); (4) server access agreement; (5) branding vs Chroma attribution scope; (6) PwEevee held-module exceptions. See `spotium-v4-architecture-proposal.md` §9.

---

## 9. Phase 3 visual evidence addendum (21 December 2026)

The Desktop reference folder `/Users/codeboy2012/Desktop/PwEevee UI's` (S24) was inspected read-only. It contains 51 files (0 subdirectories; 980,285,926 B): 31 official chroma.pw homepage MP4 clips (each SHA-256-equal to the live file), 13 device-framed WebP stills (11 unique; provenance unconfirmed), 5 IPA variants, 1 kit ZIP and `.DS_Store`. The intake adds visual evidence without authorizing implementation or changing any gate.

| Roadmap item | Phase 3 effect |
|---|---|
| WP-0.1 / WP-0.5 research set | Expanded and reconciled: 24 sources (S24 added), 44 visual references (`CH-VR-001..044`), 80 screens (CH-SCR-079/080), 56 screenshot rows (CH-SS-054..056). |
| WP-0.2 screenshot intake | Still open for real-device captures (0/56). Reference evidence is annotated separately: 14 `EVIDENCE_FOUND`, 10 `PARTIAL_EVIDENCE`, 1 `SUPPLEMENTARY_EVIDENCE`, 31 `NOT_FOUND`; 24/80 screens have visual refs. |
| WP-0.3 open questions | Added U-25 (WebP provenance), U-26 (Desktop IPA variants), U-27 (Spatial voice vs Stage), U-28 (`speed-pitch.webp` mismatch), U-29 (Live Activity queue/timer panel); updated U-08, U-13, U-15, U-16, U-19, U-20. U-01/U-02 remain open. |
| WP-1.3 label/copy/settings dictionary | Use observed labels from official clips (Appearance accent/top edge/app icon/font/glass, Audio effects cards, presets, AutoEq, Tab bar, Vibrations, Spatial voice, App language, Listening stats, lock screen) as the starting glossary; still require real-device confirmation and source authorization. |
| Phase 2 UI packages (WP-2.1–2.3 etc.) | Acceptance checks gain concrete Chroma visual requirements (e.g. tab-bar preview options, inline font cards, Audio effects card order/controls, preset detail Apply→Applied, preset-per-output row, EQ 15-band control, `All icons 35` vs 41 compiled). These remain unverified until a device build is tested. |
| Phase 2 path assumptions | 72 `INFERRED_UNCONFIRMED`, 5 `PARTIALLY_OBSERVED`, 2 `OBSERVED` (CH-SCR-034, CH-SCR-080), 1 `OBSERVED_INLINE` (CH-SCR-035). Do not promote other paths without evidence. |
| Implementation status | Unchanged: 0 `VERIFIED_IMPLEMENTED`; v4 counts remain 6/22/9/12/29/7. No Spotium source change, build, IPA, signing, gate change, commit or push. |

**Updated priorities before Phase 1/2:**
1. Obtain real-device Chroma 1.3.0 screenshots for the highest-priority rows in `docs/research/chroma/chroma-ui-evidence-analysis.md` §8 (Settings root, Account/Plus, Themes/light mode, Looks, lock-screen styles picker, speed/pitch/reverb, Stem mixer/Stage, lyrics sources, Sing models, Player settings, Live Activity/Dynamic Island, Home/Search results, icon picker count, font import, iPad/Duo).
2. Resolve U-26 (which Desktop IPA/build is canonical) and U-04/P-1 (authorized 1.3.0 source/kit + permission); the 1.2.0 kit copy in the Desktop folder is identical to the workspace kit and not a 1.3.0 base.
3. Treat the 13 WebP stills as unconfirmed local references (U-25) until provenance is supplied; never use them as official evidence or reusable assets.
4. Keep Plus/Premium/server gates untouched; no visual reference shows a free/Plus gate state, so gating decisions remain blocked on real-device/authorized evidence (U-09, U-12, U-19).
5. Do not reuse Chroma artwork, protected icon payload or compiled code; the reconstruction gate remains BLOCKED and unchanged.

## Phase 5 addendum — next implementation milestones (21 December 2026)

Pixie Download Manager is now integrated at source level and applied by default in the pipeline;
the Chroma 85-feature disposition is in `outputs/phase5-chroma-disposition.json`.

1. **Device verification of the Pixie build** (blocked: no signing/install; do not use signing
   credentials): test settings page, player Download row, artist picker, account-attribute and
   offline-backup hooks, offline lyrics, export/sharing/devices on a signed experimental build.
2. **Licence decision** (blocked on owner/legal): reconcile GPL-3.0 Pixie/Vitrine host code with
   Spotium's tracked PolyForm Strict LICENSE before distributing a Pixie-bearing IPA.
3. **Chroma parity merges where source exists (GPL-3.0 Vitrine / Spotium):** start with the 34
   incomplete/conflict Spotium entries and the Vitrine-reusable modules (settings search, fonts,
   languages, backup, updates, diagnostics, environment checks, lyrics sources); keep one hook and
   one state owner per capability.
4. **Missing/reconstructable set (10):** implement from documented behaviour/tests only after the
   foundation gate can pass for a legitimate base; no compiled Chroma reuse.
5. **Blocked Chroma sets (24 + 3 target-incompatible + 7 unknown):** require authorized Chroma
   source/server contract/models, or explicit 9.2.8 compatibility adapters; record evidence per
   executable UUID/pattern/class before claiming support.
6. **Foundation gate:** remains blocked for stock and compiled-only Chroma bases; do not bypass.
   Next valid canonical build requires an authorized, complete source foundation.
