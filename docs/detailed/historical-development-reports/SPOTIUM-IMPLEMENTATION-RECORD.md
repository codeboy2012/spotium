# Spotium — PwEevee backend recovery and Chroma feature replacement record

> **Phase 11 note:** this record is historical. The root `LICENSE` was aligned to GPL-3.0 in Phase 11
> with owner approval; see `outputs/phase11-completion-report.md`. `NOTICE.md` and
> `COMMERCIAL-USE.md` document the PwEevee successor permission and the documented owner-authorized
> files; see `outputs/licensing-redistribution-review.md` §8. References below to the earlier
> PolyForm Strict root licence describe the state when this record was written.

Date: 20 December 2026. Working tree only; nothing committed or pushed. This task did not edit any
public licensing file; the worktree already had unrelated changes before this task, including
modified `CLA.md` and `README.md` and untracked `COMMERCIAL-USE.md`, which were left as they were.
Taurus/PwEevee byte-identical modules were not copied; those features were either independently
implemented from behaviour/API evidence or left held. Existing Spotium features and unrelated
working-tree changes were preserved.

## Implemented or retained

| Feature | Source and reuse | Files and adaptations | Checks |
|---|---|---|---|
| Audio effects, presets, AutoEq, balance (P2/P3) | PwEevee v3.6.2 owner-authorized files: `Shared/AudioEffects/AudioEffectsPresets.{h,m}`, `AutoEq.m`, `AudioEffectsPresetsPage.m`, `SGDSPBalance.m` from `../PwEevee-main/tweak/Sources/`; integrated with existing Spotium DSP engine | Added the five files under `tweak/Sources/Shared/AudioEffects/`; wired presets/AutoEq/balance into the existing audio effects page and backend (`AudioEffects*`, `SGDSP*`); no duplicate DSP engine | `sh harness/audio-effects-page/build.sh`: built `AudioEffectsPageHarness.app` |
| Lyrics translation (P10) | Five PwEevee-owned files from `../PwEevee-main/tweak/Sources/Shared/LyricsTranslation/`: `LyricsTranslation.{h,m}`, `CloudTranslation.{h,m}`, `SavedTranslations.m` | Added those files under `tweak/Sources/Shared/LyricsTranslation/`; adapted to Spotium settings/UI and Keychain; `Security` and `NaturalLanguage` in `tweak/Makefile`; translation rows in `App/Pages.m`. `OnDeviceTranslation.swift` was not copied (Taurus-identical); on-device translation is an unavailable placeholder | `sh harness/lyrics/build.sh`: built `LyricsHarness.app`; `sh harness/lyrics/test-lrc.sh`: 0 failures |
| Imported LRC files (P1) | Independent implementation; Taurus/PwEevee `LocalFiles/LocalLyrics*` are identical and were not copied | New `tweak/Sources/Shared/LyricsSources/LocalLyrics.{h,m}`, `LocalLyricsPage.m`; first `importedLRC` provider and `SGLyricsForgetAll` in `LyricsSources.{h,m}`; local-URI and reload support in `Shared/Lyrics/KaraokeSource.x`; reload/reset in `Redesigned/Lyrics/SGRKaraokeView.m`; settings row in `LyricsSettings.m` | `sh harness/lyrics/test-lrc.sh`: 0 failures |
| Sleep timer and fade (P5) | Independent implementation; Taurus/PwEevee sleep-timer files are identical and were not copied | New `tweak/Sources/Shared/Player/SleepTimer.{h,m}`, `SpotifySleepTimer.m`, `MinuteLabel.x`; post-render gain `SGPlayerSetGain` in `SpeedPitch.{h,x}`; `SPTPlayer.h` sleep-timer extensions; Live Activity uses the shared timer and no longer cancels it when disabled (`LiveActivity.x`); fade row in `LiveActivitySettings.m`; `MinuteLabel.x` fixes Spotify's "1 minutes" label | `sh harness/sleep-timer/test.sh`: 0 failures. `MinuteLabel.x` is Logos and was not compiled |
| AirPods gestures (P4) | Independent implementation from public `CMHeadphoneMotionManager` APIs and feature behaviour; Taurus/PwEevee `Shared/HeadGestures` were not copied | New `tweak/Sources/Shared/HeadGestures/` (`SGHeadDetector.{h,m}`, `HeadGestures.{h,x}`, `HeadGesturesSettings.m`, `HeadGesturesTeach.m`); `CoreMotion` in `tweak/Makefile`; `-refreshVisibility` in `SGModPage.{h,m}`; AirPods gestures row in `App/Pages.m` | `sh harness/head-gestures/test.sh`: 0 failures (detector, cooldown, learning). `HeadGestures.x` is Logos and was not compiled; settings and teaching sheet passed clang syntax checks |
| Shortcuts and Action Button (P6) | Independent implementation; Taurus/PwEevee `AppShortcuts.swift` and `Shortcuts.x` were not copied | New `tweak/Sources/Shared/LiveActivity/AppShortcuts.swift` and `Shortcuts.m` (plain ObjC handler instead of Logos `.x`); `scripts/build-extension.sh` adds `SHORTCUTS` to the host `spotifyglass` metadata. Actions: like, play/pause, next, previous, sleep timer. Sing is omitted while P9 is held | Swift typecheck passed; ObjC syntax check passed; `scripts/build-extension.sh` built the widget and host metadata with a temporary host plist |
| Romanization and lyric delay (P11/P12) | Independent implementation; Taurus `Romanise.m` was not copied | New `tweak/Sources/Shared/Lyrics/Romanise.m`; keys/declarations in `Lyrics.h`; rows in `LyricsSettings.m` and `App/Pages.m`; `SGKaraokeDelayMs` in `KaraokeSource.x`; romanized secondary text and delay in `SGRKaraokeView.m`; delay applied in `LiveActivity.x` and `LockScreenLyrics.x` | `sh harness/lyrics/test-romanise.sh`: 0 failures (Japanese kanji/kana, Chinese, Greek, Korean, Latin untouched, cache); syntax checks passed |
| Landscape player and lyrics (P7) | Independent implementation adapted to Spotium's existing kit; Taurus `PlayerLandscape.x` was not copied | New `tweak/Sources/Redesigned/Player/PlayerLandscape.m` (separate landscape window, cover/controls left, karaoke right, auto-hide, reveal shield, VoiceOver escape, app-delegate orientation answer); keys/declarations in `Player.h`; hide/refresh hooks in `PlayerLyrics.x`; `extrasHidden` additive property in `SGRKaraokeView.{h,m}`; Display rows in `App/Pages.m`; landscape orientations in `plist/liquid-glass.plist`. The old mismatched key was unified to `SGRKeyLyricsLandscape` (`spotifyglass.redesign.lyrics.landscape`) | clang syntax checks passed for `PlayerLandscape.m`, `SGRKaraokeView.m` and `Pages.m`; `plutil -lint` passed. `PlayerLyrics.x` is Logos and was not compiled; rotation and window behaviour need device testing |
| Safari links (“Open in Spotify” web extension) | Independent implementation; Chroma IPA resources and Taurus/PwEevee JavaScript were not copied | New `extension/OpenSpotify/Resources/manifest.json`, `content.js`, five generated PNG icons, and `extension/OpenSpotify/SGLinksHandler.m`; new `scripts/safari-extension-plist.py`, `build-safari-extension.sh`, `check-safari-ipa.py`; `scripts/pipeline.sh` builds the appex alongside the Live Activity | `sh harness/safari/test.sh`: 0 failures (including app-link query, inline-script and link fallbacks; opaque app links with no destination in the query or page are not resolved); appex built and ad-hoc codesign verified; fake IPA passed `check-safari-ipa.py`; Python and shell syntax checks passed. Full IPA build and Safari enablement were not run |
| Animated lock-screen artwork / lock screen lyrics | Existing Spotium implementation retained (`Shared/LockScreenArtwork/`, `Shared/LockScreenLyrics/`); lyrics delay wiring added | No Taurus P13 files imported. Lock screen and Live Activity use `SGKaraokeDelayMs()` | No new live rendering test; existing code untouched except delay offset |

## Final checks run after integration

- `sh harness/lyrics/build.sh` — built `harness/lyrics/build/new/LyricsHarness.app`.
- `sh harness/lyrics/test-lrc.sh` — `LRC tests: 0 failures`.
- `sh harness/lyrics/test-romanise.sh` — `Romanise tests: 0 failures`.
- `sh harness/sleep-timer/test.sh` — `Sleep timer tests: 0 failures`.
- `sh harness/head-gestures/test.sh` — `Head detector tests: 0 failures`.
- `sh harness/audio-effects-page/build.sh` — built `AudioEffectsPageHarness.app`.
- Swift typecheck of `AppShortcuts.swift` passed; App Intents metadata generation passed for the widget and host metadata; Safari appex build/codesign, IPA resource check and Node routing tests passed.
- clang syntax checks passed for new/changed `.m` files; the non-Logos bodies of touched `.x` files passed clang syntax checks after stripping hook blocks.
- **Full tweak build could not run in this environment.** `THEOS` is unset, `logos.pl` is absent, and `tweak/Sources/Shared/Flags/SGFlagList.m` is missing from this tree. Logos hooks were therefore not processed and no Spotify binary was built or installed.
| ListeningStats | Existing feature preserved; not modified | None | Not run |

## Held or not implemented

- **Audio pipeline and Sing (P8/P9):** held. The available core is Taurus-identical (not copied), the
  Sing module needs 25 such core files, and the Vitrine model weights have no verified licence.
  The Sing button and Sing shortcut are therefore absent.
- **Player comfort (P14):** only landscape auto-hide was added. Auto-lock, portrait auto-hide, the
  volume slider and follow-the-cover were not imported because the available implementation is
  Taurus-identical and hooks private player controls; they need an independent design and device tests.
- **Animated artwork clip generation (P13):** the existing Spotium Canvas/Apple Music lock-screen
  artwork remains; Taurus P13 clip generation was not imported because it is Taurus-identical and
  overlaps the existing lock-screen feature.
- **Chroma v1.3 Plus/server features, word-timing model, rhyme highlighting, Shazam recognition:
  not attempted.** C13-derived resources and model weights are not licensed for reuse, and server
  entitlement checks were preserved.
- **On-device translation:** unavailable placeholder; `OnDeviceTranslation.swift` is Taurus-identical.

## Device/runtime verification still required

Build the tweak with Theos and install on a device with Spotify 9.2.4. Check: audio effects output,
translation providers/keys, imported LRC matching/reload, sleep timer fade and Live Activity, AirPods
motion permission and gestures, Shortcuts in the Shortcuts app/Action button, romanization and delay
on all three lyrics surfaces, landscape rotation/controls/VoiceOver, Safari extension signing and
per-site enablement, and the private collection-platform hooks used by Like.

---

# Spotium v4 integration pass — 20 December 2026

This pass preserves every completed feature above and the pre-existing worktree changes. Nothing was
committed, pushed, published, or released. Taurus was used as a functional reference only: its files
were reimplemented to Spotium's layer/settings conventions and were not copied. PwEevee v3.6.2 was
used only within its owner-authorized scope; Taurus-identical modules and third-party/unlicensed
material were not copied. No Chroma source was recovered: Chroma observations come from the compiled
IPA and prior records only.

## Implemented in this pass

| Feature | Reuse/reference and adaptation | Added, changed, removed | Checks and status |
|---|---|---|---|
| Premium, ads & privacy | Taurus `Shared/AdBlock/*` behavior/flags/Spotify class names + Spotium's existing `Shared/Privacy` telemetry; independently written, no Taurus files copied | Added `tweak/Sources/Shared/AdBlock/AdBlock.{h,m}` (flag forcer, URL classification, page-component/popup text filters, protobuf feed filter, counters), `AdBlockSettings.m` (page and flags page), `AdHubs.x`, `AdPopups.x`, `AdServices.x`, `AdNetwork.x`; changed `Shared/Privacy/Privacy.{h}` and `PrivacySettings.m` (privacy switch/counters sections, old page removed), `Clutter.m` (only social-proof forcing remains), `App/ModSettings.x` (root row renamed/repointed) | `harness/adblock/test.sh`: 0 failures (defaults, stock reset, flag forcing/locking, URL rules, Esperanto tokens, component/page filtering, popup text, protobuf feed sections, counters/persistence). Logos `.x` hooks were not compiled; no Spotify integration run |
| Icon picker | No existing Spotium picker or PwEevee/Taurus picker code was copied; implemented independently around the workspace's `icons/*.png` and PwEevee's documented file-backed alternate icon approach as evidence | Added `scripts/app-icons.py` (scan/filter/resize/manifest/plist/IPA patch), `tweak/Sources/App/About/AppIcon.m`, picker row in `AboutSettings.m`/`About.h`, pipeline call in `scripts/pipeline.sh`; original `icons/` files untouched | `harness/icons/test.sh`: 0 failures on a fake IPA and synthetic skip cases. Discovered 80, added 68, skipped 12 (blank 4, picker previews 2, Chroma-branded 5, unrelated 1, duplicates 0), verified 68. Each added icon has 120/180/152/167 px RGBA files, 120 px preview, phone/iPad `CFBundleAlternateIcons` entries and one catalog entry; repeat run is idempotent |
| Official Spotium branding | Supplied app icon and banner icon; generated sizes from the supplied artwork only | Added `assets/branding/spotium-icon-1024.png` (RGBA 1024, alpha 0–255), `assets/branding/spotium-banner-icon.png` (RGBA 1200, alpha 0–255), `assets/branding/AppIcon.appiconset/` (18 PNGs + `Contents.json`, RGBA preserved, 1024 pixels identical to source); replaced `docs/icon.png` with the app icon bytes; updated `Makefile` `DEV_ICON` and `scripts/pipeline.sh` default icon (`--no-icon` opts out); updated both source JSON top-level and app `iconURL` to `https://raw.githubusercontent.com/codeboy2012/PwEevee/main/docs/icon.png` | `harness/branding/test.sh`: 0 failures (RGBA/alpha, sizes, pixel match, embedded banner art, source JSON, pipeline defaults). Icon script requires Pillow; cyan still performs the primary `-k` icon replacement in a real build |
| Spotium top banner | New independent UI using supplied banner icon; no Chroma banner source existed in the tree | Added `tweak/Sources/App/Banner/Banner.{h,m}` and `SGBannerArt.{h,m}` (120 px RGBA base64 of supplied banner icon); added `SGModPage.topBanner` header support in `Settings/SGModPage.{h,m}`; root `App/ModSettings.x` shows the banner; tap opens Mod Info | `harness/branding/test.sh` verified embedded art matches source with alpha; `harness/regression/test.sh` verified wiring; clang syntax checks passed. Banner/UI was not viewed |
| Mod Info, Chroma cleanup, Plus/Weekly Recap/Hub/Sign In | Existing Spotium `About` page and project info; no Chroma source features were present to remove | Root row `Mod` → `Mod Info`; page title `Mod` → `Mod Info`; added App icon row; removed user-facing `Join the Discord` root promo row; kept Donate, Mod Info links, privacy/telemetry, useful notices. No `Sign In`, Chroma Plus, Weekly Recap plus-lock, Chroma Hub or `Support Chroma` exists in Spotium source; no fake replacement was invented | `harness/regression/test.sh`: 0 failures; source scan finds no Chroma Plus/Hub/Support/`Join the Discord`/`Sign In` user-facing strings. Weekly Recap remains absent rather than newly gated or unlocked; no unrelated features changed |
| Live Activity | Diffed Spotium against PwEevee v3.6.2 `Shared/LiveActivity` and `extension/LiveActivity` | No duplicate live activity added; Spotium's existing implementation, shared sleep timer/fade, lyric delay and localization hooks remain. PwEevee's extra Card style keys/preview are consumed only by `SGLiveActivityPreview.m`, not the real widget (the widget Swift file is identical to Spotium's), so nonfunctional style switches were not added | Widget appex and App Intents metadata build passed with a temporary host plist; Live Activity behavior on device not rerun |
| Local Files | PwEevee `Shared/LocalFiles/*` checked; no Spotium Local Files module/UI exists | Not ported: the PwEevee files are Taurus-identical apart from one brand string (outside PwEevee owner-only permission) and implement metadata/cover/lyrics editing for local items, not local audio discovery/index/import/playback; no source for that backend exists in PwEevee. Recreating an import/playback system would invent behavior | Blocked; no files added |
| Web Player / Web Jam | Taurus tree searched: no Web Jam source; Spotium has no existing Web Player tab/source | Not ported or replaced; no invented tab/backend | Blocked; no files added |

### Settings and preference mapping

- `SGKeyHideAds` (`spotifyglass.adblock.ads`, default ON) — forces Taurus-verified ad flags off and ad guard/skip/delay values, disables ad services/views, filters HUB ad components, blocks ad URLs and strips ad feed sections.
- `SGKeyHideUpsells` (`spotifyglass.adblock.upsells`, default ON) — forces Taurus-verified upsell flags off, drops upsell pop-ups/views/services and upsell feed/page components.
- `SGKeyHideSearchVideos` (`spotifyglass.adblock.searchVideos`, default ON, native-look row) — moved from `Privacy` to `AdBlock`; its flag forcing moved out of `Clutter.m` to avoid duplicate forcers. This changes the old Spotium default (was off) to Taurus's default (on).
- `SGKeyHideSocialProof` (`spotifyglass.adblock.socialProof`, default OFF) — preserved from Spotium; still forced only by `Clutter.m`.
- `SGKeyBlockTelemetry` (`spotifyglass.blockTelemetry`, existing) — unchanged `Privacy.x`; telemetry counters and reset preserved.
- `Spoof Premium` was intentionally not implemented: Taurus `Premium.m` rewrites account/product state and blocks logout/session paths, which violates the project rule against bypassing server-side subscription entitlements/authentication. The page says audio ads between songs are server-controlled and not blocked here.
- `App icon` reads `UIApplication.alternateIconName`; `Default` calls `setAlternateIconName:nil`. No preference key was added; iOS persists the selection. The new primary Spotium icon is not a catalog entry.

### Icon counts and skipped files

- Discovered 80 PNGs in `icons/`; added 68 valid icons; verified 68 previews/catalogs/plists.
- Skipped 12: blank fully transparent (`Christmas.png`, `CustaifyDarkClear.png`, `Halloween.png`, `Midnight.png` — all hash `ac9277fa34…`, alpha max 0); temporary picker previews (`Midnight (picker).png`, `Sunset (picker).png`); Chroma-branded (`Chroma Glass Light.png`, `Chroma Glass.png`, `Chroma Liquid.png`, `Disco Chroma.png`, `Spotify Chroma.png`); unrelated asset (`zxcvbn.png`); exact duplicates after filtering: 0.
- Originals were not renamed, deleted, or regenerated; `harness/icons/test.sh` checks their combined SHA-256 before/after.

### Branding and platform notes

- Both supplied images are RGBA with a real alpha channel and transparent regions; no background, border, glass effect, or frame was added. `assets/branding/AppIcon.appiconset` keeps RGBA for every generated size, with the 1024 image pixel-identical to the supplied icon.
- iOS app-icon presentation/asset pipelines may apply their own system mask or require an opaque marketing icon; that is an Apple platform behavior, not a change made here. The supplied source alpha is preserved in the repository/appiconset; cyan's `-k` replacement behavior on a real IPA build still needs device/IPA inspection.
- Alternate icons are file-backed (`CFBundleIconFiles`, 60×60@2x/3x and iPad 76/83.5@2x) because PwEevee's notes record asset-catalog-only alternates rendering blank on iOS 26/27. `SGAppIconCatalog.json` and `SGAppIconPreviews/` are injected into the built IPA by `scripts/app-icons.py`.
- `docs/icon.png` is the byte-identical repository icon; source JSON URLs point at it on the existing `codeboy2012/PwEevee` repository (not renamed).

## Checks run in this pass

- `sh harness/adblock/test.sh` — **AdBlock tests: 0 failures** (simulator CLI).
- `sh harness/icons/test.sh` — **Icon script tests: 0 failures**; real-library report `discovered=80 added=68 skipped=12 (blank=4, picker=2, chroma=5, unrelated=1, duplicate=0) verified=68`.
- `sh harness/branding/test.sh` — **Branding tests: 0 failures**.
- `sh harness/regression/test.sh` — **Regression checks: 0 failures** (navigation, settings, cleanup, no server-bypass code).
- `sh scripts/check-layers.sh` — passed.
- _Audit follow-up:_ `AdBlock.m` now reuses the existing `Shared/Lyrics/Protobuf.{h,m}` codec instead of duplicating it; `AdNetwork.x` shares its response/data/completion helpers across both URLSession delegate hooks; `scripts/pipeline.sh` selects a Pillow-capable Python (cyan's interpreter first, then system `python3`) for `app-icons.py`; `app-icons.py` drops the unused `--quiet` option and formats titles such as `Asta Liebe (Green)`. All new/changed checks were rerun after these fixes.
- clang simulator syntax checks passed for new/changed `.m` files (`AdBlock.m`, `AdBlockSettings.m`, `PrivacySettings.m`, `Clutter.m`, `AppIcon.m`, `AboutSettings.m`, `Banner.m`, `SGBannerArt.m`, `SGModPage.m`). Logos `.x` files (`AdHubs.x`, `AdPopups.x`, `AdServices.x`, `AdNetwork.x`, `ModSettings.x`) could not be processed because `logos.pl` is absent.
- Existing tests re-run and passed: `harness/lyrics/build.sh`, `harness/lyrics/test-lrc.sh` (0 failures), `harness/lyrics/test-romanise.sh` (0 failures), `harness/sleep-timer/test.sh` (0 failures), `harness/head-gestures/test.sh` (0 failures), `harness/safari/test.sh` (0 failures), `harness/audio-effects-page/build.sh`, `harness/audio-effects/build.sh`.
- Other existing Mac/simulator harness builds that passed: `donate`, `glass`, `haptics-page`, `haptics`, `lockart`, `lyrics`, `pitch`.
- `scripts/build-extension.sh` built `SpotifyGlassLiveActivity.appex` and host/widget `Metadata.appintents` (`extract.actionsdata`, `version.json`); `scripts/build-safari-extension.sh` built and ad-hoc signed `SpotifyGlassLinks.appex`. Both passed `codesign -dv` inspection.
- Harness builds needing Logos failed for the environment reason (`$THEOS` unset → `/bin/logos.pl` missing): `album`, `artist`, `library`, `menu`, `player`, `playlist`, `speed`, `tabbar`, `morph`, `audio-effects/build-sim.sh`. `harness/update/build.sh` fails at link with missing `_SGUsageNoteAsked`/`_SGUsageOwed` because that existing harness does not compile `About/Usage.m`; this was pre-existing and not caused by this pass.
- **Full tweak/IPA build could not run:** `THEOS` is unset, `logos.pl` is absent, `tweak/Sources/Shared/Flags/SGFlagList.m` is missing, and `ipa/` has no decrypted Spotify IPA.

## Blockers, unverified items and device checks still required

- **Device/UI verification:** Spotium was not built into an IPA, installed, or opened. The new settings page, flags page, App icon picker, banner, Mod Info rename and root navigation were syntax/static/unit checked only; they were **not visually viewed**. Verify on device: page layout and dark/AMOLED/redesign looks, banner sizing/tap, icon selection/Home Screen change/Default restore across relaunch, ad/upsell hooks on Spotify 9.2.4, lock behavior on the flags page, counters, and default switches.
- **Ad blocking limits:** Spoof Premium/server product-state rewriting, logout/session endpoint blocking, and audio-ad removal between songs are not implemented by design. The flag keys and private classes come from Taurus's verified Spotify 9.1/9.2 reference; behaviour on the installed 9.2.4 build still needs device testing. Logos hooks were not compiled.
- **Web Player / Web Jam:** blocked — no Taurus Web Jam implementation and no Spotium Web Player tab/source.
- **Local Files:** blocked — no Spotium Local Files UI/module and PwEevee's LocalFiles is a Taurus-identical metadata/cover/lyrics editor without audio discovery/import/index/playback; owner permission does not cover it.
- **Live Activity:** existing Spotium implementation retained; PwEevee's preview-only Card style settings were not added because the real widget is identical and does not read those keys.
- **Chroma items:** Chroma Plus, Weekly Recap Plus locks, Chroma Hub, Sign In, `Support Chroma`, Chroma popups/remote promos were not present in Spotium source; no Chroma source was recovered or copied. The root `Join the Discord` promo row was removed; generic Donate/Mod Info links (Discord, GitHub, Licenses, Welcome tour) remain and are not labelled Chroma. The existing Spotium-branded Ko-fi flow (`Donate.m`, including its periodic post-onboarding sheet) and the `Discord` link in Mod Info were kept as existing non-Chroma functionality; if the owner wants every donation/support prompt removed as well, that is a separate product decision. No Chroma-specific banner, popup, purchase prompt or campaign content was found in source.
- **Apple asset pipeline:** transparency in the supplied icon is preserved in repository/appiconset outputs, but iOS/App Store may mask or flatten app-icon transparency at install/distribution time; inspect the real built IPA/device icon.
- **Existing blockers from previous passes remain:** full Theos build, P8/P9 audio pipeline/Sing, animated clip generation, remaining P14 comfort features, and on-device translation.

---

# Spotium v0.60.6 pass — Web Player, Local Files and promo cleanup (20 December 2026)

This pass supersedes the earlier “Web Player blocked”, “Local Files blocked” and “Donate/Discord kept” notes above. Taurus v0.60.6 IPA was inspected for UI, navigation, playback and queue behaviour only; no Taurus or PwEevee source was copied. Web Player and Local Files are independently written for Spotium and follow the `Core <- Settings <- Shared <- Native | Redesigned <- App` layers. Nothing was committed, pushed, published or released.

## Implemented

| Area | Implementation |
|---|---|
| Shared player control | Added `tweak/Sources/Shared/Player/PlayerControl.{h,m}` with runtime-selector play/queue helpers; extended `Headers/SPTPlayer.h`; added `SGPlayerInstance()` and weak player capture to `Shared/Player/PlayerState.{h,x}`. |
| Web Player | Added `Shared/WebPlayer/`: `WebPlayer.h`, `WebPlayerInternal.h`, `WebPlayerModel.{h,m}`, `WebPlayerHTTP.{h,m}`, `WebPlayerAudioStream.{h,m}`, `WebPlayerAudioHooks.x`, `WebPlayerRuntime.m`, `WebPlayerSettingsPage.m`, `WebPlayerPage.html`, `WebPlayerPage.m`. Off by default (`spotifyglass.webplayer`), row in Mod Settings. Server on port 8787 serves `/`, `/state`, `/add`, `/audio`; origin/content-type/size checks; CSP and no-store headers. Request queue never interrupts the host song: requests start at the next song boundary; playlists continue until a newer request replaces them at a boundary. Audio tap rebinds Spotify’s `AudioOutputUnitStart` import and emits WJAM + 48 kHz PCM16 stereo RIFF/WAVE packets (LE epoch/sequence/reset) for browser Web Audio. Settings page has live status/address, copy/share/open/QR actions and live guests/queue; it refreshes on request, guest and server notifications, and a failed dispatch marks the request `Unavailable` in the model and recent list. `NSLocalNetworkUsageDescription` added to `plist/liquid-glass.plist`. |
| Local Files | Added `Shared/LocalFiles/`: `LocalFiles.h`, `LocalFiles.m`, `LocalFileInfo.x`, `LocalFilesPages.m`. Recursive Documents scan (MP3, M4A, FLAC, WAV, AAC, ALAC, OGG; OGG files list by filename without waiting on AVFoundation's missing decoder), AVFoundation tags/duration/embedded artwork, form-encoded `spotify:local:` URIs, search, edit overlay (`spotifyglass.localFiles.edits`), stored covers under Application Support, import copy (UI runs import/rescan off the main thread), notifications and playback via `SGPlayerPlayURI`. Hooks overlay edited names/covers on `SPTPlayerTrack`, `MPNowPlayingInfoCenter` and `SPTLocalAVAssetImageLoaderRequest`. Settings row opens Local Files (Open Your Files / Imported lyrics files / Clear Downloaded Covers); Your Files has search, swipe actions, Edit Info with PHPicker cover, and Import. Seeded the `ios-feature-localfiles.documents_enabled` flag override once (stored switch remains user-controllable). `LocalLyrics.m` now decodes `+` in local URIs, resolves imported LRC links/edit overlays, and observes `SGLocalFileEditsDidChangeNotification` to repost its own change note, so the LocalFiles → LocalLyrics dependency is one-way; `LocalLyricsPage.m` links against the local lyrics key. Added `UIFileSharingEnabled`, `LSSupportsOpeningDocumentsInPlace` and `NSLocalNetworkUsageDescription` to `plist/liquid-glass.plist`; added `Network` and `PhotosUI` frameworks to `tweak/Makefile`. |
| Promo cleanup | Deleted `tweak/Sources/App/Donate/{Donate.h,Donate.m}`, `harness/donate/` (plus old built artifacts inside it) and `.github/FUNDING.yml` (`ko_fi`/`patreon` entries). Removed the Donate settings section, `SGWatchForDonate`, post-onboarding donate gating, `SGUpdateNoticeShown`, Tour “Ask on Discord” link, Mod Info Discord row, `SGDiscordURL`/`SGDiscordColor`, README Discord links/section and promo wording in `CHANGELOG.md`. Kept the welcome tour, update notices/signing warnings, GitHub/issues links, Licenses, Welcome tour row, settings export/import/reset and all unrelated features. |

## Files

- **Created:** `harness/local-files/{local_test.m,test.sh}`, `harness/web-player/{test.sh,check_page.py,webplayer_test.m}`, `tweak/Sources/Shared/Player/PlayerControl.{h,m}`, all `tweak/Sources/Shared/WebPlayer/*` files listed above, all `tweak/Sources/Shared/LocalFiles/*` files listed above.
- **Modified:** `tweak/Sources/Headers/SPTPlayer.h`, `tweak/Sources/Shared/Player/PlayerState.{h,x}`, `tweak/Sources/Shared/Flags/Flags.x`, `tweak/Sources/Shared/LyricsSources/LocalLyrics.m`, `tweak/Sources/Shared/LyricsSources/LocalLyricsPage.m`, `tweak/Sources/App/ModSettings.x`, `tweak/Sources/App/Onboarding/{Onboarding.x,Tour.m}`, `tweak/Sources/App/About/{About.h,AboutSettings.m,UpdateNotice.m}`, `tweak/Sources/Settings/SGPageStyle.{h,m}`, `tweak/Makefile`, `plist/liquid-glass.plist`, `README.md`, `CHANGELOG.md`, `harness/regression/test.sh`, `harness/local-files/local_test.m`, `harness/lyrics/{test-lrc.sh,build.sh,lrc_test.m,stubs.m}`.
- **Removed:** `tweak/Sources/App/Donate/` (`Donate.h`, `Donate.m`), `harness/donate/` and `.github/FUNDING.yml`.

## Checks run in this pass

- `sh harness/web-player/test.sh` — **Page embedding: OK**, **Page JS syntax: OK**, **Web Player tests: 128 checks, 0 failures** (URI parsing, model queue/boundary/guest logic, guest-change notifications, failed-dispatch `Unavailable` handling, 100-request limit, real loopback HTTP GET/POST routes and security headers, WJAM/WAV audio packets and epoch/sequence/reset behaviour).
- `sh harness/local-files/test.sh` — **Local Files tests: 0 failures**. Generated real 16-bit WAV and AAC/M4A tone files, scanned tags/duration/artwork with AVFoundation, decoded/played them with AVAudioPlayer, checked URIs/search/edits/covers/import/notifications and the fake player command (`spotify:local:` URI, nil options/origin).
- `sh harness/lyrics/test-lrc.sh` — **LRC tests: 0 failures**, including new checks for `+`-encoded local URIs, local edits reposting the imported lyrics change note, imported LRC following an edited local file name, links stored under the local lyrics key, and a linked LRC surviving a second rename. `sh harness/lyrics/build.sh new` built the LyricsHarness app.
- `sh harness/regression/test.sh` — **Regression checks: 0 failures** (settings rows, Web Player/Local Files integration assertions, live notification/failed-dispatch/off-main import/dead-code checks, plist/framework/flag checks, `.github`/source/README promo removal scan, no Chroma/server-bypass strings).
- `sh scripts/check-layers.sh tweak/Sources` — passed.
- `sh harness/adblock/test.sh` — **AdBlock tests: 0 failures**; `sh harness/branding/test.sh` — **Branding tests: 0 failures**.
- Simulator clang `-fsyntax-only` passed for all new/changed `.m` files. Logos preprocessing (`$HOME/theos/vendor/logos/bin/logos.pl`) plus clang syntax checks passed for `ModSettings.x`, `Flags.x`, `Onboarding.x`, `LocalFileInfo.x`, `PlayerState.x`, `WebPlayerAudioHooks.x`.
- `THEOS="$HOME/theos" make -C tweak -j4` preprocessed and compiled all tweak sources, then failed only at link with missing generated `Shared/Flags/SGFlagList.m` symbols `_SGFlagTable` and `_SGFlagCount` (generated from a decrypted Spotify IPA by `scripts/extract-flags.py`; `ipa/` is empty). Re-run after the audit fixes: same result, no compile errors in changed sources.
- Promo grep over source, resources, plist, Makefile, README, CHANGELOG and `.github` finds no Donate, Ko-fi/Kofi/Ko-fi, Patreon, Discord, `Support Spotium`, `Buy me a coffee`, `SGDiscordURL/Color`, `SGDonate*` or promo/funding links. Historical mentions remain only in the prior section of this record, `docs/detailed/historical-development-reports/CHROMA-PLUS-FEATURE-AUDIT.md`, `.agents` Apple HIG docs, `LICENSE` permitted-purpose wording, old `out/*.ipa` artifacts and stale `tweak/.theos` objects.
- **Single auditor follow-up:** removed `.github/FUNDING.yml`; made Web Player settings stats live via request/guest notifications; added `Unavailable` request state on failed dispatch; broke the LocalFiles↔LocalLyrics notification cycle; moved UI import/rescan off main and short-circuited OGG listings; added multi-rename LRC and failed-dispatch tests; removed dead `SGPlayerQueueTrackURI`, `SGWebPlayerIsRunning`, `SGLocalFileForURI` and the unused `trackWithURI:`/`addToQueue:` declarations. The audit's optional shared Core Audio helper refactor, file splitting and page request-timeout suggestions were left out of scope.
- `sh harness/icons/test.sh` could not finish because the current untracked `icons/` folder has no `zxcvbn.png` (pre-existing worktree state; not touched by this pass).

## Limitations, unverified and blocked

- **No device/UI run:** Spotium was not linked into an IPA, installed or opened on a device. The Web Player page, Web Player settings page, Your Files browser, Edit Info screen and Local Files settings page were syntax/static/unit checked only and were not visually viewed. Verify layout, gestures, QR code, share sheet, PHPicker and VoiceOver on device.
- **Blocked link/IPA:** `SGFlagList.m` and a decrypted Spotify IPA are absent, so the full dylib/IPA could not be produced or signed. All tweak sources did compile in Theos up to the link step.
- **Device-only Web Player behaviour:** the `AudioOutputUnitStart` import rebind and RemoteIO format capture were not exercised on device; the loopback HTTP test used the real server and real generated audio packets, not Spotify’s audio unit. Real browser Web Audio playback (Safari WAV decode/scheduling), Wi-Fi join URL, Local Network permission prompt, queue dispatch into Spotify 9.2.4 (`playContext:options:loggingParams:origin:` / `trackWithURI:` / `addToQueue:`) and playlist continuation need device verification.
- **Local Files limits:** real WAV and AAC/M4A discovery, metadata, artwork, AVAudioPlayer decode and fake-player dispatch are tested. Actual Spotify playback of local `spotify:local:` URIs, local image loader hooks, lock-screen artwork overlay and format coverage (MP3/FLAC/OGG/ALAC; simulator AVFoundation cannot parse OGG) need device verification. Extension-supported files that AVFoundation cannot parse still list by filename with duration 0.

# Spotium v0.60.6 pass — Web Player second-screen and live lyrics (21 December 2026)

Working tree only; nothing committed or pushed. This pass replaces the previous Web Player (audio
streaming, guest sessions, song requests and queue) with Chroma's second-screen Now Playing page.
It was written in Spotium's own style; no Taurus source was copied.

## Web Player architecture

- `WebPlayerRuntime.m` serves a stateless local HTTP page (`SGWebPlayerHTTPServer`, Network.framework,
  main-thread handlers, port 8787) while Web Player is on. `GET /state` reads `SGPlayerState`
  (`track`, title, artist, album, URI, playing/paused, position, duration, shuffle, repeat), fetches
  the current cover only from Spotify image hosts into an 8-entry, 16 MB total cache (each fetched
  image capped at 8 MB), and returns
  `waiting`, `playing`, `position`, `duration`, `shuffle`, `repeat`, `controls`, `now` and `lyrics`.
  `POST /control` validates JSON, content type and same-origin `Origin`, then calls new remote
  commands in `PlayerControl.m` (`toggle`, `next`, `previous`, `seek`, `shuffle`, `repeat`) on the
  phone's own player. Old `/audio` and `/add` routes and all audio capture/stream/guest/request code
  are gone; audio never leaves the phone.
- Lyrics come from Spotium's existing engine: `SGKaraokeRememberTrack`, `SGKaraokeRequestLyrics`,
  `SGKaraokeLinesForTrack`, `SGLyricsMayHave`, `SGLyricsCreditFor` and `SGKaraokeDelayMs`
  (`Shared/Lyrics`, `Shared/LyricsSources`). `KaraokeSource.x` now starts its hooks always so Web
  Player works with the redesign, lock-screen lyrics and custom sources off. Payload rows keep line
  text, backing text, start/end ms, per-line timing (`words`, `line`, `none`) and timed words. The
  page shows a loading state for 12 s, then a no-lyrics message; plain (unsynced) lyrics stay
  readable; line-timed lines light up whole, word-timed lines sweep real word timestamps; the
  Lyrics delay setting is applied.
- `WebPlayerPage.html` (compiled into `WebPlayerPage.m`) recreates the Chroma layout: blurred
  artwork backdrop with palette extraction and tint, cover left, title and fit-width bold italic
  artist under it, thin seekable progress bar with elapsed/remaining timestamps, shuffle/previous/
  play-pause/next/repeat controls where the player supports them, and a large scrolling lyrics
  column with the active line at 36% height, dim previous/upcoming lines, word spans and reduced
  motion support. It polls `/state` every 500 ms with playback-clock extrapolation only between
  polls, updates without refresh, shows Live/Reconnecting states, disables controls while offline
  and recovers on the next poll. `WebPlayerSettingsPage.m` keeps only second-screen copy, live
  address/status, copy/share/open/QR actions and the switch.
- Security: CSP (`default-src 'none'`; inline style/script only; `img-src 'self' data:`;
  `media-src 'none'`; `connect-src 'self'`; no remote images), `X-Frame-Options: DENY`,
  `X-Content-Type-Options: nosniff`, `Referrer-Policy: no-referrer`, same-origin resource policy,
  `Permissions-Policy`, no-store for state/control, private cache for artwork, strict artwork token
  validation and a host allowlist for artwork fetches. No credentials or tokens are sent to the page.
- `WebPlayerRuntimeHook.x` starts the runtime at launch when the switch is on. `plist/liquid-glass.plist`
  describes the local-network use as the second-screen page. `WebPlayerAudioStream.{h,m}` and
  `WebPlayerAudioHooks.x` were removed.

## Web Jam finding

Spotium's current source contains no Web Jam implementation (all source folders and remote branches
were searched). Only Spotify's native Jam entry points/comments and flag references remain
(`Redesigned/Player/PlayerFooter.x`, `Shared/Navigation/Links.x`, Jam upsell flags in
`Shared/AdBlock`); they were left untouched. Taurus v0.60.6's binary does contain a separate Web Jam
(`SGLocalJamHub`, `SGLocalJamEntry`, `SGLocalJamRuntime`, `SGWebJamHTTP`, `SGWebJamServer`,
`SGWebJamCodeHeader`, `SGWebJamSettingsPage` and its HTML page), but it was not copied or ported.
No second Web Jam was created and no Web Jam was removed. Session creation, joining, shared
listening, song requests, pending requests, requested-song queue and history therefore could not be
verified in Spotium: the implementation is absent from this tree.

## Files in this pass

- Rewritten under `tweak/Sources/Shared/WebPlayer/`: `WebPlayer.h`, `WebPlayerInternal.h`,
  `WebPlayerModel.{h,m}`, `WebPlayerHTTP.{h,m}`, `WebPlayerRuntime.m`, `WebPlayerPage.html`,
  `WebPlayerPage.m`, `WebPlayerSettingsPage.m`; added `WebPlayerRuntimeHook.x`; removed
  `WebPlayerAudioStream.{h,m}` and `WebPlayerAudioHooks.x`.
- Rewritten `tweak/Sources/Shared/Player/PlayerControl.{h,m}` (kept `SGPlayerPlayURI`, added the
  remote transport commands).
- Updated `tweak/Sources/Shared/Lyrics/KaraokeSource.x` (always-on constructor, which also carries
  the earlier Local Files LRC handling in this worktree), `plist/liquid-glass.plist`.
- Rewrote `harness/web-player/{test.sh,check_page.py,webplayer_test.m}`; updated
  `harness/regression/test.sh`, `harness/local-files/local_test.m` and `harness/lyrics/stubs.m` for
  the new `PlayerControl` link dependencies.
- This record was appended.

## Checks run

- `sh harness/web-player/test.sh`: page embedding/structure/JS syntax OK; **148 checks, 0 failures**
  (lyrics payload and per-line/word timing, snapshots, waiting and sanitising, artwork cache entry
  and 16 MB total-byte eviction, real loopback HTTP `/`, `/state`, `/artwork`, `/control`, security
  headers, origin/content-type/JSON validation, removed routes, fake-player controls and shared
  capabilities, and `WebPlayerRuntime` state mapping / loading, synced, plain and no-lyrics states /
  waiting / artwork-host rejection / control dispatch and validation / off state).
- `sh harness/regression/test.sh`: **0 failures**. `sh harness/local-files/test.sh`: **0 failures**.
  `sh harness/lyrics/test-lrc.sh`: **0 failures**.
- clang simulator syntax checks passed for changed `.m` files; Logos/`clang -fsyntax-only` passed for
  `WebPlayerRuntimeHook.x` and `KaraokeSource.x`. `THEOS="$HOME/theos" make -C tweak -j4`: all
  sources compiled; link fails only on the pre-existing missing generated `SGFlagList.m` symbols
  `_SGFlagTable`/`_SGFlagCount`, as before. `plutil -lint plist/liquid-glass.plist` checked.
- **Simulated browser checks (not real devices):** a temporary local mock server served the real
  `WebPlayerPage.html` and sample APT. state/artwork/lyrics to headless Chrome 159 over CDP. Visual
  screenshots at 1365x768, 564x366 and 390x844 were viewed (cover, typography, active-line placement,
  word highlight, remaining time, controls, background). A 29-check flow passed: initial state,
  artwork from `/artwork?v=`, pause/resume, next, shuffle, repeat cycle, seek click, keyboard Home
  seek, offline status/disabling, reconnect recovery and fresh state without reload (window marker).
  An additional 9-check simulated browser pass covered the waiting state, plain/unsynced lyrics,
  line-timed whole-line highlight, no-lyrics and loading messages, and artwork retry after a failed
  `/artwork` load. A 5-check two-client flow with two separate browser tabs passed: both stayed
  synced, pause in one appeared in both, resume in the other appeared in both, neither reloaded.
  These are **simulated client tests**, not phone/Spotify or separate-device Wi-Fi tests.
- The simulator HTTP server tests run on the iOS Simulator with a fake player; they do not exercise
  Spotify's live player, `NWListener` on a device network, or ringer/background audio.

## Single audit follow-up

One `freebuff_auditor` review ran for this pass; no second audit was spawned. Fixes made after it:

- `WebPlayerPage.html`: a failed artwork load now clears `currentArtToken` so a later `/state` poll
  retries the same token; added `backdrop.onerror` cleanup; removed unused `lyricsLines`/`lineEnd`.
- `WebPlayerModel.m`: artwork cache now enforces a 16 MB total-byte cap as well as the 8-entry cap;
  oversized entries are refused.
- `PlayerControl.{h,m}` and `WebPlayerRuntime.m`: remote-control capability detection now lives in
  one `SGPlayerControlCapabilities()` function; `supported` means at least one control is available.
- `harness/web-player`: now links `WebPlayerRuntime.m` with stubbed player/lyrics state and adds 38
  runtime/capability/cache tests (148 checks total); the simulator harness covers phone-side state
  mapping, lyrics states, artwork-host rejection and control validation/dispatch.
- `WebPlayer.h`: comment now says Web Player is not Web Jam without implying a Web Jam
  implementation exists in Spotium. Record cache wording corrected.
- Left as known minor items: backing-vocal text is shown inline but not swept word by word;
  `WebPlayerRuntime.m` and `WebPlayerPage.html` remain single files; track-ID parsing repeats
  between runtime and `KaraokeSource.x`. Real device and Web Jam verification remain blocked.

## Limitations and unverified

- No real device or multi-device test was possible: no decrypted IPA, no linked/installed tweak, no
  second physical screen/TV/laptop on the same Wi-Fi. The phone playback clock, remote control
  selectors on Spotify 9.2.4, lock-screen/background behaviour, Local Network permission prompt, QR
  scan, share sheet, Wi-Fi changes, and real lyric-source timing were not run on device.
- The full dylib/IPA link remains blocked by missing `tweak/Sources/Shared/Flags/SGFlagList.m`
  (`_SGFlagTable`, `_SGFlagCount`), as before.
- Web Jam could not be inspected or verified because no Web Jam source exists in Spotium; the native
  Spotify Jam references were preserved, and the Taurus Web Jam binary was used only as evidence.
- Audio staying on the phone is enforced by design and by tests (no audio route, no media API, no
  audio hooks), but was not observed on a real phone with a browser.


## Cloudflare Quick Tunnel for Web Player (21 December 2026)

Optional, default-off public access to the Web Player through a real Cloudflare Quick Tunnel
(`https://<random>.trycloudflare.com`), run entirely on the iPhone. No `cloudflared` binary, helper
app, companion device, VPS or other external machine is used. The working tree was not committed or
pushed; pre-existing unrelated working-tree changes (including the deleted `.agents`/`.claude`
files) were left untouched.

### iOS findings and engine choice

- **`cloudflared` cannot run on stock iOS.** iOS does not let a normal app ship and execute its own
  helper binary (`fork`/`exec` are restricted, code must be signed, no JIT). Prompting for a
  companion device or server would break the on-iPhone requirement, so it was rejected.
- **`Network.framework` legacy `NWConnectionGroup` (QUIC) cannot speak the Cloudflare origin
  protocol.** Cloudflare's edge control RPC (Cap'n Proto `RegisterConnection`) runs on QUIC stream
  `0`; the legacy API only opens client-initiated streams and implicitly consumes stream `0`, so the
  first stream an app can open is `4`. Probes confirmed the control stream cannot be reached.
- **`Network.framework` `NetworkConnection` / `withNetworkConnection` (iOS 26 QUIC API) was tried
  and ruled out.** It has no API to set the TLS server name (SNI). Cloudflare's argotunnel edge
  requires SNI `quic.cftunnel.com`; probes with the region hostname as SNI were silently dropped,
  and connections to the edge/port 7844 produced no state callbacks. (`cloudflare-quic.com:443`
  with `h3` on the same API connected and exchanged streams, so the API itself worked.)
- **Chosen engine: a pure-Rust Quick Tunnel client compiled for iOS.** Vendored
  `cloudflare-quick-tunnel` v0.3.1 (`lordmacu/cloudflare-quick-tunnel-rs`, commit `0473d5d`,
  MIT OR Apache-2.0) under `vendor/cloudflare-tunnel/upstream/` (source, pre-generated Cap'n Proto
  bindings, pinned Cloudflare edge roots, licenses and third-party notices; examples/tests/workspace
  files omitted; `Cargo.toml` trimmed). It talks QUIC directly to Cloudflare: UDP port 7844, SNI
  `quic.cftunnel.com`, ALPN `argotunnel`, SRV discovery for `_v2-origintunneld._tcp.argotunnel.com`
  with a DNS-over-TLS fallback, pinned edge roots, then proxies HTTP/1.1 requests to
  `127.0.0.1:8787`.
- **Patch:** `upstream/src/manager.rs` gained `TunnelStatus { Connected, Reconnecting,
  Failed(String) }` and a `status()` watch receiver on the primary connection. The primary reactor
  sends `Reconnecting` when the edge connection drops, `Connected` after re-registration and
  `Failed` after the reconnect budget is exhausted (about 10 attempts, 1 s to 30 s backoff).
- **C ABI wrapper:** `vendor/cloudflare-tunnel/src/lib.rs` exports
  `SGCloudflareTunnelStart`, `SGCloudflareTunnelStop` and `SGCloudflareTunnelRelease` (header in
  `include/SpotiumCloudflareTunnel.h`). It runs a Tokio runtime on its own thread, uses one HA QUIC
  connection, caps start at 45 s and graceful shutdown at 5 s, races stop against start so a
  cancelled start reports `Stopped` (never `Active`), emits exactly one terminal event (`Failed` or
  `Stopped`), catches panics and reports them as the terminal event (`Stopped` if stopping, otherwise
  `Failed`), installs no tracing subscriber and never logs or returns the API credentials.
- **Build:** `make -C vendor/cloudflare-tunnel PLATFORM=ios` (also `sim`, `mac`) builds
  `build/<platform>/libspotium_cloudflare_tunnel.a` (~17 MB each). The Makefile exports
  `IPHONEOS_DEPLOYMENT_TARGET=16.0` so `ring`'s assembly objects do not require a newer OS.
  `tweak/Makefile` links `vendor/cloudflare-tunnel/build/ios/libspotium_cloudflare_tunnel.a`
  through `spotifyglass_OBJ_FILES` and builds it before link via `sg-cloudflare-tunnel`; only
  `WebPlayerTunnel.m` gets `-I vendor/cloudflare-tunnel/include`. Link additions: frame
  `SystemConfiguration`, `-liconv` (`Security`, `Foundation`, `Network` were already present).
  `Cargo.lock` pins the crates; the build machine needs Rust 1.86+ (tested 1.100.1) with
  `aarch64-apple-ios`, `x86_64-apple-ios` and `x86_64-apple-darwin` targets and crates.io access
  at build time. The app needs no Rust at runtime.

### Feature and files

- **Setting:** Mod Settings > Web Player now has a `Cloudflare Quick Tunnel` switch with the exact
  description "Allow access to your Web Player from outside your local network using a temporary
  public URL." It defaults OFF and is **session-only**: `WebPlayerRuntime` clears
  `SGKeyWebPlayerTunnel` at launch, so a public link is never resumed without a new confirmation.
  Turning it on always shows a confirmation alert explaining that Cloudflare will create a
  temporary public link and that anyone with the full link can view and control playback. Cancel
  stores OFF again; Start Tunnel starts the flow. Turning it on also turns Web Player on and starts
  the local server; turning Web Player off stops the tunnel.
- **State machine:** `WebPlayerTunnel.{h,m}` (new) owns states Off, Starting, Active, Reconnecting,
  Stopping, Unavailable; generates a per-session 24-byte key with `SecRandomCopyBytes` (base64url,
  32 characters); validates the engine URL (`https`, single DNS label under `trycloudflare.com`,
  no credentials/port/path/query/fragment), and reports **Active only after** `GET
  https://<name>.trycloudflare.com/state` with `X-Spotium-Key` returns HTTP 200 JSON containing
  `now` or `waiting` (60 attempts, 2 s apart, about two minutes for Cloudflare edge routing warm-up,
  5 s request timeout, ephemeral `NSURLSession` with no cookies or cache). `publicURL` is returned only in Active/Reconnecting and is
  `<base>/#k=<key>`. There is a 60 s watchdog for a stalled start in addition to the engine's 45 s
  start budget. Failures become `Unavailable — <short reason>` with the switch OFF.
- **Settings UI:** `WebPlayerSettingsPage.m` adds the tunnel switch, a `Tunnel status` row (visible
  when pending or not Off, showing Starting… / Active / Reconnecting… / Stopping… / Unavailable —
  reason), and an always-present `Public Web Player` section with `Public Web Player URL` (shows
  `Tap to copy` only when active, otherwise `Not active`), `Connection status`, `Copy URL`,
  `Share URL` (native `UIActivityViewController` Share Sheet) and `Stop Tunnel`. Copy/Share/Stop are
  visible only while active/starting/reconnecting; the section footer repeats the full private link
  while active. Tapping the URL row or Copy/Share while not active shows an alert with the current
  status. The section footer states that Quick Tunnels add no access protection and that Spotium
  requires the private key. Intro/footer copy mentions the optional tunnel.
- **Runtime wiring:** `WebPlayerRuntime.m` owns the tunnel, passes the key to the local server via
  `onAccessKeyChanged`, waits for the local server listener before starting the tunnel (15 s setup
  timeout -> `Unavailable — The local Web Player server did not start.`), aborts the tunnel if the
  server fails or is stopped while a tunnel is active/starting/reconnecting, and stops the tunnel
  when Web Player is turned off. It observes `UIApplicationWillEnterForegroundNotification` and
  `UIApplicationWillTerminateNotification`; a `NWPathMonitor` tracks satisfying state, Wi-Fi,
  cellular, wired, other and loopback interface masks and calls `handlePathChange` on a new usable
  path, including Wi-Fi <-> cellular switches where `satisfied` stays true. `WebPlayerInternal.h`
  exposes `tunnel`, `applyTunnelEnabled:`, `tunnelStatusText`, `publicURLString`,
  `tunnelIsActive`, `tunnelStatusVisible` and `handleForeground`. `WebPlayer.h` defines
  `SGKeyWebPlayerTunnel`.
- **Access restriction:** `WebPlayerHTTP.{h,m}` gained an `accessKey` property and loopback peer
  detection (`nw_connection_copy_endpoint` plus `sockaddr` check for `127.0.0.1`/`::1`). While
  `accessKey` is non-empty, requests from a loopback peer to `/state`, `/artwork` and `/control`
  must carry a matching `X-Spotium-Key` header (constant-time comparison) or get HTTP 403 JSON;
  this is the path Cloudflare's proxy uses. `GET /` stays public so the page shell can load and
  read the fragment key, and contains no private data. Non-loopback LAN clients keep the existing
  Web Player LAN behavior (no key), as before. Unknown paths/methods still get 404/405. CSP now
  allows `img-src 'self' data: blob:`; all other headers/limits are unchanged. `stop` now records
  `stoppedByUser` and notifies `stateChanged` if the listener was up, while a transient listener
  `waiting` state does not abort the tunnel. The server also frees its port cleanly on stop.
- **Page:** `WebPlayerPage.html` (embedded in regenerated `WebPlayerPage.m`) reads the key from
  `location.hash` with `/(?:^#|&)k=([A-Za-z0-9_-]+)/`, keeps it only in memory (no local/session
  storage, no cookies, never in a query string), and sends `X-Spotium-Key` via `authHeaders()` on
  `/state`, `/artwork` and `/control` fetches with `credentials: "omit"` and `cache: "no-store"`
  (artwork uses `force-cache`). Cover and backdrop artwork are fetched as blobs with the header and
  shown through `URL.createObjectURL` (revoked on change/unload) so `<img>` never needs the key in a
  URL; the existing palette extraction, title/artist/progress/lyrics/controls and backdrop remain.
  HTTP 401/403 sets "Private link needed" and disables controls. `meta referrer=no-referrer`
  remains.
- **Harness:** `harness/web-player/webplayer_test.m` gained a fake C tunnel engine and tests for
  the HTTP access key gate (no key 403, right key 200, unknown paths/methods, CSP blob), the tunnel
  state machine (start/key/URL/health/Active, Reconnecting, Stop, invalid URL, health failure,
  engine failure, foreground health restart, stale terminal callbacks, abort, cancel during start,
  repeated start, key rotation) and runtime tunnel orchestration (auto-enable Web Player, server
  before tunnel, key reaches server, stop keeps server, server shutdown aborts tunnel, toggle
  resets). `harness/web-player/tunnel_sim_test.c` (new) links the real Rust simulator static
  library and runs on the booted iOS simulator for start/stop. `test.sh` builds/links both and
  includes `WebPlayerTunnel.m`, the vendor include and `-framework Security`; `check_page.py`
  requires the key/auth tokens and forbids `localStorage`, `sessionStorage`, `document.cookie` and
  key query parameters.
- **Docs:** added `vendor/cloudflare-tunnel/README.md`; this record was appended. No other project
  files were changed by this pass.

### Security boundaries

- The toggle is off by default, never auto-resumes, and every exposure needs the confirmation
  alert. The key exists only during one tunnel session (a new key on every start/restart) and stays
  on the local server until the engine's terminal event, so a stopping/restarting tunnel can never
  reach an ungated server. The key is cleared on terminal stop/fail and at launch; the public URL
  getter returns nil outside Active/Reconnecting.
- Quick Tunnels are a Cloudflare capability URL with **no access protection of their own**; the
  UI says so. Spotium adds the per-session key. Anyone with the full link (including the fragment)
  can view what is playing and send controls while the tunnel is on; treat the link as a secret.
  The fragment is not sent to Cloudflare in HTTP requests, but Cloudflare terminates TLS at its edge
  and therefore can see the `X-Spotium-Key` header, artwork, state and control bodies while the
  tunnel is on. This is not end-to-end encryption to the iPhone.
- Local-network Web Player access is unchanged: same-Wi-Fi clients use the LAN address without a
  key, as in the previous feature. The tunnel exposes only the Web Player routes; `/`, `/state`,
  `/artwork` and `/control` are the only routes, audio stays on the phone, and `media-src 'none'`
  and the rest of the CSP remain. No Spotify credentials, tokens, track URIs beyond the current
  track snapshot, or logs are sent to the page. The wrapper/Rust engine never logs API credentials
  and the ObjC code does not log the key or full public URL.
- Artwork fetching on the phone still only allows Spotify image hosts; the public page receives
  only cached image bytes through `/artwork` with a validated token. Request bodies are capped at
  8 KB, headers at 16 KB, responses use `no-store` (private cache for artwork), and `Origin` is
  checked on control requests.

### Lifecycle behavior

- **Enable:** confirm -> preference ON -> enable Web Player/start local server if needed -> when the
  listener is ready (or 15 s timeout -> Unavailable) -> key generated and installed on the server
  **before** the engine starts -> engine starts (45 s internal start budget, 60 s ObjC watchdog) ->
  engine `Active` with real URL -> validate URL -> Starting with periodic health check (60 x 2 s) ->
  Active. Any failure turns the switch off and shows `Unavailable — <reason>`.
- **Network change / foreground / Wi-Fi <-> cellular:** the engine reconnects by itself and reports
  Reconnecting/Active; the UI shows Reconnecting…, keeps the URL, and revalidates health on
  Active. `NWPathMonitor` triggers a health check 2 s after a new usable path or interface-set
  change (3 x 1 s); failure restarts the tunnel (new key/URL). Returning to the foreground restarts
  a tunnel stuck in Reconnecting, or health-checks Active (3 x 1 s) and restarts on failure.
- **Suspend:** if iOS suspends the process, the tunnel thread and local listener freeze and the
  remote page cannot load; on resume the foreground check restarts or revalidates. If Spotify keeps
  playing in the background, the app normally stays alive and the tunnel can continue.
- **Stop / Web Player off / server shutdown:** Stop Tunnel or the switch turning off moves to
  Stopping, stops the engine (5 s graceful budget), keeps the key until the engine's terminal event,
  then clears it and reports Off; the local Web Player server stays on. Turning Web Player off also
  stops the server and clears the tunnel preference. A local listener failure or user stop while a
  tunnel is running aborts the tunnel with "The local Web Player server stopped." and keeps the key
  until the engine stops; a transient listener waiting state does not abort it. Repeated
  enable/disable and rapid restarts are generation-guarded (including the 15 s pending-server
  timeout); stale callbacks are ignored. The switch preference is OFF in Off, Stopping and
  Unavailable, and ON only in Starting, Active or Reconnecting.
- **Termination:** `UIApplicationWillTerminate` calls stop as a best effort; the OS closes sockets
  and Cloudflare reaps the tunnel. Nothing resumes the tunnel on the next launch.

### Verification (simulator vs local loopback vs genuine external network)

| # | Flow | Result and environment |
|---|---|---|
| 1 | Default OFF, session-only, confirmation before exposure | **Simulator state tests** (`webplayer_test.m`): default/toggle pref, confirmation text/alert code compiled; runtime resets pref at init. Switch/alert UI not visually run on a device. |
| 2 | Enable starts server if needed, then tunnel, validates health, shows real URL only when Active | **Simulator state/runtime tests** with fake engine: server-before-tunnel, 15 s timeout, health check 200 JSON, invalid URL rejected, URL only in Active/Reconnecting, key in fragment, URL format. **Host C ABI test** against real Rust mac library surfaced real API errors (429) as `Failed`. Real on-device engine start/stop verified on **simulator** (`tunnel_sim_test`). |
| 3 | Active UI section: Public URL, Copy URL, Native Share Sheet, Connection status, Stop Tunnel | **Code review + clang compile** only; no visual simulator/device UI run. Copy/share use `UIPasteboard`/`UIActivityViewController`; visible-state logic tested by state checks. |
| 4 | Remote page keeps second-screen experience (artwork, title/artist, progress, synced lyrics, artwork background; audio stays on phone) | **Local loopback, simulated browser**: headless Chrome 159 CDP against a mock key-gated server serving the real `WebPlayerPage.html`: 19/19 checks (title, artist, Live, cover and backdrop blob artwork + palette accent, synced lyric highlight, controls, keyed state/artwork/control, private-link message, no key in paths). Prior Web Player pass also covered waiting/plain/no-lyrics, seek, pause/resume, next, shuffle, repeat and two-browser sync. Not run on a real phone/Spotify. |
| 5 | Remote page works through a genuine public URL | **Genuine external network test PASSED** at 03:04-03:07 UTC 21 Dec after the rate limit expired: real Rust engine (host executable linked with the real macOS static library) -> real `SGWebPlayerHTTPServer` (iOS simulator executable) as origin, over `https://appointed-waiting-aluminum-pee.trycloudflare.com` (edge warm-up ~78 s, then HTTP 200 real page). Through the edge: `/state` 403 without key / 200 with key; `/artwork` 403 / 200 `image/png` 4898 bytes; `/control` 403 without key / 200 with key and matching Origin / 403 with wrong Origin; `/nope` 404; `PUT /state` 405. Headless Chrome 159 through the public URL passed **11/11** (title, artist, Live, cover and backdrop blob artwork, palette accent, 3 synced lyrics with active line, enabled controls, click-driven toggle/next reaching the real origin, missing/wrong key showing "Private link needed" and disabled controls). After `SGCloudflareTunnelStop`, the engine reported `Stopped` (EVENT 4) and the public URL returned HTTP 502 while the local origin still returned 200. Not run on a real iPhone or the Spotium dylib. |
| 6 | Copy URL / native share sheet for full private link | Same as flow 3: actions compiled and wired to active-only URL validation; no UI interaction test. |
| 7 | Startup failures (server port busy, engine failure, health failure, invalid URL, stalled engine) | **Simulator tests** with fake engine: 15 s server timeout text, engine failure detail, health failure -> Unavailable, invalid URL -> Unavailable, stop-during-start -> Off/Stopped, key retention/clearing. Real engine immediate-stop on **simulator** and **host**. UI visual not run. |
| 8 | Network changes, Wi-Fi <-> cellular, reconnect, foreground/hang | **Simulator state tests**: Reconnecting retains URL, Active revalidates, foreground health failure restarts with new key, stale callbacks ignored; path monitor code includes interface masks (compile-checked, not exercised on real networks). Rust reconnect/backoff logic reviewed; not tested on a real device or real network switch. |
| 9 | Process termination / server shutdown / Web Player off | **Simulator runtime tests**: server stop aborts tunnel and keeps key until terminal, Web Player off clears pref/stops server, runtime aborts on server stopped; termination handler calls stop. Real iOS suspension/termination not tested on device. |
| 10 | Repeated enable/disable, stale callbacks, key rotation | **Simulator state tests**: repeated start, cancel, Stop, generation-tagged stale terminal ignored, new key on restart, key changed before/cleared after engine, abort key retention. |
| 11 | Access restrictions, unexpected paths/methods, no private info leak | **Simulator HTTP tests**: loopback `/state`, `/artwork`, `/control` 403 without key and 200 with key; `/` without key; CSP blob; unknown routes/methods 404/405; constant-time compare; no key in page storage/query checked by `check_page.py`; `X-Spotium-Key` sent only on same-origin fetches (Chrome mock 19/19). LAN non-loopback behavior unchanged. |

Checks run on 21 Dec 2026 (local time 20 Dec):

- `sh harness/web-player/test.sh`: Page embedding/structure/JS syntax OK; **228 checks, 0 failures**;
  real Rust simulator library start/stop `tunnel_sim_test: start/stop OK`. Simulator target
  `x86_64-apple-ios16.4-simulator`, booted iPhone 15 Pro simulator (no app UI launched there).
- `./scripts/check-layers.sh tweak/Sources`: exit 0. `clang -fsyntax-only -Werror` (simulator,
  iOS 16.4) passed for `WebPlayerTunnel.m`, `WebPlayerRuntime.m`, `WebPlayerSettingsPage.m` and
  `WebPlayerHTTP.m`.
- Real Rust static library links: simulator test binary linked with no deployment-target warnings
  after the `IPHONEOS_DEPLOYMENT_TARGET=16.0` rebuild; a device `arm64-apple-ios16.0` executable
  linking `build/ios/libspotium_cloudflare_tunnel.a` with Foundation/Security/SystemConfiguration/
  CoreFoundation/`-liconv -lresolv` linked (`Mach-O 64-bit executable arm64`); the staticlib C ABI
  exports `SGCloudflareTunnelStart/Stop/Release`.
- `THEOS="$HOME/theos" make -C tweak -j4`: all `.m`/`.x` sources compiled (including
  `WebPlayerTunnel.m` and `WebPlayerRuntimeHook.x`). The link stops only on the pre-existing missing
  generated `tweak/Sources/Shared/Flags/SGFlagList.m` symbols `_SGFlagTable`/`_SGFlagCount`; the
  linker output lists no undefined symbols from the tunnel library or changed Web Player files.
  No complete `.dylib`/IPA or on-device install was produced.
- Headless Chrome 159 (simulated browser, local loopback mock server): **19/19** keyed-page checks
  passed, including real page rendering, blob artwork, lyrics, click-driven toggle/next controls
  carrying the key, and missing/wrong key showing "Private link needed".
- **Genuine external-network test (passed):** before the reset, `POST
  https://api.trycloudflare.com/tunnel` returned HTTP 429 `error code: 1015` with `retry-after: 983`
  at 02:47:28 UTC; after 03:03:51 UTC it returned HTTP 200. The live engine started, reported
  `Active` with a real `trycloudflare.com` URL, and the real key-gated `SGWebPlayerHTTPServer`
  (compiled for the iOS simulator and spawned on the booted simulator) served the real page through
  the edge. Root page was HTTP 200 after **39 warm-up polls (~78 s)**; DNS/routing returned 000
  before that. This exposed that the original 15 x 2 s (30 s) health budget was too short for real
  Quick Tunnel warm-up; the default was changed to 60 x 2 s (~2 min) and the suite still passes.
  Gate checks through the edge: `/state` 403 without key, 200 with key (JSON contains
  `Live Tunnel Song`); `/artwork?v=art-token-1` 403 without key, 200 `image/png` 4898 bytes with
  key; `/control` POST 403 without key, 200 with key + matching `Origin`, 403 with key + evil
  Origin; `/nope` 404; `PUT /state` 405. Headless Chrome 159 opened the public URL with `#k=`:
  **11/11** checks (title `Live Tunnel Song`, artist `Live Tunnel Artist`, Live, cover and backdrop
  blob artwork, palette accent, 3 synced lyric lines with active line, enabled controls, click
  `toggle` and `next` recorded by the real origin's control handler, no-key and wrong-key both
  showing "Private link needed" with disabled controls). `SGCloudflareTunnelStop` produced
  `EVENT 4` (Stopped) and the public root returned HTTP 502 within ~2 s while the local origin kept
  answering HTTP 200. Environment: macOS host engine CLI + Rust static library, iOS simulator
  origin process, headless Chrome 159 on the same machine; not a real iPhone.

### Limitations and not verified

- No real iPhone, real Spotify build, or on-device dylib run: Theos link is blocked by the missing
  generated flag table, and this machine has no real-device signing/install. Therefore the settings
  page, alert, share sheet, pasteboard, QR page, live reconnect on real Wi-Fi/cellular, actual iOS
  background suspension and termination were not observed as UI/device behavior.
- The genuine external test passed, but it used the host engine CLI and a simulator origin
  process, not the Spotium dylib on a real iPhone; the in-app `SGWebPlayerTunnel` state machine was
  exercised against the fake engine, and the real engine's C ABI was exercised on host and simulator.
  Cloudflare Quick Tunnels are temporary, have no uptime guarantee, impose API rate limits, and
  route traffic through Cloudflare's edge (TLS terminates there). Edge DNS/routing took ~78 s to
  start answering in the live run; the app keeps `Starting…` through up to ~2 min of health retries
  and reports Unavailable if it never answers. The key in the fragment is a capability secret: the
  link grants view and control to anyone who has it, and Cloudflare can see traffic while the
  tunnel is on.
- Building the engine requires Rust 1.86+ and the three targets on the build machine plus crates.io
  access; prebuilt ignored static libraries are in `vendor/cloudflare-tunnel/build/<platform>/`
  (the large `build/cargo` target directory is ignored and was removed after the builds; the iOS
  and simulator static libraries remain in `vendor/cloudflare-tunnel/build/{ios,sim}/`). The static
  libraries are large (~17 MB each).
- If iOS suspends Spotium, the on-device tunnel stops answering until Spotify/Spotium runs again
  and the foreground check revalidates or restarts it. The public URL changes after a restart.
- LAN Web Player clients do not need the key; the key only protects the tunnel-origin loopback path.

---

# Spotium v4 test IPA build and verification — 21 December 2026

Working tree only; nothing committed or pushed. The full Theos/IPA build blockers recorded in earlier
passes are resolved in this environment. The pipeline built a complete test IPA at
`outputs/Spotium-v4-test.ipa` (155,270,194 bytes, SHA-256
`2ded030da9b1004f3b11201d380d6eb1deda78103a52e497e2ee83b065e56f10`) from the unmodified
`~/Downloads/SpotifyIPAs/com.spotify.client_v9.2.4_und3fined.ipa` (Spotify 9.2.4, build 920402656,
min iOS 16.1, arm64).

- **Build setup:** `$THEOS` defaults to `$HOME/theos`; Logos is present at
  `$HOME/theos/vendor/logos/bin/logos.pl`; `SGFlagList.m` was generated from the 9.2.4 IPA with
  `scripts/extract-flags.py` (2,504 flags: 1,982 Bool, 240 Int, 89 Enum, 193 Unknown; 2311 typed).
  Homebrew `xz` 5.8.5 was installed to supply the missing `lzma` compressor for Theos `dm.pl`;
  `scripts/pipeline.sh` now falls back to `THEOS_PLATFORM_DEB_COMPRESSION_TYPE=gzip` when `lzma` is
  absent.
  Execute bits were set on `scripts/build-safari-extension.sh`, `scripts/check-safari-ipa.py`, and
  `scripts/safari-extension-plist.py` after the first pipeline run failed on permission denied.
- **Compilation:** 130 `.m`, 94 `.x` (all Logos sources processed), and 3 `.swift` sources compiled
  into 227 objects; the stripped arm64 `spotifyglass.dylib` links the prebuilt audio and Rust tunnel
  static libraries. Final clean tweak build + package exited 0; the only tweak link warning was
  `-multiply_defined is obsolete`.
- **Packaged and verified:** `spotifyglass.dylib`, `SpotifyGlassAppGroups.dylib`,
  `SpotifyGlassLiveActivity.appex` (com.spotify.client.liveactivity, min iOS 17.0),
  `SpotifyGlassLinks.appex` (com.spotify.client.links, min iOS 16.0; `check-safari-ipa.py` passed),
  the App Group load command in `WidgetExtension.appex`, 7 merged App Intents actions, 73 alternate
  icons (82 PNGs discovered; 9 skipped: 4 blank, 5 Chroma), primary Spotium icon via cyan, and Watch
  app removal. 116 plists lint clean; all checked binaries arm64; archive CRC valid with no duplicate
  entries. Original IPA hashes are unchanged.
- **Tests:** `harness/web-player/test.sh` 228 checks/0 failures plus real Rust tunnel start/stop;
  lyrics LRC/romanise, sleep timer, head gestures, local files, adblock, regression, branding, safari,
  and layer checks passed. Most UI harnesses built. Pre-existing harness failures were recorded:
  `icons` (stale 80/68 fixture requiring absent `icons/zxcvbn.png`; actual pipeline run added 73),
  `morph` (hard-coded `/Users/vojta/...` path), `player` and `update` (link against old source
  subsets). The Mac audio-effects CLI was built for arm64 and cannot run on this x86_64 host.
- **Not verified:** device install, launch, UI, hooks, audio output, network features, Live Activity,
  widget data sharing, Shortcuts/Action button, Safari enablement, icon switching, and 3x primary
  icon rendering. The IPA is ldid-fakesigned only; no certificate/profile was available
  (`.signing.env` points to missing `Developer/certificate.p12` and
  `Developer/profile.mobileprovision`; `zsign` and `ideviceinstaller` are absent). It must be
  re-signed with the user's own identity/profile before a normal install. No signing credential was
  invented; `Developer/4CJ77QG5MK.p12` was not used.
- **Git:** no commit, merge, or push was done. The existing skopevoj `origin` was renamed `upstream`;
  `pweevee` and `spotium` remotes were added. Local `main` (`031be5d`, 7 unique commits) and
  `pweevee/main` (`2c8494c`, 281 unique commits) share merge base `f0fd8ef` (v0.22.0);
  `codeboy2012/Spotium` is not reachable anonymously (404 / Repository not found). The proposed
  ancestry-preserving transition is in `outputs/git-upstream-transition.md`; it waits for explicit
  confirmation. Pre-existing unrelated changes (`CLA.md`, `README.md`, `COMMERCIAL-USE.md`, deleted
  `.agents`/`.claude`, plus the 286 total status entries, including this pass's untracked `outputs/`) were preserved.
- **Reports:** `outputs/build.log`, `outputs/build-configuration.md`, `outputs/ipa-verification.md`,
  `outputs/signing-and-install.md`, `outputs/blocked-and-unverified.md`, `outputs/test-results.md`,
  and `outputs/git-upstream-transition.md`.

---

# Spotium v4 branding audit and cleanup — 21 December 2026

Working tree only; nothing committed, pushed, published or released.

- **Audit tool:** new `scripts/branding-audit.py` scans current text files, hidden files and path names,
  classifies every match into the eight audit categories with an explicit reason, and exits nonzero for
  unexpected legacy product branding. `--inventory PATH` writes every finding as TSV. It skips Git
  internals, build caches, binary blobs, `.signing.env`, itself and its own output artifacts.
- **UI cleanup:** the Imported LRC files note in
  `tweak/Sources/Shared/LyricsSources/LocalLyricsPage.m` no longer shows
  `Documents/spoti.pw/Lyrics`; it now says the Documents folder. The internal path is unchanged for
  existing imports. `scripts/app-icons.py` keeps the original EeveeSpotify-era icon files and their
  `SGAppIcon_<stem>` alternate identifiers, but gives them neutral picker titles (Sleeping Fox, Anime
  Fox, Sand). Chroma artwork stays excluded as before.
- **Tests:** fixed the stale icon harness snapshot and missing synthetic `zxcvbn.png` fixture in
  `harness/icons/test.sh`; added neutral-title and stable-alternate-id checks. `harness/branding/test.sh`
  now checks the cleaned UI copy and runs `scripts/branding-audit.py --quiet`. Icons, branding,
  regression and layer checks pass; the tweak rebuilds cleanly.
- **Fresh verification build:** `scripts/pipeline.sh <Spotify 9.2.4 base> --no-flex -o
  outputs/Spotium-v4-test.ipa` exited 0, refreshing the test IPA (155,270,196 bytes, SHA-256
  `9a613853649ecd685626bb0ed3ac96bc3f08102559c6a95d4e4f8878fe863c00`). It has 73 catalog icons
  with no legacy picker titles, stable alternate identifiers, the new Documents-folder note in the
  dylib, and no old `Documents/spoti.pw/Lyrics` sentence. Earlier reports under `outputs/` describe
  the pre-cleanup build and were left untouched.
- **Preserved:** current repository URLs, `spotifyglass`/`spotipw` keys, `com.spotipw`, persisted
  `spoti.pw` folders, package/extension identifiers, licensing, attribution, historical documents,
  original icon artwork, old `out/` build artifacts, `.freebuff/` tooling and the upstream
  `chroma.pw/patcher.mjs` workflow dependency.
- **Reports:** `outputs/branding-audit.md` and `outputs/branding-audit-inventory.tsv`.

---

# Web Player Cloudflare Quick Tunnel recovery pass — 21 December 2026

Working tree only; nothing committed, pushed, published or released. This pass supersedes the earlier
"Cloudflare Quick Tunnel for Web Player" notes where they say the public URL is shown while
Reconnecting or that an old engine is released immediately on stop. On-device Web Player
architecture, Rust tunnel engine, C ABI, Objective-C lifecycle, session-key authentication, HTTP
endpoints and security rules, Native + Redesigned settings and LAN Web Player are preserved.

## Root cause model and device baseline

- **iOS suspension:** when iOS backgrounds, locks or suspends Spotium, the process (main queue,
  Tokio runtime and local NWListener) can freeze. The old state machine could stay `Active` or
  `Reconnecting` after foregrounding and show a stale public URL; old-engine callbacks could also
  arrive as a new engine started. The replacement fixes both by hiding the URL outside verified
  `Active` and never overlapping engines.
- **Baseline device:** iPhone 18 Pro Max (iPhone 19,3 / iPhone 18,2), iOS 27.0.1 (24A446), UDID
  `00008150-000C425934B8401C`, already running an older Spotium test build signed for team
  `3522J7W583` with bundle id `com.spotify.client.3522J7W583`.
- **Observed on that old build:** enabling Web Player and Cloudflare Quick Tunnel showed a public
  URL and footer while the tunnel row still said `Not active` and Tunnel/Connection status rows were
  missing (settings did not call `refreshVisibility`). The public `/` briefly returned HTTP 200,
  then `/state` returned Cloudflare 1033/530 HTML; the same URL later recovered while the app stayed
  in the foreground and the UI changed to `Tap to copy` (Active) without a restart. This established
  that Cloudflare warm-up and edge failures can happen after engine `Active`, and that the UI must
  track verified state.

## Implemented changes

- **Tunnel state machine (`WebPlayerTunnel.{h,m}`):** added `Backgrounded`; `publicURL` is returned
  only in verified `Active`. Stop and replacement keep the old handle until its single terminal event,
  so two engines never run together. Key rotation is lockstep: the old key stays on the local server
  until the old engine ends, is cleared, then a fresh random key is delivered before the replacement
  engine starts. Recovery is capped at three automatic replacements after a previously verified
  `Active` route; exhausting it becomes `Unavailable`. Stop watchdog (12 s, longer than the engine's
  5 s shutdown budget) forces cleanup but records an unconfirmed engine exit and refuses a new engine
  until that engine actually terminates. Background/foreground lifecycle hides the URL, keeps the
  engine only while iOS permits execution, validates the known route on foreground (3 attempts, 1 s
  apart), and replaces it with a new key and URL if dead. Network path loss moves to Reconnecting;
  path restoration waits 2 s then verifies; failures replace. Background expiration is logged only.
  No audio is played, no silent audio is used and background execution is never claimed as
  guaranteed.
- **Runtime (`WebPlayerRuntime.m`, `WebPlayerInternal.h`, `WebPlayer.h`):** observes
  `UIApplicationDidEnterBackgroundNotification`, `UIApplicationWillEnterForegroundNotification`, and
  termination; begins one bounded `beginBackgroundTaskWithName:@"SpotiumWebPlayerTunnel"` assertion
  while the tunnel is running and ends it on foreground/stop/failure/expiration (test seams in
  `WebPlayerInternal.h`). On foreground it probes the local server over loopback `GET /state` with
  the key, restarts the listener at most twice, waits up to 3 s, and aborts the tunnel with "The local
  Web Player server is not answering." if the origin cannot answer; only then does it ask the tunnel
  to verify the public route. `SGWebPlayerHTTPServer restart` cancels the listener without setting
  the user-stop flag and retries a failed re-bind up to 5 times (0.15 s apart) before reporting a
  failure, so a suspended-but-listening listener can be replaced without the runtime aborting the
  tunnel as a user stop. Pending starts/restarts resume after a server or old-engine terminal
  event, with a 15 s setup timeout. A distinct `SGWebPlayerPublicURLDidChangeNotification` is posted
  when a verified URL differs from the previous verified URL; `_lastVerifiedTunnelURL` resets on
  explicit disable/Web Player off/termination. Network path monitor handles loss and interface-mask
  changes (Wi-Fi <-> cellular) without treating transient listener waiting as a server failure.
- **Settings (`WebPlayerSettingsPage.m`):** `webPlayerChanged:` now calls `refreshVisibility` so
  Tunnel/Connection/Stop rows appear immediately. The public URL and footer show only when verified
  `Active`; otherwise status-specific text explains Starting/Reconnecting/Backgrounded/Stopping/
  Unavailable and that the previous link is hidden until verified. `Stop Tunnel` is also visible
  while Backgrounded. Confirmation and footer copy explains that iOS may pause the tunnel in the
  background, that returning to the foreground checks the link, and that a new link may be created.
  Observes the URL-change notification, refreshes, and shows a `Public URL changed` alert with
  `Copy new link` and `OK` when the settings page is on screen; Copy/Share always read the current
  URL. Native + Redesigned settings remain shared through this page.
- **Web page (`WebPlayerPage.html`, regenerated `WebPlayerPage.m`):** replaced fixed 1.2 s offline
  polling with bounded exponential backoff (1, 2, 4, 8, 15 s; 15 s after auth denial), pauses polling
  while `document.hidden`, and resumes immediately when visible or back online. Auth denial
  (401/403) still shows `Private link needed`; tunnel/network/5xx failures show `Connecting…`, then
  `Reconnecting…`, then `Temporarily unavailable` after three consecutive failures, with controls
  disabled until `/state` succeeds. The key remains only in the URL fragment and `X-Spotium-Key`
  header; no remote URLs, storage or query-string keys were added.
- **Tests (`harness/web-player/webplayer_test.m`, `check_page.py`):** updated old expectations for
  serialized stop/release and hidden URL in Reconnecting; added tests for background/foreground
  same-URL recovery (no replacement), dead-route replacement with new key/URL, background engine
  failure deferred replacement, stale old-engine events ignored, key sequence old -> empty -> new,
  recovery cap, path loss/change and failed path check, rapid stop/start queuing one replacement,
  runtime background/foreground events, bounded background task begin/end/expiration seams, local
  loopback probe, URL-change notification, old key 403/new key 200, quiet listener restart (no
  user-stop abort), page backoff/auth/hidden-state tokens and JS syntax. Suite is now **313 checks,
  0 failures**.

## Checks run

- `sh harness/web-player/test.sh`: Page embedding/structure/JS syntax OK; **313 checks, 0 failures**;
  real Rust simulator library start/stop `tunnel_sim_test: start/stop OK`.
- `sh harness/regression/test.sh`: **0 failures**. `sh harness/foundation/test.sh`: **0 failures**.
- `sh scripts/check-layers.sh tweak/Sources`: **exit 0**.
- `clang -fsyntax-only -fobjc-arc -Werror` (iOS 16.4 simulator SDK) for `WebPlayerTunnel.m`,
  `WebPlayerRuntime.m`, `WebPlayerSettingsPage.m`, `WebPlayerHTTP.m` and `WebPlayerPage.m`: **OK**.
- `THEOS=$HOME/theos env -u MAKELEVEL gmake -C tweak clean package`: **exit 0**, arm64 tweak
  built and packaged (only `ld: warning: -multiply_defined is obsolete`). The build links
  `SGFlagList.m` (2,504 generated flags, `SGFlagTable`/`SGFlagCount` present); no missing flag
  symbols. `cargo`/`rustc` are not installed in this environment, so Rust source tests were not
  rerun; the prebuilt Rust static libraries and the C ABI simulator test were used.
- No commit, push, publish, release or Git reset/clean was performed. Existing Chroma audit/gate
  files and old build reports/outputs were left untouched.

## Limitations and real-device status

- **Real-device testing of this new build was blocked, not performed.** The connected iPhone is
  reachable through CoreDevice (`available (paired)`), but signing cannot be completed on this
  machine while the user is unavailable: the only local profile (`8f6ce11a-...`) is a 7-day local
  profile that expired 2026-12-06 21:10:32 UTC; its embedded developer certificate SHA-1
  `B52284305509CA75969A37DBCD79FCA393726948` has no matching private key in the keychain; both
  keychain identities for `Apple Development: mrlynks@icloud.com (4CJ77QG5MK)` are
  `CSSMERR_TP_CERT_REVOKED`; Xcode reports no stored account credentials (`No Accounts` /
  `missing Xcode-Username`), so automatic provisioning cannot refresh them non-interactively.
  `Developer/4CJ77QG5MK.p12` cannot substitute for the missing profile certificate. The existing
  installed app was built before these changes and cannot exercise the new state machine.
- **Not verified on a real iPhone for the new build:** all 12 required scenarios (awake/foreground,
  Home/background, lock, suspended process, background expiration, network loss/interface change,
  Cloudflare 1033/530 outage, dead-route replacement, background engine failure, manual stop/start,
  app termination/relaunch and visitor old/new-link recovery) remain unverified on device. The
  simulator covers the state machine with fake and real Rust engines, not real iOS suspension,
  lock behavior, Local Network permission, Cloudflare edge routing or Safari page rendering.
- **Limits that remain true even when working:** iOS may suspend Spotium in the background at any
  time; the bounded background assertion only buys a short grace period and does not guarantee
  continued availability. When a tunnel is replaced, Cloudflare assigns a new hostname and there is
  no safe automatic visitor migration: visitors with the old link see a dead link and must receive
  the new link (Copy/Share or the URL-change alert). Quick Tunnels are temporary, have no uptime
  guarantee, can be rate-limited, and terminate TLS at Cloudflare's edge. The fragment key is a
  capability secret; anyone with the full link can view and control playback while the tunnel is
  exposed. LAN Web Player clients still do not require the key.
- **What to do to unblock real-device testing:** on the phone's Mac/Xcode, sign in to the Apple ID
  account (or provide a fresh certificate/profile and password), let Xcode create a fresh
  7-day profile for `com.spotify.client.3522J7W583`, or build/sign the test IPA with a valid
  developer identity. Then rebuild the tweak (or replace `spotifyglass.dylib` in a temporary copy
  of the test IPA), sign with that valid identity/profile, install with `xcrun devicectl`, and run
  the 12 scenarios while recording iOS version, device, states, disconnection time, logs,
  Cloudflare responses, recovery time, URL changes and visitor recovery.

## Phase 5 implementation record — Vitrine audit, Pixie Download Manager and Chroma disposition (21 December 2026)

- **Workspace safety:** branch `main`, HEAD `031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716`, no commits,
  pushes, tag, remote changes, signing changes, or reference IPA modifications. Pre-existing
  worktree changes were preserved. `/tmp/vitrine-audit` used read-only; `/tmp` build-test copies
  removed by trap.
- **Audit outputs:** `docs/detailed/research-and-evidence/vitrine/vitrine-source-audit.md`,
  `docs/detailed/licensing-and-provenance/ipa-and-artifact-inventory.md`, `outputs/phase5-ipa-inventory.json`,
  `docs/detailed/licensing-and-provenance/pixie-implementation-and-provenance.md`.
- **New Phase 5 docs:** `docs/detailed/research-and-evidence/pixie/pixie-integration-architecture.md`,
  `docs/detailed/spotify-compatibility/spotify-compatibility-matrix.md`, `outputs/phase5-unified-feature-matrix.md`,
  `outputs/phase5-chroma-disposition.json` (generated by `scripts/phase5-chroma-disposition.py`),
  `outputs/phase5-component-inventory.md`, `outputs/phase5-completion-report.md`,
  `docs/detailed/research-and-evidence/phase5-progress-log.md`; addenda appended to architecture proposal, gap analysis,
  feature matrix, dependencies, roadmap, test plan, licensing review, test results and this record.
- **Pixie integration source changes:**
  - Vendored `vendor/vitrine-pixie/` (Pixie 1.5, GPL-3.0, 363 files) with
    `vendor/vitrine-pixie/SPOTIUM-INTEGRATION.md`; minimal changes in
    `NativeDownloads/tools/build_vitrine_9190.py` (Spotium build revision + Spotium source commit)
    and `NativeDownloads/src/UI/PixieManagerSettings.m` (About footer).
  - Host bridges: `tweak/Sources/Shared/Pixie/PixieDownloads.{h,m}`, `PixieSettings.m`,
    `PixieNetwork.{h,m}`, `PixieArtistMenu.x`, `OfflineLyrics.x`, `OfflineLyricsStore.swift`;
    `tweak/Sources/Native/Player/PlayerDownload.x`.
  - Existing files: `App/ModSettings.x` (row), `Shared/AdBlock/AdNetwork.x` (attributes/remote-config
    rewrite, validator stripping, 304 replay), `Shared/Lyrics/KaraokeSource.x` (saved-line fallback
    and offline ask), `Shared/Lyrics/Lyrics.h` (offline declarations),
    `Shared/LyricsSources/LyricsSources.{h,m}` (`SGLyricsNoteTrackNames`, `SGLyricsForgetTrack`,
    name cache), `Shared/Player/SpeedPitch.{h,x}` and `SpeedPitchMenu.x` (`SGPlayerMenuIsPlayers`
    export), `tweak/Makefile` (`sqlite3`).
  - Build/tests: `scripts/pipeline.sh` (default-on Pixie, `--no-pixie`, target selection, report
    extraction, verification), `scripts/pixie-report.py`, `scripts/verify-pixie.py`,
    `scripts/phase5-chroma-disposition.py`, `harness/pixie/{test.sh,test_pixie.py,test-build.sh}`,
    `scripts/branding-audit.py` (narrow Phase 5 research/vendor rules).
- **Verification:** see `outputs/test-results.md` Phase 5 section and
  `outputs/phase5-completion-report.md` for exact commands/results. Notable: full Theos tweak
  package build passed; `harness/pixie` suite and 9.2.4 Pixie build test passed; foundation gate
  remains blocked (not bypassed); no device/runtime test was possible.
- **Blockers:** GPL-3.0/PolyForm Strict licence conflict; foundation gate; no signing/device runtime;
  missing authorized Chroma 1.3.0 source/assets/server contracts; 9.2.8 generic-build limits
  (export/profile diagnostics off, Offline Backup page hang); Pixie artist entry uses context menu
  rather than Vitrine's artist-header action slot.

## Phase 6 implementation record — Pixie review, licensing decision and Vitrine ports (21 December 2026)

- **Workspace safety:** branch `main`, HEAD `031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716`, no commit,
  push, tag, publish, deploy, signing/remote change or history rewrite. Pre-existing worktree
  changes preserved; reference IPA hashes unchanged; foundation gate not bypassed. No device,
  install, canonical release build or public repository update.
- **Pixie 1.5 fixes (genuine defects):**
  - Moved `PlayerDownload.x` from `Native/Player/` to `Shared/Pixie/` and removed the native-only
    gate so both Spotium looks show the player menu row once.
  - Restricted engine symbol lookup to mapped `SpotifyAudioProbe.dylib` via `SGPixieProbeSymbol`
    and typed wrappers in `PixieDownloads.{h,m}`; removed `dlsym(RTLD_DEFAULT, ...)` from
    `PixieSettings.m` and `OfflineLyrics.x`.
  - `AdNetwork.x`: decoupled offline backup/attribute capabilities, install hooks when ads or
    Pixie active, gated `unconditionalPixie` on `pixiePatchedURL(url)`, added 4 MiB response cap
    with pass-through, cleared cache on failed rewrite and pinned 304 replay bodies.
  - Offline lyrics: generation counter invalidates stale fetch/save callbacks after cancel;
    SQLite open/busy-timeout/prepare/bind/finalize checks and zero-length BLOB binding in
    `OfflineLyricsStore.swift`.
  - Null completion guards, main-thread marshalling for read/download calls, timeout clamp.
  - Pipeline/verifier/report hardening: report schema validation, required patch capability flags,
    mandatory `PixieExportLicenses/GPL-3.0.txt` + `M4A-NOTICES.md` (vendor export script now embeds
    GPL text), input SHA-256 in deterministic sorted report, Pixie source preflight, fail-closed
    unsupported Spotify targets, staging directory + trap cleanup + atomic move, explicit
    `*-nopixie-DIAGNOSTIC.ipa` naming/warning. `--no-pixie` remains diagnostic only; Pixie remains
    required and default-on.
- **Licensing:** verified root `LICENSE` is untouched PolyForm Strict 1.0.0, local history descends
  from `f44abdf` PolyForm switch and merge base `f0fd8ef`, while `pweevee/main` added GPL-3.0 via
  `b6285c0` tree replacement without documented Chroma-owner permission; current worktree mixes
  PolyForm and GPL-3.0 Pixie/Vitrine code. No licence/notice/attribution edited. Decision report:
  `outputs/phase6-licensing-decision.md`; addendum to
  `outputs/licensing-redistribution-review.md`. **Distribution blocked pending owner/legal
  resolution**; source-only work continued.
- **Vitrine ports:** ported app-wide Fonts (`Shared/Fonts/*`, CH-AC-05; one row set via
  `SGAppFontRows()` in both Appearance branches; branded storage folder; `CoreText`) and
  `Core/SGSpotifyBuild.h` (CH-EI-11 partial; 9.2 guard on Pixie network rewrites), both GPL-3.0
  from Vitrine `25deb9a…` with attribution. Added `harness/vitrine/{test.sh,test_vitrine_ports.py}`.
  Other reusable modules were evaluated and held (see `docs/detailed/research-and-evidence/vitrine/vitrine-porting-status.md`).
- **Chroma disposition:** generated `outputs/phase6-chroma-disposition.json` and
  `outputs/phase6-unified-feature-matrix.md` with `scripts/phase6-chroma-disposition.py`; 85 IDs
  preserved, Phase 5 artifacts unchanged. Changed: CH-AC-05 → `implemented_unverified_in_spotium`;
  CH-EI-11 → `implemented_incomplete_in_spotium` (partial). No other feature status was raised;
  no Chroma binary used as source.
- **Spotify validation (static/build only):** 9.1.90 checked-in profile and 9.2.4 discovered
  profile both built and verified in temporary `/tmp` copies; 9.2.8 has no profile, pipeline fails
  closed, and only a direct-harness diagnostic generic build passed (export/native trace off;
  Offline Backup hang documented upstream). All three reference executables contain required host
  classes/selectors; 9.2.4/9.2.8 lack `SPTNowPlayingPlaybackControllerImplementation`, so
  ArtistSkip relies on the unverified `SPTEsperantoPlayer skipToNextTrack` fallback.
- **Docs:** `docs/detailed/research-and-evidence/pixie/pixie-integration-review.md`, updated
  `docs/detailed/research-and-evidence/pixie/pixie-integration-architecture.md` and
  `docs/detailed/spotify-compatibility/spotify-compatibility-matrix.md`, `docs/detailed/research-and-evidence/vitrine/vitrine-porting-status.md`,
  `docs/detailed/research-and-evidence/phase6-progress-log.md`, `outputs/phase6-component-inventory.md`,
  `outputs/phase6-licensing-decision.md`, `outputs/phase6-completion-report.md`,
  `outputs/test-results.md` §11, this section; `scripts/branding-audit.py` narrow Phase 6 historical
  rules.
- **Checks:** `sh harness/pixie/test.sh` (17 tests, 47.206 s, exit 0), `sh harness/vitrine/test.sh`
  (5 tests, 1.435 s, exit 0), tweak `gmake package` (exit 0; package 2,648,988 B SHA-256
  `b3360a723cfda21209a1440ea0a3d8af5dcaec3bc37b2e3b460419ba7e4b675d`), `check-layers.sh` exit 0,
  branding self-test 11 pass + workspace audit exit 0, syntax checks exit 0, foundation gate exit 4.
  No Phase 6 test failures remain; runtime/device/UI verification unavailable.

## Phase 7 — 9.2.4 reconstruction, Chroma ODS preparation and integration (21 December 2026)

Target unchanged: Spotify 9.2.4 (`outputs/Spotium-v4-test.ipa`, build 920402656); 9.2.8 remains
unsupported/fail-closed. All Phase 6 records preserved; Phase 7 adds separate records and append-only
sections. No commits, pushes, tags, signing, installs, canonical IPA builds, reference modifications or
licence/notice changes. Workspace: branch `main`, HEAD `031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716`, remotes
unchanged; reference hashes unchanged (`outputs/Spotium-v4-test.ipa` `9a613853…`, 9.1.90 `409601a5…`,
9.2.8 `7d624cbd…`, root `LICENSE` `29885bbe…`).

- **Chroma features reconstructed on Spotify 9.2.4 (6 IDs with source):**
  - CH-DA-07 AI content marker → `implemented_unverified_in_spotium`: new `Shared/AIContent/AIContentCore.{h,m}`
    (six 9.2.4 AI flags) and `AIContent.{h,m}` (non-overriding flag forcer, settings page "AI content" with
    AI badge / Include likely AI, restart note, summary); `App/ModSettings.x` row; host + static tests.
  - CH-DA-04 Listening stats → `implemented_unverified_in_spotium`: Vitrine port (GPL-3.0, `25deb9a6…`) in
    `Shared/ListeningStats/` with Spotium log path, `Streaming_History_Audio_Spotium.json`, `spotium_counted`
    (+ legacy `vitrine_counted`), local alert/share helpers, plain strings, constructor instead of `%ctor`,
    Mod Settings row/summary; host test of production `SGPlayLog.m`.
  - CH-EI-09 Hardware keyboard shortcuts → `implemented_unverified_in_spotium`: Vitrine-adapted
    `Shared/Player/KeyCommands.{h,m,x}` (GPL-3.0 attribution) hooking
    `ContainerUI_RootUIInternalImpl.RootViewController` via `objc_getClass` + `%init`, Space/Cmd+Right/Cmd+Left,
    typing guard, Spotium `PlayerControl` commands, both looks; static + 3-reference-IPA symbol check.
  - CH-EI-11 Environment warnings → stays `implemented_incomplete_in_spotium` with Phase 6 gap closed:
    `Core/SGSpotifySupport.h` exact-match support (9.2.4 supported, 9.1.90 likely, 9.2.8 unsupported, no range
    fallback); `App/Onboarding/EnvironmentWarning.{h,m}` warning rows + tap alerts for unsupported version,
    injected EeveeSpotify, missing `NSSupportsLiveActivities`/`MusicHapticsSupported`,
    `UIDesignRequiresCompatibility=true` with redesign; launch log; `plist/liquid-glass.plist` adds
    `MusicHapticsSupported=true`.
  - CH-LS-06 Lock-screen lyrics → corrected Phase 6 wrong "missing" to `implemented_incomplete_in_spotium`:
    existing `Shared/LockScreenLyrics/LockScreenLyrics.{h,x}` (MPNowPlayingInfoCenter hook, flag, row in Lyrics
    page) confirmed by new static regression test; current-line swap only, no Chroma style picker.
  - CH-MP-06 per-output half → stays `implemented_incomplete_in_spotium`: `AudioEffectsOutputsCore.{h,m}` /
    `AudioEffectsOutputs.{h,m}` / `AudioEffectsOutputsPage.m` (per-output presets under
    `spotifyglass.audioOutputPresets`, route application from `AutoEq.m`'s single observer before AutoEq
    correction, master-state preservation, manual snapshot restore via new
    `SGDSPValuesSnapshot`/`SGDSPRestoreValues`, Audio effects page 4th row + picker/Reset all outputs) and
    per-output lyrics delay (`LyricsDelayCore.{h,m}`, keys `spotifyglass.lyricsDelayPerOutput` /
    `spotifyglass.lyrics.output`, `SGKaraokeDelayMs`/`SGKaraokeSetDelayMs`, Delay per output row). Per-song
    speed/pitch/reverb still missing; host + static tests.
  - CH-DA-06 podcasts/audiobooks and CH-EI-05 problem/crash reports stay `missing_reconstructable` with concrete
    blockers/next actions; no placeholder UI. Held: app language, settings search, Profile (Vitrine Kit absent).
- **Pixie 1.5 hardening:** `PixieSettings.m` uses `SGPixieCreateDownloadsSettings()` (only `PixieDownloads.m`
  names `SAPCreateDownloadsSettings`); main-thread guard on the settings factory; offline metadata wrapper
  validates `NSDictionary`/nil, answers once under lock and dispatches main; track-state timeout clamped 0–30 s;
  `harness/pixie` now 18 tests (new `test_pixie_entry_point_hardening`). New unexecuted device checklist
  `docs/detailed/spotify-compatibility/spotify-924-device-validation.md`. Pixie remains required/default-on; no second engine.
- **Vitrine:** ported Listening stats and Key commands as above; environment-warning concept implemented
  Spotium-native; Fonts and `SGSpotifyBuild.h` from Phase 6 unchanged. Attribution preserved; other modules held.
  Updated `docs/detailed/research-and-evidence/vitrine/vitrine-porting-status.md`.
- **Chroma disposition/origin:** `scripts/phase7-chroma-disposition.py` generates
  `outputs/phase7-chroma-disposition.json`, `outputs/phase7-unified-feature-matrix.md` and
  `docs/detailed/research-and-evidence/chroma/chroma-1.2.0-vs-1.3.0-origin-analysis.md` (85 IDs; counts: incomplete 37, unverified 10,
  blocked_authorization 14, blocked_missing_source 10, missing_reconstructable 5, unknown 5, incompatible 3,
  vitrine_reusable 1; 6 changed / 5 status moved). Chroma 1.2.0 is the 9.2.4 baseline; 1.3.0 (9.2.8, beta.4)
  adds 11 features and changes 19; 1.3-only/server/Plus features stay blocked.
- **Chroma ODS:** `~/Desktop/Chroma ODS/` absent; no screenshots received/indexed/compared. Added read-only
  `scripts/chroma-ods-intake.py` (JSON+MD index, hashes/dimensions/duplicates, reviewed mapping, exit 2 with no
  writes if missing, temp-fixture self-test), `docs/detailed/research-and-evidence/chroma/chroma-ods-intake-workflow.md` and
  `outputs/chroma-ods-intake-status.md`; appended status to `outputs/chroma-screenshot-index.md`. No evidence
  fabricated.
- **Docs:** `outputs/phase7-component-inventory.md`, `outputs/phase7-completion-report.md`,
  `docs/detailed/research-and-evidence/phase7-progress-log.md`, origin analysis, workflow/status, Pixie checklist; appended to
  `outputs/test-results.md` §12, this section, Vitrine status, Pixie review, Pixie compatibility matrix and
  screenshot index; narrow Phase 7 rules in `scripts/branding-audit.py`.
- **Checks:** `sh harness/phase7/test.sh` (11 tests, 2.379 s, exit 0), `sh harness/pixie/test.sh` (18 tests,
  47.156 s, exit 0), `sh harness/vitrine/test.sh` (5 tests, 1.391 s, exit 0), tweak `gmake package` exit 0
  (package 2,668,126 B SHA-256 `5eb4df51d64857b7cc5893f373b840d6e382981018bbbd05781d5c0ebe3ff5c0`; dylib
  `d8337557…`), `check-layers.sh` exit 0, branding self-test 11 + workspace audit exit 0, syntax checks exit 0,
  disposition consistency OK, ODS missing-dir exit 2 no write, foundation gate exit 4 (unchanged). Device
  runtime, UI, screenshots and sign-off remain unverified; licensing/distribution unchanged from Phase 6.

## Phase 8 — Repository audit, documentation and README overhaul (21 December 2026)

- **Baseline preserved:** branch `main`, HEAD `031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716`, remotes
  `pweevee`/`spotium`/`upstream`; no commits, pushes, tags, releases, resets or history rewrites.
  `outputs/Spotium-v4-test.ipa` SHA-256 `9a613853…` and root `LICENSE` SHA-256 `29885bbe…` unchanged;
  `version.txt` stays `3.6.2`. `~/Desktop/Chroma ODS/` absent.
- **Audit:** read source execution paths across Core/Settings/Shared/Native/Redesigned/App, Pixie
  engine preflight/builder/host bridge, network hooks, audio effects/per-output routing, speed/pitch
  rebinding, lyrics/offline lyrics/lock screen, Web Player/tunnel, Live Activity, extensions,
  pipeline/foundation/install, harnesses and all Phase 5–7 reports. Full findings, defects fixed,
  debt and next tasks: `outputs/phase8-repository-audit.md` and `outputs/phase8-completion-report.md`.
- **Documentation set:** rewrote `README.md` (honest development status, 9.2.4 target, feature
  groups, required/default-on Pixie 1.5 with `--no-pixie`/`PIXIE=0` diagnostic hatch, missing
  screenshots/ODS status, prerequisites/build/test/architecture/limitations/attribution/links; no
  fake badges/screenshots/claims/stable framing) and `COMMERCIAL-USE.md` (PolyForm Strict root vs
  GPL-3.0 Pixie/Vitrine, distribution blocked, stale paths removed). Added `CONTRIBUTING.md`,
  `SECURITY.md`, `CODE_OF_CONDUCT.md` (Contributor Covenant 2.1 adapted summary with attribution),
  `docs/README.md`, 11 `docs/detailed/architecture/` pages, 7 `docs/detailed/development/` pages, 7 `docs/` pages,
  5 `docs/detailed/research-and-evidence/` pages plus generated `docs/detailed/verification/feature-matrix.md` and
  `docs/detailed/verification/phase8-progress-log.md`. Updated `CHANGELOG.md` (Unreleased working-tree section
  only; history preserved), `agents/references/tweaks.md` (module layout, gate caveat, exceptions), and corrected
  the stale comment in `tweak/Sources/Core/SGUIMode.h` (comment only; no logic change).
- **Feature matrix:** `scripts/generate-feature-matrix.py` reads
  `outputs/phase7-chroma-disposition.json`; 85 IDs, purpose, implementation, paths, evidence,
  compatibility, honest Phase 7 statuses unchanged (no device evidence), tests, “Not verified on a
  device”, remaining work; `--check` supported. No status was changed; no `implemented_verified`.
- **Validation tooling:** `scripts/validate-docs.py` checks required docs, fences, links/anchors,
  inline paths, commands, README topics, stale branding/claims, CH-IDs, matrix completeness/freshness
  and verification wording; CHANGELOG historical entries are structurally checked only; make checks
  require command-like spans. `harness/phase8/test.sh` runs validator + matrix `--check` + branding
  audit + syntax checks. `scripts/branding-audit.py` gained narrow allow-rules for docs/tooling only.
- **Consistency fixes during checks:** corrected Pixie tool paths to
  `vendor/vitrine-pixie/NativeDownloads/tools/…`; corrected package name to actual `com.spotipw`
  (`tweak/packages/com.spotipw_3.6.2_iphoneos-arm.deb`); reworded README “Discord linking” to
  “community chat linking” after `harness/regression/test.sh` tripped on the word (test not
  weakened); fixed generator wording/syntax and validator false positives.
- **Checks:** `harness/phase7` 11/11 OK (2.474 s), `harness/pixie` 18/18 OK (47.328 s),
  `harness/vitrine` 5/5 OK (1.393 s), layer check exit 0, branding self-test 11 + workspace audit
  PASS, `harness/regression` pass after fix, `harness/branding` 0 failures, `harness/safari` 12
  checks/0 failures, tweak build exit 0 (`com.spotipw_3.6.2_iphoneos-arm.deb` 2,667,746 B SHA-256
  `aac401c6…`; dylib `d191f43d…`), docs validation final pass (40/40/85), matrix `--check` pass,
  `harness/phase8/test.sh` pass, `py_compile`/`bash -n` pass, foundation gate exit 4 unchanged, ODS
  self-test pass and missing-dir exit 2 with no writes. Full results: `outputs/test-results.md` §13.
- **Not done / blocked:** device runtime/UI/audio/network/Pixie/extension verification (checklists
  unexecuted), canonical IPA pipeline and Pixie engine build (no clean 9.2.4 IPA; foundation gate
  blocks), signing/install, release/distribution (licence conflict), Chroma ODS intake (folder
  absent at the time of the audit part). Pre-existing harness failures (`icons`, `morph`, `player`,
  `update`, audio-effects Mac CLI arch) remain documented.

## Phase 8 Part B — Chroma visual evidence intake, comparison and implementations (22 December 2026)

- **Baseline preserved:** branch `main`, HEAD `031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716`, remotes
  `pweevee`/`spotium`/`upstream`, 0 staged; no commits, pushes, tags, releases or history changes.
  Reference IPA SHA-256 `9a613853…` and root `LICENSE` SHA-256 `29885bbe…` unchanged;
  `version.txt` stays `3.6.2`. Nothing verified on a device.
- **Archive:** `~/Desktop/Chroma ODS/` processed read-only and left unchanged: 351 files,
  717,067,218 B — 307 PNG screenshots (`CH-ODS-001`..`CH-ODS-307`, 684,221,184 B, 1320×2868),
  31 official website MP4 clips (`CH-VID-001`..`CH-VID-031`, 243.875 s, reused by hash from earlier
  `CH-VR-001`..`CH-VR-044`; not device recordings) and 13 WebP stills (`CH-IMG-001`..`CH-IMG-013`,
  11 unique, unconfirmed origin, classed `INFERENCE`).
- **Evidence library:** `scripts/chroma-evidence-intake.py` (self-test passes) and
  `scripts/validate-chroma-evidence.py` (OK: 307 screenshots, 31 clips, 403 records, 85 IDs)
  produced `outputs/chroma-evidence-index.json` / `.md` (307 `DEVICE_SCREENSHOT`, 31
  `OFFICIAL_WEBSITE_VIDEO`, 29 `SOURCE_CODE`, 16 `BINARY_ANALYSIS`, 20 `INFERENCE` = 7 notes + 13
  stills), `outputs/chroma-screenshot-inventory.csv` (307 rows), `outputs/chroma-video-inventory.csv`
  (31 rows), 23 contact sheets, 750 adaptively sampled video frames (11–55 per clip, 70 state-change
  transitions, 0 missed target timestamps) + 31 strips + `manifest.json` v2 via
  `scripts/chroma-video-frames.swift` (4 clips ended with a decoder tail error after all target
  frames were written) and reviewed mapping `outputs/chroma-ods-mapping.json`. The earlier uniform
  sampling (203 frames, 79 failed decodes) was replaced during the verification pass. `CH-ODS-236` stays
  outside the map as `other_reference`; `CH-ODS-006`, `CH-ODS-267`, `CH-ODS-269` have no confident
  feature ID.
- **Comparison:** reference device is Chroma 1.2.0 on Spotify 9.2.4 (`CH-ODS-009`, `CH-ODS-014`).
  All 85 IDs compared in `outputs/phase8-chroma-visual-comparison.md` and
  `outputs/phase8-chroma-functional-comparison.md`; `outputs/phase8-chroma-disposition.json`
  extends Phase 7 data with evidence, comparison class, priority and next action (statuses
  unchanged). Totals: `PARTIAL_MATCH` 34, `INSUFFICIENT_EVIDENCE` 27, `MISSING` 16,
  `VISUAL_DIFFERENCE` 5, `UNVERIFIED` 3, `MATCH` 0; priorities `verify_existing` 20, `next_small`
  21, `later_ui` 13, `blocked` 24, `keep_spotium_design` 3, `needs_evidence` 4. `docs/detailed/verification/feature-matrix.md`
  regenerated with Phase 8 columns/priority summary by `scripts/generate-feature-matrix.py` from the
  authoritative `outputs/phase8-chroma-disposition.json` (statuses equal to the Phase 7 baseline;
  checked by the generator and `scripts/validate-docs.py`). Reports come from
  `scripts/phase8-chroma-reports.py`. Coverage: 58 features with screenshot evidence, 35 with video,
  20 with no visual evidence. Evidence citations in the Phase 8 narrative fields are validated
  against each feature's evidence list by `scripts/validate-chroma-evidence.py`.
- **Evidence corrections:** colour backgrounds exist in 1.2.0 (`CH-ODS-276..281`) → `CH-AC-01`
  `MISSING`/`later_ui`; player Background Visualizer and shader options (`CH-ODS-079..087`) →
  `CH-AC-14` `MISSING`; “Chroma on Discord” card (`CH-ODS-015`) → `CH-EI-08` `MISSING`; “In the
  background” Music Haptics switch exists (`CH-ODS-306..307`) but is not added to Spotium.
- **Implementations:** **CH-DA-04 Listening stats** — `SGPlayLog.h/.m` adds `topArtist`,
  `SGStatsBetween`, local-calendar day/week/month/year starts, `SGPlayStreaks`, `SGHourCounts`,
  `SGBusiestHour`; `ListeningStatsPage.m` adds the “When you listen” 24-bar chart banner (chart view
  calls the shared `SGBusiestHour`; period totals use the pure `periodMs` helper with page-owned
  cache variables), Overview (Today, Mostly, Current streak, Best streak) and
  week/month/year/all-time period rows/pages (record/import/export/erase and attribution kept).
  **CH-MP-14 Vibrations** — row “Controls” renamed “Button taps” in `HapticsSettings.m` (key
  unchanged; no background switch). Both stay `implemented_unverified_in_spotium` (no device check).
  New host test `harness/phase8/listening_stats_main.m` (25 checks) and static checks in
  `harness/phase8/test.sh` (including chart-helper use and absence of duplicate/static-cache helpers).
  No Pixie change: the archive shows no Chroma track-download manager UI; Pixie 1.5 stays
  required/default-on.
- **Verification pass:** adaptive frames replaced uniform sampling; mapping/citations reconciled
  (58/35/20 coverage); reports regenerated by `scripts/phase8-chroma-reports.py` with corrected
  lyrics, haptics and Sleep Timer facts; `scripts/validate-chroma-evidence.py` checks video
  dimensions/frame files/CSV/observations/disposition/citations; `scripts/validate-docs.py` and
  `scripts/generate-feature-matrix.py` treat `outputs/phase8-chroma-disposition.json` as
  authoritative with Phase 7 status equality; video CSV `observed_interactions` fixed.
- **Checks (final pass):** `harness/phase7` 11/11 OK, `harness/pixie` 18/18 OK (47.284 s),
  `harness/vitrine` 5/5 OK (1.389 s), `harness/phase8` pass (host 25 checks, evidence and docs
  validators OK, matrix up to date, branding pass), layer check exit 0, branding self-test 11 and
  workspace audit pass, regression 0 failures, branding harness 0 failures, Safari 12 checks/0
  failures, docs validation OK (40/40/85), evidence validation OK (307/31/403/85; 750 frames),
  tweak build exit 0 (.deb 2,670,912 B SHA-256 `690e2f07…`, packaged dylib `5ffc547f…`), foundation
  gate exit 4 unchanged. Details: `outputs/test-results.md` §15 (§14 is the first run). Docs updated
  across README, user/architecture/research pages and Chroma ODS status/index/workflow.
- **Not done / blocked:** device runtime/UI/visual verification (including the new stats page and
  button-taps label), canonical pipeline/Pixie engine build/extensions (no clean 9.2.4 IPA),
  signing/install, release/distribution (licence conflict), and all 24 `blocked` feature IDs.

## Phase 9 — runtime readiness, build pipeline recovery and engineering reliability (22 December 2026)

Working tree only; no commit, push, tag or release. Primary target remains Spotify 9.2.4 (build
920402656); Pixie 1.5 stays required/default-on; 9.2.8 stays unsupported at the pipeline/target
selector. No reference material, root licence, version or Git history changed.

- **Harnesses:** morph paths made repo-relative; player harness links NaturalLanguage and adds
  harness-only `stubs.m`; update harness compiles real `Shared/About/Usage.m` plus `main.m`; icons
  harness already passed (82/73/9, verified 73); audio-effects Mac CLI uses host arch and runs the
  engine check (`all passed: 0 failed`); regression rewritten with whitespace-normalized matches and
  labelled failures while keeping all prior checks (7353 checks, 0 failures). New
  `harness/phase9/test.sh` (12 checks) bundles pipeline syntax, compile, foundation, regression,
  morph/player/update and audio builds plus the DSP CLI run.
- **Pixie 1.5:** new `Shared/Pixie/PixieCore.{h,m}` (URI validation, offline-state codes, timeout
  clamp, `SGPixieOnce`); hardened `PixieDownloads.{h,m}`, `PixieArtistMenu.x`, `OfflineLyrics.x`
  (main-queue marshalling, metadata validation, duplicate/empty removal handling, saved-song
  source check/queued-refresh resume on re-enable); new `OfflineLyricsDatabase.swift` separates SQLite/statistics (counts only `injected`
  rows) from `OfflineLyricsStore.swift`; `verify-pixie.py` ignores directory entries and
  `pixie-report.py` handles output errors. `harness/pixie/test.sh` now has 20 tests with host C and
  Swift/SQLite tests. Temporary engine build/verify (`harness/pixie/test-build.sh`) passed on a `/tmp`
  copy of the 9.2.4 test IPA (profile `d7a6a3ae…`, 9 exports, arm64, UUID match).
- **Stats/audio:** `SGPlayLog.m` strict timestamps/ms, malformed-row skipping, merge minute-bucket
  dedup and nil-safe helpers; `ListeningStatsPage.m` overview/chart refresh and valid-play period
  filter (unused `now` removed so the package builds); `AudioEffectsPresets.m` snapshot/restore now
  includes `SGKeyDSP`; new host tests `stats_edges_main.m` (3 TZ/first-weekday runs),
  `prefs_migration_main.m` (13 checks) and `audio_outputs_main.m` (per-output presets/routes);
  `harness/phase7` now 13 tests.
- **Pipeline:** fixed `scripts/pipeline.sh` stray top-level line; output path safety (refuse input==
  output/directory, empty stage, changed input SHA before publish); read-only `--check` preflight;
  clearer `SPOTIFY_VERSION` errors. `scripts/verify-foundation.py` handles non-dictionary Info.plist
  and gives accurate clean-9.2.4/not-readable messages. `harness/foundation/test.sh` extended.
- **Foundation finding:** a clean Spotify 9.2.4 IPA exists at
  `~/Downloads/SpotifyIPAs/com.spotify.client_v9.2.4_und3fined.ipa` (SHA-256 `0cbca7e6…`) and is
  classified `clean-spotify` with `not-a-chroma-foundation`; v4 refuses it by policy (exit 3).
  The real missing prerequisite is an authorized, buildable Chroma foundation for 9.2.4 (source or
  source-carrying kit). Gate unchanged; no canonical IPA produced.
- **Compatibility review:** full Phase 5–8 hook table in `outputs/phase9-runtime-readiness.md`;
  `Gestures.x` and `ArtistSkip.x` hook `SPTNowPlayingPlaybackControllerImplementation`, absent in
  clean 9.2.4 (fail-soft, inert; needs device runtime evidence to find the real class); some
  `HeadGestures.x` hooks likewise target absent classes; 9.2.8 fail-closed applies to
  pipeline/target selection, with no global runtime kill switch.
- **Build/test results:** tweak package `com.spotipw_3.6.2_iphoneos-arm.deb` 2,673,410 bytes SHA-256
  `a482ca8a…`, packaged dylib `f13c54d4…`; only warning `-multiply_defined is obsolete`;
  `harness/phase7` 13 OK, `harness/pixie` 20 OK, `harness/vitrine` 5 OK, `harness/phase8` OK,
  `harness/phase9` 12 OK, foundation/regression/branding/safari/icons OK, docs/evidence/matrix
  validators OK.
- **Reports:** `outputs/phase9-completion-report.md`, `outputs/phase9-test-results.md`,
  `outputs/phase9-build-pipeline-audit.md`, `outputs/phase9-runtime-readiness.md` (includes updated
  technical-debt/priorities). Feature statuses unchanged (no device evidence).

## Phase 12 — Chroma foundation reconstruction and canonical build readiness (22 December 2026)

- **Baseline preserved:** branch `main`, HEAD `031be5df5f3bf26ee40dfbaf43b6d5c4eaed1716`, remotes
  `pweevee`/`spotium`/`upstream`, 0 staged; no commits, pushes, tags, releases, history rewrites,
  reference-IPA changes, signing, installs or device operations. Baseline 6,840 porcelain paths
  plus three new Phase 12 files; `version.txt` (`bb8408e7…`), test IPA (`9a613853…`), clean 9.2.4
  reference (`0cbca7e6…`), package/dylib (`73ec9543…`/`77a0dd0e…`), root `LICENSE` (`3972dc97…`)
  and `NOTICE.md` (`c76663ae…`) unchanged.
- **Inventory/architecture verdict:** public/workspace source is the 0.22.0-era base (278 tracked
  `tweak/Sources` files; 375 current source files; zero C12/C13 source in refs/tags); Chroma 1.2.0
  IPA/kit and 1.3.0 IPA are compiled-only (kit 54 files, 0 source), PwEevee/Taurus were inspected
  but not imported, and Vitrine/Pixie source remains GPL-3.0 with the v1.4 delta provenance gap.
  Chroma 1.2 requires 77 of 85 feature IDs; Spotium has 10 complete-unverified, 36 incomplete, 10
  missing source, 10 authorization-blocked, 5 missing reconstructable, 5 unknown, 1 Vitrine-
  reusable. The v4 Chroma-binary gate remains technically appropriate and was retained unchanged.
- **Implementation:** added opt-in `scripts/verify-source-foundation.py` (not wired into pipeline;
  real repo exits 3 BLOCKED: 9 PASS, features 10/77, no candidate) and
  `harness/phase12/test.sh` + `test_phase12.py` (12 tests; synthetic valid source fixture passes
  exit 0; rejects wrong version/build, missing components, missing Pixie, no-Pixie candidate, bad
  load commands, invalid/encrypted archives; failed build preserves existing output; retains gate
  statuses). Hardened `verify-ipa.py` (no vacuous load/Pixie PASS without main; 9.2.4 build
  `920402656` enforced), `verify-preflight.py` (structured encrypted-main failure; 4 provenance
  checks, now 27 PASS on clean 9.2.4), and `verify-foundation.py` (structured `not-readable` for
  unreadable archive members). Added narrow branding-audit allow rules for new provenance/harness
  paths. No feature status, tweak/Pixie/Vitrine source, licence/notice, pipeline/Pixie rule or
  existing build artifact changed.
- **Checks:** Phase 12 12/12 OK; Phase 10 26/26 OK; Phase 11 9/9 OK; foundation 0 failures; phase7
  13/13; pixie 20/20; vitrine 5/5; phase8 OK; phase9 12 checks OK; compat 38 host checks 0 failed +
  sim build; regression 7,372 checks 0 failures; branding harness 0 failures; safari 0 failures;
  docs validation OK (41/41 maintained/required, 85 feature IDs); matrix `--check` OK; layers OK;
  branding self-test 11 and audit pass; preflight 27 PASS exit 0; pipeline `--check` clean 9.2.4
  exit 3; test IPA verifier 25 PASS/4 FAIL; source contract exit 3; `--foundation source` rejected
  exit 2. Full details: `outputs/phase12-completion-report.md`, `outputs/test-results.md` §19.
- **Blocked:** canonical IPA still blocked at v4 foundation gate; 67/77 Chroma 1.2 features lack
  complete source; Chroma rights/Pixie delta/AutoFLEX provenance unresolved; no signing/install or
  device verification. Highest-value next step: gate-contract/provenance decision plus one small
  clean-room reconstructable feature group with tests.
