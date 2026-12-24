# Chroma 1.3.0 — Dependencies, Extensions, APIs and Subscription Requirements

**Date:** 21 December 2026
**Scope:** Dependencies found for Chroma 1.3.0 (compiled reference C13, main dylib 1.3.0-beta.4, Spotify 9.2.8), with 1.2.0 differences where useful. Evidence is static: linked frameworks from `otool -L` on temporary copies (since deleted), plists and extension manifests in the reference IPA, compiled class/string/key evidence, prior workspace audits (`CHROMA-PLUS-FEATURE-AUDIT.md`, `outputs/chroma-1.3.0-component-preservation-report.md`, `outputs/chroma-foundation-audit.md`, `LOCKED-FEATURE-IMPORT-PLAN.md`), and official public pages (S1–S6, S8–S12). **Nothing was run on a device; server endpoints are string evidence, not tested contracts.** Feature IDs refer to `chroma-feature-inventory.json`.

## 1. Platform and version requirements

| Requirement | Value | Evidence / limit |
|---|---|---|
| Spotify target | **Spotify 9.2.8** (build 920802985) for C13 / Chroma 1.3.0-beta.4 | C13 plist/strings (S8). C12, the 1.2.0 kit, public releases and patcher target **Spotify 9.2.4** (S4, S6, S9). Private Spotify hooks differ by version; do not assume 9.2.4 source works on 9.2.8. |
| iOS minimum | Linked Safari extension: iOS 16.0; Live Activity extension: iOS 17.0. Native look documented for iOS 16.1+. Redesign is described for iOS 26+. | Extension Info.plists (S8/S10), README (S5). Main app minimum deployment target was not re-read in this pass; treat as a research gap (U-17). |
| iOS 18+ | Sing (per prior audit), Control Center controls (1.0.0-beta.1 note), on-device update install (1.0.0-beta.4 note) | In-app notes; not runtime verified. |
| iOS 26+ | Liquid Glass redesign, animated lock-screen artwork (prior audit) | README/in-app notes; prior audit row 19. |
| Hardware / devices | HDR-capable screens for HDR shaders; AirPods/Beats for head gestures and head tracking (CoreMotion); Music Haptics requires supported iPhone haptics hardware; microphone for Music Recognition; iPad + hardware keyboard for iPad shortcuts; Apple Watch/CarPlay/StandBy reach of Live Activity per 0.50.0 notes; iPhone Duo layout option | In-app notes, homepage, C13 strings. |
| Not supported / restricted environments | LiveContainer: Live Activity and Sing do not work (C13 strings); EeveeSpotify injection unsupported; unsupported Spotify version triggers a guard; AutoMix requires the signed-in Spotify account to have **Spotify Premium** | S8 strings; S1/S2. |
| Region limits | Canvas is limited to supported countries (GitHub issue #251 is a user report); podcast/audiobook availability depends on Spotify; Music Recognition depends on Shazam availability/network | S17 (unverified user report), S2/S3. |

## 2. Extensions and embedded components in C13

| Component | Identifier / version | Size / notes | Feature IDs | Changes vs C12/kit |
|---|---|---|---|---|
| Main tweak dylib `spotifyglass.dylib` | `1.3.0-beta.4`; string `Chroma 1.3.0 (https://chroma.pw)` | 19,059,088 B; SHA-256 `597068a7…e6d63198`; 1,070 classes | Nearly all features | C12: 15,251,296 B, 906 classes, Chroma 1.2.0 |
| `SpotifyGlassAutoMix.dylib` | AutoMix helper | Byte-identical hash across C12, C13 and the 1.2.0 kit | CH-MP-08 | Unchanged |
| `SpotifyGlassAutoMix26.dylib` | AutoMix helper (iOS 26 variant) | Byte-identical hash across C12, C13 and the 1.2.0 kit | CH-MP-08 | Unchanged |
| `SpotifyGlassAppGroups.dylib` | App Group helper (loaded by host and weak-linked by WidgetExtension per preservation report) | 68,976 B; SHA-256 `b6ae7437…3ea2`; byte-identical across C12, C13 and the 1.2.0 kit | Shared app/extension storage support | Unchanged |
| `SpotifyGlassLiveActivity.appex` | Bundle `com.spotify.client.liveactivity`; executable `SpotifyGlassLiveActivity`; minimum iOS 17.0; `NSExtensionPointIdentifier` WidgetKit extension | C13: 492,048 B; C12/kit: 492,016 B; 10 action entries in C13 vs 9 in kit; contains a timer widget/control | CH-EI-02, CH-MP-13, CH-EI-03 | +32 B, extra action metadata |
| `SpotifyGlassLinks.appex` | Bundle `com.spotify.client.links`; display name “Open in Chroma”; executable `SpotifyGlassLinks`; principal class `SGLinksHandler`; minimum iOS 16.0; Safari web extension (`com.apple.Safari.web-extension`) with MV3 `manifest.json`, `content.js` 1,886 B, 5 icon PNGs, 10 files, binary 66,752 B | **New in C13**; absent from C12 and kit | CH-EI-01 | New |
| `LocalFilesShareExtension.appex` | Stock Spotify 9.2.8 extension | Present in C13 (9.2.8); absent from 9.2.4 C12/kit; **not a Chroma-authored extension** | CH-MP-12 | Stock/version change |
| Other stock Spotify extensions/frameworks | 7 appex total in C13 (prior audit) | Preserve; not Chroma features | — | Differs from 9.2.4 structure |
| App icon payload | 41 phone/iPad alternate icon entries; 206 `SGAppIcon` PNG assets (164 frames + 42 previews); primary `SGPrimaryIcon`, look `DiscoChroma` per prior audit | Included in main bundle | CH-AC-06 | 1.2.0 added Disco icon in 11 colours; the kit's 42 packaged icon blobs match 0/42 of its own declared hashes (protected payload, no decoder) and do not match C13 |
| App Intents metadata | 9 host `SG*` actions: `SGLiveActivityActionIntent`, `SGLikeSongIntent`, `SGNextTrackIntent`, `SGPlayPauseIntent`, `SGPlayQueuedTrackIntent`, `SGPreviousTrackIntent`, `SGRecognizeSongIntent`, `SGSingIntent`, `SGSleepTimerIntent`; Live Activity metadata adds sleep control config | Merged into host app and widget metadata | CH-EI-03, CH-EI-02, CH-MP-13 | C13 metadata differs from kit |
| Protection profile | Prior audit: one decoder missing from the kit | Reference only; not modified | — | Kit gap |
| Localisation | README says Chroma is in ten languages | `App language` page (CH-MI-19) | CH-MI-19 | Public general statement |

**Xcode/build linkage (C13 main dylib `otool -L`, temp copies deleted):** UIKit, Foundation, QuartzCore, ShazamKit, JavaScriptCore, WebKit, AuthenticationServices, CoreText, UniformTypeIdentifiers, MediaPlayer, CoreImage, AudioToolbox, CoreHaptics, CoreMedia, CoreVideo, MediaAccessibility (weak), Accelerate, Network, Metal, Security, CryptoKit, PhotosUI, Photos, NaturalLanguage, MetricKit, ReplayKit, AVKit, AVFoundation, Vision, CoreML, AVFAudio, ActivityKit (weak), AppIntents, Combine, CoreGraphics, CoreMotion, ImageIO, MetalKit, SwiftUI, Symbols (weak), libsqlite3, libz, libc++, and Swift runtime libraries. AutoMix helpers link weak private `_SonicKit_MusicKit` and `_SonicKit_MusicKit_Packages`. The Links appex links Foundation/CoreFoundation/objc; the Live Activity appex links ActivityKit, AppIntents, SwiftUI, UIKit, WidgetKit (weak) and related system libraries.

## 3. Framework-to-feature map

| Framework / private dependency | Used by (evidence-based or inferred) | Notes |
|---|---|---|
| UIKit, SwiftUI, QuartzCore, CoreGraphics, CoreImage, Metal, MetalKit, CoreText, ImageIO, Symbols, Combine | Redesigned UI, player, karaoke text, covers, shaders, logo/logo effects, icons | Shaders are compiled/server-connected; no standalone `.metal`/`.metallib` in IPA (S10) |
| AudioToolbox, AVFAudio, AVFoundation, CoreMedia, CoreVideo, Accelerate, MediaPlayer, MediaAccessibility, AVKit | Audio effects, speed/pitch, Sing/Stage/stems, AutoMix playback, Music Haptics, volume/devices | Audio processing described as on-device (S1–S3) |
| CoreML, Vision | Sing/stem separation and word-timing/alignment models (device downloads) | Models are downloaded separately (S3, S8, S10) |
| CoreMotion | Head gestures, Stage head tracking | Requires supported AirPods/Beats and Motion permission |
| CoreHaptics, MediaAccessibility | Vibrations/Music Haptics/MediaAccessibility | CH-MP-14 |
| ShazamKit + `amp.shazam.com` strings | Music Recognition (CH-DA-01) | Microphone permission; Shazam service |
| WebKit, JavaScriptCore, Safari web extension | Chroma Live browser page client, shader editor/web views, Open in Chroma content script | Open in Chroma is a Safari extension; shader editor also runs in the browser (S1) |
| ActivityKit, AppIntents, WidgetKit | Live Activity, Siri/Shortcuts/Action Button/Control Center, sleep timer/Live Activity controls | iOS 17+ for Live Activity; AppIntents |
| AuthenticationServices, Security, CryptoKit | Account sign-in, pass validation, Chroma Live crypto/streaming, Keychain device key | Chroma Live uses `SGWebPlayerCrypto` and stream/push endpoints (S10) |
| PhotosUI, Photos, UniformTypeIdentifiers, Files pickers | Covers/clips/logos from Photos or Files; DDC/impulse/script import; settings export/import; imported lyrics; Spotify data export import; problem-report attachments | Picker permissions apply |
| ReplayKit, MetricKit, OSLog/crash services | Problem reports (screen recording), crash reports, daily check | Up to five recordings/day and 90-day retention per C13/privacy copy |
| Network, `libsqlite3`, `libz` | chroma.pw APIs, local listening stats DB, archive handling | SQLite linked; stats described as on-device |
| NaturalLanguage | Inferred language-related lyrics/translation helpers; no specific public claim found | Not assigned to an explicit feature (U-17) |
| MediaPlayer | Now-playing/lock-screen metadata and artwork (lock-screen lyrics/styles, Live Activity) | — |
| Private Spotify hooks (`SPTPlayer`, `SPTPlayerState`, `SPTSleepTimer`, `SPTCollectionPlatformImplementation`, show/episode/hub page hooks, etc.) | Player, sleep timer, library/collection, pages, lyrics clock, Shortcuts | Version-sensitive; prior workspace docs list many; not re-enumerated here. Do not assume 9.2.4 hooks exist on 9.2.8. |

## 4. External services, APIs and data sources

### 4.1 chroma.pw backend (first-party)

Endpoint strings found in compiled Chroma (prior audit, `CHROMA-PLUS-FEATURE-AUDIT.md`; static evidence; server behaviour not tested):

| Endpoint group | Used by | Notes |
|---|---|---|
| `/api/app/auth/verify`, `/api/app/me`, `/api/app/devices/`, `/api/app/signout`, `/api/app/handoff` | Account/sign-in, device list, Plus/account state, handoff (CH-AS-01, CH-AS-02, CH-AS-03, CH-EI-02, CH-EI-07) | E-mail sign-in codes expire after use; devices/log retention described in privacy page; `GEOS`? not evidenced — do not assume |
| `/api/app/settings-backup` | Cloud settings backup/restore (CH-EI-07) | Plus; includes switches/choices, device name, Chroma version per privacy page; 1.2.0 backup includes downloaded presets |
| `/api/app/me/shared`, `/api/app/workshop/{home,item,people,search}` | Chroma Hub, Shared by You, Workshop item/people/search (CH-MI-04, CH-MI-05) | Plus/server gated; Hub search also conflicts with "Search isn't available yet" (U-03) |
| `/api/app/audio/{mine,community,community/*,files/*,presets/%ld}`, `/api/app/audio/headphones/`, `/api/audio/headphones` | Audio presets store, shared presets, files, headphones/AutoEq list sync (CH-MP-01–04) | Plus; preset library feed; community presets/likes |
| `/api/app/ambient/catalog`, `/api/app/ambient/file/` | Ambient sounds catalog and files (CH-DA-02) | Plus; downloaded library |
| `/api/app/live/{open,stream,push,library,close}`, web page https://chroma.pw/live | Chroma Live Web Player (CH-EI-04) | Plus; browser views phone state; no audio streaming; `/live` without full link shows "This link is incomplete" |
| `/api/app/themes*` | Themes/Looks sharing (CH-AC-01, CH-AC-11) | Plus; prior audit |
| `/api/app/looks/*` | Looks list/share/hearts (CH-AC-11) | Plus; C13 copy says sharing Looks is paused for now |
| `/api/app/lyrics-timing/*` | Word timing upload/share/Sync and Share (CH-LS-09) | Plus; privacy page: song ID, timed lyrics, account are sent; shared timing is anonymous; no audio sent |
| `/api/app/rhymes/dictionary` | Rhyme highlighting (CH-LS-10) | Plus; English only |
| `/api/app/song-recognition/*` | Music Recognition history/related data (CH-DA-01) | Plus; Shazam matching through ShazamKit/service |
| `/api/app/logo-shaders/compile` | Logo effects compilation (CH-AC-10) | Plus; compiled/server-connected |
| Update/daily check, reports, crash reports, problem reports | Updates, What's New, problem/crash reporting (CH-EI-05, CH-EI-06) | Daily check at most every 6 hours with GitHub fallback (privacy page); problem reports need account; crash reports via prompt/next launch |
| Account web pages, https://chroma.pw/workshop, https://chroma.pw/account | Account management, store | Sign-in required; not inspected; no bypass attempted |
| Website analytics | chroma.pw website only | Privacy page: Umami analytics, cookieless; does not apply to app usage |

### 4.2 Third-party services and data

| Service / data source | Used by | Evidence | Constraints |
|---|---|---|---|
| Musixmatch | Lyrics, community translations, line-level data (CH-LS-01, CH-LS-02, CH-LS-03) | S3 names Musixmatch; S10 classes/providers | Network; third-party terms may change; lyrics stay on phone for offline use |
| LRCLIB | Synced lyrics source (CH-LS-02) | S3 names LRCLIB; S10 | Network |
| Genius | Line meanings/annotations (CH-LS-05) and lyrics source (CH-LS-02) | S1, S3 | Free since 0.51.0 per public notes; annotation availability varies |
| Spicy Lyrics | Lyrics source via Spicy Lyrics Developer Platform with the user's own key (CH-LS-02) | S3 names it; public 0.23.0-beta release notes | Requires user's developer key; external terms |
| KuGou / QQ Music | Lyrics sources added per 1.0.0-beta.1 note (CH-LS-02) | S8 in-app note | External services; not listed in privacy page's four named sources (conflict U-05) |
| Apple Music TTML / artwork providers (BiniLyrics/Unison in 0.22 source lineage; Apple Music artwork via chroma.pw) | Word timing/lyrics and artist/album cover sources (CH-AC-08, CH-LS-02, CH-MI-12, CH-MI-13) | Prior S9/0.22 source docs; 1.3 "choose where artist photos and album covers come from, and in which order" | Not officially documented for 1.3; treat as static evidence |
| Google Gemini API | Lyrics translation with the user's own API key (CH-LS-03) | S1, S3 ("the lyrics lines and your own API key go to Google") | No bundled key evidenced |
| ShazamKit / Shazam (`amp.shazam.com`) | Music Recognition (CH-DA-01) | S8 linkage and strings; S10 | Requires microphone, network; Shazam terms |
| AutoEq | Headphone correction data (CH-MP-04) | S5 credits; S1 homepage; prior audit | MIT-licensed project credit in README; data downloaded at runtime |
| Apple system services | Sign in? Keychain, Files/Photos pickers, HomeKit? no evidence; CarPlay/Apple Watch/StandBy via Live Activity; Control Center; Siri/Shortcuts; Music Haptics; Safari extensions | Frameworks, S8 notes | No evidence of Apple ID sign-in or iCloud sync |
| Patreon | Chroma Plus monthly membership (CH-AS-02) | S2, S3, S12 | Post bodies locked; not accessed |
| Ko-fi | Plus year paid once / paid once; donations (CH-AS-02, CH-AS-04) | S2, S3; 0.21.1 GitHub notes for Ko-fi support | Code redemption within 30 days per terms |
| Discord | Optional account linking, Plus role sync, booster gift codes; community server (CH-EI-08) | S3, S5 | Stores Discord user ID/username/display name; bot-run |
| GitHub | Source repo, public releases, update fallback (CH-EI-06), private issue tracker copy for problem reports per privacy page | S3, S5, S6 | Public source only up to 0.22.0/0.23.0-beta |
| Hugging Face (`huggingface.co/Darkkos/spoti-sing`) | Early Sing voice-model hosting referenced by older public notes | Prior public release notes; current privacy page describes model downloads through chroma.pw device-bound expiring links | Historical; current C13 download path is chroma.pw per privacy page |
| Personal API keys / user-provided files | Gemini key (translation), Spicy Lyrics developer key, DDC/impulse/script files, own lyrics/covers/logos/clips, Spotify data export, local audio files | S1, S3, S6, S8 | Stored/used on phone; local files only on device |
| Umami | chroma.pw website analytics only | S3 privacy page | Cookieless; not app telemetry |

**Not found / not evidenced (do not assume):** a Chroma companion iOS/iPadOS/macOS/tvOS app, Chroma-hosted audio streaming, a Chroma download service for Spotify tracks, Last.fm/stats.fm integration, Apple Music subscription use, Firebase/CloudKit, Chroma server for listening stats (stats are local), or a bundled on-device translation model. Searches for public companion applications found nothing beyond the website and Safari/Live Activity extensions. See `chroma-unknowns.md` U-18.

## 5. Subscription requirements

### 5.1 Chroma Plus vs Spotify Premium

- **Chroma Plus** is a paid membership for Chroma's own features and servers, independent of Spotify. It is bought outside the app through **Patreon monthly** or **Ko-fi** (year paid once, code redeemable within 30 days; privacy page also mentions at times a Ko-fi "Plus paid once" with no end date). The app checks Plus with chroma.pw from time to time and works offline for **up to 14 days** between checks (Terms). Terms list no refunds in stated cases and say the project can stop at any time (S2, S3, S12).
- **Spotify Premium** is required only by features that depend on Spotify playback: **AutoMix** is explicitly documented as requiring Spotify Premium and working only while the signed-in Spotify account has Premium; it never writes a plan change, and its crossfade fallback also needs Premium (S1, S2). Copies with no Chroma Plus still use Spotify Premium if present; Chroma Plus never unlocks Spotify Premium features, and no Premium spoofing/unlocking/ad-removal/download code was found.
- **Plus gates in compiled Chroma:** `plusLocked` appears at 103 call sites in C13 (94 in C12) per prior audit; the prior audit mapped these to **48 restricted rows: 34 Chroma Plus, 1 Spotify Premium, 12 locked-but-implemented, 1 unclear**. The 85-feature inventory uses larger feature groups: **20 whole-feature Plus**, **19 free-with-Plus-parts or unresolved Plus scope**, **1 Premium-only (CH-MP-08)**, **1 membership purchase (CH-AS-02)**, **44 free**. The two counts are different granularities; neither is a substitute for the other.

### 5.2 Gates by feature group (inventory IDs)

| Gate / copy evidence | Inventory IDs | Confidence / note |
|---|---|---|
| Whole feature Chroma Plus (clean) | CH-MI-04 (Hub), CH-MI-05 (Hub search), CH-AC-11 (Looks), CH-AC-12 (lock styles), CH-AC-15 (tab-bar shaders/HDR), CH-MP-01 (audio effects), CH-MP-02 (effect files), CH-MP-03 (presets), CH-MP-04 (AutoEq), CH-MP-09 (Sing), CH-MP-10 (stem mixer), CH-MP-11 (Stage), CH-LS-07 (landscape), CH-LS-09 (word timing/Sync and Share), CH-LS-10 (rhymes), CH-DA-01 (Music Recognition), CH-DA-02 (Ambient), CH-EI-03 (Shortcuts), CH-EI-04 (Chroma Live), CH-EI-10 (AirPods/head gestures) | Gates or direct Plus copy found; gate hooks for recognition/Ambient library partly Medium |
| Free base with Plus components | CH-MI-06 (tab bar/editor/mini player free; tab-bar shaders Plus), CH-AC-05 (local font free; Workshop fonts Plus), CH-AC-08 (personal animated covers free; shared covers/clips Plus), CH-AC-09 (own covers/clips free to add; sharing/community Plus), CH-AC-10 (own logos free; sharing/community/logo effects Plus), CH-AC-13 (local lyric styles free; shared lyric shaders Plus), CH-AC-16 (shader authoring free; Hub sharing Plus), CH-AC-14 (shaders/Visualizer Plus; built-in vs shared scope unclear), CH-DA-03 (weekly/monthly Plus; yearly free per copy), CH-DA-05 (games free; With Music needs Sing/Plus), CH-EI-02 (Live Activity free; lock-screen lyrics may be Plus), CH-EI-07 (local export/import/reset free; cloud backup Plus), CH-MP-12 (local files free; Find Tags/Suggest Tags Plus) | Copy per feature; exact free/Plus boundaries need runtime confirmation later |
| Plus scope unresolved | CH-AC-01 (themes: "Applying it comes with Plus"; editing unclear), CH-MP-05 (speed/pitch/reverb in Plus-gated effects row; homepage unmarked), CH-MP-06 (per-song/per-output likely part of effects), CH-MP-13 (sleep timer: Shortcuts copy says Plus; in-app gate not isolated), CH-LS-06 (lock-screen lyrics listed under Plus; no hook isolated), CH-LS-08 (imported lyrics lock-marked row; which action is gated unclear) | Medium; see `chroma-unknowns.md` U-09 |
| Spotify Premium only | CH-MP-08 (AutoMix) | Legacy compiled Plus-era flag unresolved (U-10) |
| Paid Chroma membership purchase | CH-AS-02 (Chroma Plus pass/membership) | Plus itself, not a feature gate |
| Free | All remaining 44 IDs (e.g., CH-MI-01–03, 07–21; CH-AC-02–04, 06, 07, 17; CH-MP-07, 14; CH-LS-01, 03–05; CH-DA-04, 06, 07; CH-EI-01, 05, 06, 08, 09, 11; CH-AS-01, 03, 04, 05) | See JSON `summary.subscription_buckets` for exact lists |

### 5.3 Plus-gated copy recorded in C13 (examples, verbatim from extracted strings)

- "Searching chroma.pw comes with Chroma Plus." / "Their things show with Chroma Plus." (Hub)
- "Applying it comes with Plus." (Themes); "Sharing Looks is paused for now. Your design stays on this phone."; "Looks come with Plus."
- "Sign in with Plus to use lock screen styles." / "Shared styles come with Plus."
- "Shaders come with Plus." (HDR); "Shared shaders come with Plus." (shared shader stores); "Part of Chroma Plus" / "Plus required" (tab bar/Visualizer/Ambient); "Looks come with Plus."
- "Workshop fonts come with Plus." (fonts); "Shared presets come with Plus." / "Presets come with Plus."; "Plus is required to use audio effects."; "Presets come with Plus." (audio effects store)
- "Sing's voice model comes with Plus." / "Sing comes with Plus."; "Sing and Stage come with Plus."; "Stage comes with Plus."
- "With Plus, your iPhone can time a song's lyrics word by word while it plays and share the timing…"; locked alignment row with Plus.
- "It comes with Plus." (Highlight rhymes); "With Plus, find the song playing nearby…" (Music Recognition); "Needs Plus" (Web Player); "Needs Spotify Premium" (AutoMix); "Plus is required to use audio effects."
- "This needs Chroma Plus." / "the sleep timer needs Plus" (Shortcuts); "Weekly and monthly recaps come with Plus. The yearly one is free." (Recaps); "This needs Chroma Plus" / "Premium, ads & privacy"? the last is Spotium, not Chroma — ignore.
- Free-for-everyone copy: 0.51.0 free-for-everyone note (vibrations, line meanings); 1.2.0 free tab bar/editor/mini player ("Shaders around the bar still come with Plus"; "Tab bar for everyone"); personal animated covers/artist logos since 0.51.0 per prior audit and public copy (the privacy page list conflicts; U-12).

### 5.4 Out-of-scope or prohibited

- Do not attempt to unlock, bypass, spoof, remove or re-implement Chroma Plus checks, pass validation, server-side gates, Spotify Premium checks, DRM, ads or downloads. Terms prohibit unlocking features, removing ads and downloading music (S2). This project's rules also prohibit gate weakening.
- Do not copy compiled Chroma code, resources, icon payloads or server content into Spotium without permission and the project's replacement/evidence process. The 1.2.0 kit is not a 1.3.0 implementation.

## 6. Permissions, privacy and data flows (documented)

| Data / permission | Flow | Evidence |
|---|---|---|
| Account identity | E-mail (+ hashed password if used), devices (key, name, model, iOS/Chroma version, install ID, added/last seen), Plus status/gift codes, sign-in/device/Plus log kept 1 year, kept until account deleted; deletion on request/contact | S3 |
| Daily check | At most every 6 hours: install ID, app/OS versions, device model, install method, language, feature flags, lyrics sources enabled; fallback to GitHub when chroma.pw does not answer; "Share anonymous usage" switch | S3 (`The daily check`) |
| Crash reports | iOS crash report plus settings numbers and loaded add-on names; sent at next launch unless off; 90-day retention; optional "what were you doing" prompt | S3 |
| Problem reports | Text, device/health details, screen layout with text replaced by lengths, settings values, optional screenshot, screen recording; max five recordings/day; 90 days for screenshots/layouts/recordings; optional per-report service providers; account required | S3, S8 copy |
| Lyrics lookup | Song sent from phone to the enabled lyric sources (Musixmatch, LRCLIB, Genius, Spicy Lyrics, etc.); optional Genius meaning requests; lyrics kept on phone for offline use | S3 |
| Translation | Musixmatch community translations or, with the user's own Gemini key, lyric lines + key sent to Google | S1, S3 |
| Lyrics timing | Song ID, timed lyrics and account sent to chroma.pw; shared timing published without the user's name; no audio sent | S3 |
| Music Recognition | Microphone/audio captured for recognition via ShazamKit/Shazam; optional local recordings of recognized audio (save/delete-after settings) | S8 copy; S10 framework/string evidence |
| Sing/stems/word-timing models | Downloaded to the phone through expiring device links; processing on device; no audio sent | S3 |
| Problem/crash uploads | See above; content may include anything on screen (privacy page warns users) | S3 |
| Website | Umami analytics, cookieless; server logs limited to IP/browser/version/request/time in weekly rotation | S3 |
| Audio | Audio effects, speed/pitch, Sing and Stage work on the sound on the phone; "Chroma never sends audio anywhere" (Terms); Chroma Live does not stream audio ("the sound stays on the phone") | S2, S1 |
| Permissions implied | Microphone (Music Recognition), Motion & Fitness (head gestures/head tracking), Photos/Files (covers, logos, lyrics, effect files, backup, Spotify export, reports), Screen recording (ReplayKit, report prompt), Local Network (not evidenced for Chroma; Spotium LAN Web Player only), Siri/Shortcuts, Live Activities, Safari extension enablement | Linked frameworks, extension types, in-app copy. Exact usage-description strings were not re-audited in this pass (U-17). |

## 7. Licensing and provenance constraints

- **Chroma is proprietary source-available software under PolyForm Strict** (S2, S5); public GitHub releases distribute a **kit that patches the user's own Spotify IPA**, not a ready app; README states no IPA is distributed by the project. The public repo's source and CHANGELOG stop at 0.22.0/0.23.0-beta; 1.2.0/1.3.0 are distributed compiled.
- **1.3.0 has no public source or kit** on the sources checked. Any reconstruction must wait for authorized materials (source, kit + permission) or be independently rebuilt from this specification and later screenshots, without copying compiled code.
- **Third-party credits** (README/S5): AutoEq (MIT) for headphone corrections; other credits listed in the README; lyric providers (Musixmatch, LRCLIB, Genius, Spicy Lyrics, KuGou/QQ Music where used) have their own terms; Google Gemini key stays the user's; ShazamKit use is subject to Apple's terms; Patreon/Ko-fi/Discord/GitHub are subject to their own terms.
- **Spotium constraints:** existing Spotium/PwEevee licensing and the reconstruction gate remain unchanged by this research. Spotium's current source lineage is the public Chroma 0.22.0 codebase plus PwEevee/Spotium additions, not Chroma 1.3.0. Preserve Chroma attribution and third-party notices when applying approved Spotium branding; do not remove licence/attribution text.

## 8. Dependency-related open questions

See `chroma-unknowns.md`: U-01/U-02 (version/target), U-04 (missing kit/source/permission), U-05 (lyrics source roster), U-08 (icon payload/integrity), U-09 (gate hooks), U-10 (AutoMix flag), U-11 (server-side behaviour), U-12 (privacy/terms vs free copy conflicts), U-15 (lock-screen lyrics/Plus scope), U-17 (exact Info.plist usage strings, minimum OS, NaturalLanguage use), U-18 (external services/companion apps not found).


## 9. Phase 2 additions: public repo dependencies and fuller endpoint list

**Public repository (0.22.0/0.23.0-beta) build dependencies (S21/S22):** Theos, cyan/pyzule-rw (injection), LOGOS internal generator, AutoFLEX/FLEX inspector (vendor), vendored audio C (libbs2b, WDL EEL2, eel2-parser/nseel, own DSP code), Python helper scripts; CI workflow `build-ipa.yml` installs Theos + pyzule-rw and runs `make release`; `cla.yml` handles contributor CLA. No Package/Pod/npm manifests. These are public-base dependencies, not proof of the private 1.3.0 build graph.

**C13 endpoint families extracted in Phase 2 (string evidence only, not tested):**

- ambient: `/api/app/ambient/catalog`, `/api/app/ambient/file/`
- audio: `/api/app/audio/{mine,community,community/%,community/kept,files/,files/have,headphones/,presets/%ld}` and `/api/audio/headphones`
- auth/account/devices: `/api/app/auth/verify`, `/api/app/me`, `/api/app/me/shared`, `/api/app/devices/`, `/api/app/signout`, `/api/app/handoff`, `/api/app/settings-backup`
- bugs: `/api/app/bugs`, `/api/app/bugs/claim`
- covers: `/api/app/covers/{%,choices,file/%,mine,mine/,mine/%,report/,rules}`
- discs: `/api/app/discs/album/%`
- fonts: `/api/app/fonts`, `/api/app/fonts/%`
- live: `/api/app/live/{open,stream,push,library,close}`
- lockscreen: `/api/app/lockscreen/{browse,live/%,live/versions,mine}`
- logos/logo-shaders: `/api/app/logos/{,/%,mine,mine/,mine/%,report/,rules}`, `/api/app/logo-shaders/`, `/api/app/logo-shaders/compile`
- looks: `/api/app/looks/{,/%,browse,choices,heart/%,mine,mine/%,share}`
- lyrics: `/api/app/lyrics-shaders`, `/api/app/lyrics-shaders/`, `/api/app/lyrics-timing/`, `/api/app/lyrics-timing/model/%d`, `/api/app/lyrics-timing/model/%d/installed`
- news/update: `/api/app/news`, `/api/app/news/event`, `/api/update`, `/api/crash`, `/api/crash/note`, `/api/certificate`
- rhymes: `/api/app/rhymes/dictionary`
- shaders: `/api/app/shaders/{,bar/mine,browse,debug,debug/attach,debug/detach,debug/report,debug/stream,live/%,live/versions,mine,mine/,stops}`, `/api/app/shader-images/`
- sing model: `/api/app/sing/model/%d`, `/api/app/sing/model/%d/installed`, `/api/app/sing/transfer/%`
- workshop: `/api/app/workshop/{,home,item,people,search}`

**C13-only `/api` paths relative to C12 (23):** `/api/app/logo-shaders/`, `/api/app/logo-shaders/compile`, `/api/app/logos/`, `/api/app/looks/`, `/api/app/looks/%`, `/api/app/looks/browse`, `/api/app/looks/choices`, `/api/app/looks/heart/%`, `/api/app/looks/mine`, `/api/app/looks/mine/%`, `/api/app/looks/share`, `/api/app/lyrics-timing/`, `/api/app/lyrics-timing/model/%d`, `/api/app/lyrics-timing/model/%d/installed`, `/api/app/me/shared`, `/api/app/rhymes/dictionary`, `/api/app/workshop/`, `/api/app/workshop/home`, `/api/app/workshop/item`, `/api/app/workshop/people`, `/api/app/workshop/search`, `/api/app/apple/song`, `/api/app/audio/community/kept`.

**Third-party URLs observed in C13 strings (not all are active services):** Musixmatch (`apic-appmobile.musixmatch.com/ws/1.1/`), LRCLIB (`lrclib.net/api/get|search`), Genius (`genius.com/api/...`), Spicy Lyrics (`api.spicylyrics.org/v1/lyrics/`, `developers.spicylyrics.org/dashboard`), KuGou (`krcs.kugou.com/search`, `lyrics.kugou.com/download`), QQ Music (`u.y.qq.com`, `y.qq.com`), NetEase (`music.163.com`), BiniLyrics (`lyrics-api.binimum.org`), Unison (`unison.boidu.dev`), Apple Music catalog (`amp-api.music.apple.com`), Shazam (`amp.shazam.com/discovery/v5/...`), Google Gemini (`generativelanguage.googleapis.com/v1beta/models/`, `aistudio.google.com/apikey`), GitHub releases API (`api.github.com/repos/skopevoj/spoti.pw/releases?per_page=100`). Credit links: AutoEq, libbs2b, WDL, webgl-noise, kawarp, Spleeter, SCNet, fluentui-emoji, SFSymbols, monocypher.

**Kit icon mismatch (Phase 2):** 0/42 icon hashes match; 11/11 non-icon integrity hashes match. All 41 icon sizes match declared sizes; blobs are high-entropy payloads with 16-byte IVs and `format: 2`; `kit.json` has protection profile 1. Extraction and compression are ruled out; protected payload/manifest representation is indicated but unproven; payloads were not decoded. See `chroma-component-architecture.md` §4.

## 10. Phase 4 IPA forensics dependency additions (21 December 2026)

Static extraction of the five Desktop IPAs (S25) confirms the C13 dependency picture and adds host-wiring detail; nothing was executed. Full records are in `docs/research/chroma/chroma-ipa-forensics.md` and `outputs/ipa-forensics/component-index.json`.

- **Host wiring (all Chroma-named Desktop variants and C13):** the modified host `Spotify` executable contains `LC_LOAD_WEAK_DYLIB @rpath/spotifyglass.dylib` and `LC_LOAD_WEAK_DYLIB @rpath/SpotifyGlassAppGroups.dylib`; rpaths are `/usr/lib/swift` and `@executable_path/Frameworks`. Modified `WidgetExtension.appex/WidgetExtension` weak-loads `@rpath/SpotifyGlassAppGroups.dylib`. **No standalone MobileSubstrate filter plist** exists in the payload.
- **AutoMix helpers (CH-MP-08):** `SpotifyGlassAutoMix.dylib` (116,576 B) weak-links private `_SonicKit_MusicKit.framework`; `SpotifyGlassAutoMix26.dylib` (84,560 B) weak-links `_SonicKit_MusicKit_Packages.framework`; both have minOS 26.0 and export `_SGAutoMixPlan`/`_SGAutoMixPlannerMissing`. Neither is an `LC_LOAD_DYLIB` of host/main dylib; the main dylib contains loader/error strings beside helper filename strings, so runtime dlopen is inferred, not proven. Helpers are byte-identical across C12, C13, the 1.2.0 kit and all four Chroma-named Desktop IPAs.
- **App Groups helper:** `SpotifyGlassAppGroups.dylib` (68,976 B, `b6ae7437…3ea2`) has only system dependencies, no ObjC class metadata, and is byte-identical across C12/C13/kit/Chroma-named Desktop variants. It is weak-loaded by both host and WidgetExtension; it is not signed.
- **Chroma extensions:** Links (`com.spotify.client.links`, 16.0, `SGLinksHandler`, MV3 manifest "Open in Chroma" v1.0, hosts `open.spotify.com`/`spotify.app.link`/`spotify-alternate.app.link`, 5 icons) and Live Activity (`com.spotify.client.liveactivity`, 17.0, 492,048 B, 16 exports incl. `SGShortcutsBridge`, control strings for like/sing/sleepTimer) are byte-identical across Desktop Chroma variants and C13. Both are ad-hoc signed with placeholder `HOST_BUNDLE_ID.*` identifiers and no entitlements. Stock `LocalFilesShareExtension.appex` is present in the 9.2.8 base and is not Chroma-authored.
- **Not present in Chroma 1.3.0:** `CydiaSubstrate.framework`/ElleKit, `SpotifyAudioProbe.dylib`, `TaurusOpenSpotify.appex`. These occur only in `9tmvx3.ipa` (legacy Taurus 0.60.6 on Spotify 9.1.90) and are outside the 85-feature Chroma parity set.
- **References:** no Desktop Chroma-named main dylib matches C12 (15,251,296 B, `73dfc87e…`) or the Spotium test IPA (8,554,192 B, `9bebbd46…`); standard/no-duo/only-duo match C13 (19,059,088 B, `597068a7…e6d63198`). PwEevee differs only in the main dylib's two embedded WebP banners and signature (CH-IPC-009). All inspections remain static; server/API contracts in §4 are unchanged.

## Phase 5 addendum — unified component/dependency inventory (21 December 2026)

See `outputs/phase5-component-inventory.md` for the unified inventory (Pixie 1.5 engine, Spotium
host bridges, existing Spotium components relied on, reference IPAs and third-party licences) and
`outputs/phase5-unified-feature-matrix.md` for the cross-project capability comparison. Pixie's
engine is vendored once at `vendor/vitrine-pixie/`; `tweak/Makefile` adds `sqlite3` for the offline
lyrics store. No Chroma binary, icon, extension, model or shader was imported.
