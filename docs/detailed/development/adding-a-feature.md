# Adding a feature

Use this checklist so a new feature fits the layer rules, settings framework and honesty rules. For
the full conventions read [AGENTS.md](../../../AGENTS.md), [agents/references/tweaks.md](../../../agents/references/tweaks.md) and the
[architecture overview](../architecture/overview.md).

## 1. Decide the layer

| Where the change appears | Layer | Gate |
|---|---|---|
| Spotify's own screens, player, menus (native appearance) | `tweak/Sources/Native/<Area>/` | `%ctor` starts `if (!SGNativeUI()) return;` |
| The Redesigned UI (iOS 18+, Liquid Glass on iOS 26+ with system-material fallbacks on iOS 18) | `tweak/Sources/Redesigned/<Area>/` | `%ctor` starts `if (!SGRedesignedUI()) return;`; flag forcers may register before the gate as in `Kit/SGRGlassDesign.x` |
| Behaviour with no look-specific drawing (audio, network, state, lock screen, app-wide fonts) | `tweak/Sources/Shared/<Feature>/` | No look gate; use feature switches |
| Mod Settings root/about/onboarding pages | `tweak/Sources/App/` | May import everything below |
| Pure helpers used by all layers | `tweak/Sources/Core/` or `Headers/` | Must not import higher layers |

If both looks need a change to the same Spotify screen, make two implementations (`SG…` and
`SGR…`) with their own keys. Do not try to share screen code across looks. Imports may only point
downward; `scripts/check-layers.sh` enforces this before every tweak build.

New glass or newer-OS effects must go through `Core/SGCapabilities.h` and the helpers in
`Core/SGGlass.h` or `Redesigned/Kit/SGRGlass.h` (`SGGlassFor`, `SGGlassAt`, `SGGlassEffect`,
`SGGlassTintedEffect`, `SGShapeGlass`, `SGSoftenScrollEdge`, `SGRGlassInside`,
`SGRGlassCapsuleInside`, `SGRGlassButtonConfiguration`). Do not gate the redesign itself on Liquid
Glass or add scattered `@available(iOS 26.0, *)` checks in screens; keep iOS 26 API calls behind
`SGLiquidGlassAvailable()` / `SGLiquidGlassScrollEdgeAvailable()` plus a compile-time
`@available(iOS 26.0, *)` guard.

## 2. Verify the Spotify surface first

Before writing a hook, confirm the 9.2.4 class, selector and argument/return types from the binary
or recorded view tree (headers, `class-dump`/`nm`-style inspection, `Diagnostics/` view-tree
dumper). Never guess a selector from a filename or a renamed class. If the class comes from Swift,
resolve its runtime name carefully (dots cannot be Logos identifiers; see `KeyCommands.x` for
`%init(Class = objc_getClass(...))`).

Check whether the surface already exists in `tweak/Sources/Headers/` or is hooked elsewhere. Reuse
the existing hook/helper rather than adding a second hook on the same method.

## 3. Create the feature directory

Example `Shared/Radio/`:

```text
Radio.h            keys + public functions (SGKeyRadioEnabled @"spotifyglass.radio", ...)
RadioSession.m     Foundation-only model (testable in a host harness)
Radio.x            Logos hooks + %ctor
RadioSettings.m    SGModPage sections/rows
```

Keep `%ctor` minimal:

```objc
%ctor {
    if (!SGFlag(SGKeyRadioEnabled, NO)) return;   // only for launch-read features
    SGRequireClasses(@[@"SPTRadioController"]);
    %init;
}
```

If the feature applies immediately, register hooks unconditionally and check
`SGEnabled(SGKeyRadioEnabled)`/`SGFlag(...)` inside the hook. Read keys with `SGFlag`,
`SGEnabled`, `SGHidden`, `SGInt` from `Core/SGPrefs.h`. Keys must start with `spotifyglass.` and be
declared once in the owning feature's header. Pure helpers shared by both looks go in `Shared/` or
`Core/`.

### Hooking patterns available

- **Logos `%hook`/`%orig`** for Objective-C methods.
- **Guarded runtime calls** (`respondsToSelector:` + `objc_msgSend` with checked types) for private
  selectors, as in `Shared/Player/PlayerControl.m`.
- **`SGRebindImport`** for core C functions imported by Spotify's executable (careful: you replace
  Spotify's import slot; chain to the previous replacement and document why no ObjC hook is
  possible).
- **Image-scoped Pixie symbols** via `SGPixieProbeSymbol` in `Shared/Pixie/PixieDownloads.m`; never
  use `RTLD_DEFAULT` for Pixie.
- **State observation** via `SGAddPlayerStateObserver` for track/play state changes.

Fail soft: log missing classes/selectors via `SGRequireClasses`/`SGLog` and return a safe value
instead of crashing. Do not assume a selector exists because it was listed in a binary string.

## 4. Add settings rows

Use the existing row helpers from `Settings/SGModPage.h` (`SGSection`, `SGSwitchRow`,
`SGHideRow`, `SGOptionRow`, `SGFlagRow`, `SGKillRow`, `SGUnstableRow`, `SGButtonRow`, choice rows).
Attach the feature's settings section in `App/Pages.m` or the root page in `App/ModSettings.x`.
Page rows read keys through `Core/SGPrefs.h`; a row that needs a restart includes `SGRestartNote`.
Each row should have a one-line subtitle explaining what it changes; mention the risk one line above
for unstable features.

Avoid new preference namespaces and avoid putting new keys in the root page when a feature page
fits. Remember `SGKeyStock` semantics: defaults come from the fallback passed to `SGFlag`, so pick
the default explicitly.

## 5. Add tests

- Extract the rule/model into a plain Objective-C or Swift file free of Logos and UIKit where
  possible.
- Add host tests to a harness under `harness/` (or extend `harness/phase7/test.sh` if it belongs to
  that suite). Compile the production file, not a copy. Print one `PASS`/`FAIL` line per test.
- Add static checks for wiring that cannot run on the host (a hook file contains the `%ctor`
  gate; the settings row is registered; the route observer order; a key has one owner).
- Run:
  ```sh
  sh scripts/check-layers.sh
  sh harness/phase7/test.sh
  sh harness/pixie/test.sh
  sh harness/vitrine/test.sh
  python3 scripts/branding-audit.py --quiet
  python3 scripts/validate-docs.py
  cd tweak && THEOS=$HOME/theos env -u MAKELEVEL gmake clean package
  ```
- A passing package build and static/host tests do **not** mean the feature works in Spotify on a
  device. Record device status honestly (unverified until a real device run is recorded).

## 6. Update documentation and matrix

- Add user documentation under `docs/` when the feature has settings, and update
  [settings-reference](../../guides/settings-reference.md).
- Update the architecture page for the subsystem (or create one only if it is a new subsystem) and
  [overview](../architecture/overview.md).
- If the feature corresponds to a Chroma ID or changes a status, change the authoritative
  `outputs/phase8-chroma-disposition.json` **only with evidence** and keep the Phase 7 baseline
  `outputs/phase7-chroma-disposition.json` status-consistent (the validators check this), then
  regenerate the matrix: `python3 scripts/generate-feature-matrix.py`. Never edit
  `docs/detailed/verification/feature-matrix.md` by hand; never mark a feature as verified on a device without
  a recorded device test.
- Do not claim full support, on-device operation or Chroma parity without evidence.
- Run `python3 scripts/validate-docs.py`; fix broken links, stale paths, invalid commands and
  banned claims.

## 7. What not to do

- Do not add a second download engine, bypass Pixie, or remove `--no-pixie`/`PIXIE=0`.
- Do not add a 9.2.8 code path or widen the supported version list without owner approval and
  evidence; 9.2.8 is unsupported/fail-closed.
- Do not merge `Native/` and `Redesigned/` or add cross-imports.
- Do not link `SpotifyAudioProbe.dylib` at build time or use `RTLD_DEFAULT`.
- Do not change the root `LICENSE` without explicit owner approval, remove third-party notices, or
  commit reference IPAs, signing secrets or generated outputs.
- Do not refactor unrelated code in the same change.

## Related documents

- [Repository structure](repository-structure.md)
- [Testing](testing.md)
- [Architecture overview](../architecture/overview.md)
- [Settings and preferences](../architecture/settings-and-preferences.md)
- [Documentation index](../README.md)
