#!/usr/bin/env python3
"""Static source checks for the iOS 18 Redesigned UI compatibility layer.

These checks prove source wiring and absence of older blockers. They are not runtime evidence;
harness/compat/capabilities_host.m and harness/compat/compat_sim.m provide host and simulator
checks, and device testing with Spotify 9.2.4 remains a separate requirement.
"""
from __future__ import annotations

from pathlib import Path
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
    has("SGGlass.m", glass_m, "if (!SGTintedLiquidGlassAvailable()) return nil;")
    has("SGGlass.m", glass_m, "void SGSoftenScrollEdge(UIScrollView *scrollView)")
    has("SGGlass.m", glass_m, "if (!scrollView || !scrollView.window || !SGLiquidGlassScrollEdgeAvailable()) return;")
    check("@available(iOS 26" in glass_m, "SGGlass.m keeps compile-time guards around iOS 26 APIs")

    sgr_glass_m = read(SOURCES / "Redesigned/Kit/SGRGlass.m")
    sgr_glass_h = read(SOURCES / "Redesigned/Kit/SGRGlass.h")
    for needle in ("SGRGlassLookLiquid", "SGRGlassLookBlur", "SGRGlassLookSolid", "SGRGlassCurrentLook",
                   "SGRTabBarFallbackAppearance", "SGRTabBarFallbackAppearanceForReduceTransparency",
                   "SGRGlassButtonConfiguration"):
        has("SGRGlass.h", sgr_glass_h, needle)
    has("SGRGlass.m", sgr_glass_m, "SGGlassMaterialFor(SGLiquidGlassAvailable(), SGRReduceTransparency())")
    has("SGRGlass.m", sgr_glass_m, "SGLiquidGlassAvailable()) return nil;")
    has("SGRGlass.m", sgr_glass_m, "UIBlurEffectStyleSystemChromeMaterialDark")
    has("SGRGlass.m", sgr_glass_m, "UIBlurEffectStyleSystemThinMaterialDark")
    has("SGRGlass.m", sgr_glass_m, "configureWithOpaqueBackground")
    has("SGRGlass.m", sgr_glass_m, "appearance.backgroundEffect = nil;")
    has("SGRGlass.m", sgr_glass_m, "SGRTabBarFallbackAppearanceForReduceTransparency(SGRReduceTransparency())")
    transition_src = read(SOURCES / "Redesigned/NowPlayingBar/BarTransition.x")
    has("BarTransition.x", transition_src, "if (!effect) effect = SGGlassEffect();", "BarTransition.x falls back to SGGlassEffect when a copied pane has no effect")
    tabbar_build = read(ROOT / "harness/tabbar/build.sh")
    has("harness/tabbar/build.sh", tabbar_build, "BarTransition.x", "tabbar harness builds BarTransition.x for the verify path")
    has("SGRGlass.m", sgr_glass_m, "if (SGLiquidGlassAvailable()) {")
    has("SGRGlass.m", sgr_glass_m, "return prominent ? [UIButtonConfiguration prominentGlassButtonConfiguration]")
    has("SGRGlass.m", sgr_glass_m, "[UIButtonConfiguration filledButtonConfiguration]")
    has("SGRGlass.m", sgr_glass_m, "config.cornerStyle = UIButtonConfigurationCornerStyleCapsule;")

    glass_design = read(SOURCES / "Redesigned/Kit/SGRGlassDesign.x")
    has("SGRGlassDesign.x", glass_design, "%group SGRLiquidGlassNavigationBar")
    has("SGRGlassDesign.x", glass_design, "if (SGLiquidGlassAvailable()) %init(SGRLiquidGlassNavigationBar);")
    has("SGRGlassDesign.x", glass_design, "if (!SGRedesignedUI()) return;")
    has("SGRGlassDesign.x", glass_design, "SGRedesignForceFlags(@\"glass design\"")
    lacks("SGRGlassDesign.x", glass_design, "@available(iOS 26", "SGRGlassDesign.x gates only the Liquid Glass class hook by capability")

    transition = read(SOURCES / "Shared/Navigation/PageTransition.x")
    has("PageTransition.x", transition, "SGLiquidGlassAvailable() && [page respondsToSelector:@selector(prefersLiquidGlassNavigationBar)]")

    tabbar = read(SOURCES / "Redesigned/Navbar/TabBar.x")
    has("TabBar.x", tabbar, "UITabBarAppearance *fallback = SGRTabBarFallbackAppearance();")
    has("TabBar.x", tabbar, "bar.standardAppearance = fallback;")
    has("TabBar.x", tabbar, "bar.scrollEdgeAppearance = fallback;")
    has("TabBar.x", tabbar, "if (!SGLiquidGlassAvailable()) return;")
    has("TabBar.x", tabbar, "SGRTabBarFallbackAppearance, Redesigned/Kit/SGRGlass.m")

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

    if failures:
        print(f"compat static checks: {failures} failed")
        return 1
    print("compat static checks: OK")
    return 0


if __name__ == "__main__":
    sys.exit(main())
