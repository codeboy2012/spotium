# Spotium v4 test IPA — signing and installation notes

Artifact to sign: `outputs/Spotium-v4-test.ipa`
Current state: **built, packaged, fakesigned; not signed with any Apple certificate or provisioning profile.**
Nothing on this machine can install this IPA on a stock iPhone until it is re-signed with the user's own certificate/profile and a matching App ID. No signing credentials were invented or borrowed.

## 1. What is present and what is missing

| Item | State |
|---|---|
| `.signing.env` | exists (gitignored); sets `SIGN_P12=Developer/certificate.p12`, `SIGN_PROFILE=Developer/profile.mobileprovision`, and a `SIGN_P12_PASSWORD` value (not repeated here) |
| `Developer/certificate.p12` | **missing** |
| `Developer/profile.mobileprovision` | **missing** |
| `Developer/4CJ77QG5MK.p12` | present (2,840 bytes), but no matching provisioning profile/password or validity/ownership check was supplied; it was **not used** |
| `zsign` | **not installed** (`scripts/install.sh` needs it) |
| `ideviceinstaller` | **not installed** (`scripts/install.sh` needs it) |
| Signed IPA | **not produced** |
| Device install/test | **not performed** |

The IPA has ldid fakesign CodeDirectories from `cyan -s`, which is suitable only for workflows that accept fakesigned IPAs (for example TrollStore on supported firmware). `codesign --verify` reports “code object is not signed at all”, so a normal stock-iOS install requires re-signing. This is a genuine blocker, not a completed signing step.

## 2. Required signing configuration

You need:

1. An Apple Developer signing identity (`Developer ID`/Apple Development or distribution certificate + private key in `.p12`) and its password.
2. A provisioning profile matching that identity and an App ID that can be used for the app's bundle identifier. Either:
   - an explicit App ID for `com.spotify.client` (or your chosen App ID), or
   - a wildcard App ID (then keep `com.spotify.client`; wildcard profiles may lack App Groups).
3. For the home-screen widget data-sharing shim and Live Activity/widget behavior, a profile that includes **App Groups** (`com.apple.security.application-groups`) is strongly recommended. The `SpotifyGlassAppGroups.dylib` shim redirects Spotify's unentitled `group.com.spotify.client.widget` suites into whatever group your re-signed app/extensions are entitled to. With no application-group entitlement, widget data has no shared container to use. App Groups require a paid developer account/appropriate profile; a free personal team may not provide them.
4. Embedded extensions' bundle identifiers must match the signed host's prefix and be included in the profile / re-signed consistently:
   - host `com.spotify.client`
   - Live Activity `com.spotify.client.liveactivity`
   - Safari extension `com.spotify.client.links`
   - existing Spotify extensions (`com.spotify.client.widgetnowplaying`, intents/notification extensions) already in the base IPA must also be re-signed.

Do not reuse another person's identity. The existing `Developer/4CJ77QG5MK.p12` should only be used if you confirm it is your own identity and have its matching profile and password.

## 3. Signing options

### Option A — project script (`scripts/install.sh`)

```sh
brew install zsign ideviceinstaller
# Put your own files in .signing.env (do not commit it):
#   SIGN_P12=/absolute/path/to/your-cert.p12
#   SIGN_PROFILE=/absolute/path/to/your-profile.mobileprovision
#   SIGN_P12_PASSWORD=...
./scripts/install.sh outputs/Spotium-v4-test.ipa
# optional: WIFI=1 ./scripts/install.sh outputs/Spotium-v4-test.ipa
```

The script reads `.signing.env`, signs `outputs/Spotium-v4-test.ipa` into `outputs/Spotium-v4-test-signed.ipa` with `zsign -z 1` (deep/sign nested bundles), and installs with `ideviceinstaller`. If the profile has an explicit App ID, the script passes `-b <profile App ID>` to zsign; **`scripts/install.sh` does not itself rewrite the embedded extension Info.plist identifiers.** If that App ID differs from `com.spotify.client`, the Live Activity and Safari extension IDs can stop matching the host prefix and fail to load. Prefer a wildcard profile to keep `com.spotify.client`, or use a signer that rewrites/authorizes the matching `.<suffix>` extension IDs. Always inspect the signed output before installing:

```sh
python3 - <<'PY'
import plistlib, zipfile
z = zipfile.ZipFile("outputs/Spotium-v4-test-signed.ipa")
for name in z.namelist():
    if name.endswith((".app/Info.plist", ".appex/Info.plist")):
        p = plistlib.loads(z.read(name))
        print(name, p.get("CFBundleIdentifier"))
PY
# expected when host stays com.spotify.client:
#   host:       com.spotify.client
#   Live:       com.spotify.client.liveactivity
#   Safari:     com.spotify.client.links
#   Spotify's:  com.spotify.client.widgetnowplaying, intents/notification extensions
```

If the host ID changed, every embedded extension ID must use the new host prefix (for example `<new-host>.liveactivity` and `<new-host>.links`) and be covered by the profile. On macOS you can also verify a re-signed extracted app with `codesign --verify --deep --strict Payload/Spotify.app`.

### Option B — AltStore / Sideloadly / Feather / ESign / similar

Import `outputs/Spotium-v4-test.ipa`, select **your own** certificate and provisioning profile, and let the signer re-sign the app and all embedded frameworks/extensions. Keep `com.spotify.client` when using a wildcard or matching App ID. Confirm the signer preserves/uses an App Group entitlement if you need the home-screen widget data shim. These tools were not run here.

### Option C — TrollStore (fakesigned)

If your device/firmware is supported by TrollStore, the fakesigned IPA can be installed through TrollStore without a personal certificate. This was not tested and is not a substitute for normal signing on unsupported iOS versions.

## 4. Device-testing checklist after signing/install

- Confirm the app launches as Spotify 9.2.4 and Settings/Mod pages open; check Spotium top banner, Mod Info, and icon picker (primary Spotium icon on a 3x iPhone, alternate icon selection, Default restore after relaunch).
- Confirm the app version/bundle structure:
  - host `com.spotify.client`, minimum iOS 16.1;
  - Live Activity extension `com.spotify.client.liveactivity`, minimum iOS **17.0** (Live Activities require iOS 17+ for this widget build);
  - Safari extension `com.spotify.client.links`, minimum iOS 16.0.
- Grant Local Network permission when enabling Web Player; test LAN second-screen page, QR/share sheet, and optionally the default-off Cloudflare Quick Tunnel confirmation flow. The public tunnel is session-only and requires a network; not verified on a real phone.
- Enable **Settings → Safari → Extensions → Open in Spotify** (name may appear under Spotify's extension) and test opening Spotify links.
- Check Spotify's home-screen widget after re-signing: it should load the App Group shim and find shared defaults if your profile grants an App Group; otherwise it may stay on the placeholder.
- Check Live Activity, lock-screen artwork/lyrics, Shortcuts/Action Button, AirPods motion permission, imported LRC, translation network keys, audio effects/presets/AutoEq/balance, sleep timer fade, romanization/lyric delay, landscape player, Local Files import/playback, and ad/upsell/privacy switches (see `blocked-and-unverified.md`).

## 5. What was not done

- No certificate or provisioning profile was created, downloaded, guessed, or reused.
- No signing tool (`zsign`, `ideviceinstaller`) was installed in this pass.
- No signed IPA was produced and no installation was attempted.
- No claim of device compatibility is made from a successful compile/package.
