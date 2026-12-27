#!/usr/bin/env python3
"""Static source checks for the iOS 18 Redesigned UI compatibility layer.

These checks prove source wiring and absence of older blockers. They are not runtime evidence;
harness/compat/capabilities_host.m and harness/compat/compat_sim.m provide host and simulator
checks, and device testing with Spotify 9.2.4 remains a separate requirement.
"""
from __future__ import annotations

from pathlib import Path
import plistlib
import sys

ROOT = Path(__file__).resolve().parents[2]
SOURCES = ROOT / "tweak" / "Sources"
failures = 0


def read(path: Path) -> str:
    return path.read_text(encoding="utf-8")


def check(ok: bool, label: str) -> None:
    global failures
    if ok:
        print(f"ok   {label}")
    else:
        failures += 1
        print(f"FAIL {label}")


def has(key: str, text: str, needle: str, label: str | None = None) -> None:
    check(needle in text, label or f"{key} has {needle!r}")


def lacks(key: str, text: str, needle: str, label: str | None = None) -> None:
    check(needle not in text, label or f"{key} does not have {needle!r}")


def main() -> int:
    capabilities = read(SOURCES / "Core/SGCapabilities.h")
    has("SGCapabilities.h", capabilities, "static inline BOOL SGLiquidGlassAvailable")
    has("SGCapabilities.h", capabilities, "static inline BOOL SGTintedLiquidGlassAvailable")
    has("SGCapabilities.h", capabilities, "static inline BOOL SGLiquidGlassScrollEdgeAvailable")
    has("SGCapabilities.h", capabilities, "static inline SGGlassMaterial SGGlassMaterialFor")
    has("SGCapabilities.h", capabilities, "static inline BOOL SGRedesignSupportedOnVersion")
    has("SGCapabilities.h", capabilities, 'NSClassFromString(@"UIGlassEffect")')
    has("SGCapabilities.h", capabilities, "respondsToSelector:NSSelectorFromString(@\"effectWithStyle:\")")
    has("SGCapabilities.h", capabilities, "instancesRespondToSelector:NSSelectorFromString(@\"setTintColor:\")")
    has("SGCapabilities.h", capabilities, 'NSClassFromString(@"UIScrollView")')
    has("SGCapabilities.h", capabilities, 'NSClassFromString(@"UIScrollEdgeEffectStyle")')
    has("SGCapabilities.h", capabilities, 'NSSelectorFromString(@"topEdgeEffect")')
    has("SGCapabilities.h", capabilities, 'NSSelectorFromString(@"softStyle")')
    lacks("SGCapabilities.h", capabilities, "#import <UIKit/UIKit.h>", "SGCapabilities.h stays Foundation-only")
    check("SGLiquidGlassAvailable" in read(SOURCES / "Core/SGGlass.m"), "SGGlass.m uses centralized Liquid Glass detection")
    has("Core/SGCore.h", read(SOURCES / "Core/SGCore.h"), '#import "SGCapabilities.h"')

    uimode_m = read(SOURCES / "Core/SGUIMode.m")
    uimode_h = read(SOURCES / "Core/SGUIMode.h")
    has("SGUIMode.m", uimode_m, "if (@available(iOS 18.0, *)) return YES;")
    lacks("SGUIMode.m", uimode_m, "@available(iOS 26", "SGUIMode.m no longer gates the redesign at iOS 26")
    has("SGUIMode.h", uimode_h, '#define SGKeyRedesignUntested @"spotifyglass.redesign.untested"')
    has("SGUIMode.m", uimode_m, "removeObjectForKey:SGKeyRedesignUntested")
    has("SGUIMode.m", uimode_m, "SGRedesignAvailable() && SGFlag(SGKeyRedesign, NO)")
    has("SGUIMode.m", uimode_m, "the redesign needs iOS 18")
    lacks("SGUIMode.m", uimode_m, "the redesign needs iOS 26", "SGUIMode.m log text is updated for iOS 18")

    pages = read(SOURCES / "App/Pages.m")
    has("Pages.m", pages, '@"Needs iOS 18"')
    lacks("Pages.m", pages, "Needs iOS 26")
    has("Pages.m", pages, "The redesign needs iOS 18 or later.")
    lacks("Pages.m", pages, "The redesign is built on Liquid Glass", "Pages.m unavailable alert no longer claims Liquid Glass is required")
    lacks("Pages.m", pages, '@"Liquid Glass"', "Pages.m has no Liquid Glass-specific settings rows")
    appearance_settings = read(SOURCES / "Redesigned/Kit/SGRAppearanceSettings.m")
    lacks("SGRAppearanceSettings.m", appearance_settings.lower(), "liquid glass", "Redesign appearance page has no Liquid Glass-specific rows")
    lacks("SGRAppearanceSettings.m", appearance_settings.lower(), "glass", "Redesign appearance page keeps only its non-glass settings")

    tour = read(SOURCES / "App/Onboarding/Tour.m")
    has("Tour.m", tour, "Needs iOS 18.")
    lacks("Tour.m", tour, "Needs iOS 26")
    has("Tour.m", tour, "SGRGlassButtonConfiguration(YES, SGGreen())")
    has("Tour.m", tour, "BOOL redesignAvailable = SGRedesignAvailable();")

    env = read(SOURCES / "App/Onboarding/EnvironmentWarning.m")
    has("EnvironmentWarning.m", env, "SGLiquidGlassAvailable() && SGRedesignedUIStored() && infoTrue(info, @\"UIDesignRequiresCompatibility\")")
    has("EnvironmentWarning.m", env, "on iOS 26 and newer the redesign's Liquid Glass controls and tab bar")
    check(env.count("showNotice(") == 2, "EnvironmentWarning.m keeps one alert path (definition + warning call)")

    search = read(SOURCES / "Redesigned/Search/SearchCards.x")
    has("SearchCards.x", search, "SGRGlassCurrentLook() == SGRGlassLookLiquid && SGTintedLiquidGlassAvailable()")
    has("SearchCards.x", search, "SGGlassTintedEffect(")
    lacks("SearchCards.x", search, "@available(iOS 26", "SearchCards.x has no scattered iOS 26 check")
    lacks("SearchCards.x", search, "UIGlassEffect", "SearchCards.x uses the centralized tinted effect helper")
    has("SearchCards.x", search, "the card is the colour alone", "SearchCards.x keeps the colour-only iOS 18 fallback")

    karaoke = read(SOURCES / "Redesigned/Lyrics/SGRKaraokeView.m")
    has("SGRKaraokeView.m", karaoke, "SGRGlassButtonConfiguration(NO, SGRSolidGlassFill())")
    lacks("SGRKaraokeView.m", karaoke, "@available(iOS 26", "SGRKaraokeView.m has no scattered iOS 26 check")

    glass_m = read(SOURCES / "Core/SGGlass.m")
    has("SGGlass.m", glass_m, "UIBlurEffectStyleSystemChromeMaterialDark")
    has("SGGlass.m", glass_m, "UIGlassEffect *effect = [UIGlassEffect effectWithStyle:UIGlassEffectStyleClear];")
    has("SGGlass.m", glass_m, "if (!SGLiquidGlassEnabled() || !SGTintedLiquidGlassAvailable()) return nil;",
        "tinted Liquid Glass requires both the master switch and system support")
    has("SGGlass.m", glass_m, "void SGSoftenScrollEdge(UIScrollView *scrollView)")
    has("SGGlass.m", glass_m, "if (!scrollView || !scrollView.window || !SGLiquidGlassScrollEdgeAvailable()) return;")
    check("@available(iOS 26" in glass_m, "SGGlass.m keeps compile-time guards around iOS 26 APIs")

    sgr_glass_m = read(SOURCES / "Redesigned/Kit/SGRGlass.m")
    sgr_glass_h = read(SOURCES / "Redesigned/Kit/SGRGlass.h")
    for needle in ("SGRGlassLookLiquid", "SGRGlassLookBlur", "SGRGlassLookSolid", "SGRGlassCurrentLook",
                   "SGRTabBarFallbackAppearance", "SGRTabBarFallbackAppearanceForReduceTransparency",
                   "SGRGlassButtonConfiguration"):
        has("SGRGlass.h", sgr_glass_h, needle)
    has("SGRGlass.m", sgr_glass_m, "SGGlassMaterialFor(SGLiquidGlassEnabled(), SGRReduceTransparency())")
    has("SGRGlass.m", sgr_glass_m, "if (SGLiquidGlassEnabled()) return nil;")
    has("SGRGlass.m", sgr_glass_m, "UIBlurEffectStyleSystemChromeMaterialDark")
    has("SGRGlass.m", sgr_glass_m, "UIBlurEffectStyleSystemThinMaterialDark")
    has("SGRGlass.m", sgr_glass_m, "configureWithOpaqueBackground")
    has("SGRGlass.m", sgr_glass_m, "appearance.backgroundEffect = nil;")
    has("SGRGlass.m", sgr_glass_m, "SGRTabBarFallbackAppearanceForReduceTransparency(SGRReduceTransparency())")
    transition_src = read(SOURCES / "Redesigned/NowPlayingBar/BarTransition.x")
    has("BarTransition.x", transition_src, "if (!effect) effect = SGGlassEffect();", "BarTransition.x falls back to SGGlassEffect when a copied pane has no effect")
    tabbar_build = read(ROOT / "harness/tabbar/build.sh")
    has("harness/tabbar/build.sh", tabbar_build, "BarTransition.x", "tabbar harness builds BarTransition.x for the verify path")
    has("SGRGlass.m", sgr_glass_m, "if (SGLiquidGlassEnabled()) {")
    has("SGRGlass.m", sgr_glass_m, "return prominent ? [UIButtonConfiguration prominentGlassButtonConfiguration]")
    has("SGRGlass.m", sgr_glass_m, "[UIButtonConfiguration filledButtonConfiguration]")
    has("SGRGlass.m", sgr_glass_m, "config.cornerStyle = UIButtonConfigurationCornerStyleCapsule;")

    glass_design = read(SOURCES / "Redesigned/Kit/SGRGlassDesign.x")
    has("SGRGlassDesign.x", glass_design, "%group SGRLiquidGlassNavigationBar")
    has("SGRGlassDesign.x", glass_design, "if (SGLiquidGlassAvailable()) %init(SGRLiquidGlassNavigationBar);")
    has("SGRGlassDesign.x", glass_design, "return SGLiquidGlassSpotifyEnabled();", "navigation bar hook answers from the stored Liquid Glass switches")
    has("SGRGlassDesign.x", glass_design, "if (!SGRedesignedUI()) return;")
    has("SGRGlassDesign.x", glass_design, "SGRedesignForceFlags(@\"glass design\"")
    lacks("SGRGlassDesign.x", glass_design, "@available(iOS 26", "SGRGlassDesign.x gates only the Liquid Glass class hook by capability")

    transition = read(SOURCES / "Shared/Navigation/PageTransition.x")
    has("PageTransition.x", transition, "SGLiquidGlassSpotifyEnabled() && [page respondsToSelector:@selector(prefersLiquidGlassNavigationBar)]")

    tabbar = read(SOURCES / "Redesigned/Navbar/TabBar.x")
    has("TabBar.x", tabbar, "UITabBarAppearance *fallback = SGRTabBarFallbackAppearance();")
    has("TabBar.x", tabbar, "bar.standardAppearance = fallback;")
    has("TabBar.x", tabbar, "bar.scrollEdgeAppearance = fallback;")
    has("TabBar.x", tabbar, "if (!SGLiquidGlassEnabled()) {", "tab bar room follows the Liquid Glass master switch")
    has("TabBar.x", tabbar, "restoresStockBar", "glass tab bar off restores Spotify's own tab bar")
    has("TabBar.x", tabbar, "SGRTabBarFallbackAppearance, Redesigned/Kit/SGRGlass.m")
    latter = read(SOURCES / "Redesigned/NowPlayingBar/NowPlayingBar.x")
    has("NowPlayingBar.x", latter, "if (!SGLiquidGlassNowPlayingEnabled()) {", "now playing bar glass follows its own switch")
    glass_m = read(SOURCES / "Core/SGGlass.m")
    for key in ("spotifyglass.appearance.liquidGlass", "spotifyglass.appearance.glassSpotify",
                "spotifyglass.appearance.glassTabBar", "spotifyglass.appearance.glassNowPlaying"):
        has("SGGlass.m", glass_m, f'@\"{key}\"')

    for rel, layer_gate in (("Redesigned/Kit/SGREdgeEffect.x", "SGRedesignedUI"),
                            ("Native/Appearance/EdgeEffect.x", "SGNativeUI")):
        text = read(SOURCES / rel)
        has(rel, text, "SGSoftenScrollEdge(self);")
        has(rel, text, f"if (!{layer_gate}()) return;")
        has(rel, text, "if (!SGLiquidGlassScrollEdgeAvailable()) return;")
        lacks(rel, text, "@available(iOS 26", f"{rel} has no scattered iOS 26 check")

    # Engine-level glass constructs must be centralized, not duplicated in screens.
    for rel in ("Redesigned/Search/SearchCards.x", "Redesigned/Kit/SGRGlassDesign.x",
                "App/Onboarding/Tour.m", "Redesigned/Lyrics/SGRKaraokeView.m", "Shared/Navigation/PageTransition.x"):
        text = read(SOURCES / rel)
        for api in ("effectWithStyle:UIGlassEffectStyleClear", "prominentGlassButtonConfiguration", "glassButtonConfiguration"):
            lacks(rel, text, api, f"{rel} does not call {api} directly")

    # Existing glass consumers keep using the shared fallback factory.
    for rel in ("Redesigned/NowPlayingBar/NowPlayingBar.x", "Redesigned/NowPlayingBar/BarTransition.x",
                "Redesigned/Navbar/SearchField.x", "Redesigned/Lyrics/LyricsPage.x",
                "Redesigned/Player/PlayerHeader.x", "Redesigned/Kit/SGRActionRow.m",
                "Redesigned/Playlist/PlaylistHeader.x", "Redesigned/Search/SearchCards.x",
                "Redesigned/Lyrics/SGRKaraokeView.m", "App/Onboarding/Tour.m"):
        text = read(SOURCES / rel)
        helper = any(name in text for name in ("SGGlassFor", "SGGlassAt", "SGGlassEffect", "SGGlassTintedEffect",
                                               "SGRGlassInside", "SGRGlassCapsuleInside", "SGRGlassButtonConfiguration"))
        check(helper, f"{rel} draws through the shared glass helpers")
        lacks(rel, text, "@available(iOS 26", f"{rel} has no local iOS 26 availability branch")

    # Apple-silicon Mac compatibility (Designed for iPad). Static/plist checks only.
    overlay = plistlib.loads((ROOT / "plist" / "liquid-glass.plist").read_bytes())
    check(overlay.get("UIRequiresFullScreen") is False, "overlay allows resizable iPad windows on Mac")
    check(overlay.get("UIApplicationSupportsIndirectInputEvents") is True, "overlay enables pointer and trackpad indirect input")
    check(overlay.get("UIDeviceFamily") == [1, 2], "overlay keeps iPhone and iPad device families")
    ipad_orientations = {"UIInterfaceOrientationPortrait", "UIInterfaceOrientationPortraitUpsideDown",
                         "UIInterfaceOrientationLandscapeLeft", "UIInterfaceOrientationLandscapeRight"}
    check(set(overlay.get("UISupportedInterfaceOrientations~ipad") or []) == ipad_orientations,
          "overlay keeps all four iPad orientations")
    minimum = overlay.get("LSMinimumSystemVersion")
    check(isinstance(minimum, str) and tuple(int(part) for part in minimum.split(".")[:2]) >= (11, 0),
          "overlay sets a macOS minimum system version at or above 11.0")
    ext_info = plistlib.loads((ROOT / "extension" / "LiveActivity" / "Info.plist").read_bytes())
    check(ext_info.get("UIDeviceFamily") == [1, 2], "Live Activity extension Info.plist keeps iPhone and iPad families")

    for needle in ("SGDesignedForIPadOnMacFromFlags", "SGDesignedForIPadOnMac", "isiOSAppOnMac", "isMacCatalystApp"):
        has("SGCapabilities.h", capabilities, needle)
    player_landscape = read(SOURCES / "Redesigned/Player/PlayerLandscape.m")
    has("PlayerLandscape.m", player_landscape, "phoneLandscapeAvailable")
    has("PlayerLandscape.m", player_landscape, "return !SGDesignedForIPadOnMac();")
    has("PlayerLandscape.m", player_landscape, "if (!phoneLandscapeAvailable()) show = NO;")
    has("PlayerLandscape.m", player_landscape, "if (!SGRedesignedUI() || !phoneLandscapeAvailable()) return;")
    lacks("PlayerLandscape.m", player_landscape, "UIUserInterfaceIdiomPad", "iPad keeps its existing landscape lyrics behaviour")
    field = read(SOURCES / "Redesigned/Kit/SGRField.m")
    has("SGRField.m", field, "screenFallbackSize")
    lacks("SGRField.m", field, "874", "SGRField.m has no iPhone-only 874 pt fallback height")
    lacks("SGRField.m", field, "402", "SGRField.m has no iPhone-only 402 pt fallback width")
    has("Pages.m", pages, "if (!SGDesignedForIPadOnMac()) {\n            [display addObjectsFromArray:@[landscape, autoHide]];")
    lacks("Pages.m", pages, "userInterfaceIdiom != UIUserInterfaceIdiomPad", "Pages.m keeps landscape rows on iPad")
    has("Pages.m", pages, "if (!SGDesignedForIPadOnMac()) [more addObject:SGLockScreenLyricsRow()];")
    has("Pages.m", pages, "if (!SGDesignedForIPadOnMac()) [playerRows addObject:SGWithSymbol(gameMode, @\"gamecontroller\")];")
    has("Pages.m", pages, "if (!SGDesignedForIPadOnMac()) {\n        [pages addObject:SGWithSymbol(SGPageRow(@\"Lock screen widget\"")
    has("Pages.m", pages, "if (!SGDesignedForIPadOnMac()) {\n        [playerRows addObject:SGWithSymbol(SGPageRow(@\"AirPods gestures\"")
    has("Pages.m", pages, "if (!SGDesignedForIPadOnMac()) {\n        SGModRow *vibrations")
    mod_settings = read(SOURCES / "App/ModSettings.x")
    has("ModSettings.x", mod_settings, "if (!SGDesignedForIPadOnMac()) [parts addObject:lockScreen];")
    has("ModSettings.x", mod_settings, "if (!SGDesignedForIPadOnMac()) {\n            SGModRow *liveActivity")
    live = read(SOURCES / "Shared/LiveActivity/LiveActivity.x")
    has("LiveActivity.x", live, "if (SGDesignedForIPadOnMac()) return NO;\n    if (@available(iOS 17.0, *)) {\n        Class bridge = NSClassFromString(@\"SGLiveActivityBridge\");")
    has("LiveActivity.x", live, "if (SGDesignedForIPadOnMac()) {\n            SGLog(@\"live activity: unavailable on Mac\");")
    has("LiveActivity.x", live, "if (SGDesignedForIPadOnMac()) return;\n        BOOL on = SGFlag(SGKeyLiveActivity, NO);")
    build_extension = read(ROOT / "scripts/build-extension.sh")
    has("build-extension.sh", build_extension, "-Xlinker -weak_framework -Xlinker ActivityKit")
    has("LiveActivity.h", read(SOURCES / "Shared/LiveActivity/LiveActivity.h"), "NO\n// on Designed for iPad on Mac")
    has("LiveActivitySettings.m", read(SOURCES / "Shared/LiveActivity/LiveActivitySettings.m"), "Live Activities are not available on Mac.")
    extension_widget = read(ROOT / "extension/LiveActivity/LiveActivityWidget.swift")
    has("LiveActivityWidget.swift", extension_widget, "if ProcessInfo.processInfo.isiOSAppOnMac {")
    has("LiveActivityWidget.swift", extension_widget, "struct SGMacWidgetBundle: WidgetBundle")
    check("struct SGLiveActivityBundle: WidgetBundle" in extension_widget and
          "@main\nstruct SGLiveActivityBundle" not in extension_widget,
          "Live Activity extension uses a Mac-safe main entry, not an unconditional @main bundle")
    has("EnvironmentWarning.m", env, "if (!SGDesignedForIPadOnMac()) {")
    feedback = read(SOURCES / "Shared/Haptics/SGFeedback.m")
    has("SGFeedback.m", feedback, "if (SGDesignedForIPadOnMac() || !SGEnabled(SGKeyControlHaptics)) return;")
    music_haptics = read(SOURCES / "Shared/Haptics/MusicHaptics.x")
    has("MusicHaptics.x", music_haptics, "if (SGDesignedForIPadOnMac()) {\n        SGLog(@\"music haptics: unavailable on Mac\");")
    has("MusicHaptics.x", music_haptics, "if (SGDesignedForIPadOnMac() || !sg_wake) return;")
    look_pages = read(SOURCES / "App/LookPages.m")
    has("LookPages.m", look_pages, "Vibrations are not available on Mac.")
    has("LookPages.m", look_pages, "Lock-screen lyrics are not available on Mac.")
    player_settings = read(SOURCES / "Shared/Player/PlayerSettings.m")
    has("PlayerSettings.m", player_settings, "Lock screen widget settings are not available on Mac.")
    lock_lyrics = read(SOURCES / "Shared/LockScreenLyrics/LockScreenLyrics.x")
    has("LockScreenLyrics.x", lock_lyrics, "void SGLockScreenLyricsSettingsChanged(void) {\n    if (SGDesignedForIPadOnMac()) return;")
    has("LockScreenLyrics.x", lock_lyrics, "%ctor {\n    if (SGDesignedForIPadOnMac()) {\n        SGLog(@\"lock screen lyrics: unavailable on Mac\");")
    lock_artwork = read(SOURCES / "Shared/LockScreenArtwork/LockScreenArtwork.x")
    has("LockScreenArtwork.x", lock_artwork, "%ctor {\n    if (SGDesignedForIPadOnMac()) {")
    has("LockScreenArtworkSettings.m", read(SOURCES / "Shared/LockScreenArtwork/LockScreenArtworkSettings.m"),
        "if (SGDesignedForIPadOnMac()) return @[];")
    game_mode = read(SOURCES / "Shared/Player/GameMode.x")
    has("GameMode.x", game_mode, "%ctor {\n    if (SGDesignedForIPadOnMac()) {")
    has("GameMode.x", game_mode, "void SGGameModeSettingsChanged(void) {\n    if (SGDesignedForIPadOnMac()) return;")
    has("SGWorkshopCatalog.m", read(SOURCES / "Shared/Workshop/SGWorkshopCatalog.m"),
        "if (!SGDesignedForIPadOnMac()) [self registerAdapter:[SGWorkshopLockScreenAdapter new]];")
    head = read(SOURCES / "Shared/HeadGestures/HeadGestures.x")
    has("HeadGestures.x", head, "%ctor {\n    if (SGDesignedForIPadOnMac()) return;")
    has("HeadGestures.x", head, "if (SGDesignedForIPadOnMac()) return NO;")
    has("HeadGestures.x", head, '@"Not available on Mac"')
    head_settings = read(SOURCES / "Shared/HeadGestures/HeadGesturesSettings.m")
    has("HeadGesturesSettings.m", head_settings, "AirPods gestures are not available on Mac.")
    has("HeadGesturesSettings.m", head_settings, "This device cannot read the motion of headphones.")
    backup = read(SOURCES / "App/About/Backup.m")
    has("Backup.m", backup, "sheet.popoverPresentationController.sourceRect")
    has("SGRKaraokeView.m", karaoke, "UIView *anchor = weakSelf ?: top.view;")
    has("SGRKaraokeView.m", karaoke, "share.popoverPresentationController.permittedArrowDirections = weakSelf ? UIPopoverArrowDirectionAny : 0;")
    page_style = read(SOURCES / "Settings/SGPageStyle.m")
    has("SGPageStyle.m", page_style, "kReadablePageWidth = 700")
    has("SGPageStyle.m", page_style, "UIUserInterfaceSizeClassRegular")
    has("SGPageStyle.m", page_style, "table.frame = CGRectMake(x, CGRectGetMinY(frame), width, CGRectGetHeight(frame));")
    has("SGPageStyle.m", page_style, "objc_getAssociatedObject(table, &kSGPageConstrainedKey)")
    has("SGPageStyle.m", page_style, "table.frame = CGRectMake(0, CGRectGetMinY(frame), available, CGRectGetHeight(frame));")
    has("SGPage.m", read(SOURCES / "Settings/SGPage.m"), "SGConstrainWidePage(self);")
    tab_bar = read(SOURCES / "Redesigned/Navbar/TabBar.x")
    has("TabBar.x", tab_bar,
        "CGFloat room = compact ? MAX(0, ceil(height - kStockRow - inset)) : MAX(0, ceil(height - stock));")
    verify_ipa = read(ROOT / "scripts/verify-ipa.py")
    for needle in ("validate_mac_compat", "plist.mac_compat", "UIRequiresFullScreen",
                   "UIApplicationSupportsIndirectInputEvents", "LSMinimumSystemVersion"):
        has("verify-ipa.py", verify_ipa, needle)

    if failures:
        print(f"compat static checks: {failures} failed")
        return 1
    print("compat static checks: OK")
    return 0


if __name__ == "__main__":
    sys.exit(main())
