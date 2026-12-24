# Player looks

Spotium has two mutually exclusive looks for Spotify's screens:

1. **Native look** — Spotium's hooks modify Spotify's existing screens. Available on iOS 16+.
2. **Redesigned look** — a clean-sheet redesign of the shell, Home, Library, Search, shelf, tab
   bar, player and lyrics. Available on **iOS 18 or newer**. On iOS 26 and newer, glass surfaces use
   Apple's Liquid Glass; on iOS 18 they use dark system-material and solid fallbacks.

They never run together. Redesigned UI is the stored default on iOS 18+ (`spotifyglass.redesign`
is read as on unless changed); below iOS 18 the native look runs regardless and the Appearance
switch shows “Needs iOS 18”. The stored choice is preserved if you later update to iOS 18.

## Switching looks

Mod Settings → Appearance → **Redesigned UI** (iOS 18+). Switching asks to restart Spotify because
the look is chosen once per launch. Below iOS 18 the switch is disabled with a needs-iOS-18 note.
The welcome tour explains the two looks and disables the redesign card below iOS 18.

## What each look changes

| Area | Native look | Redesigned look (iOS 18+) |
|---|---|---|
| Shell / tab bar / navigation bar | Spotify's own layout with Spotium's hide/declutter switches and AMOLED option | Own tab bar, navigation bars, floating pill header and shelf (Liquid Glass on iOS 26+, dark material bar on iOS 18) |
| Home | Home gradient (colour, strength, height), hide cards/buttons, regular Spotify cards | Clean-sheet home with its own cards, fields and gradients |
| Library / Search | Hide/declutter switches | Redesigned library and search surfaces; tinted glass cards on iOS 26+, colour-only cards on iOS 18 |
| Player | Native full-screen player with its own hide switches (artwork background, glass header buttons, Canvas, cards, lyrics preview/buttons) | Rebuilt player: glass header, artwork with double-tap gesture zones, cards, controls, footer, morph transitions, landscape layout |
| Lyrics | Native full-screen lyrics page and glass lyrics card | Apple Music style karaoke view in the player: word-by-word lighting, duet side-by-side voices, pronunciation, translation, instrumental dots, size ordering, landscape layout |
| Now Playing bar | Spotify's bar | Redesigned bar with glass/morph behaviour |
| Settings | Mod Settings rows for the stored look's options | Same root page; shared pages show stored-look options |

Shared features work the same in both looks: audio effects, speed and pitch, Pixie downloads,
haptics, gestures, AirPods gestures, sleep timer, local files, Web Player, Live Activity, lyrics
sources/translation, lock-screen lyrics/artwork, privacy/ads, AI labels, listening stats, fonts,
flags and scripts. Where the two looks touch the same screen, the code keeps separate
implementations (`Native/` and `Redesigned/`) and separate keys.

## Shared vs look-specific behaviour

- **Shared (`tweak/Sources/Shared/`):** no look gate; active in either look.
- **Native (`tweak/Sources/Native/`):** `%ctor` files return unless `SGNativeUI()`.
- **Redesigned (`tweak/Sources/Redesigned/`):** `%ctor` files return unless `SGRedesignedUI()`.
  Its flag registration runs before the look gate so settings rows can show which redesign flags
  are forced.
- The root Mod Settings page shows **Home & Library** only when the stored look is native at
  launch; switching looks restarts Spotify and updates which page is shown.

## Design and compatibility notes

- **iOS 18 and newer:** `SGRedesignAvailable()` enforces the iOS 18 floor with
  `@available(iOS 18.0, *)`. The redesign is not an iOS 26-only feature and does not depend on
  Liquid Glass to lay out or to run.
- **Liquid Glass is optional and detected at runtime:** `Core/SGCapabilities.h` checks for
  `UIGlassEffect` with `+effectWithStyle:`, tinted glass with `-setTintColor:`, and soft scroll
  edge with `UIScrollView.topEdgeEffect` plus `UIScrollEdgeEffectStyle.softStyle`. On iOS 26+
  these enable Liquid Glass; on iOS 18 the same helpers choose fallbacks automatically.
- **iOS 18 fallbacks:** glass panes use dark system material blurs
  (`UIBlurEffectStyleSystemChromeMaterialDark` / `UIBlurEffectStyleSystemThinMaterialDark`), the
  tab bar gets a dark translucent `UITabBarAppearance`, search cards keep their colour plate
  without glass, capsule buttons use filled capsule configurations, scroll-edge softening is a
  no-op, and the Liquid Glass-only navigation bar preference hook is not installed. Layout,
  spacing, corner radii, motion and interaction behaviour are preserved. Under Reduce
  Transparency, the redesign's own shaped glass (`SGRGlassInside`/`SGRGlassCapsuleInside`)
  switches to `SGRSolidGlassFill`, search cards drop glass, and the iOS 18 tab bar fallback
  becomes an opaque dark fill with no blur. Shared `SGGlassFor`/`SGGlassAt` panes stay
  system-material `UIVisualEffectView`s (UIKit applies Reduce Transparency to system materials),
  and iOS 26 glass button configurations turn solid through UIKit. The player-close bar stand-in
  also gets a live fallback material when UIKit's copied bar pane has no effect. No private APIs
  are used to imitate Liquid Glass.
- **Settings:** the redesign Appearance page has no Liquid Glass-specific rows to hide or disable;
  accent colour and other appearance settings work normally on both iOS 18 and iOS 26+. The
  obsolete `spotifyglass.redesign.untested` acknowledgement written by PwEevee v1.0.2 is removed
  when settings are read, while `spotifyglass.redesign` and unrelated preferences are preserved.
- The welcome info-plist warning (`UIDesignRequiresCompatibility`) appears only when Liquid Glass
  is available and the redesign is stored, because it only affects iOS 26+ glass controls.
- Redesign flags are forced through `SGRedesignForceFlags`; the Spotify layout flags also apply on
  iOS 18, while only `prefersLiquidGlassNavigationBar` is gated on Liquid Glass. If Spotify's own
  UI classes change in a Spotify update, the redesign's hooks may fail silently (classes are
  checked in `%ctor`; missing classes are logged).
- The redesigned lyrics/karaoke view is a Spotium implementation, not Chroma's code. Several
  Chroma looks features (Hub, Workshop, themes/looks, lock-screen styles, cover-flow styles) are
  **not implemented**; see [feature matrix](../research/feature-matrix.md).
- **No look has been verified on a physical device in Phases 5–8.** Host/static checks and
  simulator runs cover iOS 18.6, 26.3.1 and the iOS 17.5 below-floor legacy path; device sizes,
  Dynamic Island, iPad, landscape and real Spotify 9.2.4 integration remain device-test work.
  No iOS 27 runtime was available here: iOS 27 support relies on the version classifier and the
  same runtime class/selector checks as iOS 26, and physical iOS 27 runtime behaviour is
  unverified.

## Related documents

- [Architecture overview](../architecture/overview.md)
- [User settings reference](settings-reference.md)
- [Known issues](known-issues.md)
