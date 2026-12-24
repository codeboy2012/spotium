# iOS 18 compatibility harness

Checks the Redesigned UI's iOS 18 compatibility layer and Liquid Glass fallbacks. It runs the real
sources under `tweak/Sources/Core` and `tweak/Sources/Redesigned/Kit` where practical; it does not
run Spotify 9.2.4 and does not replace device testing.

## Host and static checks

```sh
sh harness/compat/test.sh
```

- `test_compat.py` — static source wiring: `SGCapabilities.h` runtime class/selector checks, the
  iOS 18 gate in `SGUIMode.m`, `Needs iOS 18` row/tour text, legacy key cleanup, tab bar fallback
  and `makeRoom` gate, scroll-edge helper wiring, no scattered `@available(iOS 26.0, *)` branches in
  redesign screens, and shared glass helpers for navigation, mini-player, search cards, player
  headers, action rows and karaoke/tour buttons.
- `capabilities_host.m` — Foundation-only tests for fake `UIGlassEffect` / scroll-edge classes,
  `SGGlassMaterialFor`, the version floor classifier and `NSUserDefaults` migration (stored switch,
  obsolete `spotifyglass.redesign.untested` key, unrelated settings and Reset all settings).

## Simulator runtime checks

Build once for the host architecture (`x86_64` on Intel, `arm64` on Apple Silicon):

```sh
sh harness/compat/build_sim.sh
```

Run on a booted simulator for each OS you want to cover (e.g. iOS 17.5, iOS 18.6 and iOS 26.3
runtimes):

```sh
sh harness/compat/run_sim.sh <udid>
sh harness/compat/tabbar_sim.sh <udid>
```

`run_sim.sh` rebuilds `compat-sim` and runs it in two fresh processes: stored redesign on, and
stored switch off (native mode). It prints one `ok`/`FAIL`/`skip` line per assertion and exits
non-zero on failure. It checks:

- `SGRedesignAvailable()`, `SGRedesignedUIStored()`, `SGRedesignedUI()` and `SGNativeUI()` on
  iOS 17.5 (unavailable, stored switch preserved), 18.6 (available, no Liquid Glass) and 26.3.1
  (available, Liquid Glass).
- `SGLiquidGlassAvailable()`, `SGTintedLiquidGlassAvailable()` and
  `SGLiquidGlassScrollEdgeAvailable()` against the real simulator frameworks.
- `SGRGlassCurrentLook()`, `SGGlassEffect()`, `SGGlassTintedEffect()`,
  `SGRTabBarFallbackAppearance()` and its explicit Reduce Transparency branch
  (`SGRTabBarFallbackAppearanceForReduceTransparency`), `SGRGlassButtonConfiguration()`,
  `SGGlassFor`/`SGGlassAt`/`SGHideGlassFrom`, `SGRGlassInside`/`SGRGlassCapsuleInside` layout and
  prominent film, and `SGSoftenScrollEdge` (soft style on iOS 26, no-op below).
- Native mode also checks the shared fallback pane factory and tab bar fallback used by the
  native look.
- Fresh `SGUIMode` migration and unrelated preference preservation.

`tabbar_sim.sh` rebuilds and runs the existing `harness/tabbar` harness in its `verify` mode with
the real `Redesigned/Navbar/TabBar.x`, `Redesigned/NowPlayingBar/NowPlayingBar.x` and
`Redesigned/NowPlayingBar/BarTransition.x` over mocked Spotify classes. On iOS 18 it checks the
dark system-material tab bar appearance, no Liquid Glass platter, no extra glass room, and the
mini-player card/list geometry; on iOS 26 it checks the Liquid Glass platter and mini-player gap.
Both modes exercise the player-close stand-in path with a nil-effect source pane and check that
the copied pane gets a live fallback material. `harness/tabbar/build.sh` builds for the host
architecture so the app can run on Intel and Apple Silicon simulators.

## Limits

Passing checks are host/static or simulator evidence. They do not prove behaviour on a physical
iPhone, inside Spotify 9.2.4, with real Spotify view hierarchies, with Reduce Transparency toggled
on a device, or on iPad/landscape. Actual redesign sheet/menu consumers (for example
`MeaningSheet`/`PlaylistMenu`) are static-only; the shared pane factory and button configurations
they use are exercised at runtime. No iOS 27 runtime was available: iOS 27 relies on the host
version classifier and the same capability checks as iOS 26. See `docs/detailed/development/testing.md`
and `docs/detailed/verification/verification-status.md`.
