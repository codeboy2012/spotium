# Phase 17 source-foundation recovery

Date: 24 December 2026 (workspace local time 23 December 2026, evening).
Scope: Chroma 1.2.0 / Spotify 9.2.4 source foundation for Spotium v4.

## 1. Result in one view

| Gate | Before Phase 17 | After Phase 17 |
| --- | ---: | ---: |
| `python3 scripts/verify-source-foundation.py --json` exit | 3 | 3 |
| Overall verifier status | BLOCKED | BLOCKED |
| Check counts | PASS 9, BLOCKED 2, FAIL 0 | PASS 9, BLOCKED 2, FAIL 0 |
| `features.chroma_1_2` complete source-level records | 10 / 77 | 29 / 77 |
| Unmet Chroma 1.2 requirements | 67 | 48 |
| Candidate IPA | not present (BLOCKED) | not present (BLOCKED) |

Phase 17 resolved **19 of the 77 Chroma 1.2 requirements** by evidence (10 to 29).
A 20th record, `CH-EI-01` (Safari extension), is outside the Chroma 1.2 set and is
also complete in the full 85-feature disposition. The 10 records that passed before
Phase 17 are unchanged.

The verifier threshold, the verifier code, the frozen `phase8_status` fields and the
candidate IPA rule were not changed. The gate still fails closed because 48 required
features remain unmet and no legitimate candidate IPA exists. See
`outputs/phase17-launch-readiness.md` for the launch decision (BLOCKED).

Unmet Chroma 1.2 requirements after Phase 17:

| Status | Count |
| --- | ---: |
| `implemented_incomplete_in_spotium` | 20 |
| `blocked_missing_source` | 10 |
| `blocked_authorization` | 10 |
| `missing_reconstructable` | 4 |
| `unknown` | 3 |
| `implemented_in_vitrine_reusable` | 1 |
| **Total unmet** | **48** |

## 2. Baseline and constraints

- Branch: `main`. HEAD: `031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716`.
- Remotes: `pweevee` (`codeboy2012/PwEevee`), `spotium` (`codeboy2012/Spotium`),
  `upstream` (`skopevoj/spoti.pw`).
- The working tree was dirty before Phase 17 and is dirty after it (429 `git status`
  entries at baseline, including pre-existing `.agents/` deletions and untracked
  `outputs/`). Those entries were preserved; the files Phase 17 created or changed are
  listed in `outputs/phase17-source-evidence-index.json` (`phase17_touched_files`). No commit, push,
  reset, clean, publish, release, sign or install was done.
- No Chroma, PwEevee or Vitrine implementation was copied. No compiled binary was
  treated as source. No authorization or provenance was invented. No candidate IPA
  was built.
- Phase 15A, Phase 15B and Phase 16 reports, the foundation reconciliation files,
  the source-foundation verifier and its disposition input were read before edits.
- Shader, Safari, head-gesture, lyrics, layer, branding and documentation checks
  were run after the source changes.

## 3. Implementation work in Phase 17

Original Spotium source added or finished:

| Area | Files | Purpose |
| --- | --- | --- |
| Environment guards | `tweak/Sources/Core/SGEnvironment.h`, `tweak/Sources/Core/SGEnvironment.m` | Detect a LiveContainer guest app (`Documents/Applications` bundle path or `LC_GLOBAL_TWEAKS_FOLDER`) and a real Live Activity WidgetKit extension (`PlugIns/*.appex` with `.liveactivity` bundle ID suffix, widget extension point and executable). |
| Shake to report | `tweak/Sources/Shared/Privacy/PrivacyGuard.h`, `tweak/Sources/Shared/Privacy/PrivacyGuard.m`, `tweak/Sources/Shared/Privacy/PrivacyShake.x` | Pure 1.5 s cooldown rule plus a `UIWindow -motionEnded:withEvent:` hook that opens the local problem reports page when the new switch is on. |
| Privacy pages | `tweak/Sources/Shared/Privacy/Privacy.h`, `tweak/Sources/Shared/Privacy/PrivacySettings.m`, `tweak/Sources/Shared/AdBlock/AdBlockSettings.m` | "Shake to report a problem" switch in the local reports section; "Privacy & tips" page with data facts, local telemetry counts, and report list/reset links. |
| Localization | `tweak/Sources/Shared/Localization/SGLocalization.m` | Four new keys in all ten supported languages. |
| Live Activity bridge | `tweak/Sources/Shared/LiveActivity/LiveActivityBridge.swift`, `LiveActivity.h`, `LiveActivity.x` | `areActivitiesEnabled` bridge and `SGLiveActivitySystemEnabled()` so warnings can report when iOS has Live Activities off. |
| Environment warnings | `tweak/Sources/App/Onboarding/EnvironmentWarning.m` | LiveContainer warning, missing Live Activity extension warning, Live Activities disabled warning, and an expanded warning log line. User-visible text does not name internal bundle folders. |

Test and evidence work:

- `harness/phase17/guard_main.m` (new): 18 host checks for environment and shake
  rules (5 LiveContainer, 7 extension detection, 6 shake cooldown).
- `harness/phase17/paste_test.m`: duplicate symbol fixed; now compiles and runs
  against the real `tweak/Sources/Shared/LyricsSources/LocalLyrics.m` with 42
  simulator checks, 0 failures.
- `harness/phase17/test.sh` (new): host guard tests, paste simulator suite, head
  gesture detector suite, Safari content suite, and 401 static wiring checks across
  the 20 Phase 17 feature records. Final exit 0.
- `outputs/phase8-chroma-disposition.json`: 20 records updated with `phase17_status`,
  `phase17_summary`, `phase17_evidence`, `phase17_limitations`,
  `phase17_source_paths`, `phase17_tests` and `phase17_spotify_runtime_verified`
  (false for every record). For those records only, `phase7_status` and
  `phase7_status_label` changed to `implemented_unverified_in_spotium`. No Phase 8
  field, including `phase8_status`, was changed.
- `scripts/generate-feature-matrix.py`: renders Phase 17 summaries, paths and tests
  over older Phase 7 wording; `docs/research/feature-matrix.md` regenerated for all
  85 IDs.
- `harness/phase14/test_phase14.py`: the evidence-index lookup now names
  `outputs/chroma-evidence-index.json` directly. The old `*-evidence-index.json`
  glob picked the new `outputs/phase17-source-evidence-index.json` after it was
  created and broke the Phase 14 static tests. The checks themselves are unchanged.
- `scripts/branding-audit.py`: one explicit alias rule allows the persisted
  `spoti.pw` path fixture in `harness/phase17/paste_test.m` (the same kind of
  path fixture already allowed for local-file and lock-art harnesses). No source
  or UI brand string was whitelisted.

Source already present in the workspace was verified by evidence rather than
rewritten: head gestures (`Shared/HeadGestures`), pronunciation and right-to-left
lyrics (`SGLyricsReading`, `SGRKaraokeView`), imported lyrics
(`LocalLyrics`/`LocalLyricsPage`), Live Activity, update flow, backup/export,
translation, meanings, lock-screen lyrics, look pages, tab picker, tour, DSP
effects and AutoEq.

## 4. Requirements resolved by evidence (20 records; 19 in the 77)

Every resolved record is `implemented_unverified_in_spotium`. Static source and
host/simulator tests exist; Spotify runtime and physical-device behaviour are
**not** verified for any of them.

| ID | Requirement | Evidence established | Limits |
| --- | --- | --- | --- |
| `CH-AC-06` | Alternate app icons with search and previews | `AppIcon.m` alternate-icon catalog and switching; 73 original icons, 83 image files in `icons/`; Chroma-named artwork excluded by `scripts/app-icons.py`; static checks and branding audit pass. | Chroma-branded icon families are not copied; switching not exercised on a device. |
| `CH-AS-05` | Local crash capture, problem reports, privacy and crash prompt | `SGProblemReportStore`, `ProblemReports.m`, new shake-to-report switch/hook and Privacy & tips page; Phase 15B diagnostics checks 24 pass; 18 Phase 17 guard checks pass (6 shake rule); 4 keys in 10 languages. | No analytics service exists, so there is no usage upload control; reports are local/share-sheet only. Shake gesture not tested inside Spotify. Some Privacy & tips body text is English-only, like the existing privacy section; full Spotium-owned localization remains partial under `CH-MI-19`. |
| `CH-EI-01` | Open in Spotify Safari extension (outside Chroma 1.2) | `extension/OpenSpotify`, handler and release-pipeline build scripts; 12 Safari content checks, 0 failures; phase17 static wiring pass. | Spotium extension, not Chroma; no device Safari test. Not required by the Chroma 1.2 gate. |
| `CH-EI-02` | Live Activity (Lyrics, Queue, Control) | Three widget views, ActivityKit bridge, intents, sleep-timer actions, settings page and extension build scripts; static checks pass. | No device ActivityKit render check; C13 colour/translation extras are out of 1.2 scope. |
| `CH-EI-05` | Problem reports and crash reports | Phase 15B local store (50-report/256 KB caps, malformed/symlink rejection, exception capture) + Phase 17 shake entry and Privacy & tips page; diagnostics checks pass. | No server upload, account report history, screenshots or screen recordings. These need a service and authorization Spotium does not have. |
| `CH-EI-06` | Updates page and update check | `Update.m`, `UpdateChannel.m`, `UpdateNotice.m`, `UpdatePage.m`; Phase 14 channel host checks (production/testing/unknown modes) and Phase 17 wiring checks pass. | Uses Spotium's GitHub release flow, not Chroma's installer; no on-device Spotify build install. |
| `CH-EI-07` | Backup settings | `SGLookBackupPage` with export, import and confirmed reset; root and Mod Info links and preview card verified. | No account-backed cloud backup (Plus/account blocked); settings only. |
| `CH-EI-10` | Head gestures and gesture zones | `Shared/HeadGestures`, `Shared/Gestures`, `PlayerGestures.x`, settings page; detector simulator suite 0 failures; wiring checks pass. | Needs AirPods with head tracking; no physical AirPods test. |
| `CH-EI-11` | Environment compatibility warnings | `SGEnvironment`, `SGLiveActivitySystemEnabled`, `EnvironmentWarning.m`; 12 environment guard checks and static checks pass. | LiveContainer detection is a heuristic; behaviour inside LiveContainer and physical Live Activity states are untested. |
| `CH-LS-03` | Translation page and translator choice | Translation page rows, Largest line pills, system translation plus cloud providers on the user's keys, saved translations; static checks pass. | No Chroma Plus/Musixmatch flow; keyed providers need a user key; runtime flow untested. |
| `CH-LS-04` | Pronunciation alphabet, furigana, romanization, RTL | Alphabet choice, Japanese reading gate, `SGLyricsReading`; RTL detection/alignment in `SGRKaraokeView`; romanise suite 24 checks, 0 failures; wiring pass. | Hangul transform is approximate; RTL layout not viewed in Spotify runtime. |
| `CH-LS-05` | Genius meanings | `Meanings.m`, `MeaningSheet.m`, inline bubble, hold-line Meaning/Copy/Share, setting levels; wiring checks pass. | Needs Genius public API at runtime; no live network request in Phase 17 and no in-Spotify display test. |
| `CH-LS-06` | Lock-screen lyrics | `Shared/LockScreenLyrics`, settings rows, Pages/Mod Settings links and preview; Phase 14 simulator settings rows cover the page; wiring pass. | Lock-screen style store/artwork is separately blocked (`CH-AC-12`); Plus extras unavailable. |
| `CH-LS-08` | Imported lyrics and paste | `LocalLyrics.m`, `LocalLyricsPage.m`, `LyricsSources.m`; new 42-check simulator suite (paste validation, file names, linking, offsets, repeated timestamps, folded matching, import/delete) passes. | Plus-marked import row is not gated; paste/file picker UI not exercised in Spotify. |
| `CH-MI-01` | Redesign look, previews and restart flow | Look preview cards, restart bar/note, Redesigned UI setting, tour offer; Phase 14 simulator look pages and Phase 17 wiring pass. | Spotium identity, not Chroma art; gated to iOS 18+ (Chroma's README lists iOS 26+); no device render check. |
| `CH-MI-03` | Grouped settings hub, search, Mod Info actions | Grouped root with preview cards and settings-wide search; Mod Info rows for updates, icons, licenses, tour, language, reports, backup/reset; Phase 15B search checks 16, Phase 14 simulator search cases and Phase 17 wiring pass. | No Chroma Hub/Plus cards or locked Plus rows. |
| `CH-MI-07` | Add a Tab page and icon grid | `TabPicker.m` icon grid/presets/link picker and Navbar settings entry; wiring checks pass. | Icon set is Spotium's 20-icon preset grid, not Chroma's full catalog; add-tab flow not device-tested. |
| `CH-MI-20` | Welcome tour and look choice | `Tour.m` look cards, redesign availability, replay from Mod Info, onboarding entry; wiring checks pass. | Spotium copy/branding; onboarding not walked through on a device. |
| `CH-MP-01` | Audio effects chain and output controls | DSP engine, effect rows, master switches, Reset all effects and per-output presets; audio-effects harness sources and wiring checks pass. | Audible output/AudioSession untested on device; per-song speed/pitch/reverb belong to incomplete `CH-MP-06`. |
| `CH-MP-04` | Headphones page and AutoEq correction | Source inspection and static wiring checks confirm `AutoEq.m` defines `SGAutoEqParseIndex` and `SGAutoEqGraphicEqURL`, the Headphones page exists, the per-output entry exists, and AutoEq attribution is present; wiring checks pass. | No Chroma headphone store; download depends on the public AutoEq repository; not tested on device. The index parser and GraphicEQ URL builder were source-inspected only; no dedicated host test exercises them in Phase 17. |

The 10 features that were already complete before Phase 17 and remain unchanged:
`CH-AC-02`, `CH-AC-03`, `CH-AC-05`, `CH-DA-04`, `CH-DA-07`, `CH-EI-09`,
`CH-LS-01`, `CH-MI-02`, `CH-MP-05`, `CH-MP-14`.

## 5. The 36 incomplete implementations

16 of the 36 incomplete Chroma 1.2 records were resolved in Phase 17:
`CH-AC-06`, `CH-AS-05`, `CH-EI-02`, `CH-EI-07`, `CH-EI-10`, `CH-EI-11`,
`CH-LS-03`, `CH-LS-04`, `CH-LS-06`, `CH-LS-08`, `CH-MI-01`, `CH-MI-03`,
`CH-MI-07`, `CH-MI-20`, `CH-MP-01`, `CH-MP-04`. A 17th record from the old
incomplete group, `CH-EI-01` (Safari extension), is outside Chroma 1.2 and was also
resolved. `CH-EI-05` came from `missing_reconstructable`; `CH-EI-06` and
`CH-LS-05` came from `unknown`.

The remaining 20 incomplete records were inspected. None was updated because each
still lacks functional source, a verified contract, or runtime/device evidence, and
placeholder rows were deliberately not added.

| ID | Requirement | Existing source and still-missing part | Why not completed in Phase 17 |
| --- | --- | --- | --- |
| `CH-AC-04` | Liquid Glass appearance controls | Spotium glass styling on redesigned screens; Chroma per-control glass toggles and top-edge presets absent. | Needs a screen-by-screen design pass; no blind port. |
| `CH-AC-07` | Player background and cover presentation | Partial player presentation; verified per-row implementations missing. | Clear contract absent; needs Spotify runtime iteration. |
| `CH-AC-13` | Lyrics looks, text styles and lyric shaders | Small text options exist; shader/look store part missing. | Shader store is blocked on missing authorized source. |
| `CH-AC-17` | Small appearance and interface options | Some Spotium options exist; Chroma option parity (e.g. checkmark style) not ported. | Only working options may be added; not enough verified behavior for the rest. |
| `CH-EI-03` | Siri, Shortcuts, Action Button, Control Center | No complete implementation identified. | No archive capture defines the contract; needs Spotify 9.2.4 runtime/device checks. |
| `CH-EI-04` | Web Player (Chroma Live) | Independent Spotium LAN Web Player exists; some Chroma Live settings missing. | Contract for missing settings and runtime behavior unverified. |
| `CH-LS-02` | Lyrics sources and source picker | Current source chain exists; Spicy Lyrics/KuGou/QQ providers missing. | Providers need verified endpoints and a network policy; no verified contract. |
| `CH-LS-07` | Landscape lyrics and player | Spotium landscape path exists; option shape/styling unverified. | Needs device/runtime verification before a fix. |
| `CH-MI-06` | Tab bar and mini player | Partial tab/mini-player settings; artist/fade rows missing. | No verified UI structure; placeholder rows were not added. |
| `CH-MI-08` | Home redesign and settings | Partial home look; full redesign missing. | No safe targeted port from archive; needs runtime iteration. |
| `CH-MI-09` | Search redesign and settings | Partial search; redesign missing. | Needs focused implementation and runtime testing. |
| `CH-MI-10` | Library redesign and settings | Partial library; redesign missing. | Needs focused implementation and runtime testing. |
| `CH-MI-11` | Playlist pages | Partial playlist pages; redesign missing. | Needs focused implementation and runtime testing. |
| `CH-MI-12` | Album pages | Partial album page; full feature absent. | Large UI feature; needs Spotify class contracts and runtime work. |
| `CH-MI-13` | Artist pages and logos | Partial artist page; logo sources and some layout settings missing. | Logo sources are server-backed and authorization-gated. |
| `CH-MI-15` | Queue, Up Next and devices button | Partial queue controls; no Up Next in the cover area. | Shape not established; no capture to implement from. |
| `CH-MP-03` | Audio presets and preset library | Local user presets exist; store library missing. | Store is blocked; local presets alone do not meet the full requirement. |
| `CH-MP-06` | Per-song and per-output settings | Per-output settings exist; per-song speed, pitch and reverb missing. | Needs Spotify runtime verification and missing controls. |
| `CH-MP-12` | Local files and Your Files | Local files exist; ratings, tags and animated covers missing. | Needs runtime verification and missing parts. |
| `CH-MP-13` | Sleep timer | Sleep timer backend/page action exists; ambient/podcast placement missing. | Ambient subset is blocked with `DA-02`; independent work done in Phase 14. |

## 6. The five reconstructable requirements

| ID | Review result | Status after Phase 17 | Evidence / remaining dependency |
| --- | --- | --- | --- |
| `CH-DA-06` | Podcasts and audiobooks: no Spotify 9.2.4 podcast/episode/audiobook page classes or captures; no speculative hooks added. | `missing_reconstructable` (unchanged) | Needs 9.2.4 page class research and device iteration. |
| `CH-EI-05` | Local problem and crash reports are complete for a local-only design; Phase 15B built the store, Phase 17 added shake entry and privacy page. | Resolved (`implemented_unverified_in_spotium`) | Server upload, screenshot and screen recording remain impossible without a service and authorization; documented as limits, not claimed. |
| `CH-MI-16` | Profile page: no 9.2.4 profile class/data contract or layout captures. | `missing_reconstructable` (unchanged) | Needs contract/capture evidence and then implementation with runtime iteration. |
| `CH-MI-19` | App language: Spotium-owned strings support Automatic plus ten languages; localization checks 23 pass (Phase 15B) and Phase 17 added 4 keys in 10 languages. Full replacement of Spotify-owned strings and layout/RTL pass are not complete. | `missing_reconstructable` (partial, unchanged) | Needs full string/layout coverage and runtime verification. Kept partial; not overclaimed. |
| `CH-MI-21` | Page transitions: pure `SGPageTransitionShouldTakeBarAtStart` helper has 5 passing host checks; wider transition motion and runtime behavior are incomplete. | `missing_reconstructable` (partial, unchanged) | Needs broader motion implementation and Spotify runtime verification. |

## 7. Vitrine reuse audit (`CH-MI-05`)

`CH-MI-05` (Hub, Workshop and settings search/discovery) is the one requirement
classified `implemented_in_vitrine_reusable`.

- The vendored tree `vendor/vitrine-pixie` is **Pixie/Vitrine download
  infrastructure**: Vitrine 1.0.0-beta.16 base pinned at
  `36d3b38ec39c0b8b696f1d2db026ca9e9939bf14` (recorded in
  `vendor/vitrine-pixie/SOURCE.md`), with Pixie Manager settings, playlist picker,
  playlist repository and the host download bridge already used by Spotium.
- It contains no Hub store, Workshop catalog or settings-wide search module.
- Licence: `vendor/vitrine-pixie/LICENSE` is GPL-3.0; provenance is recorded.
  Reuse is not blocked by the licence or provenance. It fails on relevance:
  integrating download UI would not satisfy Hub, Workshop or search.
- Decision: not integrated. Pixie download infrastructure is a separate,
  already-used dependency and is not relevant to the foundation gate.
- Spotium already has its own settings search (`SGSearchIndex`, `SettingsSearch`,
  16 Phase 15B checks). The Hub and Workshop parts remain blocked on the Chroma
  server and authorization. `CH-MI-05` stays `implemented_in_vitrine_reusable`
  and unmet.

## 8. Missing-source blockers (10)

Existing workspace archives, vendor trees, build artifacts and provenance records
contain no authorized Chroma 1.2.0 source package. The compiled Chroma packages
seen by `scripts/verify-foundation.py` are not source and were not used. No
authentication bypass, private endpoint, binary extraction or unauthorised copy was
attempted.

| ID | Requirement | External material needed to resolve |
| --- | --- | --- |
| `CH-AC-08` | Animated covers and artwork | Authorized Chroma artwork/animation source and asset licence, plus Spotify 9.2.4 album-page class contract. |
| `CH-AC-14` | Player shaders, Visualizer and HDR | Authorized shader/Visualizer/HDR source and the target render contracts. |
| `CH-AC-15` | Tab-bar shaders and HDR | Authorized tab-bar shader/HDR source and render contracts. |
| `CH-AC-16` | Shader authoring and on-device debugging | Authorized shader authoring/debug source or contract and device access. |
| `CH-DA-02` | Ambient sounds | Licensed ambient audio assets and the Plus/server content contract. |
| `CH-MP-02` | Audio effect files (DDC, impulse responses, scripts) | Licensed DDC/IR/script asset package; these files are absent from the repository. |
| `CH-MP-08` | AutoMix | Authorized AutoMix source/algorithm description and Spotify audio integration contract. |
| `CH-MP-09` | Sing | Authorized Sing source and voice/audio model integration. |
| `CH-MP-10` | Stem mixer | Authorized stem-separation source/model and the rights to use it. |
| `CH-MP-11` | Stage and spatial voice | Authorized spatial-audio source/model and contract. |

## 9. Authorization blockers (10)

| ID | Requirement | External material needed to resolve |
| --- | --- | --- |
| `CH-AC-09` | Your own covers, clips and sharing | Explicit authorization and a server/upload contract. |
| `CH-AC-10` | Artist/album logos, logo editor, logo effects | Authorization and server-backed logo assets/contract. |
| `CH-AC-12` | Lock-screen styles | Authorization and the Plus/server style-store contract. |
| `CH-AS-01` | Chroma account and sign-in | Authorization and the account service contract; not added by design. |
| `CH-AS-02` | Chroma Plus membership and pass | Authorization and Plus entitlement rules; gates must not be imitated. |
| `CH-AS-03` | Account management, devices and data rights | Authorization and service contract. |
| `CH-AS-04` | Support and donations | Chroma service/donation authorization; not planned for Spotium identity. |
| `CH-DA-03` | Recaps | Authorization, account data contract and recap visual evidence. |
| `CH-EI-08` | Discord account linking | Authorization and OAuth/community-account contract. |
| `CH-MI-04` | Chroma Hub and Workshop store | Authorization, server API/content contract and store content. |

## 10. Unknown requirements (3 after review; 5 at baseline)

`CH-EI-06` (updates) and `CH-LS-05` (meanings) were established from existing
source and evidence and moved to `implemented_unverified_in_spotium`. Three remain
unknown, with no guessed implementation:

| ID | Requirement | State of evidence |
| --- | --- | --- |
| `CH-MI-17` | iPad layout | Only a low-confidence archive pointer ("check screenshots and build settings later"); no home capture or layout contract. Kept `unknown`. |
| `CH-MI-18` | iPhone Duo compatibility | Build-option note in 1.0.0-beta.7 only; no screen/contract evidence. Kept `unknown`. |
| `CH-MP-07` | Volume and output controls | Medium-confidence archive note says confirm with screenshots/runtime; no captured behavior. Kept `unknown`. |

What would resolve them: authoritative Chroma 1.2 documentation or captures and
Spotify 9.2.4 runtime observation, recorded as new evidence before any source edit.

## 11. Provenance and licensing

- New Phase 17 files are original Spotium source. No third-party implementation,
  media, fonts or binaries were copied into them.
- `verify-source-foundation.py` provenance checks all pass: root GPL-3.0 licence,
  Pixie GPL-3.0 licence, NOTICE successor wording, nine notice/licence files, no
  conflicting PolyForm header, no compiled reference binary under source inputs,
  source component inventory, Pixie integration inventory and Spotify 9.2.4 target
  profile (`provenance.*`, `source.components`, `source.pixie_integration`,
  `target.spotify_924`).
- Vendor Vitrine/Pixie provenance and GPL-3.0 licence files are untouched; no new
  reuse was made. `vendor/vitrine-pixie/SOURCE.md` keeps the upstream pin.
- AutoEq headphone data is fetched at runtime from the public MIT-licensed AutoEq
  repository; no data is bundled.
- `python3 scripts/branding-audit.py --quiet` exits 0. The only new harness alias is
  the persisted `spoti.pw` path fixture in `harness/phase17/paste_test.m`.
- No licence text or third-party component was added or changed in Phase 17.
- Localization note: the new Privacy & tips page body uses English text in places,
  like the existing privacy section. The four new row/switch keys are translated in
  all ten languages; full Spotium-owned localization remains partial under
  `CH-MI-19`.

## 12. Verification result summary

Full command outputs, counts and exit codes are in `outputs/phase17-test-results.md`.
`outputs/phase17-remediation-matrix.json` lists all 77 requirements in Phase 17
priority order (`P1` independent incomplete work through `P7`, then resolved items).

- Mandatory regression checks: all required commands exited 0 when run on a
  compatible booted simulator (see the report for the iOS-version detail on the
  shader and Phase 14 simulator suites); `scripts/check-layers.sh`,
  `scripts/branding-audit.py --quiet` and `scripts/validate-docs.py` pass.
- Theos package build: exit 0; `tweak/packages/com.spotipw_3.6.2_iphoneos-arm.deb`
  rebuilt from the final source at 22:48 (2,817,052 bytes, SHA-256
  `2083af3097e106c84dad8056c608986f7e96e9595f426876a6050ee32a3d216b`). The packaged
  dylib contains the final warning strings and no `SpotifyGlassLiveActivity.appex`
  literal (0 matches). This is a tweak package, not an IPA and not a release candidate.
- `verify-source-foundation.py --json`: exit 3, BLOCKED, 29/77, 48 unmet,
  `candidate.ipa` BLOCKED.
- `verify-foundation.py outputs/Spotium-v4-test.ipa --mode v4 --json`: exit 4,
  FAIL: already-built Spotium output, not a Chroma foundation.
- `verify-ipa.py outputs/Spotium-v4-test.ipa --json`: exit 1, FAIL, PASS 25,
  FAIL 4 (`plist.overlay`, `pixie.engine`, `pixie.injection`, `pixie.notices`).
- No new IPA was built. `outputs/Spotium-v4-test.ipa` is an old non-candidate
  artifact and is rejected by both verifiers.

## 13. Next steps

1. **Move the launch date.** The v4 launch on 24–25 December 2026 is not technically
   defensible while 48 required features remain unmet and no candidate IPA passes
   verification.
2. **Decide the scope path with the project owner.** Either obtain authorized
   Chroma source, assets and server/authorization agreements for the 20 blocked
   requirements and complete the remaining 28 source/evidence items, or explicitly
   redefine v4 scope as a Spotium-owned release. The source-foundation gate must not
   be edited to hide the difference.
3. **Finish the 20 incomplete features** only with verified Spotify 9.2.4 class
   contracts and runtime/device verification. Start with those that need no external
   permission (`CH-AC-04`, `CH-AC-17`, `CH-EI-03`, `CH-EI-04`, `CH-LS-07`,
   `CH-MI-06`–`CH-MI-12`, `CH-MI-15`, `CH-MP-06`, `CH-MP-12`).
4. **Close the four reconstructable and three unknown items with evidence**, not
   guesses: record Spotify 9.2.4 page contracts or Chroma captures first.
5. **Build a real candidate IPA only after the source foundation passes**, with
   Pixie 1.5, correct plist overlay and notices. Then run
   `verify-source-foundation.py`, `verify-foundation.py` and `verify-ipa.py` on it,
   and complete Spotify runtime and physical-device verification.
6. **Keep provenance intact:** no compiled-only Chroma binaries as source, no
   unauthorised copying, and no Plus/server gate imitation.
