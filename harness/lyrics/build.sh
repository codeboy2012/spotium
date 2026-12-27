#!/bin/sh
# build.sh [new|old]: the lyrics harness against this checkout's sources, or against HEAD's (old), for
# a before and after of the same song on the same clock.
set -e
HERE=$(cd "$(dirname "$0")" && pwd)
REPO=$(cd "$HERE/../.." && pwd)
VARIANT=${1:-new}
OUT=$HERE/build/$VARIANT
APP=$OUT/LyricsHarness.app
rm -rf "$OUT"; mkdir -p "$APP"

SRC=$REPO/tweak/Sources
if [ "$VARIANT" = old ]; then
    git -C "$REPO" archive HEAD tweak/Sources | tar -x -C "$OUT"
    SRC=$OUT/tweak/Sources
fi

SDK=$(xcrun --sdk iphonesimulator --show-sdk-path)
ARCH=$(uname -m)
CHAIN=$( [ -f "$SRC"/Shared/LyricsSources/LocalLyrics.m ] && echo -DHARNESS_SOURCES_CHAIN )
ONDEVICE=$( [ -f "$SRC"/Shared/LyricsTranslation/OnDeviceTranslation.swift ] && echo -DHARNESS_STUB_ON_DEVICE_TRANSLATION || true )
xcrun -sdk iphonesimulator clang -target "$ARCH-apple-ios17.0-simulator" -fobjc-arc -g ${OPT:--O0} $CHAIN $ONDEVICE \
    -I"$SRC" -I"$SRC/Redesigned/Lyrics" -isysroot "$SDK" -Wall -Wno-deprecated-declarations \
    "$HERE/main.m" "$HERE/stubs.m" \
    "$SRC"/Redesigned/Lyrics/SGRKaraokeView.m $( [ -f "$SRC"/Redesigned/Lyrics/LyricsText.m ] && echo "$SRC"/Redesigned/Lyrics/LyricsText.m ) "$SRC"/Shared/Lyrics/KaraokeTiming.m "$SRC"/Shared/Lyrics/Protobuf.m \
    "$SRC"/Shared/LookExtras/SGLookPrefs.m \
    $( [ -f "$SRC"/Shared/Lyrics/Romanise.m ] && echo "$SRC"/Shared/Lyrics/Romanise.m ) \
    "$SRC"/Shared/LyricsSources/SGTTML.m $( [ -f "$SRC"/Shared/LyricsSources/AMLL.m ] && echo "$SRC"/Shared/LyricsSources/AMLL.m "$SRC"/Shared/LyricsSources/SpicyLyrics.m ) "$SRC"/Redesigned/Kit/SGRTokens.m "$SRC"/Redesigned/Kit/SGRGlass.m \
    $( [ -f "$SRC"/Shared/LyricsMeanings/Meanings.m ] && echo "$SRC"/Shared/LyricsMeanings/Meanings.m "$SRC"/Redesigned/Lyrics/MeaningSheet.m ) \
    $( [ -f "$SRC"/Shared/LyricsTranslation/CloudTranslation.m ] && echo "$SRC"/Shared/LyricsTranslation/LyricsTranslation.m "$SRC"/Shared/LyricsTranslation/CloudTranslation.m "$SRC"/Shared/LyricsTranslation/SavedTranslations.m ) \
    $( [ -f "$SRC"/Shared/LyricsSources/LocalLyrics.m ] && echo "$SRC"/Shared/LyricsSources/LocalLyrics.m "$SRC"/Shared/LyricsSources/LyricsSources.m ) \
    $( [ -f "$SRC"/Shared/LocalFiles/LocalFiles.m ] && echo "$SRC"/Shared/LocalFiles/LocalFiles.m "$SRC"/Shared/Player/PlayerControl.m ) \
    "$SRC"/Core/SGLog.m "$SRC"/Core/SGPrefs.m "$SRC"/Core/SGGlass.m \
    -framework UIKit -framework QuartzCore -framework CoreGraphics -framework CoreText -framework Foundation -framework CoreFoundation -framework Security -framework NaturalLanguage -framework AVFoundation -framework CoreMedia -framework ImageIO \
    -o "$APP/LyricsHarness"

cp "$HERE"/fixtures/*.ttml "$HERE"/fixtures/*.lrc "$HERE"/fixtures/*.json "$HERE"/fixtures/*.txt "$APP/"
cat > "$APP/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>LyricsHarness</string>
<key>CFBundleIdentifier</key><string>com.vojta.lyricsharness.$VARIANT</string>
<key>CFBundleName</key><string>Lyrics $VARIANT</string>
<key>CFBundleVersion</key><string>1</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>UIUserInterfaceStyle</key><string>Dark</string>
<key>UILaunchScreen</key><dict/>
<key>UIApplicationSceneManifest</key><dict>
  <key>UIApplicationSupportsMultipleScenes</key><false/>
</dict>
</dict></plist>
PLIST
codesign -f -s - "$APP" >/dev/null 2>&1
echo "built $APP"
