// Runtime capability detection shared by both looks. The checks ask the classes and selectors that
// actually exist on the running system, not only a version number. The helpers are inline so host
// tests can compile this header without UIKit; harness/compat also runs them on real iOS 17/18/26
// simulator runtimes.
#import <Foundation/Foundation.h>

// Liquid Glass: iOS 26's UIGlassEffect and its +effectWithStyle: factory; tinted clear glass also
// needs -setTintColor:.
static inline BOOL SGGlassEffectClassAvailable(Class effectClass) {
    return effectClass != Nil && [effectClass respondsToSelector:NSSelectorFromString(@"effectWithStyle:")];
}

static inline BOOL SGGlassTintedEffectClassAvailable(Class effectClass) {
    return SGGlassEffectClassAvailable(effectClass)
        && [effectClass instancesRespondToSelector:NSSelectorFromString(@"setTintColor:")];
}

static inline BOOL SGLiquidGlassAvailable(void) {
    return SGGlassEffectClassAvailable(NSClassFromString(@"UIGlassEffect"));
}

static inline BOOL SGTintedLiquidGlassAvailable(void) {
    return SGGlassTintedEffectClassAvailable(NSClassFromString(@"UIGlassEffect"));
}

// Soft scroll edge styling: UIScrollView.topEdgeEffect and UIScrollEdgeEffectStyle.softStyle.
static inline BOOL SGScrollEdgeEffectClassAvailable(Class scrollViewClass, Class styleClass) {
    return scrollViewClass != Nil && styleClass != Nil
        && [scrollViewClass instancesRespondToSelector:NSSelectorFromString(@"topEdgeEffect")]
        && [styleClass respondsToSelector:NSSelectorFromString(@"softStyle")];
}

static inline BOOL SGLiquidGlassScrollEdgeAvailable(void) {
    return SGScrollEdgeEffectClassAvailable(NSClassFromString(@"UIScrollView"), NSClassFromString(@"UIScrollEdgeEffectStyle"));
}

// How a glass-shaped surface is drawn: Liquid Glass, the dark system material blur used on
// iOS 18, or a solid fill when Reduce Transparency is on.
typedef NS_ENUM(NSInteger, SGGlassMaterial) {
    SGGlassMaterialLiquid,
    SGGlassMaterialBlur,
    SGGlassMaterialSolid,
};

static inline SGGlassMaterial SGGlassMaterialFor(BOOL liquidGlassAvailable, BOOL reduceTransparency) {
    if (reduceTransparency) return SGGlassMaterialSolid;
    return liquidGlassAvailable ? SGGlassMaterialLiquid : SGGlassMaterialBlur;
}

// Redesign policy floor: iOS 18.0 and newer. Core/SGUIMode.m's SGRedesignAvailable() enforces it
// with @available(iOS 18.0, *); this keeps the same floor testable on the host.
static inline BOOL SGRedesignSupportedOnVersion(NSOperatingSystemVersion version) {
    return version.majorVersion >= 18;
}

// Designed for iPad on an Apple-silicon Mac: ProcessInfo reports isiOSAppOnMac only for an iOS app
// running in the Mac compatibility environment. isMacCatalystApp is also true for Mac Catalyst
// builds, so require isiOSAppOnMac and not Catalyst. The flags form is host-testable.
static inline BOOL SGDesignedForIPadOnMacFromFlags(BOOL isMacCatalystApp, BOOL isiOSAppOnMac) {
    return isiOSAppOnMac && !isMacCatalystApp;
}

static inline BOOL SGDesignedForIPadOnMac(void) {
    if (@available(iOS 14.0, macOS 11.0, *)) {
        NSProcessInfo *info = NSProcessInfo.processInfo;
        return SGDesignedForIPadOnMacFromFlags(info.isMacCatalystApp, info.isiOSAppOnMac);
    }
    return NO;
}
