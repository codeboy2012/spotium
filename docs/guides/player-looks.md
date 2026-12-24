# Player looks

Spotium has two mutually exclusive looks for Spotify's screens. Both are **Experimental**:
settings pages and parts of the redesign are simulator-checked, but neither look has been
verified inside Spotify 9.2.4 on a physical device.

1. **Native look** — Spotium's hooks modify Spotify's existing screens. Available on iOS 16+.
2. **Redesigned look** — a clean-sheet redesign of the shell, Home, Library, Search, tab bar,
   player and lyrics. Requires **iOS 18 or newer**. On iOS 26+ glass surfaces use Apple's Liquid
   Glass where available; on iOS 18 they use dark system-material and solid fallbacks.

They never run together. Redesigned UI is the stored default on iOS 18+ (`spotifyglass.redesign`
is read as on unless changed); below iOS 18 the Native look runs regardless and the Appearance
switch shows “Needs iOS 18”. The stored choice is preserved if you later update to iOS 18.

## Switching looks

**Mod Settings → Appearance → Redesigned UI** (iOS 18+). Switching asks to restart Spotify
because the look is chosen once per launch. Below iOS 18 the switch is disabled with a
needs-iOS-18 note. The welcome tour explains the two looks and disables the redesign card below
iOS 18.

## What each look changes

| Area | Native look | Redesigned look (iOS 18+) |
|---|---|---|
| Shell / tab bar / navigation bar | Spotify's own layout with Spotium's hide/declutter switches and AMOLED option | Own tab bar, navigation bars, floating pill header and shelf (Liquid Glass on iOS 26+, dark material bar on iOS 18) |
| Home | Home gradient (colour, strength, height), hide cards/buttons, regular Spotify cards | Clean-sheet Home with its own cards, fields and gradients |
| Library / Search | Hide/declutter switches | Redesigned Library and Search surfaces; tinted glass cards on iOS 26+, colour-only cards on iOS 18 |
| Player | Native full-screen player with hide switches (artwork background, glass header buttons, Canvas, cards, lyrics preview/buttons) | Rebuilt player: glass header, artwork with double-tap gesture zones, cards, controls, footer, morph transitions, landscape layout |
| Lyrics | Native full-screen lyrics page and glass lyrics card | Apple Music-style karaoke view in the player: word-by-word lighting, duet side-by-side voices, pronunciation, translation, instrumental dots, text-size ordering, landscape layout |
| Now Playing bar | Spotify's bar | Redesigned bar with glass/morph behaviour |
| Settings | Mod Settings rows for the stored look's options | Same root page; shared pages show stored-look options |

Shared features work the same in both looks: audio effects, speed and pitch, Pixie downloads,
haptics, keyboard shortcuts, sleep timer, local files, Web Player, Live Activity, lyrics
sources/translation, lock-screen lyrics/artwork, privacy/ads, AI labels, listening stats, fonts,
flags and the local Workshop. Where the two looks touch the same screen, the code keeps separate
implementations (`Native/` and `Redesigned/`) and separate keys.

## Design and compatibility notes

- **iOS 18 floor:** `SGRedesignAvailable()` enforces it with `@available(iOS 18.0, *)`. The
  redesign is not iOS 26-only and does not depend on Liquid Glass to operate.
- **Liquid Glass is optional and detected at runtime:** `Core/SGCapabilities.h` checks for
  `UIGlassEffect` with `+effectWithStyle:`, tinted glass with `-setTintColor:`, and the soft
  scroll edge with `UIScrollView.topEdgeEffect` plus `UIScrollEdgeEffectStyle.softStyle`. On
  iOS 26+ these enable Liquid Glass; on iOS 18 the helpers choose fallbacks automatically.
- **iOS 18 fallbacks:** glass panes use dark system material blurs, the tab bar gets a dark
  translucent `UITabBarAppearance`, search cards keep a colour plate without glass, capsule
  buttons use filled capsule configurations, and scroll-edge softening is a no-op. Under Reduce
  Transparency, Spotium's own shaped glass switches to a solid fill; shared system-material panes
  rely on UIKit's Reduce Transparency handling. No private APIs imitate Liquid Glass.
- **Settings:** the redesign Appearance page exposes no Liquid Glass-specific rows. The obsolete
  `spotifyglass.redesign.untested` acknowledgement from PwEevee v1.0.2 is removed when settings
  are read, while `spotifyglass.redesign` and unrelated preferences are preserved.
- **Missing Spotify contracts:** if Spotify's own UI classes change, redesign hooks can fail
  silently (classes are checked in constructors and missing ones are logged). Double-tap artwork
  gesture zones are inert on Spotify 9.2.4 because a required host class is absent.
- **Not verified on a device:** physical device sizes, Dynamic Island, iPad, landscape,
  Reduce Transparency, real Spotify 9.2.4 integration, and iOS 27 runtime behaviour remain
  unverified. Simulator coverage exists for parts of the compatibility layer and for harnessed
  settings, Workshop, shader and player views.

Chroma features such as Hub, online Workshop, themes/Looks, lock-screen styles and cover-flow
styles are **Not currently available**. See the [feature overview](../features/README.md) and
[feature matrix](../detailed/verification/feature-matrix.md).

## Related documents

- [Architecture overview](../detailed/architecture/overview.md)
- [Settings reference](settings-reference.md)
- [Compatibility](../compatibility.md) and [Troubleshooting](../troubleshooting.md)
