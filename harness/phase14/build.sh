#!/bin/sh
# Builds the Phase 14 rendered look-page harness app for the iOS simulator (host architecture).
# Real sources: Settings look framework, App/LookPages, Shared/LookExtras, Shared/AIContent,
# Shared/Fonts/FontImport, Redesigned/Navbar/TabPicker and Shared/ListeningStats's page + log maths.
# stubs.m stands in for Spotify, network and engine dependencies only.
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../.." && pwd)
SRC="$ROOT/tweak/Sources"
OUT="$HERE/build"
rm -rf "$OUT"; mkdir -p "$OUT/Phase14LookHarness.app"
SDK=$(xcrun --sdk iphonesimulator --show-sdk-path)
ARCH=$(uname -m)

xcrun -sdk iphonesimulator clang -target "$ARCH-apple-ios17.0-simulator" -fobjc-arc -g -O0 \
    -I"$SRC" -isysroot "$SDK" -Wall -Werror -Wno-deprecated-declarations -Wno-unused-function \
    -DSG_VERSION=\"4.0.0\" \
    "$HERE/main.m" "$HERE/stubs.m" "$HERE/workshop_stubs.m" "$HERE/hook_checks.m" \
    "$SRC"/Redesigned/NowPlayingBar/SGRMiniArtistOverlay.m "$SRC"/Redesigned/Navbar/SGRTabBarFade.m \
    "$SRC"/Shared/Lyrics/LyricsAwake.m "$SRC"/Shared/Player/HoldSpeed.m \
    "$SRC"/Shared/Player/PlayerVideoChip.m "$SRC"/Shared/Player/GameMode.m \
    "$SRC"/Shared/Privacy/CleanLinks.m \
    "$SRC"/Shared/Lyrics/KaraokeTiming.m "$SRC"/Shared/Lyrics/Protobuf.m \
    "$SRC"/Shared/LyricsSources/LyricsExtraParsers.m \
    "$SRC"/App/LookPages.m "$SRC"/App/About/UpdateChannel.m "$SRC"/App/About/UpdateParser.m \
    "$SRC"/Settings/SGLook.m "$SRC"/Settings/SGModPage.m "$SRC"/Settings/SGPage.m \
    "$SRC"/Settings/SGSearchIndex.m "$SRC"/App/SettingsSearch.m \
    "$SRC"/Settings/SGPageStyle.m "$SRC"/Settings/SGGlowSwitch.m \
    "$SRC"/Core/SGLog.m "$SRC"/Core/SGPrefs.m "$SRC"/Core/SGViewTree.m "$SRC"/Core/SGGlass.m \
    "$SRC"/Core/SGFlagForce.m "$SRC"/Core/SGUIMode.m \
    "$SRC"/Shared/LookExtras/SGLookPrefs.m "$SRC"/Shared/Localization/SGLocalization.m \
    "$SRC"/Shared/Haptics/HapticsSettings.m \
    "$SRC"/Shared/AIContent/AIContent.m "$SRC"/Shared/AIContent/AIContentCore.m \
    "$SRC"/Shared/Fonts/FontImport.m "$SRC"/Shared/Fonts/FontsCore.m \
    "$SRC"/Shared/ListeningStats/ListeningStatsPage.m "$SRC"/Shared/ListeningStats/SGPlayLog.m \
    "$SRC"/Redesigned/Navbar/TabPicker.m \
    "$SRC"/App/WorkshopPages.m "$SRC"/Shared/Flags/FlagPages.m \
    "$SRC"/Shared/Workshop/SGWorkshopContent.m \
    "$SRC"/Shared/Workshop/SGWorkshopManifest.m \
    "$SRC"/Shared/Workshop/SGWorkshopCatalog.m \
    "$SRC"/Shared/Workshop/SGWorkshopPreset.m \
    "$SRC"/Shared/Workshop/SGWorkshopShaderAdapter.m \
    "$SRC"/Shared/Workshop/SGWorkshopLyricsAdapter.m \
    "$SRC"/Shared/Workshop/SGWorkshopTabBarAdapter.m \
    "$SRC"/Shared/Workshop/SGWorkshopLockScreenAdapter.m \
    "$SRC"/Shared/Workshop/SGWorkshopPresetAdapter.m \
    "$SRC"/Shared/Workshop/SGWorkshopAudioPresetAdapter.m \
    "$SRC"/Shared/Shader/SGShaderDefinition.m "$SRC"/Shared/Shader/SGShaderCatalog.m \
    -framework UIKit -framework QuartzCore -framework CoreGraphics -framework CoreText \
    -framework UniformTypeIdentifiers -framework Foundation -framework AVFoundation -lz \
    -o "$OUT/Phase14LookHarness.app/Phase14LookHarness"

cat > "$OUT/Phase14LookHarness.app/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>Phase14LookHarness</string>
<key>CFBundleIdentifier</key><string>com.vojta.phase14lookharness</string>
<key>CFBundleName</key><string>Phase14LookHarness</string>
<key>CFBundleVersion</key><string>1</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>UIUserInterfaceStyle</key><string>Dark</string>
<key>UILaunchScreen</key><dict/>
<key>UIApplicationSceneManifest</key><dict>
  <key>UIApplicationSupportsMultipleScenes</key><false/>
  <key>UISceneConfigurations</key><dict>
    <key>UIWindowSceneSessionRoleApplication</key><array><dict>
      <key>UISceneConfigurationName</key><string>Default Configuration</string>
      <key>UISceneDelegateClassName</key><string>SceneDelegate</string>
    </dict></array>
  </dict>
</dict>
</dict></plist>
PLIST
echo "built $OUT/Phase14LookHarness.app ($ARCH, iOS 17.0 simulator target)"
