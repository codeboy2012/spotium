# Vitrine source-porting status (Phase 6)

Date: 21 December 2026
Baseline audit: `docs/detailed/research-and-evidence/vitrine/vitrine-source-audit.md` (read-only clone of
`codeboy2012/vitrine` at `25deb9a6c40ed23696f982c8744a3b7daf0757a8`, version `1.0.0-beta.24`).
Baseline inventory: `outputs/phase5-component-inventory.md`.
This pass did not repeat the full Vitrine audit and did not copy whole directories.

## 1. Licence and attribution position

Vitrine is GPL-3.0 (`LICENSE` SHA-256 `3972dc97…`, identical to `vendor/vitrine-pixie/LICENSE`).
Every ported file keeps a GPL-3.0 attribution header naming Vitrine and the upstream revision.
The Spotium tracked root `LICENSE` is still PolyForm Strict 1.0.0, so **distribution of these
ports together with the current repository is blocked** (see `outputs/phase6-licensing-decision.md`).
Source-only porting and host testing continue in line with the Phase 6 instruction that
independent source work may proceed while redistribution is blocked. No root licence, notice or
attribution was changed.

## 2. Modules actually ported

| Module | Upstream source @ revision | Licence | Spotium destination | Adaptation | Tests / status |
|---|---|---|---|---|---|
| **Pixie 1.5 engine + host integration** | `vendor/vitrine-pixie/NativeDownloads` (Pixie Manager v1.4 snapshot evolved to 1.5; Vitrine beta.16 base) @ `25deb9a…` | GPL-3.0 | `vendor/vitrine-pixie/`; host in `tweak/Sources/Shared/Pixie/`, `Shared/AdBlock/AdNetwork.x`, `Shared/Lyrics*` (Phase 5; hardened in Phase 6) | Host bridges, shared player row, capability-decoupled network rewrite, offline lyrics bridge/store, pipeline/report/verifier | 17 Pixie host/source tests + temporary 9.1.90/9.2.4/9.2.8 builds; runtime unverified. See `docs/detailed/research-and-evidence/pixie/pixie-integration-review.md`. |
| **App-wide Fonts** (VIT-PORT-07; CH-AC-05) | `tweak/Sources/Shared/Fonts/{Fonts.h,Fonts.x,FontImport.m}` @ `25deb9a…` | GPL-3.0 | `tweak/Sources/Shared/Fonts/{Fonts.h,Fonts.x,FontImport.m,FontsCore.h,FontsCore.m}` | App-wide UIFont/CoreText hooks and design groups; font import page using Files and `Application Support/Spotium/Font`; `SGFontSingleFamily` extracted as pure-Foundation helper; local checkmark accessory instead of missing `SGCheckCell`; `SGSectionHeaderHeight` constant; `[self styleCount]`; attribution comments. Wired once through `SGAppFontRows()` into both branches of `SGAppearanceSection` in `App/Pages.m`; `CoreText` added to `tweak/Makefile`. | `harness/vitrine/test.sh` (5 tests): attribution/branding, host test of single-family parsing, no duplicate font settings; tweak compiles and packages. UI/device rendering **unverified**. |
| **Spotify 9.2 architecture helper** (VIT-PORT compatibility infrastructure; CH-EI-11 partial) | `tweak/Sources/Core/SGSpotifyBuild.h` @ `25deb9a…` | GPL-3.0 | `tweak/Sources/Core/SGSpotifyBuild.h` | Portable `SGSpotifyUses92Architecture()` with cached version lookup; missing version returns false. Applied to Pixie's 9.2-only `pixieAttributesURL`/`pixieRemoteURL` rewrites so 9.1.x does not run 9.2 shapes. | `harness/vitrine/test.sh`: compiles production header; 9.1.90=false, 9.2.0/4/8/10/9.10.0/10.0=true, missing/empty=false; source check that `AdNetwork.x` calls the guard. |

No Vitrine fonts, icons, artwork or Addon packages were copied. No Vitrine-exclusive settings
panes were introduced; the Fonts row uses Spotium's existing Appearance card.

## 3. Reusable modules evaluated but not ported in Phase 6

Statuses use the Phase 5 candidate IDs. "Held" means not integrated in this pass; none is claimed
implemented.

| ID / priority | Module | Evaluation and reason held |
|---|---|---|
| VIT-PORT-02 (P0) | AppGroups keychain + Intents/NotificationService injection | Spotium has its own `extension/AppGroups/AppGroups.m` and Widget injection only. Taking Vitrine's keychain access-group swap and extension loop changes app-extension entitlements/signing and needs a rebuild of the extension pipeline plus fake-IPA/build validation; cannot be verified without device/extension runtime. Held for a dedicated extension milestone. |
| VIT-PORT-03 (P1) | Extra lyrics providers (SpicyLyrics, Genius, QQMusic, KuGou, PetitLyrics + helpers) | Additive providers depend on Vitrine's newer lyrics-chain helpers and cache/pick APIs; several have external API/scraping terms and credit requirements. Spotium's chain differs. Needs per-provider adaptation, attribution/ToS review and host tests; no provider was added in this pass. |
| VIT-PORT-04 (P1) | Connect local discovery relay + Bonjour plist merge | Spotium has `SGRebind`/`SGRebind.m`, so the import-rebind prerequisite exists, but the relay also needs plist `NSBonjourServices`/local-network usage strings, socket import availability checks on 9.1.90/9.2.4/9.2.8 and runtime discovery testing. Held pending network/device verification. |
| VIT-PORT-05 (P1) | SponsorBlock | Self-contained feature with GPL-3.0/EeveeSpotify-derived notice, but its player/seek integration and settings layout must be adapted to Spotium's player hooks and Mod Settings; no device/simulator verification available here. Held as next player-interaction candidate. |
| VIT-PORT-06 (P2) | Background Music Haptics | Needs `MusicHapticsSupported` plist change, Spotify metadata/catalog access and iOS 18 path; jailbreak addon relay is out of scope for stock sideload. Spotium already has a `Shared/Haptics` directory, so overlap must be resolved first. Held. |
| VIT-PORT-08 (P2) | 11 language tables + settings search | Large mechanical translation import across all settings strings requires Spotium-specific string/key audit; machine-translated tables would create duplicate/conflicting settings text. Not started. |
| VIT-PORT-09 (P2) | Environment warnings / What's New | Still open: Spotium-specific supported/likely Spotify version list, missing app-change warnings and conflicting-injection (EeveeSpotify) detection. Only the `SGSpotifyBuild.h` helper was ported; warnings remain unimplemented (CH-EI-11 partial). Good small follow-up. |
| VIT-PORT-10 (P2) | Live Activity/extension enhancements | Spotium already has `extension/LiveActivity`; additive Watch/CarPlay/controls/intents pieces require App Intents metadata and extension changes, and must be verified on device. Held. |
| VIT-PORT-11 (P2) | Redesigned Kit/UI upgrades (`LyricsLook`, player backgrounds, context menu, selected pages) | Priority-1 UI work, but high overlap with Spotium's existing Redesigned implementation and private Swift class hooks; needs simulator/visual review and one-feature-at-a-time porting. Fonts was the selected UI win this pass; the rest are held. |
| VIT-PORT-12 (P3) | Sing + Spatial voice | Downloads large CoreML models at runtime; model licence is asserted MIT but not verified; needs iOS 18, audio-stage seam and device tests. Held. |
| VIT-PORT-13 (P3) | Lossless | Experimental/incomplete local-file swap only, provider layer unimplemented, competes with Sing's audio-stage slot. Do not port as a completed feature. |
| VIT-PORT-14 (P3) | DJ queue / Next DJ Set | Tightly coupled to Spotify DJ private state and queue; requires device access and 9.2.x verification. Held. |
| VIT-PORT-15 (P3) | Animated artwork, lock-screen lyric clips, star, addon | Overlaps Spotium `LockScreenArtwork`/`LockScreenLyrics`, needs iOS 26 artwork hooks and network; Addon is jailbreak-only. Held. |
| VIT-PORT-16 (P3) | AutoMix / AlbumQueue / ListeningStats | External/product-state dependencies and Spoof-Premium-adjacent gating; policy/value evaluation needed first. Held. |
| Excluded | Spoof Premium, logout/session blocking, radio restriction bypass, Vitrine icons, Vitrine Addon, optional default-off Pixie semantics | Conflict with Spotium policy (no entitlement/auth bypass), branding (Spotium only), stock-sideload scope, or the v4 requirement that Pixie is required and default-on. Not ported. |

## 4. Conflict checks and tests

- **No duplicate hooks/settings in the ports:** Fonts registers one row set through one helper in
  each look's Appearance branch; no second font controller is added; `SGSpotifyBuild.h` is a
  header-only inline helper with no `%ctor`.
- **Layer rules:** Fonts lives in `Shared/Fonts`, helper in `Core`; UIFont/CoreText hooks are
  shared and work under both looks. `sh scripts/check-layers.sh` passes.
- **Feature disposition:** CH-AC-05 (App-wide font) moves to
  `implemented_unverified_in_spotium`; CH-EI-11 (compatibility guards/environment checks) moves from
  missing to `implemented_incomplete_in_spotium` (partial) in `outputs/phase6-chroma-disposition.json`
  and `outputs/phase6-unified-feature-matrix.md`.
- **Verification:** `sh harness/vitrine/test.sh` passes 5 tests; full tweak package compiles with
  the new files; no device/UI visual review. See `outputs/test-results.md` §11.

## 5. Files created or modified for Vitrine ports

Created:
- `tweak/Sources/Shared/Fonts/Fonts.h`
- `tweak/Sources/Shared/Fonts/Fonts.x`
- `tweak/Sources/Shared/Fonts/FontImport.m`
- `tweak/Sources/Shared/Fonts/FontsCore.h`
- `tweak/Sources/Shared/Fonts/FontsCore.m`
- `tweak/Sources/Core/SGSpotifyBuild.h`
- `harness/vitrine/test.sh`
- `harness/vitrine/test_vitrine_ports.py`
- `docs/detailed/research-and-evidence/vitrine/vitrine-porting-status.md`

Modified:
- `tweak/Sources/App/Pages.m` (font row in both looks' Appearance card)
- `tweak/Sources/Shared/AdBlock/AdNetwork.x` (9.2 architecture guard)
- `tweak/Makefile` (`CoreText` framework)

## 5. Phase 7 additions (21 December 2026)

Phase 7 ported/adapted two more Vitrine modules and implemented the environment-warning concept that Phase 6
had left open. Attribution headers in every Vitrine-derived file keep GPL-3.0, "Vitrine" and the audited commit
`25deb9a6c40ed23696f982c8744a3b7daf0757a8`. The root licence and distribution position are unchanged (still
blocked pending the Phase 6 licensing decision). No Vitrine branding, artwork, icons, language tables or
settings search were imported.

| Module | Upstream source @ revision | Licence | Spotium destination | Adaptation | Tests / status |
|---|---|---|---|---|---|
| **Listening stats** (VIT-PORT-16 part; CH-DA-04) | `tweak/Sources/Shared/ListeningStats/{ListeningStats.h,ListeningStats.x,SGPlayLog.h,SGPlayLog.m,ListeningStatsPage.m}` @ `25deb9a…` | GPL-3.0 | `tweak/Sources/Shared/ListeningStats/{ListeningStats.h,ListeningStats.m,SGPlayLog.h,SGPlayLog.m,ListeningStatsPage.m}` | Log path `Application Support/Spotium/Listening.tsv`; export `Streaming_History_Audio_Spotium.json`; short-play marker `spotium_counted` (legacy `vitrine_counted` read); plain strings instead of `SGL`; local alert/share helpers (`SGTopController`, `UIActivityViewController` with iPad popover anchor); constructor instead of Logos `%ctor`; Mod Settings row and On/Off summary; `harness/phase7` host test of production `SGPlayLog.m` and static wiring. | `harness/phase7/test.sh` (11 tests OK total); tweak package compiled. Real device/UI/exports **unverified**. Repeat-one and app-termination losses documented from upstream. |
| **Hardware keyboard shortcuts** (CH-EI-09) | `tweak/Sources/Shared/KeyCommands/KeyCommands.x` @ `25deb9a…` | GPL-3.0 | `tweak/Sources/Shared/Player/KeyCommands.{h,m,x}` | Hook pattern and text-input guard kept; root controller resolved with `objc_getClass("ContainerUI_RootUIInternalImpl.RootViewController")` + Logos `%init`; actions use Spotium's guarded `SGPlayerTogglePlayPause`/`SGPlayerSkipToNext`/`SGPlayerSkipToPrevious` and `SGPlayerInstance`; duplicate input/modifier commands skipped; shared (both looks). | Static wiring + class/`keyCommands` presence in 9.2.4/9.1.90/9.2.8 executables; tweak package compiled. Hardware-keyboard runtime **unverified**. |
| **Environment warnings** (VIT-PORT-09 concept; CH-EI-11) | Concept from Vitrine `App/Onboarding/Environment.m`; implemented Spotium-native | Spotium original (no Vitrine code copied) | `tweak/Sources/Core/SGSpotifySupport.h`, `App/Onboarding/EnvironmentWarning.{h,m}`, `App/ModSettings.x`, `plist/liquid-glass.plist` | Exact-match support list (9.2.4 supported, 9.1.90 likely, 9.2.8 unsupported), EeveeSpotify injection detection, missing `NSSupportsLiveActivities`/`MusicHapticsSupported` and `UIDesignRequiresCompatibility` warnings, tap alerts, launch log; plist gains `MusicHapticsSupported=true`. | Host version test + static wiring; tweak package compiled. Old test IPA lacks the plist key; device **unverified**; status stays `implemented_incomplete_in_spotium`. |

Held list updates: VIT-PORT-09 is now implemented as Spotium-native environment warnings (not a Vitrine copy);
VIT-PORT-16 remains held for AutoMix and AlbumQueue while Listening stats is ported (the Spoof-Premium-adjacent
concern is excluded; Listening stats is local-only). App language/settings search (VIT-PORT-08), SponsorBlock,
extra lyrics providers, Redesigned Kit, Sing/spatial voice, lossless, DJ queue and AppGroups/extension changes
remain held as above. Profile (Redesigned) remains held because Vitrine Kit is not present in Spotium.
