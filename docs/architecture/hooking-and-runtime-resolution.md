# Hooking and runtime resolution

Spotium uses four mechanisms to attach to Spotify: Logos Objective-C method hooks, direct
Objective-C runtime lookup, C import-slot rebinding, and image-scoped `dlsym` for the optional
companion Pixie engine. All of them are fail-soft: a missing class, selector or symbol disables the
affected feature and logs it instead of crashing at load.

**Verification rule:** a class, selector or flag string found in an executable is static evidence
only. It proves the name exists in that binary, not that the method signature, behaviour or our
hook is correct on a device.

## 1. Logos hooks

Hook files use `%hook ClassName`, `%orig`, `%new`, `%end` and a `%ctor` ending in `%init;`:

```objc
%hook SomeSpotifyController
- (void)viewDidLayoutSubviews {
    %orig;
    // adjust views after Spotify lays them out
}
%end

%ctor {
    if (!SGNativeUI()) return;               // layer gate
    %init;
    SGRequireClasses(@[@"SomeSpotifyController"]);
}
```

- `spotifyglass_LOGOS_DEFAULT_GENERATOR := internal` in `tweak/Makefile` makes Logos use the
  Objective-C runtime instead of Substrate. Each `%init` registers hooks with the runtime.
- `SGRequireClasses` logs any listed class the running Spotify does not have. For classes that
  are known absent or optional on 9.2.4, hooks sit in a Logos `%group` block whose `%init(Group)`
  runs only when `NSClassFromString(@"ClassName")` finds the class (used in `Gestures.x`,
  `ArtistSkip.x` and `HeadGestures.x`). On a missing class the group is not initialised, so the
  hooking API is never called with a nil class and the affected action stays inert; other files
  continue normally. Hooks for present or system classes remain top-level and fail soft when a
  selector is missing.
- Dotted Swift/Objective-C class names (for example
  `ContainerUI_RootUIInternalImpl.RootViewController`) cannot be written directly as Logos
  identifiers. `Shared/Player/KeyCommands.x` resolves the class with
  `objc_getClass("ContainerUI_RootUIInternalImpl.RootViewController")` and calls
  `%init(ContainerUI_RootUIInternalImpl_RootViewController = root)`; missing class logs and returns.
- Private headers in `tweak/Sources/Headers/` declare only the selectors/types a file calls by
  type. They are reverse-engineered declarations, not SDK headers; keep them minimal.

### Constructors and gates

- Every hook `%ctor` in `Native/` starts `if (!SGNativeUI()) return;`; every one in `Redesigned/`
  starts `if (!SGRedesignedUI()) return;`. `Redesigned/*Field.x` and `Kit/SGRGlassDesign.x` register
  flags before that gate; see [Initialization](initialization.md). `Kit/SGRGlassDesign.x` installs
  its Liquid Glass navigation-bar hook only when `SGLiquidGlassAvailable()`, and the scroll-edge
  hooks run only when `SGLiquidGlassScrollEdgeAvailable()`.
- `Shared/` has no look gate. Feature switches are read when the hook runs or in the constructor
  (for example `LockScreenLyrics.x` returns unless `spotifyglass.lockScreenLyrics` is on).
- Some ctors log or migrate state before `%init` (for example `LiveActivity.x` and haptics migrate
  old `.redesign.` keys). Migrations are idempotent.

## 2. Direct Objective-C runtime lookup

Where a hook needs an extra selector not exposed by a Logos hook or header, the code looks it up at
call time and checks its type:

- `Shared/Player/PlayerControl.m` resolves selectors on the `SPTEsperantoPlayer` instance and calls
  them through `objc_msgSend` only when present; otherwise returns NO (command not sent).
- `Shared/Pixie/PixieArtistMenu.x` resolves `spt_pageURI`, verifies the method takes no arguments
  and returns an object, and validates the URI is an exact 22-character `spotify:artist:` id before
  showing the artist download row.
- `App/About/Update.m`, `App/About/Signing.m` and other About helpers inspect bundle/entitlement
  values at runtime; missing values produce conservative fallbacks.

Spotify classes are usually reached by hooking a known class rather than looking it up by name.
Where a class name can change between versions, the code checks or resolves it and logs a skip.

## 3. C import-slot rebinding (`Core/SGRebind.h`)

Some Spotify behaviour has no Objective-C method between Spotify and a system C function. For those,
`SGRebindImport(symbol, replacement, &original)` performs a fishhook-style rebind: it finds the
main executable's import slots for the symbol (`__got`, or `__la_symbol_ptr` in older builds) and
points them at the replacement, writing through the page permissions. Only calls made by Spotify's
own code go through the new function; system frameworks keep calling the original. `original`
receives the first slot's previous value, and each replacement chains to what it found.

Used for:

| Symbol | Where | Purpose |
|---|---|---|
| `AudioOutputUnitStart` | `Shared/AudioEffects/AudioEffects.x`, `Shared/Haptics/MusicHaptics.x`, `Shared/Player/SpeedPitch.x` | Install render notifies/listeners on Spotify's RemoteIO output unit and read its hardware format. Each replacement removes/re-adds its own notify and chains to the previous replacement. |
| `AudioUnitSetProperty` | `Shared/Player/SpeedPitch.x` | Intercept Spotify's `MakeConnection` from its mixer to RemoteIO and insert the time/pitch unit (or install a callback); also learns the maximum slice size. |

Rebinding runs in the constructors before `%init`. If the symbol is not found (or no slot is
repointed), the affected file logs and disables that mechanism: audio effects still exist in
settings but do not run; Music Haptics does not listen; Speed and pitch degrades to pitch-only in
place if `AudioOutputUnitStart` was found, or is unavailable if not.

## 4. Pixie image-scoped symbol resolution

Spotium does not link against Pixie's engine at build time. `Shared/Pixie/PixieDownloads.m`
resolves symbols with `SGPixieProbeSymbol`:

1. Iterate loaded images with `_dyld_image_count`/`_dyld_get_image_name`.
2. Match only an image whose basename is `SpotifyAudioProbe.dylib`.
3. `dlopen(path, RTLD_LAZY | RTLD_NOLOAD)`, `dlsym(handle, name)`.
4. Verify `dladdr(symbol).dli_fbase == _dyld_get_image_header(i)` so a symbol from another image
   with the same name is rejected.

Lookups are cached per symbol with `dispatch_once`; artist picker lookup is skipped when the
downloader symbol is absent. The wrapper never uses `RTLD_DEFAULT`. If Pixie is absent, every
`SGPixie*` entry point returns nil/false/no-op and UI rows stay out.

Exported engine symbols used by Spotium: `SAPCreateDownloadsSettings`,
`SAPDownloadTrackReporting`, `SAPShowBanner`, `SAPShowArtistDownloads`, `SAPReadTrackOfflineState`,
`SAPOfflineBackupPatched`, `SAPOfflineLyricsPatched`, `SAPRewriteOfflineAccountAttributes`,
`SAPFetchOfflineLyricsMetadata`. `scripts/verify-pixie.py` checks the built engine exports all
required symbols and that the IPA links it to the executable UUID.

## 5. Network hook resolution

`Shared/AdBlock/AdNetwork.x` hooks Spotify's data-loader/session classes and remote-config path
handlers (see [Networking](networking.md)). Capability checks (`SGPixieOfflineBackupPatched()`,
`SGPixieOfflineLyricsPatched()`, `SGAdBlockForcedFlag`) decide at hook-install/request time whether
Pixie-specific rewriting applies. The 9.2-only URL shapes are gated by
`SGSpotifyUses92Architecture()` (`Core/SGSpotifyBuild.h`, version compare ≥ 9.2.0, missing version
treated as 9.1.x conservative side).

## 6. Runtime and version checks

- **`Core/SGSpotifySupport.h`** classifies the running version by exact match: `9.2.4` supported,
  `9.1.90` likely, all others (including `9.2.8`) unsupported, empty/unreadable unknown.
- **`SGSpotiumSpotifySupportForVersion`** drives environment warnings in Mod Settings and the
  startup log; it does not enable code paths.
- **`SGSpotifyUses92Architecture`** is used only for network response-shape selection.
- **`SGRedesignAvailable`** gates the redesign to iOS 18+; Liquid Glass is not part of that gate.
- **`Core/SGCapabilities.h`** detects Liquid Glass by class and selector: `UIGlassEffect` with
  `+effectWithStyle:` (`SGLiquidGlassAvailable()`), its `-setTintColor:` for tinted glass
  (`SGTintedLiquidGlassAvailable()`), and `UIScrollView.topEdgeEffect` with
  `UIScrollEdgeEffectStyle.softStyle` (`SGLiquidGlassScrollEdgeAvailable()`).
  `SGGlassMaterialFor` chooses Liquid, Blur or Solid (Reduce Transparency).
- **`SGAnimatedArtworkAvailable`** checks for `MPMediaItemAnimatedArtwork` on iOS 26+.
- **Availability guards** (`@available(iOS 17.0, *)` for Live Activity; `@available(iOS 26.0, *)`
  around the Liquid Glass calls in `Core/SGGlass.m`/`Redesigned/Kit/SGRGlass.m` and around
  animated-artwork APIs) keep newer APIs from compiling/calling on older systems. They are not the
  redesign's floor check.

## Failure behaviour

| Condition | Behaviour |
|---|---|
| Required Spotify class missing | `SGRequireClasses` logs `class X not found, its hooks are inactive`; feature hooks never fire |
| Selector missing at call time | Guarded lookup returns nil/NO/Unknown; no crash |
| `AudioOutputUnitStart`/`AudioUnitSetProperty` import not found | Logged; that audio mechanism stays inactive (effects/music haptics off; pitch-only fallback for speed/pitch) |
| Pixie engine absent or symbol missing | `SGPixieLoaded()` false; download rows omitted; settings row shows “Not loaded in this build”; offline-lyrics reads/writes skipped |
| Unsupported Spotify version | Pipeline fails closed; Mod Settings shows unsupported-version warning; no generic fallback added |
| iOS below 18 with redesign stored | Redesign unavailable; native look runs; stored key preserved; switch reads “Needs iOS 18” |
| iOS 18 without Liquid Glass | Redesign runs with dark system-material/solid fallbacks; `SGLiquidGlassAvailable()` is false; no Liquid Glass API is called |
| iOS 26 with `UIDesignRequiresCompatibility=true` and redesign stored | Environment warning row shown because Liquid Glass is available; no change on iOS 18 |
| Hook throws? | Not caught; an unexpected exception in Spotify's call path can still crash the app. Hooks are written to avoid throwing and validate inputs. |

## Static evidence discipline

Reference-binary checks in the harnesses look for class names, selectors and flag strings in
Spotify 9.2.4, 9.1.90 and 9.2.8 executables. They support “the binary contains this name”; they do
not prove ABI compatibility, selector signature correctness, Swift vtable stability or runtime
behaviour. Record device evidence separately in the checklists and reports.

## Related documents

- [Overview](overview.md)
- [Initialization](initialization.md)
- [Spotify compatibility](spotify-compatibility.md)
- [Pixie](pixie.md)
- [Networking](networking.md)
