// Glass for the redesign's control layer, and only for it: never behind rows, cards or text. Built on
// Core/SGGlass.m (the effect made through +effectWithStyle:). Under Reduce Transparency a shape is a
// solid SGRSolidGlassFill, on any OS; on iOS 18, which has no Liquid Glass, it is a dark thin
// material blur. Nothing touches a glass class on an OS without them (Core/SGCapabilities.h checks
// the classes and selectors directly). A shape is dark whatever the system appearance: glass takes
// the one it inherits, which outside the navigation stacks Spotify makes dark (the player) is the
// system's, light on a phone in light mode.
//
// Ownership: a shape belongs to the control it is made in (associated with it under the caller's key).
// Threading: main thread only.
#import <UIKit/UIKit.h>

// How a glass-shaped surface is drawn in the running environment.
typedef NS_ENUM(NSInteger, SGRGlassLook) {
    SGRGlassLookLiquid,   // Liquid Glass (iOS 26+, Reduce Transparency off)
    SGRGlassLookBlur,     // dark system material blur (iOS 18)
    SGRGlassLookSolid,    // Reduce Transparency
};
SGRGlassLook SGRGlassCurrentLook(void);

// A glass circle inside someone else's round control, `side` across, behind everything the control
// draws (first in its subviews, re-asserted on every call, since glass takes what is above it in the
// tree into its backdrop however the depths are set) and kept at its middle by the autoresizing mask.
// Being the control's own
// subview it goes wherever the control goes: a frame worked out from outside goes stale when Spotify
// lays a row out after the unit that holds it (the player's header circles sat 24pt off until a tap
// laid the unit out again, trees/continuous/1.txt 2026-09-17). Takes no touches; made once per control
// under `key`, and made again when Reduce Transparency changes the kind of shape.
UIView *SGRGlassInside(UIView *control, const void *key, CGFloat side);

// The same, in a capsule `size` across rather than a circle: for the one control of an action row that
// leads (the playlist header's Play). `prominent` lays a white film inside the shape, so that control
// reads a step brighter than the circles beside it without leaving the same material.
UIView *SGRGlassCapsuleInside(UIView *control, const void *key, CGSize size, BOOL prominent);

// The system-material tab bar appearance for systems without Liquid Glass (iOS 18); nil on iOS 26+,
// where UITabBar draws Liquid Glass itself. Under Reduce Transparency it becomes an opaque dark
// fill with no blur. The explicit-reduce variant exists so simulator/host tests can check both
// branches without changing system accessibility settings.
UITabBarAppearance *SGRTabBarFallbackAppearance(void);
UITabBarAppearance *SGRTabBarFallbackAppearanceForReduceTransparency(BOOL reduceTransparency);

// A capsule button configuration: Liquid Glass on iOS 26+ (prominent or regular), or a filled
// capsule with `fallbackFill` (SGRSolidGlassFill when nil) on iOS 18.
UIButtonConfiguration *SGRGlassButtonConfiguration(BOOL prominent, UIColor *fallbackFill);
