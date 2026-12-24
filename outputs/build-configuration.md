# Spotium v4 test IPA — build configuration and base-version report

Date: 21 December 2026 (local build session 20–21 December 2026).
Status: **complete tweak and IPA packaging; device signing is not complete.** The artifact is fakesigned and must be re-signed with a personal certificate and provisioning profile before a normal iPhone install (see `signing-and-install.md`).

## 1. Base IPA selected

Files inspected in `~/Downloads/SpotifyIPAs/`:

| File | Size | Role |
|---|---:|---|
| `9.1.90-base-modded.ipa` | 132 MB | older modded base; not selected |
| `9.1.90-base.ipa` | 146 MB | older base; not selected |
| `9.1.90-clean.ipa` | 146 MB | older clean base; not selected |
| `EeveePrebuilt-Unpatched_bab99bf-9.2.2.ipa` | 127 MB | EeveeSpotify prebuilt base; not selected |
| `com.eevee.spotify_bab99bf-rootless (1).deb` | 2.4 MB | tweak package; not an IPA base |
| `com.eevee.spotify_bab99bf-rootless.deb` | 2.4 MB | tweak package; not an IPA base |
| `com.spotify.client_v9.2.4_und3fined.ipa` | 158 MB | **selected base** |
| `com.spotify.client_v9.2.8_und3fined.ipa` | 161 MB | newer Spotify; not the documented target |

Selected: `~/Downloads/SpotifyIPAs/com.spotify.client_v9.2.4_und3fined.ipa`.

| Property | Value |
|---|---|
| Spotify version | 9.2.4 |
| Build | 920402656 |
| Bundle identifier / executable | `com.spotify.client` / `Spotify` |
| Minimum iOS | 16.1 |
| Architecture | arm64 (thin) |
| Main Mach-O | decrypted; magic `cffaedfe`; 258,220,864 bytes |
| Base SHA-256 | `0cbca7e6761c71cb98ce87fd0d0f427d043a2c462842f7c581358ed587cf9793` |
| Base contents | includes Watch app; removed from the output by cyan `-w` |

Why 9.2.4: the project README, pipeline default icon/source metadata, and implementation record specify **Spotium on Spotify 9.2.4**. The generated flag table must also match the chosen binary (2,504 flags extracted from this IPA). 9.2.8 was not substituted because it is not the tested target.

**Original protection:** SHA-256 of every IPA in `~/Downloads/SpotifyIPAs/` was captured before work and compared after the pipeline and harness runs. The comparison is identical; no original IPA was modified. The base was only read.

## 2. Build environment and dependencies

| Component | Value / configuration |
|---|---|
| Host | macOS 26.7.3 (25G342), x86_64 Intel host |
| Xcode / SDK | Xcode 26.3 (17C529); `iPhoneOS26.2.sdk` at `/Applications/Xcode.app/Contents/Developer/Platforms/iPhoneOS.platform/Developer/SDKs/iPhoneOS26.2.sdk` |
| Theos | `/Users/codeboy2012/theos`; `THEOS` was unset in the shell and `scripts/pipeline.sh` defaulted to `$HOME/theos` |
| Logos | present at `$HOME/theos/vendor/logos/bin/logos.pl` and `$HOME/theos/bin/logos.pl`; used by Theos for all `.x` sources |
| Make / linker tools | GNU Make 4.4.1 (`gmake`); `ldid` Link Identity Editor v2.1.5-procursus7; Theos `dm.pl` deb builder; `dpkg-deb` is a local shim that forwards to `dm.pl` |
| cyan | v1.4.4; Pillow 11.3.0 available in cyan's Python (`/Users/codeboy2012/.local/share/uv/tools/cyan/bin/python`) |
| Python / Node | Python 3.9.6; Node v26.13.1 |
| Compression | Homebrew `xz` 5.8.5 installed at `/usr/local/bin/xz` with `/usr/local/bin/lzma` (used by Theos `dm.pl -Zlzma`); `scripts/pipeline.sh` now falls back to `THEOS_PLATFORM_DEB_COMPRESSION_TYPE=gzip` when `lzma` is absent |
| Static dependencies | prebuilt `vendor/audio/build/ios/libsgaudio.a` (378 KB) and `vendor/cloudflare-tunnel/build/ios/libspotium_cloudflare_tunnel.a` (~17 MB); linked into the tweak; no Rust rebuild was needed for this build |
| Device signing tools | `zsign` and `ideviceinstaller` are **not installed**; see `signing-and-install.md` |

## 3. Blockers resolved

1. **`$THEOS` and Logos:** Theos was already present at `$HOME/theos`; the pipeline's default `THEOS="${THEOS:-$HOME/theos}"` is now enough. Logos is present and every Logos source was processed (94 `.x` sources → 94 compiled `.x` objects).
2. **Missing `tweak/Sources/Shared/Flags/SGFlagList.m`:** This file is intentionally generated and gitignored. It was generated legitimately from the selected 9.2.4 IPA with `python3 scripts/extract-flags.py <base.ipa>`, producing 2,504 flags: 1,982 `SGFlagBool`, 240 `SGFlagInt`, 89 `SGFlagEnum`, and 193 `SGFlagUnknown` (2,311 typed). File size 226,457 bytes, 2,510 lines. No flags were fabricated. The file remains present for repeat builds; it was not committed.
3. **Missing `lzma` compressor:** The first clean Theos package (`gmake -C tweak clean package`) compiled and linked every source, then failed at `dm.pl: open2: exec of lzma -c9 failed`. `xz` 5.8.5 was installed with Homebrew, which supplies `/usr/local/bin/lzma`. A repeat clean package then succeeded with exit code 0, and the full pipeline also succeeded with default lzma packaging. The pipeline now also detects a missing `lzma` and falls back to gzip packaging for future machines (documented in its header; this fallback was not needed for the final build on this machine).
4. **Non-executable extension script:** The first pipeline run failed at `scripts/pipeline.sh: line 112: scripts/build-safari-extension.sh: Permission denied`. Execute permission was set on `scripts/build-safari-extension.sh`, `scripts/check-safari-ipa.py`, and `scripts/safari-extension-plist.py`. The full pipeline then completed.
5. **No source feature was removed or stubbed to make compilation pass.** No Premium spoofing or authentication changes were added. Held features remain absent.

Build history (resolved failures are recorded here rather than hidden):

- Attempt 1: `gmake -C tweak clean package` — compile/link succeeded (227 sources), packaging failed on missing `lzma` (exit 2).
- Attempt 2: pipeline run — tweak and Live Activity built; pipeline failed on non-executable `build-safari-extension.sh` (exit 1).
- Final: after installing `xz` and fixing script permissions, the full pipeline completed (exit 0). A separate clean tweak package was also rerun with default lzma and exited 0.

## 4. Final build command and output

```sh
export THEOS="$HOME/theos"
export PATH="$HOME/.local/bin:/usr/local/bin:/opt/homebrew/bin:$PATH"
./scripts/pipeline.sh \
  "$HOME/Downloads/SpotifyIPAs/com.spotify.client_v9.2.4_und3fined.ipa" \
  --no-flex \
  -o "$PWD/outputs/Spotium-v4-test.ipa"
```

`--no-flex` builds the test artifact without the FLEX inspector. The default official Spotium icon (`assets/branding/spotium-icon-1024.png`) and default bundle identifier (`com.spotify.client`) were kept. `version.txt` remains `3.6.2`; the requested output filename is `Spotium-v4-test.ipa`.

| Artifact | Value |
|---|---|
| Path | `outputs/Spotium-v4-test.ipa` |
| Size | 155,270,194 bytes (148 MiB / 155.3 MB) |
| SHA-256 | `2ded030da9b1004f3b11201d380d6eb1deda78103a52e497e2ee83b065e56f10` |
| Pipeline exit | 0 |
| Build log | `outputs/build.log` |

## 5. What the pipeline built

- Tweak `spotifyglass.dylib`: 130 Objective-C `.m` sources (no `.mm`/`.c`/`.cpp` under `tweak/Sources`), 94 Logos `.x` sources, and 3 Swift sources = 227 compiled objects; stripped arm64 dylib linked with the prebuilt audio and Cloudflare-tunnel static libraries. The pipeline log reports 227 `Compiling Sources` lines; the full clean compile log has 227 object files. Only warning in the final tweak build: `ld: warning: -multiply_defined is obsolete`.
- Live Activity extension `SpotifyGlassLiveActivity.appex` (Swift widget + shared LiveActivity code) and its `Metadata.appintents`; host App Intents metadata generated for `spotifyglass`.
- Safari web extension `SpotifyGlassLinks.appex` (handler, manifest, `content.js`, five PNG icons), ad-hoc signed at build time.
- App Group shim `SpotifyGlassAppGroups.dylib` (arm64) built from `extension/AppGroups/AppGroups.m`; injected into the app and its load command added to Spotify's existing `WidgetExtension.appex`.
- cyan injection with the project plist (`plist/liquid-glass.plist`), official primary icon replacement, Watch app removal, and fakesigning.
- Alternate icon pass: 82 PNG files in `icons/` discovered; 73 added, 9 skipped (4 blank, 5 Chroma-branded), 0 unrelated, 0 duplicates; 73 verified previews/catalogs/plists. (`SpotiumPurpleBackground.jpeg` is not a PNG and is ignored.)
- App Intents merge: 7 Spotium actions added to the app's 18 existing actions in `Metadata.appintents/extract.actionsdata`.

See `ipa-verification.md` for the packaged verification, `test-results.md` for harnesses, `blocked-and-unverified.md` for what still needs a device, and `git-upstream-transition.md` for the Git state and proposal.
