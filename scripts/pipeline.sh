#!/usr/bin/env bash
# Builds the spotifyglass tweak and injects it (plus FLEX) into a decrypted Spotify IPA.
#
#   scripts/pipeline.sh <decrypted.ipa> [-o out.ipa] [--no-flex] [--no-pixie] [--install] [--name N] [--icon P.png | --no-icon]
#                       [--foundation v4] [--check] [--development-preview]   (or: make build / make install)
#
# --development-preview builds an explicitly labelled development-preview (alpha) IPA: it compiles SG_DEVELOPMENT_PREVIEW=1
# (persistent amber warning + temporary repository links/update checks), adds development build metadata,
# names the output Spotium-<version>-dev.<build>-unstable.ipa, and skips only the blocked source-foundation
# gate for a real build. --check always runs the canonical foundation gate, preview or not. Pixie, the v4
# IPA verifier and check-publishable remain mandatory; official builds never pass this flag and keep the
# foundation gate and the warning off. This is not an official release.
#
# --check validates the input, the foundation gate and the build prerequisites and exits without
# compiling or writing an IPA. It never bypasses the foundation gate: a clean Spotify IPA exits 3
# and a compiled-only Chroma IPA exits 5, exactly as a build would.
#
# Pixie Download Manager is part of Spotium v4 and is applied and verified by default. --no-pixie
# (or PIXIE=0) leaves it out for a diagnostic build only; that IPA is not a complete Spotium v4 build
# and its default filename carries -nopixie-DIAGNOSTIC. Unsupported Spotify targets fail closed: a
# target without a Pixie profile is refused instead of producing a generic-patched release.
#
# --install hands the result to install.sh (sign with your certificate, push to the plugged-in iPhone).
#
# The IPA is yours to supply: drop a decrypted Spotify .ipa in ipa/ and the Makefile finds it.
#
# --foundation v4 (default and only supported mode) checks the selected foundation before any
# compilation or packaging. Any other --foundation value is refused with status 2. A clean Spotify
# IPA is rejected, and a compiled-only Chroma IPA that cannot be safely merged stops with a blocker.
# See outputs/chroma-foundation-audit.md.
#
# Needs: Theos in $THEOS (default ~/theos), an iPhoneOS 26+ SDK from the selected Xcode or in $THEOS/sdks,
# gmake, ldid, dpkg-deb (brew) and cyan (uv tool install "cyan @ git+https://github.com/asdfzxcvbn/pyzule-rw").
# Optional: xz/lzma (brew install xz) for Theos's default deb compression; gzip is used when lzma is absent.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
THEOS="${THEOS:-$HOME/theos}"
FLEX_DEB="$ROOT/vendor/com.hopeless.autoflex_0.0.1_iphoneos-arm.deb"
# The bundle id is left alone by default, the way EeveeSpotify and the YouTube mods leave it. Rewriting
# it only works when it ends up equal to the App ID of the profile that signs the IPA, and this build
# has no idea what that profile will be -- it is picked later, in Feather or whatever else the person
# signing uses. A mismatched pair still installs, but MediaRemote launches the now playing app by its
# application-identifier entitlement, so tapping the lock screen card asks for a bundle that does not
# exist and nothing opens. Set BUNDLE_ID only if you know it matches your App ID; scripts/install.sh
# reads that App ID out of the profile and can do it safely.
BUNDLE_ID="${BUNDLE_ID:-}"
mkdir -p "$ROOT/out"

IN="" OUT="" OUT_EXPLICIT=0 WITH_FLEX=1 WITH_PIXIE="${PIXIE:-1}" INSTALL=0 CHECK=0 NAME="" ICON="$ROOT/assets/branding/spotium-icon-1024.png" FOUNDATION="v4" FOUNDATION_SET=0 DEV_PREVIEW=0
# Current development-preview build number. SG_DEV_BUILD and SG_DEVELOPMENT_PREVIEW_BUILD are
# both accepted; when both are set they must agree so one cannot silently override the other.
if [ -n "${SG_DEV_BUILD:-}" ] && [ -n "${SG_DEVELOPMENT_PREVIEW_BUILD:-}" ] && [ "$SG_DEV_BUILD" != "$SG_DEVELOPMENT_PREVIEW_BUILD" ]; then
  echo "SG_DEV_BUILD ($SG_DEV_BUILD) and SG_DEVELOPMENT_PREVIEW_BUILD ($SG_DEVELOPMENT_PREVIEW_BUILD) disagree; refusing to choose one" >&2
  exit 1
fi
DEV_BUILD="${SG_DEV_BUILD:-${SG_DEVELOPMENT_PREVIEW_BUILD:-159}}"
case "$DEV_BUILD" in ''|*[!0-9]*) echo "development build number must be a positive integer" >&2; exit 1 ;; esac
[ "$DEV_BUILD" -gt 0 ] || { echo "development build number must be a positive integer" >&2; exit 1; }
while [ $# -gt 0 ]; do
  case "$1" in
    -o)
      [ $# -ge 2 ] || { echo "-o requires a path" >&2; exit 2; }
      OUT="$2"; OUT_EXPLICIT=1; shift 2 ;;
    --name)
      [ $# -ge 2 ] || { echo "--name requires a value" >&2; exit 2; }
      NAME="$2"; shift 2 ;;
    --icon)
      [ $# -ge 2 ] || { echo "--icon requires a path" >&2; exit 2; }
      ICON="$2"; shift 2 ;;
    --no-icon) ICON=""; shift ;;
    --no-flex) WITH_FLEX=0; shift ;;
    --no-pixie) WITH_PIXIE=0; shift ;;
    --pixie) WITH_PIXIE=1; shift ;;
    --install) INSTALL=1; shift ;;
    --check) CHECK=1; shift ;;
    --foundation)
      [ $# -ge 2 ] || { echo "unsupported --foundation: only v4 is supported" >&2; exit 2; }
      [ "$FOUNDATION_SET" = 0 ] || { echo "--foundation may be given only once" >&2; exit 2; }
      FOUNDATION="$2"; FOUNDATION_SET=1; shift 2 ;;
    --foundation=*)
      foundation_value="${1#--foundation=}"
      if [ "$foundation_value" = "v4" ]; then
        echo "use --foundation v4 (separate arguments, not '=')" >&2
      else
        echo "unsupported --foundation '$foundation_value': only v4 is supported (use --foundation v4)" >&2
      fi
      exit 2 ;;
    --development-preview) DEV_PREVIEW=1; shift ;;
    -h|--help) sed -n '2,26p' "$0"; exit 0 ;;
    --*|-?*)
      echo "unknown option: $1" >&2; exit 2 ;;
    *)
      [ -z "$IN" ] || { echo "unexpected extra input: $1" >&2; exit 2; }
      IN="$1"; shift ;;
  esac
done
[ "$FOUNDATION" = "v4" ] || { echo "unsupported --foundation '$FOUNDATION': only v4 is supported" >&2; exit 2; }
[ -n "$IN" ] || { echo "no IPA: put a decrypted Spotify .ipa in ipa/, or pass one (make build IPA=path.ipa)" >&2; exit 1; }
[ -f "$IN" ] || { echo "no such file: $IN" >&2; exit 1; }

sha256_file() {
  if command -v shasum >/dev/null 2>&1; then shasum -a 256 "$1" | awk '{print $1}'
  elif command -v sha256sum >/dev/null 2>&1; then sha256sum "$1" | awk '{print $1}'
  else python3 -c 'import hashlib,sys; print(hashlib.sha256(open(sys.argv[1],"rb").read()).hexdigest())' "$1"
  fi
}
INPUT_SHA256="$(sha256_file "$IN")"
echo "==> input: $IN"
echo "    sha256 $INPUT_SHA256"

# The name carries the mod's version, not Spotify's: it is the one the About page shows and the one
# worth telling builds apart by. version.txt is read the way tweak/Makefile reads it, so a build from
# a fork left behind by a release is named for the version it really is.
MOD_VERSION="$(cat "$ROOT/version.txt" 2>/dev/null || true)"
: "${MOD_VERSION:=0.0.0}"
if [ "$WITH_PIXIE" = 0 ]; then
  if [ -n "$OUT" ]; then
    echo "==> WARNING: --no-pixie with explicit output $OUT; this is a diagnostic build, not a complete Spotium v4 build" >&2
  else
    OUT="$ROOT/out/Spotium-$MOD_VERSION-nopixie-DIAGNOSTIC.ipa"
  fi
else
  OUT="${OUT:-$ROOT/out/Spotium-$MOD_VERSION.ipa}"
fi
if [ "$DEV_PREVIEW" = 1 ]; then
  if [ "$WITH_PIXIE" = 0 ]; then
    echo "refusing --development-preview with --no-pixie: a development preview must include Pixie" >&2
    exit 1
  fi
  if [ "$OUT_EXPLICIT" = 0 ]; then
    OUT="$ROOT/outputs/Spotium-$MOD_VERSION-dev.${DEV_BUILD}-unstable.ipa"
  fi
fi
# Never let a build overwrite its own input: the reference and decrypted IPAs are read-only inputs.
if [ -d "$OUT" ]; then
  echo "refusing to build: output path is a directory: $OUT" >&2
  exit 1
fi
if python3 - "$IN" "$OUT" <<'PY'
import os, sys
sys.exit(0 if os.path.realpath(sys.argv[1]) == os.path.realpath(sys.argv[2]) else 1)
PY
then
  echo "refusing to build: output path is the same file as the input IPA ($IN); choose another -o path" >&2
  exit 1
fi

# Pixie source preflight: one path list drives both the fail-fast check for real builds and the
# report in --check. A real build stops before the foundation check and compilation when a required
# vendored engine or host verifier file is missing; --check reports it in the preflight table.
PIXIE_TOOLS="$ROOT/vendor/vitrine-pixie/NativeDownloads/tools"
PIXIE_REQUIRED_PATHS=(
  "$ROOT/vendor/vitrine-pixie/LICENSE"
  "$PIXIE_TOOLS/select_target.py"
  "$PIXIE_TOOLS/build_vitrine_9190.py"
  "$ROOT/vendor/vitrine-pixie/NativeDownloads/src"
  "$ROOT/vendor/vitrine-pixie/NativeDownloads/targets"
  "$ROOT/scripts/pixie-report.py"
  "$ROOT/scripts/verify-pixie.py"
)
pixie_missing_sources() {
  for pixie_path in "${PIXIE_REQUIRED_PATHS[@]}"; do
    [ -e "$pixie_path" ] || printf '%s\n' "$pixie_path"
  done
}
if [ "$WITH_PIXIE" = 1 ] && [ "$CHECK" = 0 ]; then
  command -v python3 >/dev/null 2>&1 || { echo "missing python3 for Pixie" >&2; exit 1; }
  FIRST_MISSING_PIXIE=""
  for pixie_path in "${PIXIE_REQUIRED_PATHS[@]}"; do
    [ -e "$pixie_path" ] || { FIRST_MISSING_PIXIE="$pixie_path"; break; }
  done
  if [ -n "$FIRST_MISSING_PIXIE" ]; then
    echo "Pixie source is missing: $FIRST_MISSING_PIXIE. Restore vendor/vitrine-pixie or pass --no-pixie for a diagnostic build." >&2
    exit 1
  fi
fi

# Fail closed before any compilation or packaging. Spotium v4 must continue Chroma; a clean
# Spotify base is not a silent fallback. See outputs/chroma-foundation-audit.md.
# A development preview explicitly skips only this blocked gate for a real build; --check always
# runs the canonical gate so its exit status never depends on the preview flag.
echo "==> checking foundation ($FOUNDATION)"
FOUNDATION_STATUS=0
if [ "$DEV_PREVIEW" = 1 ] && [ "$CHECK" = 0 ]; then
  echo "    development preview: source-foundation gate skipped for this unstable artifact only" >&2
  echo "    official v4 gate remains BLOCKED; this IPA is not a verified Chroma-compatible release" >&2
else
  python3 "$ROOT/scripts/verify-foundation.py" "$IN" --mode "$FOUNDATION" || FOUNDATION_STATUS=$?
fi

# --check: report the foundation result and every build prerequisite, then stop before compiling or
# writing anything. It exits with the foundation gate's status when that fails, 1 for a missing tool,
# 0 when the input and every prerequisite are ready. It never waives the gate.
if [ "$CHECK" = 1 ]; then
  echo "==> preflight (no IPA will be built)"
  PREFLIGHT_STATUS="$FOUNDATION_STATUS"
  if [ "$FOUNDATION_STATUS" -eq 0 ]; then
    echo "    foundation: OK"
  else
    echo "    foundation: BLOCKED (status $FOUNDATION_STATUS)"
  fi
  check_tool() {
    if command -v "$1" >/dev/null 2>&1; then
      echo "    $1: OK ($(command -v "$1"))"
    else
      echo "    $1: MISSING - $2"
      [ "$PREFLIGHT_STATUS" -eq 0 ] && PREFLIGHT_STATUS=1
      return 0
    fi
  }
  check_tool python3 "install Python 3"
  check_tool gmake "brew install make"
  check_tool ldid "brew install ldid"
  check_tool dpkg-deb "brew install dpkg"
  check_tool cyan "uv tool install 'cyan @ git+https://github.com/asdfzxcvbn/pyzule-rw'"
  check_tool unzip "install Xcode command line tools"
  check_tool plutil "install Xcode command line tools"
  if command -v xcrun >/dev/null 2>&1; then
    echo "    xcrun: OK ($(command -v xcrun))"
    if { ls -d "$THEOS"/sdks/iPhoneOS*.sdk "$(xcode-select -p 2>/dev/null)"/Platforms/iPhoneOS.platform/Developer/SDKs/iPhoneOS*.sdk 2>/dev/null || true; } | grep -qE 'iPhoneOS(2[6-9]|[3-9][0-9])\.'; then
      echo "    iPhoneOS 26+ SDK: OK"
    else
      echo "    iPhoneOS 26+ SDK: MISSING - xcode-select an Xcode 26 or newer, or put the SDK in $THEOS/sdks"
      [ "$PREFLIGHT_STATUS" -eq 0 ] && PREFLIGHT_STATUS=1
    fi
  else
    echo "    xcrun: MISSING - install Xcode 26 or newer"
    [ "$PREFLIGHT_STATUS" -eq 0 ] && PREFLIGHT_STATUS=1
  fi
  if command -v lzma >/dev/null 2>&1; then
    echo "    lzma: OK (default deb compression)"
  else
    echo "    lzma: optional - missing; packaging will use gzip (brew install xz)"
  fi
  if [ "$WITH_PIXIE" = 1 ]; then
    PIXIE_MISSING="$(pixie_missing_sources | tr '\n' ' ' | sed 's/ $//')"
    if [ -z "$PIXIE_MISSING" ]; then
      echo "    Pixie sources: OK"
    else
      echo "    Pixie sources: MISSING - $PIXIE_MISSING (restore vendor/vitrine-pixie or pass --no-pixie for a diagnostic build)"
      [ "$PREFLIGHT_STATUS" -eq 0 ] && PREFLIGHT_STATUS=1
    fi
  else
    echo "    Pixie: skipped (--no-pixie diagnostic build; not a complete Spotium v4 build)"
  fi
  echo "    --- architecture, SDK, toolchain and dependency preflight ---"
  PREFLIGHT_ARGS=(--expected-bundle-id "${BUNDLE_ID:-com.spotify.client}" --theos "$THEOS")
  if [ "$WITH_PIXIE" = 1 ]; then
    PREFLIGHT_ARGS+=(--require-pixie)
  else
    PREFLIGHT_ARGS+=(--no-pixie)
  fi
  ARCH_STATUS=0
  python3 "$ROOT/scripts/verify-preflight.py" "$IN" "${PREFLIGHT_ARGS[@]}" || ARCH_STATUS=$?
  if [ "$ARCH_STATUS" -ne 0 ] && [ "$PREFLIGHT_STATUS" -eq 0 ]; then
    PREFLIGHT_STATUS="$ARCH_STATUS"
  fi
  if [ -n "$ICON" ] && [ ! -f "$ICON" ]; then
    echo "    icon: MISSING - $ICON"
    [ "$PREFLIGHT_STATUS" -eq 0 ] && PREFLIGHT_STATUS=1
  fi
  if [ "$PREFLIGHT_STATUS" -eq 0 ]; then
    echo "==> preflight: OK; run without --check to build"
  else
    echo "==> preflight: BLOCKED (status $PREFLIGHT_STATUS)" >&2
  fi
  exit "$PREFLIGHT_STATUS"
fi

if [ "$FOUNDATION_STATUS" -ne 0 ]; then
  echo "refusing to build: foundation verification failed (status $FOUNDATION_STATUS)" >&2
  exit "$FOUNDATION_STATUS"
fi

echo "==> pre-build architecture and toolchain check"
PREFLIGHT_ARGS=(--expected-bundle-id "${BUNDLE_ID:-com.spotify.client}" --theos "$THEOS")
if [ "$WITH_PIXIE" = 1 ]; then
  PREFLIGHT_ARGS+=(--require-pixie)
else
  PREFLIGHT_ARGS+=(--no-pixie)
fi
PREFLIGHT_STATUS=0
python3 "$ROOT/scripts/verify-preflight.py" "$IN" "${PREFLIGHT_ARGS[@]}" || PREFLIGHT_STATUS=$?
if [ "$PREFLIGHT_STATUS" -ne 0 ]; then
  echo "refusing to build: pre-build validation failed (status $PREFLIGHT_STATUS); no IPA was written to $OUT" >&2
  exit "$PREFLIGHT_STATUS"
fi

need() { command -v "$1" >/dev/null 2>&1 || { echo "missing $1 -> $2" >&2; exit 1; }; }
need gmake "brew install make"
need ldid "brew install ldid"
need dpkg-deb "brew install dpkg"
need cyan "uv tool install 'cyan @ git+https://github.com/asdfzxcvbn/pyzule-rw'"
# Theos packages .deb data with lzma by default; use gzip when lzma is absent so a fresh machine
# can still build. Install xz to use Theos's default lzma packaging.
if ! command -v lzma >/dev/null 2>&1; then
  export THEOS_PLATFORM_DEB_COMPRESSION_TYPE=gzip
  echo "==> lzma not found; packaging tweak .deb with gzip (brew install xz for default lzma)" >&2
fi
{ ls -d "$THEOS"/sdks/iPhoneOS*.sdk "$(xcode-select -p 2>/dev/null)"/Platforms/iPhoneOS.platform/Developer/SDKs/iPhoneOS*.sdk 2>/dev/null || true; } \
  | grep -qE 'iPhoneOS(2[6-9]|[3-9][0-9])\.' \
  || { echo "no iPhoneOS 26+ SDK: xcode-select an Xcode 26 or newer, or put the SDK in $THEOS/sdks" >&2; exit 1; }
# cyan skips -k with only a warning when its environment has no Pillow.
CYAN_PY="$(dirname "$(readlink -f "$(command -v cyan)")")/python"
if [ -n "$ICON" ]; then
  [ -f "$ICON" ] || { echo "no such icon: $ICON" >&2; exit 1; }
  "$CYAN_PY" -c 'import PIL' 2>/dev/null \
    || { echo "cyan has no Pillow for --icon -> uv tool install --force --with pillow 'cyan @ git+https://github.com/asdfzxcvbn/pyzule-rw'" >&2; exit 1; }
fi
# scripts/app-icons.py needs Pillow too: prefer cyan's interpreter, else the system one.
ICON_PY=""
if [ -d "$ROOT/icons" ]; then
  if "$CYAN_PY" -c 'import PIL' 2>/dev/null; then ICON_PY="$CYAN_PY"
  elif python3 -c 'import PIL' 2>/dev/null; then ICON_PY=python3
  else echo "Pillow is needed for alternate app icons -> python3 -m pip install pillow" >&2; exit 1
  fi
fi

mkdir -p "$(dirname "$OUT")"

# Everything is assembled in a private stage and only moved to $OUT after all checks pass. A failed
# cyan, icon, metadata or Pixie step therefore never leaves a partial IPA under the final name, and
# an existing file at $OUT is untouched until the build succeeds. Shared intermediate outputs also
# live under this stage, so concurrent production and preview builds cannot overwrite each other.
STAGE="$(mktemp -d "$(dirname "$OUT")/.spotium-stage.XXXXXXXX")"

APP_DIR="$(unzip -Z1 "$IN" 2>/dev/null | grep -oE '^Payload/[^/]+\.app/' | sort -u | head -1 || true)"
[ -n "$APP_DIR" ] || { echo "no Payload/*.app in $IN" >&2; exit 2; }
SPOTIFY_VERSION=""
if ! SPOTIFY_VERSION="$(unzip -p "$IN" "${APP_DIR}Info.plist" > "$STAGE/.info.plist" 2>/dev/null && plutil -extract CFBundleShortVersionString raw -o - "$STAGE/.info.plist" 2>/dev/null)"; then
  rm -f "$STAGE/.info.plist"
  echo "could not read CFBundleShortVersionString from $IN (${APP_DIR}Info.plist)" >&2
  exit 2
fi
rm -f "$STAGE/.info.plist"
[ -n "$SPOTIFY_VERSION" ] || { echo "empty CFBundleShortVersionString in $IN" >&2; exit 2; }
echo "==> Spotium $MOD_VERSION on Spotify $SPOTIFY_VERSION -> $OUT"
PIXIE_PROFILE="$STAGE/pixie-target.json"
PIXIE_REPORT="$STAGE/pixie-report.json"
PIXIE_LOG="$STAGE/pixie-build.log"
WORK_OUT="$STAGE/$(basename "$OUT")"
cleanup() {
  if [ "${SG_KEEP_STAGE:-0}" = 1 ]; then
    echo "==> keeping build stage: $STAGE" >&2
  else
    rm -rf "$STAGE"
  fi
}
trap cleanup EXIT INT TERM

# Pixie's target profile is chosen before the long build. The injected IPA keeps the input
# executable's UUID, so the profile chosen from "$IN" is valid for "$OUT". A target without a
# profile fails closed: generic code-shape patching is a diagnostic library path (test-build.sh),
# not a release build. See docs/detailed/spotify-compatibility/spotify-compatibility-matrix.md.
if [ "$WITH_PIXIE" = 1 ]; then
  for pixie_tool in xcrun codesign; do
    command -v "$pixie_tool" >/dev/null 2>&1 || { echo "missing $pixie_tool for Pixie" >&2; exit 1; }
  done
  rm -f "$PIXIE_PROFILE"
  echo "==> selecting Pixie target for Spotify $SPOTIFY_VERSION"
  PIXIE_STATUS=0
  PIXIE_REASON="$(python3 "$PIXIE_TOOLS/select_target.py" "$IN" --profile-out "$PIXIE_PROFILE" 2>&1)" || PIXIE_STATUS=$?
  if [ "$PIXIE_STATUS" -ne 0 ]; then
    rm -f "$PIXIE_PROFILE"
    printf '%s\n' "$PIXIE_REASON" >&2
    if [ "$PIXIE_STATUS" = 3 ]; then
      echo "no Pixie target profile for Spotify $SPOTIFY_VERSION; refusing this unsupported target (generic patching is diagnostic only)" >&2
    else
      echo "Pixie target selection failed for Spotify $SPOTIFY_VERSION" >&2
    fi
    exit 1
  fi
  echo "    $PIXIE_REASON"
else
  echo "==> Pixie skipped (--no-pixie): this diagnostic IPA is not a complete Spotium v4 build" >&2
fi

# The flag table is generated rather than committed, so it always matches the IPA being built.
if [ ! -f "$ROOT/tweak/Sources/Shared/Flags/SGFlagList.m" ]; then
  echo "==> extracting the flag table (once, about 40 s)"
  "$ROOT/scripts/extract-flags.py" "$IN"
fi

echo "==> building tweak"
export THEOS
# Theos resolves its toolchain through `xcrun -sdk iphoneos`, which needs full Xcode. With only the
# Command Line Tools installed, name the tools directly instead.
if ! xcrun -sdk iphoneos --find clang >/dev/null 2>&1; then
  export TARGET_CC=clang TARGET_CXX=clang++ TARGET_LD=clang++ \
         TARGET_STRIP=strip TARGET_LIPO=lipo TARGET_CODESIGN_ALLOCATE=codesign_allocate TARGET_LIBTOOL=libtool
fi
# Theos builds its Swift support tools only at MAKELEVEL 0, and `make release` hands this script MAKELEVEL 1.
env -u MAKELEVEL gmake -C "$ROOT/tweak" clean package SG_UPDATE_CHANNEL=production SG_ENABLE_TESTING_RESOURCES=0 SG_DEVELOPMENT_PREVIEW="$DEV_PREVIEW" SG_DEVELOPMENT_PREVIEW_BUILD="$DEV_BUILD" >/dev/null
TWEAK_DEB="$(ls -t "$ROOT"/tweak/packages/*.deb | head -1)"
echo "    $TWEAK_DEB"

FILES=("$TWEAK_DEB")
[ "$WITH_FLEX" = 1 ] && FILES+=("$FLEX_DEB")

# The Live Activity (Shared/LiveActivity) draws in a widget extension of its own, and the Safari
# web extension opens Spotify links in the app.
EXT_DIR="$STAGE/extension"
unzip -p "$IN" "${APP_DIR}Info.plist" > "$STAGE/.info.plist"
xcrun --sdk iphoneos --find swiftc >/dev/null 2>&1 || {
  rm -f "$STAGE/.info.plist"
  echo "missing iPhoneOS swiftc for the required Live Activity extension; no IPA was written to $OUT" >&2
  exit 1
}
"$ROOT/scripts/build-extension.sh" "$STAGE/.info.plist" "$EXT_DIR"
FILES+=("$EXT_DIR/SpotifyGlassLiveActivity.appex")
xcrun --sdk iphoneos --find clang >/dev/null 2>&1 || {
  rm -f "$STAGE/.info.plist"
  echo "missing iPhoneOS clang for the required Safari extension; no IPA was written to $OUT" >&2
  exit 1
}
"$ROOT/scripts/build-safari-extension.sh" "$STAGE/.info.plist" "$EXT_DIR"
FILES+=("$EXT_DIR/SpotifyGlassLinks.appex")
rm -f "$STAGE/.info.plist"

# Spotify's widget reads what the app writes through App Group suites the re-signed IPA is not entitled
# to; this dylib, loaded by the app and by the widget, puts both on a group the signature does have.
echo "==> building the App Group shim"
GROUPS_DYLIB="$STAGE/SpotifyGlassAppGroups.dylib"
xcrun --sdk iphoneos clang -target arm64-apple-ios16.0 -dynamiclib -fobjc-arc -Os -framework Foundation -framework Security \
  -install_name @rpath/SpotifyGlassAppGroups.dylib -o "$GROUPS_DYLIB" "$ROOT/extension/AppGroups/AppGroups.m"
FILES+=("$GROUPS_DYLIB")

echo "==> injecting"
OVERLAY_PLIST="$ROOT/plist/liquid-glass.plist"
if [ "$DEV_PREVIEW" = 1 ]; then
  OVERLAY_PLIST="$STAGE/development-preview.plist"
  python3 - "$ROOT/plist/liquid-glass.plist" "$OVERLAY_PLIST" "$MOD_VERSION" "$DEV_BUILD" <<'PY'
import plistlib, sys
with open(sys.argv[1], "rb") as handle:
    data = plistlib.load(handle)
data["SpotiumDevelopmentPreview"] = True
major = sys.argv[3].split(".")[0]
family = "Spotium v%s" % major if major.isdigit() else "Spotium v4"
data["SpotiumBuildDesignation"] = "%s · Development Build %s — Development Preview (Alpha)" % (family, sys.argv[4])
data["SpotiumDevelopmentPreviewBuild"] = int(sys.argv[4])
with open(sys.argv[2], "wb") as handle:
    plistlib.dump(data, handle, fmt=plistlib.FMT_XML)
PY
fi
# -w drops the Watch app: its companion-app key would still name com.spotify.client and block the install.
cyan -i "$IN" -o "$WORK_OUT" -f "${FILES[@]}" -l "$OVERLAY_PLIST" ${BUNDLE_ID:+-b "$BUNDLE_ID"} ${NAME:+-n "$NAME"} ${ICON:+-k "$ICON"} -w -s --overwrite

echo "==> loading the App Group shim in the home screen widget"
WIDGET_BIN="${APP_DIR}PlugIns/WidgetExtension.appex/WidgetExtension"
if unzip -l "$WORK_OUT" "$WIDGET_BIN" >/dev/null 2>&1; then
  PATCH="$(mktemp -d)"
  unzip -q "$WORK_OUT" "$WIDGET_BIN" -d "$PATCH"
  "$ROOT/scripts/insert-dylib.py" "$PATCH/$WIDGET_BIN" @rpath/SpotifyGlassAppGroups.dylib
  # Fakesigned again with its own entitlements, the way cyan -s left it, for TrollStore.
  ldid -e "$PATCH/$WIDGET_BIN" > "$PATCH/ents.plist"
  ldid -S"$PATCH/ents.plist" "$PATCH/$WIDGET_BIN"
  WORK_OUT_ABS="$(cd "$(dirname "$WORK_OUT")" && pwd)/$(basename "$WORK_OUT")"
  (cd "$PATCH" && zip -q "$WORK_OUT_ABS" "$WIDGET_BIN")
  rm -rf "$PATCH"
else
  echo "    no WidgetExtension.appex in this IPA"
fi

echo "==> adding the alternate app icons"
if [ -n "$ICON_PY" ]; then
  "$ICON_PY" "$ROOT/scripts/app-icons.py" "$WORK_OUT" --icons "$ROOT/icons" || { echo "could not add the alternate app icons" >&2; exit 1; }
else
  echo "    no icons folder in this build"
fi

echo "==> adding the Live Activity intents to Spotify's App Intents metadata"
"$ROOT/scripts/merge-appintents.py" "$WORK_OUT" "$APP_DIR" "$EXT_DIR/app/Metadata.appintents"

if [ "$WITH_PIXIE" = 1 ]; then
  echo "==> applying Pixie to Spotify $SPOTIFY_VERSION"
  PIXIE_OUT="$STAGE/pixie-out.ipa"
  if ! env PIXIE_TARGET_PROFILE="$PIXIE_PROFILE" python3 "$ROOT/scripts/pixie-build.py" "$WORK_OUT" --output "$PIXIE_OUT" > "$PIXIE_LOG"; then
    cat "$PIXIE_LOG" >&2 || true
    echo "Pixie could not be applied; no IPA was written to $OUT" >&2
    exit 1
  fi
  mv -f "$PIXIE_OUT" "$WORK_OUT"
  if ! python3 "$ROOT/scripts/pixie-report.py" "$PIXIE_LOG" --input-sha256 "$INPUT_SHA256" -o "$PIXIE_REPORT"; then
    echo "Pixie build report could not be read; no IPA was written to $OUT" >&2
    exit 1
  fi
  echo "==> verifying Pixie"
  if ! python3 "$ROOT/scripts/verify-pixie.py" "$WORK_OUT" --report "$PIXIE_REPORT"; then
    echo "Pixie verification failed; no IPA was written to $OUT" >&2
    exit 1
  fi
fi

# Deterministic final checks before the output is published under its final name.
echo "==> verifying final IPA"
VERIFY_ARGS=(--expected-bundle-id "${BUNDLE_ID:-com.spotify.client}" --report "$STAGE/verify-ipa-report.json")
if [ "$WITH_PIXIE" = 1 ]; then
  VERIFY_ARGS+=(--require-pixie)
else
  VERIFY_ARGS+=(--no-pixie)
fi
VERIFY_STATUS=0
python3 "$ROOT/scripts/verify-ipa.py" "$WORK_OUT" "${VERIFY_ARGS[@]}" || VERIFY_STATUS=$?
if [ "$VERIFY_STATUS" -ne 0 ]; then
  echo "final IPA verification failed (status $VERIFY_STATUS); no IPA was written to $OUT" >&2
  exit "$VERIFY_STATUS"
fi
if [ "$DEV_PREVIEW" = 1 ]; then
  unzip -p "$WORK_OUT" "${APP_DIR}Info.plist" > "$STAGE/dev-info.plist"
  if [ "$(plutil -extract SpotiumDevelopmentPreview raw -o - "$STAGE/dev-info.plist" 2>/dev/null)" != "true" ]; then
    echo "development preview metadata is missing from the built Info.plist; no IPA was written to $OUT" >&2
    exit 1
  fi
  if ! plutil -extract SpotiumBuildDesignation raw -o - "$STAGE/dev-info.plist" 2>/dev/null | grep -q 'Development Preview (Alpha)'; then
    echo "development preview designation is missing from the built Info.plist; no IPA was written to $OUT" >&2
    exit 1
  fi
  if [ "$(plutil -extract SpotiumDevelopmentPreviewBuild raw -o - "$STAGE/dev-info.plist" 2>/dev/null)" != "$DEV_BUILD" ]; then
    echo "development preview build number is missing from the built Info.plist; no IPA was written to $OUT" >&2
    exit 1
  fi
fi
if ! sh "$ROOT/scripts/check-publishable.sh" "$IN" "$INPUT_SHA256" "$WORK_OUT"; then
  exit 1
fi
mv -f "$WORK_OUT" "$OUT"
echo "==> done: $OUT"
echo "    size $(wc -c < "$OUT" | tr -d ' ') bytes"
echo "    sha256 $(sha256_file "$OUT")"
echo "    input sha256 $INPUT_SHA256"
[ "$INSTALL" = 1 ] && exec "$ROOT/scripts/install.sh" "$OUT"
exit 0
