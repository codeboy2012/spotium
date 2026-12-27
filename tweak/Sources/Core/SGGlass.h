// Glass panes: one UIVisualEffectView per host, kept behind the host's own content.
#import <UIKit/UIKit.h>

// Liquid Glass preferences, read here by their string values because Core cannot import Settings
// (Settings/SGLook.h defines the same keys for the settings rows).
// Master switch (default on): off makes Spotium's remaining glass panes use the dark fallback and
// turns off every custom surface below.
BOOL SGLiquidGlassEnabled(void);
// Spotify's own glass surfaces (navigation bar preference and glass context-menu flag).
BOOL SGLiquidGlassSpotifyEnabled(void);
// Spotium's custom tab bar. Off on iOS 26+ restores Spotify's own tab bar.
BOOL SGLiquidGlassTabBarEnabled(void);
// Spotium's now playing glass card. Off leaves Spotify's bar as it is.
BOOL SGLiquidGlassNowPlayingEnabled(void);
// Redesigned playlist Find and Sort button glass. Off leaves Spotify's own boxes in place.
BOOL SGLiquidGlassPlaylistEnabled(void);
// Redesigned full-screen lyrics page glass. Off leaves Spotify's own opaque page.
BOOL SGLiquidGlassLyricsEnabled(void);

// UIGlassEffect made through +effectWithStyle: when the running system provides Liquid Glass
// (checked by class and selector in Core/SGCapabilities.h), or a dark chrome material blur on
// iOS 18 and other systems without it.
UIVisualEffect *SGGlassEffect(void);
// Clear, tinted Liquid Glass for tinted cards; nil when the system has no tinted glass.
UIVisualEffect *SGGlassTintedEffect(UIColor *tint);
UIVisualEffectView *SGGlassFor(UIView *host, const void *key);
// Several panes on one host, addressed by index; panes past `count` are hidden by SGHideGlassFrom.
UIVisualEffectView *SGGlassAt(UIView *host, NSUInteger index);
void SGHideGlassFrom(UIView *host, NSUInteger count);
// Glass takes its shape from cornerConfiguration on iOS 26; layer.cornerRadius is the fallback.
void SGShapeGlass(UIView *glass, CGFloat radius, BOOL capsule);
// Softens a scroll view's top edge on iOS 26+ (UIScrollEdgeEffectStyle.softStyle); no-op on older
// systems and before the scroll view has a window.
void SGSoftenScrollEdge(UIScrollView *scrollView);

// The areas each look keeps transparent are its own: Native/Appearance/Repaint.h and
// Redesigned/Kit/SGRRepaint.h.
