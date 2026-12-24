# Spotium v4 — Deep Branding Audit and Cleanup

Date: 21 December 2026. Working tree only. Nothing was committed, pushed, published or released.

## 1. Discovered legacy identities and related names

| Identity / variants | What it is / belongs to | Current status |
|---|---|---|
| **Chroma** — `Chroma`, `CHROMA`, `Chroma Plus`, `Chroma Glass`, `Chroma Liquid`, `Disco Chroma`, `Spotify Chroma`, `chroma.pw`, `chromaHDR()`, `chroma_needs_plus.label`, `.chroma.settings` | Upstream project Spotium grew from, its domain and related feature/icon names | Historical/attribution only in text. Five original Chroma icon files and two old Chroma IPAs remain on disk, excluded from or outside the current product. `chroma.pw/patcher.mjs` remains an external build dependency. |
| **Spoti.pw** — `spoti.pw`, `SpoTi.pw`, `spotipw`, `spotipw.*`, `com.spotipw` | Upstream repository/domain, persisted folder name, preference-key prefix and Debian package ID | Compatibility identifiers retained; one user-facing path sentence removed. |
| **spot.pw** | Old/ambiguous domain spelling; one historical `Spot.pw-style` note | Historical text only; not used as a current domain. |
| **PwEevee** — `PwEevee`, `PWEEVEE_VERSION`, `PwEeveeComponents`, `pweeee` typo in feed IDs, historical `pweevee.net` e-mail domain | Previous repository/product identity and current GitHub repository name until transition; bugs/email/branches in Git history | Current GitHub URLs, provenance comments, legal text, historical records and persisted feed IDs retained. |
| **EeveeSpotify** — `EeveeSpotify`, `EeveeSpotify 7.0.0`, `EeveeSpotifyv7.0.0.ipa`, `EeveeCustom`, `EeveeSpotifyAnime`, `Eevify` | Earlier base mod, historical release entries, icon filenames/titles and upstream equalizer reference | Historical/attribution text retained. Three original icon files retained with neutral picker titles and stable alternate IDs. |
| **EeveeSpotifyReincarnated** | Named variant in the locked import plan | Historical documentation only (18 references, one file). |
| **Taurus** | Reference mod/source for ad-block and translation work | Four source provenance comments plus historical plan/record references; all retained for attribution. |
| **Tarnes** | Spelling variant checked during the audit | **0 references** in current text/paths, commit messages, remotes/branches or `git log -S Tarnes`; likely a misspelling of Taurus. |
| **SpotifyGlass** — `spotifyglass`, `SpotifyGlassLiveActivity`, `SpotifyGlassLinks`, `SpotifyGlassAppGroups`, internal `SG*` identifiers | Original internal tweak/extension namespace and persisted preference/log identity | Compatibility identifiers and generated extension names retained; no user-facing branding. |
| **Freebuff** — `Freebuff`, `.freebuff` | Freebuff Desktop workspace marker and work record | Tooling only; hidden folder and marker retained. |

**Other projects, developers and organizations found (not retired Spotium brands):**

- **skopevoj / Vojtěch Škopek** — upstream Chroma author; required copyright notice and README credit. Current references: `skopevoj` 146 in 6 files, `Vojtěch/Škopek` 12 in 3 files; retained.
- **CodeBoy2012 / codeboy2012** — current owner/maintainer (165 references in 25 files: repository URLs, CLA, package control, current links); not legacy.
- **Git-history-only identities:** `pweevee-site-bot`, `pweevee-stats-bot`, `pweevee-readme-bot`, `pweevee.net` (`admin@pweevee.net`), and contributor names such as BartolomeoRusso9, Throw/ThrowTop, Mehmet Emir Tursun, Hazel Rane. Preserved in history; no rewrite.
- **Third-party names in dependencies/attribution:** Pixie / Vitrine-Pixie (downloads engine named in legal/audit records; 22/22 historical references), JamesDSP (earlier audio-effects folder name; 6 references), AutoEq, LrcLib, Unison, WDL/EEL2/Cockos, FLEX/AutoFLEX/hopeless, cyan/Pyzule, Theos, libbs2b, Cloudflare, Apple and Spotify. These are external dependencies or attribution, not Spotium legacy branding.

## 2. Total references by identity

Method: `scripts/branding-audit.py` scans 700 text files and 993 path entries across the workspace, including hidden files and generated text outputs, excluding `.git`, build/dependency caches, binaries, `.signing.env`, the audit script and its own report/inventory. Totals below are **current workspace findings** plus the one user-facing sentence removed during cleanup.

| Identity | Text occurrences | Text files | Legacy-named paths | Removed during cleanup | Total discovered |
|---|---:|---:|---:|---:|---:|
| EeveeSpotifyReincarnated | 18 | 1 | 0 | 0 | 18 |
| EeveeSpotify | 109 | 16 | 3 | 0 | 112 |
| PwEevee | 741 | 32 | 0 | 0 | 741 |
| Spoti.pw | 253 | 27 | 1 | 1 | 255 |
| spot.pw | 1 | 1 | 0 | 0 | 1 |
| Chroma | 560 | 15 | 8 | 0 | 568 |
| Taurus | 507 | 7 | 0 | 0 | 507 |
| Tarnes | 0 | 0 | 0 | 0 | 0 |
| SpotifyGlass | 576 | 128 | 6 | 0 | 582 |
| Freebuff | 2 | 2 | 1 | 0 | 3 |
| **Total** | **2,767** | | **19** | **1** | **2,787** |

The complete per-finding inventory (path, line, exact matched text, context, classification, action and reason) is in `outputs/branding-audit-inventory.tsv` (2,786 current rows).

## 3. Classification of findings

| Category | Text | Paths | Removed | Total | Action / purpose |
|---|---:|---:|---:|---:|---|
| Obsolete branding | 0 | 11 | 0 | 11 | Original Chroma/Eevee artwork, two old Chroma IPAs and one old Spoti.pw kit archive retained on disk but excluded from the product or not distributed. |
| User-facing legacy branding | 0 | 0 | 1 | 1 | Removed the `Documents/spoti.pw/Lyrics` sentence from the Imported LRC note. |
| Internal identifiers | 375 | 6 | 0 | 381 | `spotifyglass` keys, classes, log/notification names, extension build names, legacy icon keys and build scripts; retained. |
| Compatibility references | 205 | 0 | 0 | 205 | Current repository URLs, persisted `spoti.pw` paths, `spotipw.*` keys, `com.spotipw`, source-feed/news IDs, harness expectations and negative guards; retained. |
| Attribution and licensing | 26 | 0 | 0 | 26 | README/LICENSE/CLA/COMMERCIAL-USE credits, vendor EEL2 provenance, EeveeSpotify/PwEevee/Taurus provenance comments; retained. |
| Historical references | 2,159 | 1 | 0 | 2,160 | CHANGELOG, locked plan, CHROMA audit, implementation record, generated logs/reports and the CHROMA audit filename; retained. |
| External dependencies | 2 | 1 | 0 | 3 | `.github` `chroma.pw/patcher.mjs` fetch, `.freebuff` tooling marker folder/file; retained. |
| Uncertain findings | 0 | 0 | 0 | 0 | None requiring code action. |
| **Total** | **2,767** | **19** | **1** | **2,787** | |

**Roll-up requested by the brief:** obsolete **12** (11 retained legacy assets/artifacts + 1 removed UI reference), compatible/internal **586** (381 internal + 205 compatibility), attribution-related **26**, historical **2,160**, third-party/external **3**.

Notable individual findings outside the historical bulk:

- `tweak/Sources/Shared/LyricsSources/LocalLyricsPage.m:53` — `@"Files stay on this iPhone in Documents/spoti.pw/Lyrics. ..."`; user-facing legacy branding; **changed** to `Files stay on this iPhone in the Documents folder.`
- `tweak/Sources/Shared/AudioEffects/AudioEffectsFiles.m:61,76`, `AutoEq.m:101`, `LyricsSources/LocalLyrics.m:31`, `LyricsTranslation/SavedTranslations.m:18`, `LockScreenArtwork/SGArtworkFile.m:18`, `LocalFiles/LocalFiles.m:166,489` — persisted `spoti.pw` folder paths; compatibility; retained so existing imports, caches and covers survive.
- `tweak/Sources/App/About/About.h:40`, `Usage.m:21-22` — `spotipw.usage`, `spotipw.install`, `spotipw.asked`; compatibility; retained (deliberately outside the reset prefix).
- `tweak/control:1` — `Package: com.spotipw`; compatibility package ID; retained.
- `tweak/Sources/Settings/SGPageStyle.m:210`, `App/About/Update.m:12`, `App/About/Signing.m:15`, `LyricsSources/LrcLib.m:18` — `https://github.com/codeboy2012/PwEevee` URLs and User-Agent; current repository URL; retained until transition.
- `tweak/Sources/Shared/AdBlock/{AdBlock.h,AdBlock.m,AdServices.x}` and `LyricsTranslation/LyricsTranslation.m` — Taurus provenance comments; attribution; retained.
- `tweak/Sources/Shared/AudioEffects/{AudioEffectsPresets.h,AudioEffectsPresets.m,AutoEq.m,SGDSPBalance.m}`, `AudioEffectsPresetsPage.m`, `LyricsTranslation/*` — PwEevee provenance comments; attribution; retained.
- `README.md` / `LICENSE` / `COMMERCIAL-USE.md` — Chroma and Vojtěch Škopek credit and third-party table; attribution/licensing; untouched.
- `.github/workflows/build-ipa.yml:59` — `https://chroma.pw/patcher.mjs`; external dependency; retained until Spotium has its own patcher.
- `source-stable.json`, `source-beta.json`, `update.json` — current `codeboy2012/PwEevee` URLs and `pweevee`/`pweeee` feed identifiers (compatibility), plus historical old-release notes mentioning EeveeSpotify 7.0.0 (historical); retained.

## 4. Files changed and why

| File | Change |
|---|---|
| `tweak/Sources/Shared/LyricsSources/LocalLyricsPage.m` | Removed the legacy `Documents/spoti.pw/Lyrics` path from the user-facing Imported LRC note; internal storage path unchanged. |
| `scripts/app-icons.py` | Added neutral picker-title overrides for the three EeveeSpotify-era icon files (`EeveeCustom` → Sleeping Fox, `EeveeSpotifyAnime` → Anime Fox, `Eevify` → Sand). Originals, filenames and `SGAppIcon_<stem>` alternate identifiers are preserved; docstring updated. |
| `harness/icons/test.sh` | Updated stale real-library snapshot to current counts (82 discovered / 73 added / 9 skipped), repaired the absent synthetic `zxcvbn.png` fixture by generating it from an existing icon, and added checks for neutral titles and stable legacy alternate IDs. |
| `harness/branding/test.sh` | Added a guard that the Imported LRC page contains no legacy names and made the branding harness run `scripts/branding-audit.py --quiet`. |
| `scripts/branding-audit.py` | New repeatable audit tool: identity/variant detection, per-occurrence literal and display-metadata guards, explicit allow rules with categories/actions/reasons, filename scan, TSV inventory (including columns), nonzero exit on unexpected branding, and built-in negative/positive policy self-tests. |
| `SPOTIUM-IMPLEMENTATION-RECORD.md` | Appended the branding audit record (historical documentation). |
| `outputs/branding-audit.md` | This report. |
| `outputs/branding-audit-inventory.tsv` | Complete generated inventory of 2,786 current findings with path, line, column, match, context, classification, action and reason. |
| `outputs/Spotium-v4-test.ipa` | Rebuilt with the verification pipeline so the test IPA has the cleaned UI copy and neutral icon titles (155,270,196 bytes, SHA-256 `9a613853649ecd685626bb0ed3ac96bc3f08102559c6a95d4e4f8878fe863c00`). Earlier reports under `outputs/` describe the pre-cleanup build and were left untouched. |

Generated build outputs were refreshed by the verification pipeline run (not hand-edited): `out/SpotiumGlassAppGroups.dylib`, `out/extension/`, and `tweak/packages/com.spotipw_3.6.2_iphoneos-arm.deb`. Original `icons/` files, official Spotium assets, legal files and source JSON feeds were not changed.

## 5. References deliberately retained and why

- **Current repository location:** `https://github.com/codeboy2012/PwEevee` and its API/raw/star-history URLs stay until the planned repository transition. This includes README badges/links, CLA/COMMERCIAL-USE, GitHub templates/workflows, source metadata feeds and runtime links/User-Agent.
- **Persisted paths and preference keys:** `spoti.pw/...` folders, `spotipw.usage/install/asked`, `spotifyglass.*` keys/notifications/log domains and `com.spotipw` package ID are compatibility-sensitive; renaming would lose settings, imports, caches or package upgrades.
- **Internal and extension identifiers:** `SGCore`/SG classes, `SpotifyGlassAppGroups.dylib`, `SpotifyGlassLiveActivity.appex`, `SpotifyGlassLinks.appex`, `SGAppIcon_*` alternate IDs and `tweak/spotifyglass.plist` stay so extensions, saved selections and build scripts keep working.
- **Attribution and licensing:** Chroma / Vojtěch Škopek / `skopevoj/spoti.pw` copyright and credit, README licence notes, CLA/COMMERCIAL-USE, vendored EEL2 parser provenance, EeveeSpotify GPL table entry and equalizer reference comments, Taurus and PwEevee provenance comments. These were not rewritten or erased.
- **Historical records:** `CHANGELOG.md` (the largest cluster of old names), `LOCKED-FEATURE-IMPORT-PLAN.md`, `CHROMA-PLUS-FEATURE-AUDIT.md`, `SPOTIUM-IMPLEMENTATION-RECORD.md`, earlier `outputs/` logs/reports and old release notes in source feeds describe real past builds and decisions.
- **External dependencies:** `.github/workflows/build-ipa.yml` uses `https://chroma.pw/patcher.mjs`; `.freebuff/` is Freebuff Desktop workspace metadata. Neither is Spotium product branding.
- **Retained artwork/artifacts:** five Chroma icons stay untouched and excluded by `scripts/app-icons.py`; three EeveeSpotify-era icons stay untouched with neutral picker titles; old `out/chroma-*.ipa` and `out/spoti.pw-*.zip` remain as old generated artifacts to avoid destructive cleanup and are not current releases.

## 6. Compatibility migrations or aliases added

No preference-key, folder or package-identifier renames were made, so no key/path migration was needed or added. Existing compatibility behavior (including `AudioEffectsFiles.m`'s earlier `spoti.pw/JamesDSP` → `spoti.pw/Audio effects` adoption) is retained.

The icon cleanup uses a compatibility-preserving alias in effect: the original icon files and `SGAppIcon_EeveeCustom`, `SGAppIcon_EeveeSpotifyAnime` and `SGAppIcon_Eevify` identifiers stay stable for existing selections, while only their user-visible titles become neutral.

## 7. Assets inspected and changes made

- Scanned the icon library (`icons/`: 82 PNGs plus one JPEG), `assets/branding/` (official Spotium 1024 icon, 1200 banner, full `AppIcon.appiconset` with 18 sizes and `Contents.json`), `docs/icon.png`, `docs/media/` (11 images), `docs/screenshots/` (11 images), extension icons/previews and generated `out/` artifacts. Checked filenames, image metadata/embedded strings and visual contact sheets; no legacy brand text was found embedded in image data.
- Visual review found Chroma icons (already skipped), three Eevee/EeveeSpotify-era icons still offered in the picker, community artwork, official Spotium icons and current Spotium screenshots only. No image file was modified or deleted; the icon harness confirms original icon hashes are unchanged.
- Official Spotium icon/banner and README/docs screenshots were preserved. The three Eevee-era icons now show neutral titles in the generated catalog (verified in a fresh build). Chroma icons remain excluded from the catalog.
- After the rebuild, package/catalog checks on `outputs/Spotium-v4-test.ipa` confirmed 73 catalog icons, no legacy picker titles, the neutral titles and stable alternate IDs, the new Documents-folder dylib note present and the old `Documents/spoti.pw/Lyrics` sentence absent. Specific retained internal strings (`spoti.pw/Lyrics` path and current `PwEevee` URL) were checked; this was a targeted check, not a full string/OCR audit of every binary. Earlier manual scanning covered image metadata and embedded strings. No binary asset was edited directly.

## 8. Build and regression results

| Check | Result |
|---|---|
| `python3 -m py_compile scripts/branding-audit.py scripts/app-icons.py` | Passed |
| `python3 scripts/branding-audit.py --self-test` | **Passed** — 11 negative/positive policy bypass cases |
| `python3 scripts/branding-audit.py` | **PASS** — 0 unexpected occurrences; 2,767 text + 19 path findings, 2,786 inventory rows |
| `make -C tweak THEOS="$HOME/theos"` | **Passed** (rebuilt `LocalLyricsPage.m`, linked arm64 tweak, exit 0) |
| `sh harness/icons/test.sh` | **Passed** — 82 discovered / 73 added / 9 skipped; synthetic 7/2/5; 0 failures |
| `sh harness/branding/test.sh` | **Passed** — includes audit self-test, audit script and cleaned UI copy guard |
| `sh harness/regression/test.sh` | **Passed** — 0 failures |
| `sh scripts/check-layers.sh` | **Passed** |
| `scripts/pipeline.sh <base> --no-flex -o outputs/Spotium-v4-test.ipa` | **Pipeline exit 0** — rebuilt test IPA, 155,270,196 bytes, SHA-256 `9a613853649ecd685626bb0ed3ac96bc3f08102559c6a95d4e4f8878fe863c00`; 73 catalog icons, no legacy picker titles, titles Sleeping Fox / Anime Fox / Sand, stable alternate IDs, new Documents-folder note present, old `Documents/spoti.pw/Lyrics` sentence absent. |

Not rerun or not verified: full historical harness suite (pre-existing failures recorded earlier in `morph`, `player`, `update`; arm64 audio CLI not runnable on this host), device signing/install, and on-device UI. The rebuilt test IPA is ldid-fakesigned only; earlier reports under `outputs/` describe the pre-cleanup artifact and were not rewritten.

## 9. Remaining uncertain references

- **Tarnes:** no reference found anywhere (working tree, paths, commit messages, refs/remotes, history pickaxe). Treat as a spelling confusion with Taurus; no change.
- **Legal table paths:** `COMMERCIAL-USE.md` lists `extension/Downloads/` (Pixie/Vitrine-Pixie) and `vendor/eevee/com.eevee.spotify_*.deb`, which are absent from the current worktree. This is licensing/attribution text, outside branding cleanup; left untouched for owner review.
- **External patcher URL:** `https://chroma.pw/patcher.mjs` in `.github/workflows/build-ipa.yml` is a real upstream dependency, not a Spotium website. Retained until Spotium publishes its own patcher.
- **Old generated artifacts:** `out/chroma-1.2.0.ipa`, `out/chroma-1.3.0.ipa`, `out/spoti.pw-1.2.0-kit.zip` still contain legacy names/identifiers; they are retained untouched and must not be distributed as current Spotium builds.
- **`.skills/apple-hig` “chroma” noise:** the only substring hits were `monochromatic` in third-party Apple reference text; excluded by the token regex as a false positive, not product branding.

## 10. No commits, pushes or releases

No `git commit`, `git push`, `git tag`, merge, reset, clean, branch/remote change, publication or release was performed. Git internals and all branches/commits were left untouched. Pre-existing worktree changes were preserved; all changes from this task are uncommitted working-tree changes only. The temporary IPA build was a local verification artifact in `/tmp` and was deleted.
