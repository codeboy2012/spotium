# Spotium Phase 16 implementation report

Date: 23 December 2026. Phase 16 implements a Spotium-native Workshop foundation, typed adapters
for six categories, a local preset engine with rollback, and real Mod Settings surfaces. The
existing fail-closed source-foundation and IPA gates are preserved.

## Outcome

- A working Spotium-native content model, strict `spotium.workshop` v1 manifest codec, catalog,
  adapter registry, local discovery and persistent selections exist in
  `tweak/Sources/Shared/Workshop/`.
- Six adapters are implemented: shaders, lyrics shaders, tab-bar styles, lock-screen styles,
  presets and audio presets. They use existing Spotium settings/engines, not parallel stores.
- A real **Workshop** row and pages are integrated into Mod Settings, with 53 localized strings in
  ten languages, links to the existing Shader settings, audio presets and local Problem reports
  pages, and a save-current-preset flow.
- Local presets validate every allowlisted setting first and apply atomically with setting + audio
  snapshot rollback on failure.
- Diagnostics received real fixes: strict report decode and complete delete-all cleanup (including
  malformed/oversized top-level `.json` files) plus stale crash-flag clearing.
- The existing Metal shader renderer is connected to Workshop selection and keeps its Prism/fallback
  path. The timer loop was reviewed and retained; a small unchanged-frame skip was added.
- Tests, static checks, simulator harnesses, docs and the archive consumption note are updated.
- **Not claimed:** Spotify 9.2.4 runtime verification, physical-device verification, Chroma
  Workshop compatibility, online Workshop discovery, or a release IPA. The source-foundation gate
  remains BLOCKED 10/77; see `outputs/phase16-remaining-blockers.md`.

## Git baseline and final state

- Baseline recorded before edits in `/tmp/phase16-git-before.txt`: branch `main`, HEAD
  `031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716`, remotes `pweevee`, `spotium`, `upstream`, 417
  porcelain entries (intentionally dirty worktree).
- Final state was re-recorded with `git branch --show-current`, `git rev-parse HEAD`,
  `git remote -v` and `git status --porcelain`: branch `main`, HEAD
  `031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716`, remotes `pweevee`, `spotium`, `upstream` are all
  unchanged; no commit, push, publish, release, sign, install, reset, clean or checkout over
  unrelated work. `git status --porcelain` has **421** lines: all **417** baseline entries are
  present with unchanged status, plus four new untracked entries (`?? tweak/Sources/Shared/Workshop/`,
  `?? tweak/Sources/App/WorkshopPages.h`, `?? tweak/Sources/App/WorkshopPages.m`,
  `?? harness/phase16/`). Files changed inside the pre-existing untracked `outputs/`,
  `harness/phase14/`, `docs/`, `workshop/`, `scripts/` and `tweak/Sources/...` paths remain
  untracked/content-only in the dirty baseline; the complete Phase 16 file list is below.
- Files deleted by Phase 16: none.

## Architecture and content format

Details are in `outputs/phase16-architecture.md`.

- **Format:** Spotium's own `spotium.workshop` version 1 JSON envelope. Top-level keys are closed
  (`format`, `version`, `id`, `name`, `description`, `type`, `contentVersion`, `requires`,
  `author`, `license`, `provenance`, `assets`, `payload`). Validation enforces bounded strings,
  exact integer/boolean types, safe ids, strict compatibility comparisons, safe relative asset
  paths, SHA-256/size checks, regular non-symlink asset files, and size/count limits (64 KB manifest,
  128 items, 512 scanned files, 8 assets, 16 MB asset). Unknown attribution stays `"unknown"`.
- **Catalog:** `SGWorkshopCatalog` registers adapters, collects adapter entries (keeping each
  adapter's `builtIn` flag so imported shaders/user audio presets are not mislabelled built-in) and
  scans `Documents/Spotium/Workshop` (root plus one subfolder level; symlinks in any component are
  rejected). When a selected local shader file is imported, a reload replaces the matching
  non-built-in adapter entry with the local source entry instead of reporting a false duplicate.
  The catalog records policy/format/asset/compatibility failures as load issues, rejects duplicate
  conflicts, stores selections in `spotifyglass.workshop.selected.<type>`, saves local presets under
  `presets/` and exports canonical envelope data. No network access.
- **Extension:** a new category implements `SGWorkshopContentAdapter` and registers it with the
  catalog. No plugin runtime was added.
- **Archive boundary:** `workshop/` remains research metadata only and is never read by the app;
  inferred schemas are not parsed or called official. No Chroma code/CSS/media/fonts or Workshop
  binaries were copied; no auth bypass or private endpoint was used.

## Implemented components

### Content model, manifest and catalog (`Shared/Workshop/`)

`SGWorkshopContent.{h,m}`, `SGWorkshopManifest.{h,m}`, `SGWorkshopAdapter.h` and
`SGWorkshopCatalog.{h,m}` implement the typed model, decoding/encoding, validation, registry,
local discovery, compatibility status, persistent selection, local preset save and export.

### Six category adapters

| Category | Type id | Existing integration | Notes |
| --- | --- | --- | --- |
| Shaders | `shaders` | `SGShaderCatalog` / `SGShaderDefinition`; existing player shader stack | Built-ins and imported shaders map to Workshop items; local legacy `spotium.shader` manifests are recognized, validated and selected/imported through the shader catalogue; conflicting ids rejected; Prism fallback unchanged. |
| Lyrics shaders | `lyrics-shaders` | `spotifyglass.lyrics.style` | Built-ins Default / Pillars / Neon plus local entries; posts the existing lyrics-change notification. No WGSL/lyrics data source claimed. |
| Tab-bar styles | `tab-bar-styles` | `appleIcons`, `iconsOnly` (new alias `SGKeyTabBarIconsOnly` = `spotifyglass.redesign.navbar.hideLabels`) | Built-in styles plus local entries; calls the existing `SGRRefreshTabBar()` hook. |
| Lock-screen styles | `lock-screen-styles` | `lockScreenLyrics`, `.splitLines`, `.breakSeconds` | Only supported lock-screen lyric options map. CSS/HTML replacement and unknown fields are rejected; enabling lyrics marks restart-required. |
| Presets | `presets` | Existing Spotium preference keys + audio effects preset loader | Built-in `aurora-neon`, `focus-pillars`, `bass-boost`; local saved presets; validation + atomic apply/rollback. |
| Audio presets | `audio-presets` | Existing built-in/user audio preset list and loader | Adapter wraps existing loaders and restores DPS snapshot if a user preset load fails; page links to existing audio presets page. |

### Preset engine

`SGWorkshopPreset.{h,m}` and `SGWorkshopPresetAdapter.{h,m}` allowlist existing keys only
(`shader.enabled`, `shader.shuffleOnTrack`, `shader.selected`, `lyrics.style`, `lyrics.furigana`,
`lockScreenLyrics`, `.splitLines`, `.breakSeconds`, tab-bar `appleIcons`/icons-only, mini-player
`squareCover`/`controls`). Invalid, incomplete, outdated, incompatible and unsupported-key payloads
are rejected before writes. Shader-id validation and apply use the shader catalogue owned by the
Workshop catalog (the preset adapter is initialized with it), so custom/isolated shader catalogues
validate their own installed shaders. Apply snapshots previous settings (including absence) and
`SGDSPValuesSnapshot()`; any failure restores all values via `SGDSPRestoreValues()` and preference
restore. Saving captures the currently set supported values and writes a local envelope.

### Application integration

- `tweak/Sources/App/ModSettings.x`: localized **Workshop** row after Player, value from
  `SGWorkshopSummary()`.
- `tweak/Sources/App/WorkshopPages.{h,m}`: root page (six categories, usable counts, reload,
  Problem reports link, content folder/counts, load issues) and category pages (usable/invalid items,
  selection, shader switch + Shader settings link, preset save prompt, audio presets link). Error
  alerts use the localized `workshop.ok` key. The shader switch is live (`noRestart = YES`); content
  marked `requiresRestart` calls the existing `SGLookNoteRestartNeededFor(SGKeyLockScreenLyrics)`
  tracker so lock-screen lyric styles/presets surface the normal restart bar.
- `tweak/Sources/Shared/Localization/SGLocalization.m`: 53 `workshop.*` keys in ten languages.
- Existing `SGShaderSettingsPage`, `SGDSPPresetsPage`, `SGProblemReportsPage`, `SGModPage`,
  `SGLocalized`, `SGRRefreshTabBar` and `SGRLyricsTextDidChangeNotification` are reused; no
  duplicate settings store or UI framework was added.

### Shader renderer and timer review

- Workshop shader selection is connected to the existing `SGShaderCatalog`; validation happens
  before render/import side effects. The renderer still consumes the existing artwork/playback
  hooks, source-verified audio analysis and karaoke lyrics pipeline; no Spotify API was invented.
- The timer loop remains `NSTimer` in common run-loop modes. `CADisplayLink` was reviewed and not
  adopted because existing rate/thermal/paused/Reduce Motion policy and lifecycle behaviour have no
  device measurement showing a benefit for the deployment target.
- `SGShaderMetalView.m` now compares viewport pixels, frame-state bytes and shader definition against
  the last submitted frame and skips submission when unchanged; `refreshShader` and
  `setArtworkImage:` reset the skip, so a genuine artwork change always renders even at a fixed
  preview time/Reduce Motion. No performance speedup is claimed.

### Diagnostics fixes

- `SGProblemReportStore` rejects boolean `format`, empty `kind` and `createdAt` values that do not
  parse as ISO-8601 timestamps (with or without fractional seconds) in stored reports.
- Added directory cleanup that removes every top-level regular non-symlink `.json`, including
  malformed/oversized files hidden from the list; delete-all also clears the stale pending crash
  flag.
- No upload, telemetry, automatic export or network path was added; export stays explicit.

### Branding audit rule

`scripts/branding-audit.py` received a narrow historical-reference exemption for `workshop/`
(filename and text only) so the existing research archive passes the audit while new Spotium
Workshop source avoids legacy brand names.

## Files created or changed by Phase 16

Created (untracked in the dirty baseline):

- `tweak/Sources/Shared/Workshop/` — `SGWorkshopContent.{h,m}`, `SGWorkshopManifest.{h,m}`,
  `SGWorkshopAdapter.h`, `SGWorkshopCatalog.{h,m}`, `SGWorkshopPreset.{h,m}`,
  `SGWorkshopShaderAdapter.{h,m}`, `SGWorkshopLyricsAdapter.{h,m}`,
  `SGWorkshopTabBarAdapter.{h,m}`, `SGWorkshopLockScreenAdapter.{h,m}`,
  `SGWorkshopPresetAdapter.{h,m}`, `SGWorkshopAudioPresetAdapter.{h,m}`.
- `tweak/Sources/App/WorkshopPages.{h,m}`.
- `harness/phase16/` — `test.sh`, `workshop_main.m`, `diagnostics_lifecycle.m`,
  `audio_stubs.{h,m}`.
- `harness/phase14/workshop_stubs.{h,m}` (new separate stubs; existing `stubs.m` keeps its
  pre-existing content).
- `outputs/phase16-implementation-report.md`, `outputs/phase16-feature-status.json`,
  `outputs/phase16-test-results.md`, `outputs/phase16-architecture.md`,
  `outputs/phase16-runtime-integration.md`, `outputs/phase16-remaining-blockers.md`.

Updated (pre-existing files, some already untracked in the dirty baseline):

- `tweak/Sources/App/ModSettings.x` — Workshop row.
- `tweak/Sources/Shared/Localization/SGLocalization.m` — 53 Workshop keys.
- `tweak/Sources/Shared/LookExtras/SGLookPrefs.h` — `SGKeyTabBarIconsOnly` alias.
- `tweak/Sources/Shared/Diagnostics/SGProblemReportStore.{h,m}` — strict decode and delete-all.
- `tweak/Sources/Shared/Shader/SGShaderMetalView.m` — unchanged-frame skip.
- `harness/phase14/build.sh`, `main.m`, `test_sim.py` — Workshop page/apply cases (eight total
  after audit), separate stubs compile, wider simulator log window (`+10s`) so page-open log lines
  are not missed.
- `scripts/branding-audit.py` — narrow `workshop/` historical-reference rule.
- `outputs/phase14-shader-screenshots/` — regenerated by the shader simulator suite.
- `README.md` — user-facing Workshop feature bullet, clarification that online Chroma Workshop is
  not implemented, Phase 16 report link, testing commands.
- `docs/user/settings-reference.md` — Workshop section, strict delete-all note, Phase 16 status.
- `workshop/README.md` — how Phase 16 consumes the archive (research only, native format).

No unrelated files were deleted or overwritten by Phase 16.

## Verification summary

Exact commands, counts and exit codes are in `outputs/phase16-test-results.md`. Summary:

| Check | Result |
| --- | --- |
| `sh harness/phase16/test.sh` | exit 0 — workshop 118/118, diagnostics 42/42, static 773/773 |
| `sh harness/phase15b/test.sh` | exit 0 — diagnostics 24, localization 23, search 16, transition 5, source 35/35 |
| `sh harness/lyrics/test-romanise.sh` | exit 0 — 0 failures |
| `sh harness/phase14/test.sh` | exit 0 — 51 helper checks, 9 static/audit tests, 4 channel builds, 37/37 simulator cases |
| `sh harness/shader/test.sh` | exit 0 — host 66/66, static 130/130, selftest 61/61, screenshots 12/12 |
| `sh harness/phase8/test.sh` | exit 0 |
| `sh harness/phase9/test.sh` | exit 0 |
| `sh scripts/check-layers.sh tweak/Sources` | exit 0 |
| `python3 scripts/branding-audit.py --quiet` | exit 0 |
| `python3 scripts/validate-docs.py` | exit 0 |
| Tweak build (`gmake -C tweak clean package`) | exit 0 — `./packages/com.spotipw_3.6.2_iphoneos-arm.deb` |
| `python3 scripts/verify-source-foundation.py --json` | exit 3, BLOCKED — PASS 9, BLOCKED 2 |
| `python3 scripts/verify-ipa.py outputs/Spotium-v4-test.ipa --json` | exit 1, FAIL |
| `python3 scripts/verify-foundation.py outputs/Spotium-v4-test.ipa --mode v4 --json` | exit 4, FAIL |

Evidence levels: host-tested (host harnesses), static/source-verified (layer, branding, wiring and
gate checks), simulator-tested (iOS 26.3 iPhone 16e simulator harness with stubs; shader selftest
61/61 and 12 screenshots), Spotify-runtime-tested: **none**, physical-device-tested: **none**.

## Independent audit

One independent audit was run after implementation using `freebuff_auditor` (SPEC 6/10, DESIGN
6/10, CORRECTNESS 5/10, QUALITY 6/10; no Critical findings). Valid findings were fixed and affected
tests rerun; the audit was not repeated.

| ID | Severity | Finding | Resolution |
| --- | --- | --- | --- |
| H1 | High | Catalog forced adapter entries to `builtIn = YES`; imported shaders/user audio presets were mislabelled, and reloading after selecting a local shader produced a false duplicate conflict. | `SGWorkshopCatalog` now preserves adapter `builtIn` flags. On reload, a usable local file replaces a matching non-built-in adapter entry with the same id/payload, keeping the local source item and producing no conflict. Host test covers reload, provenance, single entry, and selection. |
| H2 | High | The unchanged-frame skip ignored artwork changes; under Reduce Motion/fixed preview time, new artwork could be held stale. | `setArtworkImage:` now invalidates `_hasSubmittedFrame` (main-thread safe). Shader selftest adds `metal_artwork_change_renders_at_fixed_time`; suite now 61/61. |
| H3 | High | Deliverables still had pending final-state/audit placeholders and one false “recorded below” statement. | This report, `phase16-test-results.md`, `phase16-feature-status.json` and the final Git/test records are completed with actual results and audit fixes. |
| M1 | Medium | Asset verification checked only the final file for symlinks; a symlinked intermediate directory could be followed. | Asset validation walks every path component and rejects any symlink. Host test adds `assets-link/cover.txt` and verifies `link-dir-asset` is invalid. |
| M2 | Medium | The Workshop shader switch raised a false restart marker although shaders apply live. | Set `enabled.noRestart = YES` on the Workshop switch; static check and simulator case `workshop_toggle_shader_applies_live` verify no restart count/bar. |
| M3 | Medium | `requiresRestart` was computed by lock-screen/preset adapters but not surfaced in the app. | After a successful selection with `content.requiresRestart`, the page calls existing `SGLookNoteRestartNeededFor(SGKeyLockScreenLyrics)`. Static check and simulator case `workshop_lock_style_marks_restart` verify the existing restart bar/count. |
| M4 | Medium | Preset validation used the shared shader catalogue instead of the Workshop catalog's injected shader catalogue. | Added catalog-scoped preset validate/apply functions; the preset adapter is initialized with the owning shader catalogue. Host test saves/validates a preset selecting a shader that exists only in the custom catalogue. |
| L1 | Low | Hard-coded `@"OK"` alert action. | Added localized `workshop.ok` (all ten languages, 53 Workshop keys total) and used `SGLocalized(@"workshop.ok")`; localization/static checks cover it. |
| L2 | Low | `createdAt` only rejected non-string/blank values while docs claimed invalid timestamps were rejected. | Added ISO-8601 parsing (with/without fractional seconds) with `NSISO8601DateFormatter`; diagnostics test adds `"createdAt":"yesterday"` and verifies it is skipped; static check asserts parsing. |
| L3 | Low | `workshop/README.md` still said “No core Spotium code changed” after Phase 16. | Qualified the integrity bullet as Phase 15 research state and pointed to the Phase 16 consumption note. |
| L4 | Low | CADisplayLink comment/docs made an unmeasured categorical claim. | Comment and docs now state the actual reason: timer-based lifecycle/rate policy and no device measurement showing a benefit. |
| L5 | Low | Catalog reload hashes/reads local assets synchronously on the caller thread. | Accepted and documented as a known limit/future work (bounded by 512 files, 64 KB manifests, 16 MB assets/8 per item); not rebuilt in this phase. |

Other audit quality notes (category-switch duplication, duplicated audio-preset validation, double
JSON parse in catalog, no UI surface for `exportDataForContent:`) were not changed; they are
non-functional maintainability suggestions. No Critical/High/Medium finding was left unresolved.

