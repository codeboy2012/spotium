# Phase 20 — Implementation report

Date: 2026-12-24. Project: Spotium v4 Phase 20, continuing from Phase 19 commit
`084f4b680d590011bc2dd867268bfc840b5204bb` on branch `main`. Remotes at baseline: `spotium`
(`https://github.com/codeboy2012/Spotium.git`), `pweevee`
(`https://github.com/codeboy2012/PwEevee.git`), `upstream`
(`https://github.com/skopevoj/spoti.pw.git`). Only the authorized `spotium` remote is used for
publication; `pweevee` and `upstream` are never pushed.

## Summary

Phase 20 completed five bodies of work without changing the official release gate:

1. **Isolated production/development-preview update policy.** Production keeps the existing
   endpoint and stable-only behavior; preview builds (`SG_DEVELOPMENT_PREVIEW=1` only) use only
   `codeboy2012/spotium`, accept only an explicitly marked unstable development prerelease with one
   fully validated expected IPA asset, label every result as an unstable development preview, and
   keep cache/state/version comparisons separate. Preview helpers are compiled out of production
   builds and fail closed. Tests: static 106/106, compiled policy 53/53 production + 119/119 preview,
   cache/state probe PASS, live GitHub 15/15, Phase 19 suite re-passed.
2. **Reconstructable foundation review.** `CH-MI-19` (app language) and `CH-MI-21` (page
   transitions) were reclassified to `implemented_incomplete_in_spotium` because existing Phase 15B
   source and tests exist but broad parity is incomplete. `CH-DA-06` (podcasts/audiobooks) and
   `CH-MI-16` (profile page) remain `missing_reconstructable` because Spotify 9.2.4 contracts and
   evidence are absent. Complete count stays **32/77**; no requirement was resolved.
3. **Per-song audio room parameter.** `CH-MP-06` now saves and restores the reverb room preset
   (`SGKeyDSPReverbPreset`, 0–8) with speed, pitch, reverb switch and reverb amount. Persisted
   values are validated/clamped, legacy entries without the key remain valid and leave the room
   unchanged, malformed presets are ignored, restore preserves the Effects master and reverb
   switches, and the deterministic 500-entry pruning strategy is preserved. Host 48/48; simulator
   20/20.
4. **Roadmap audit.** The 425-entry Chroma/spoti.pw roadmap inventory was audited with 20/20 checks,
   preserving 10 source gaps, original attribution and duplicates, adding manual source-reviewed
   links separately, identifying 9.2.8/authorized-source/external-service blockers, and producing a
   46-candidate prioritized queue (`outputs/phase20-roadmap-priorities.md`). No bulk implementation
   was done and no Chroma branding was reintroduced.
5. **Runtime readiness and development IPA.** Runtime readiness audit records 0 Spotify-runtime and
   0 physical-device verified subsystems and a conservative device checklist. The development IPA
   was rebuilt from the clean Spotify 9.2.4 input: 157,023,786 bytes, SHA-256
   `b22933bd73fe861951928643f7f851ec5ab33b4835d4b748bce3a0466fab16b5`; `verify-ipa.py --require-pixie`
   passes 29/29, `verify-pixie.py` passes, and both foundation verifiers still refuse/block as
   expected. The production arm64 tweak build succeeds with all preview strings absent.

**Official Spotium v4 release readiness remains BLOCKED.** Development preview readiness applies to
the isolated workflow and packaging evidence only, not to public distribution or Spotify runtime
behavior.

## 1. Preview and production update channels

Files: `tweak/Sources/App/About/UpdateChannel.{h,m}`, `UpdateParser.{h,m}`, `Update.m`,
`UpdatePage.m`, `UpdateNotice.m`, `About.h`, `App/LookPages.m`.

- `UpdateChannel` adds the explicit `development-preview` policy only when compiled with
  `SG_DEVELOPMENT_PREVIEW=1`; production, testing and unknown channels keep their fail-closed
  behavior. `UpdateParser` compiles two separate parsers: production stable-only and preview-only.
  In production builds, every preview helper is a fail-closed stub (`NO`/`nil`, diagnostic
  `preview_policy_not_compiled`).
- Production parser continues to accept only valid stable releases, rejects drafts, prereleases,
  invalid/missing versions, and never offers `.ipa` assets.
- Preview parser accepts only a release from `codeboy2012/spotium` where: `draft` is boolean false,
  `prerelease` is boolean true, tag matches `vX.Y.Z-dev.N-preview` (N > 0), body contains
  `Spotium development preview (unstable)` (case-insensitive), release `html_url` is exactly
  `https://github.com/codeboy2012/spotium/releases/tag/<tag>`, release API URLs are under
  `https://api.github.com/repos/codeboy2012/spotium/`, and exactly one asset exists with name
  `Spotium-X.Y.Z-dev.N-unstable.ipa`, state `uploaded`, integer size 1..512 MiB, allowed content
  type, `sha256:<64 hex>` digest, exact GitHub download URL
  `https://github.com/codeboy2012/spotium/releases/download/<tag>/<asset>`, and optional asset API
  URL under the repo assets API. Malformed JSON, unknown policies, missing flags, wrong
  repositories, non-GitHub URLs and malformed/unexpected assets fail closed with diagnostics.
- `SGUpdateCacheKey` maps production to `spotifyglass.update.{releases,checked,told}` (unchanged
  legacy keys) and preview to `spotifyglass.update.preview.{releases,checked,told}`. Cached entries
  are revalidated by policy on read: production rejects preview-marked/channel-preview entries and
  requires a stable version; preview requires the preview channel marker, valid preview version and
  exact valid preview download URL. Version comparison uses the preview `-dev.N` comparator in
  preview builds and the existing stable comparator in production.
- `SGUpdateDisplayVersion`, `SGUpdateReleaseLabel`, `UpdatePage`, `UpdateNotice` and `LookPages`
  label preview updates `(unstable development preview)` and show preview-only explanatory text;
  all preview-only UI text is compile-gated so the production dylib contains no preview marker,
  label, repository or preview cache string.
- `Update.m` keeps the production endpoint owned by `UpdateChannel.h`; HTTP 403/429 maps to
  “asked too often”, other non-200 or malformed responses to “check failed”, and request handling
  never fabricates a successful release list. Malformed non-boolean `draft`/`prerelease` flags and
  cached `isDevelopmentPreview` values are rejected with type-safe boolean checks instead of raising;
  preview tags/versions require the exact canonical lowercase `vX.Y.Z-dev.N-preview`/`X.Y.Z-dev.N`
  form (no leading zeros, bounded digits), so every accepted release remains valid for the preview
  cache policy. `SGUpdatePolicyForBuild` is the single build-policy owner (the unused
  `SGUpdateChannelPolicy` accessor was removed).
- **Live check:** existing prerelease id `495732370` `v3.6.2-dev.1-preview` was inspected and only
  its body was PATCHed to include the exact temporary repository notice and the preview marker.
  It remains `prerelease=true`, `draft=false`, `assets=0`; `/releases/latest` remains 404. The
  compiled preview parser discovers the tag and expected asset name, rejects it as
  `missing_ipa_asset` and offers 0; the compiled production parser offers 0. No IPA was uploaded; no
  download test is claimed. Full details and the 16-case coverage map are in
  `outputs/phase20-update-channel-validation.md`.
- **Production separation evidence:** production tweak built with
  `THEOS="$HOME/theos" env -u MAKELEVEL gmake -C tweak package SG_DEVELOPMENT_PREVIEW=0` (exit 0).
  `strings` scan of the production arm64 dylib shows all preview strings (`Spotium development
  preview (unstable)`, `unstable development preview`, `development preview`,
  `no development previews`, `temporary testing repository`, `codeboy2012/spotium`,
  `spotifyglass.update.preview`) absent. The development IPA embedded dylib contains the preview
  marker, label, repository, preview endpoint and scoped cache key.

## 2. Reconstructable foundation requirements

Reviewed all four IDs against the 85-ID disposition, Phase 8 evidence, Phase 15–19 reports and
actual source. `outputs/phase8-chroma-disposition.json` records `phase20_note` and per-ID
`phase20_*` fields; the frozen Phase 8 fields and `phase8_status` are untouched.

| ID | Name | Phase 19 status | Phase 20 status | Evidence and decision | Limitations |
|---|---|---|---|---|---|
| `CH-MI-19` | App language | `missing_reconstructable` | `implemented_incomplete_in_spotium` | Existing `SGAppLanguagePage` (`App/About/ProblemReports.m`), `AboutSettings.m`, `Shared/Localization/SGLocalization.{h,m}`, Phase 15B localization checks (23/23; Automatic plus ten languages, 74 keys, 86 call sites) support app-language switching for Spotium-owned pages. Reclassified as existing-but-incomplete rather than missing. | Spotify-owned screens keep Spotify's locale; hardcoded Spotium-owned strings remain in look pages and Mod Info; not run inside Spotify. |
| `CH-MI-21` | Page transitions and interface polish | `missing_reconstructable` | `implemented_incomplete_in_spotium` | Existing `Shared/Navigation/SGPageTransition.{h,m}`, `PageTransition.x`, Phase 15B transition host checks (5/5) and compat static/simulator checks implement navigation-bar start behavior. Reclassified as existing-but-incomplete. | Only navigation-bar start behavior exists; broad transition/player animation/polish/restart-bar parity remains unimplemented and unverified in Spotify 9.2.4. |
| `CH-DA-06` | Podcasts and audiobooks | `missing_reconstructable` | `missing_reconstructable` (preserved) | Phase 7/8 evidence records no redesign podcast/episode pages, episode player controls, hide-Podcasts/audiobook switches or Spotify 9.2.4 private page/player contracts. Implementing without those contracts would require invented hooks/placeholder UI. | Missing authorized Spotify 9.2.4 podcast/episode page and player mapping; server-backed parts are blocked. |
| `CH-MI-16` | Profile page | `missing_reconstructable` | `missing_reconstructable` (preserved) | No profile page exists in Spotium source and no Phase 8 Chroma profile screenshot/video evidence or 9.2.4 contract establishes expected behavior. Implementation was not fabricated. | Missing legitimate source/behaviour evidence and Spotify 9.2.4 profile page contract. |

Updated foundation accounting: **32/77** complete (`implemented_unverified_in_spotium`), **45**
unmet = 19 `implemented_incomplete_in_spotium`, 10 `blocked_missing_source`, 10
`blocked_authorization`, 2 `missing_reconstructable`, 3 `unknown`, 1
`implemented_in_vitrine_reusable`. `resolved_this_phase: []`; no requirement became complete.
`outputs/phase20-feature-status.json` contains the machine-readable summary, changed IDs and
infrastructure evidence. `docs/research/feature-matrix.md` was regenerated via
`scripts/generate-feature-matrix.py` and passes `--check` (85 IDs).

## 3. Per-song audio — reverb room parameter

Files: `tweak/Sources/Shared/AudioEffects/PerSongAudio.{h,m,x}`, `AudioEffects.h`,
`AudioEffectsSettings.m`; tests `harness/phase19/per_song_main.m`,
`harness/phase19/reverb_restore_main.m`, `harness/phase19/test.sh`, `test_static.py`.

- The supported audio engine exposes the reverb room preset through `SGKeyDSPReverbPreset` with
  `SGDSPReverbPresetNames` indices 0–8. The per-song snapshot now carries `reverbPreset` alongside
  `speed`, `pitch`, `reverbOn` and `reverbAmount`.
- `SGPerSongAudioStore` clamps speed 0.5–2.0, pitch −12..12, reverb amount 0–100 and reverb preset
  0–8, with non-finite values replaced by safe defaults; `PerSongAudio.x` captures the current room
  preset (`SGKeyDSPReverbPreset`) with the existing parameters.
- `SGPerSongAudioSnapshot` validates numeric types (rejecting booleans for numeric fields),
  clamps persisted speed/pitch/reverb amount, and includes `reverbPreset` only when the stored value
  is a finite non-boolean number, clamped/rounded to 0–8. Legacy entries with only the four
  original keys remain valid and omit `reverbPreset`; malformed entries are dropped rather than
  guessed; malformed `reverbPreset` values are ignored.
- `PerSongAudio.x` applies `SGDSPSetReverbRestore` (existing) and, only when `reverbPreset` exists,
  calls the new `SGDSPSetReverbPresetRestore`. That helper clamps to the `SGKeyDSPReverbPreset`
  range and applies only the room parameter; it never changes `SGKeyDSP` (Effects master switch) or
  `SGKeyDSPReverb` (reverb switch). Legacy snapshots leave the current room untouched. Restoring
  one song reads only that song's entry, so it cannot corrupt another song's settings.
- The 500-entry pruning strategy remains deterministic: each entry has a persisted monotonic
  `sequence`, updating an existing URI refreshes the sequence, new entries above the cap remove the
  lowest-sequence entry with a deterministic URI tie-breaker, and a guard renumbers entries sorted
  by sequence/URI if the sequence reaches `ULLONG_MAX` before overflow.
- **Tests:** per-song host suite **48/48** covers save, restore, legacy migration, malformed/invalid
  data (strings, booleans, NaN/infinity, out-of-range), master-switch preservation, cross-song
  isolation, non-sequential URIs, recency refresh and 500-entry deterministic pruning. Simulator
  `reverb_restore_main.m` **20/20** covers room clamp 0–8, master switch/reverb switch preservation,
  legacy/no-preset behavior and cross-song separation. `CH-MP-06` remains
  `implemented_unverified_in_spotium`; no Spotify-runtime/device audio verification exists.
- Docs updated: `docs/user/audio-effects.md`, `docs/architecture/audio-effects.md`.

## 4. Roadmap audit (30 requested versions / 425 entries)

Tool: `scripts/phase20-roadmap-audit.py` (reads `outputs/phase19-roadmap-inventory.json` and the
snapshot; does not recreate the inventory). Outputs: `outputs/phase20-roadmap-priorities.json` and
`.md`. Audit result: **20/20 checks PASS**.

- **Versions and gaps:** 30/30 requested versions represented in order; 20 have public release
  records; 10 source gaps preserved identically without invented entries: 1.0.0 beta 3, 1.0.0 beta 4,
  1.0.0 beta 5, 1.0.1, 1.1.0 beta 1, 1.1.0 beta 2, 1.1.0 beta 3, 1.1.0 beta 4, 1.2.0 beta 2, 1.2.0
  beta 3. Each available version has at least one parsed entry; 9 `chroma_api` versions normalize a
  public source URL page vs capture endpoint.
- **Entries:** 425 total — 273 features, 144 fixes, 7 performance, 1 chore. Status counts:
  Incompatible with current Spotify target 7, Not implemented 77, Partial 236, Requires authorized
  source 90, Requires external service 3, Unknown 12. 9.2.4 compatibility: independently
  implementable 338, external-service-dependent 55, authorized-source-dependent 25, incompatible
  with current foundation 5, newer-Spotify-dependent 2. Every entry has a classification, status,
  compatibility class/label, source URL and preserved original version attribution (425/425
  match parent version).
- **Mapping:** 343 entries link to existing 85-ID features (Partial entries all have valid links);
  82 are unmapped. Five unmapped entries were manually reviewed and linked separately to existing
  Spotium source/tooling (`SG-RM-0-20-0-F-001`, `-F-007`, `SG-RM-0-21-0-F-001`, `SG-RM-0-50-0-X-020`
  → `CH-EI-06`/update flow; `SG-RM-0-18-0-F-019` → `scripts/record-session.py` tooling). Historical
  inventory statuses remain unchanged; manual links are recorded as related existing work, not
  proof of release-bullet parity.
- **Duplicates/overlaps:** 9 exact normalized-description groups covering 28 entries and 4
  near-duplicate pairs (Jaccard ≥ 0.80) are preserved with version attribution; the duplicated
  0.20.0 “Spicy Lyrics gives its word timing now…” bullets and the recurring generic “many smaller
  fixes and improvements” (12 releases, excluded from concrete candidates) are recorded.
- **Source references:** 466 existing source references checked against the working tree — 465
  exist, 1 stale: `SG-RM-1-3-0-beta-1-F-007` references `tweak/Sources/Shared/Links`, actual source
  is `tweak/Sources/Shared/Navigation/Links.{h,x}`. 3,226 evidence references recorded.
- **Blocked/non-implementable:** 2 explicit Spotify 9.2.8 entries (`SG-RM-1-3-0-beta-4-F-001`,
  `SG-RM-1-3-0-F-001`) and 40 entries in releases whose target states Spotify 9.2.8 (1.3.0 beta 4,
  1.3.0, 1.4.0 beta 1; association alone does not prove every bullet requires 9.2.8); 90 entries
  marked Requires authorized source (25 compatibility class); 55 external-service-compatible
  entries (3 Requires external service); 5 incompatible with current foundation; 12 unknown.
- **Prioritized queue:** of 77 Not implemented entries, 46 are independent concrete candidates
  ranked by inventory priority + classification + specificity + module-surface hint (top entry
  `SG-RM-0-21-0-F-002`, line-timed lyrics lighting); 31 are excluded/deferred with reasons
  (12 generic bullets, 7 build/release meta, 5 already implemented/internal review, 4 Spotify target
  platform meta, 1 branding exclusion (Ko-fi), 1 release chore, 1 needs definition). A 41-ID
  existing-implementation verification track lists existing features with related roadmap entries
  for future runtime verification. No roadmap item was marked implemented from release-note text.
- **Branding/licensing:** every independently implemented equivalent must be Spotium-native;
  Chroma Plus/Hub/Workshop promotions and donation prompts are excluded; Chroma binaries remain
  PolyForm Strict reference-only; no Chroma source, proprietary assets, private Workshop content or
  server-backed functionality was copied. `scripts/branding-audit.py` passes after a narrow
  historical-reference rule was added for `scripts/phase20-roadmap-audit.py` and `harness/phase20/`
  (documentation/test tooling, not shipped). No bulk roadmap implementation was performed.

## 5. Runtime readiness

`outputs/phase20-runtime-readiness.md` audits ten subsystems with separate evidence classes:
Spotify hooks/method assumptions, audio effects, lyrics/sync, Local Files, Live Activity,
Workshop/renderer, update check, settings initialization/banner, and Pixie probe loading. All have
host/static/simulator evidence only; **none has Spotify-runtime testing or physical-device testing**.
The highest risks are the audio render hook, private Spotify selector/class assumptions, settings
bootstrap, per-song restore timing, lyrics/HTTP hooks, Local Files and Live Activity hooks.
Device audit was read-only: paired iPhone `eyePhone 18` had 0 apps listed; paired iPad was locked
(CoreDevice 10003 / RemotePairing 1016); three other devices unavailable. No install/unlock/reset
was attempted. The report includes a conservative 12-step device checklist that preserves the
existing installation and requires explicit authorization/rollback planning before any device
change.

## 6. Development IPA and build pipeline

`outputs/phase20-build-and-ipa-report.md` records full details. Summary:

- Built with `scripts/pipeline.sh <clean-9.2.4.ipa> --development-preview` (exit 0; local build log
  not committed; local clean input `com.spotify.client_v9.2.4_und3fined.ipa`). Input SHA-256
  `0cbca7e6761c71cb98ce87fd0d0f427d043a2c462842f7c581358ed587cf9793`.
- Output `outputs/Spotium-3.6.2-dev.1-unstable.ipa`, **157,023,786 bytes**, SHA-256
  `b22933bd73fe861951928643f7f851ec5ab33b4835d4b748bce3a0466fab16b5`; local/gitignored, not
  published. Metadata: `com.spotify.client`, Spotify 9.2.4 build `920402656`, arm64,
  `SpotiumDevelopmentPreview=True`, `SpotiumDevelopmentPreviewBuild=1`,
  `SpotiumBuildDesignation=Spotium 3.6.2 — Development Preview (unstable)`.
- Embedded dylib contains preview marker, `(unstable development preview)` labels, repository,
  preview endpoint, scoped preview cache namespace and dynamic warning template
  `Spotium %@ is not released to the public yet. This build is marked as unstable and should not be
  used for daily use.` (localized).
- Verifiers: `verify-ipa.py --require-pixie` **PASS 29/29** (`outputs/phase20-ipa-verification.json`);
  `verify-pixie.py` **PASS** (probe 2,234,512 bytes arm64, 9 exports, UUID
  `D7A6A3AE-1B3A-3F7C-9F90-29D39340D28E`); `verify-source-foundation.py --ipa` **BLOCKED exit 3**
  (10 PASS / 1 BLOCKED / 0 FAIL; 32/77 complete, 45 unmet); `verify-foundation.py` refuses the
  modified dev output (exit 4) and clean input (exit 3) as before. No verifier, threshold or
  pipeline gate was weakened. `SG_DEVELOPMENT_PREVIEW=1` remains explicit, the warning remains
  enabled, and production builds are free of preview banner/config/strings.

## 7. Documentation, tests and repository maintenance

- New Phase 20 outputs: this report, `phase20-feature-status.json`, `phase20-test-results.md`,
  `phase20-update-channel-validation.md`, `phase20-roadmap-priorities.{md,json}`,
  `phase20-runtime-readiness.md`, `phase20-build-and-ipa-report.md`,
  `phase20-remaining-blockers.md`, `phase20-ipa-verification.json`, and
  `phase20-independent-audit.md`.
- Updated maintained docs: `README.md` (exact temporary repository notice, Phase 20 status and
  links, IPA hash/size, update policy/live limitation, runtime status, commands),
  `docs/research/verification-status.md` (Phase 20 section),
  `docs/README.md` (Phase 19/20 links), `docs/research/feature-matrix.md` (generated from updated
  disposition), `docs/user/audio-effects.md` and `docs/architecture/audio-effects.md` (per-song
  room memory).
- Test batch results and counts are in `outputs/phase20-test-results.md`: Phase 20 static 106/106,
  policy production 53/53 + preview 119/119, cache isolation PASS, per-song 48/48, simulator reverb
  20/20, live preview 15/15; Phase 19 all suites pass including live 8/8; Phase 14 51 helper + 9/9
  static + 40/40 simulator; Shader 66 host + 130 static + 61 simulator selftest + 12/12 screenshots;
  Phase 15B diagnostics 24/localization 23/search 16/transition 5/source 35; Phase 16 118/42/773;
  Phase 17 401 static/20 features/paste 42; Phase 18 92 static/2 features/flag 3/seed 8/Local Files
  105; LRC 43; romanise 24; regression 8,782 checks 0 failures; compat 38 host + static; pixie 20/20;
  roadmap 20/20; matrix check; docs validator; Phase 8 checks; branding audit. Harness fixes:
  Phase 14's static assertion was narrowed from matching a prose comment to checking executable
  quoted URLs, and `harness/phase14/build.sh` plus `harness/shader/build.sh` now link the real
  `UpdateParser.m` after `LookPages.m` began using `SGUpdateReleaseLabel`; both suites were rerun
  and pass. No checks were skipped or weakened.
- No raw Chroma ODS archives, private archives, proprietary binaries/IPAs, `outputs/Spotium-3.6.2-dev.1-unstable.ipa`,
  signing files, tokens or unrelated files are included in Git. Generated build artifacts remain
  ignored/untracked.

## 8. Independent audit and Git publication

- Independent audit: **one** `freebuff_auditor` review was run after implementation and tests. It
  found no Critical or High findings, three Medium findings (malformed flag/cache type crashes,
  non-canonical preview tags rejected by the cache validator, feature-status unmet breakdown
  mismatch) and seven Low finding clusters. All Medium and Low findings were fixed and affected
  checks rerun; `outputs/phase20-independent-audit.md` records each finding, fix and verification
  result.
- Git publication: Phase 20 source/docs/reports were committed on `main` and pushed only to the
  `spotium` remote (never `pweevee`/`upstream`). The final commit hash and remote HEAD verification
  are recorded in the Phase 20 final response; the generated IPA and build artifacts remain
  untracked/gitignored.

## Conclusions

- **Development preview readiness:** The isolated development-preview update workflow, host/static/
  simulator tests, live GitHub validation (with the honest asset-less limitation), reverb room
  persistence and development IPA packaging are complete and verified at the levels stated. The
  preview IPA is unstable, ad-hoc/testing signed, not publicly distributed and not runtime-tested.
- **Official Spotium v4 release readiness:** **BLOCKED.** The unchanged source-foundation gate is
  still 32/77 complete with 45 unmet requirements, no authorized Chroma 9.2.4 foundation, no
  distribution signing, no Spotify 9.2.4 runtime or physical-device verification, and unresolved
  runtime/authorization/external-service/roadmap blockers. See
  `outputs/phase20-remaining-blockers.md`.
