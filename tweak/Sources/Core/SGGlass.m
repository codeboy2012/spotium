#import <objc/message.h>
#import "SGGlass.h"
#import "SGCapabilities.h"
#import "SGPrefs.h"
#import "SGLog.h"
#import "SGRuntime.h"

BOOL SGLiquidGlassEnabled(void) {
    return SGLiquidGlassAvailable() && SGFlag(@"spotifyglass.appearance.liquidGlass", YES);
}

BOOL SGLiquidGlassSpotifyEnabled(void) {
    return SGLiquidGlassEnabled() && SGFlag(@"spotifyglass.appearance.glassSpotify", YES);
}

BOOL SGLiquidGlassTabBarEnabled(void) {
    return SGLiquidGlassEnabled() && SGFlag(@"spotifyglass.appearance.glassTabBar", YES);
}

BOOL SGLiquidGlassNowPlayingEnabled(void) {
    return SGLiquidGlassEnabled() && SGFlag(@"spotifyglass.appearance.glassNowPlaying", YES);
}

BOOL SGLiquidGlassPlaylistEnabled(void) {
    return SGLiquidGlassEnabled() && SGFlag(@"spotifyglass.appearance.glassPlaylist", YES);
}

BOOL SGLiquidGlassLyricsEnabled(void) {
    return SGLiquidGlassEnabled() && SGFlag(@"spotifyglass.appearance.glassLyrics", YES);
}

// +effectWithStyle: is the only initialiser UIGlassEffect has; a bare -init leaves the material
// unresolved and the pane renders as a plain blur, while the capsule shape, which is the view's
// own property, still comes out right. Spotify's own Reprise glass builds its effect the same way.
UIVisualEffect *SGGlassEffect(void) {
    if (SGLiquidGlassEnabled()) {
        Class glass = NSClassFromString(@"UIGlassEffect");
        id effect = [glass effectWithStyle:0];
        // Glass reacts to touch (Phase 13, CH-AC-04): UIGlassEffect.interactive on iOS 26+.
        if (effect && [effect respondsToSelector:NSSelectorFromString(@"setInteractive:")]) {
            BOOL on = SGFlag(@"spotifyglass.appearance.glassTouch", YES);
            ((void (*)(id, SEL, BOOL))objc_msgSend)(effect, NSSelectorFromString(@"setInteractive:"), on);
        }
        return effect;
    }
    return [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemChromeMaterialDark];
}

UIVisualEffect *SGGlassTintedEffect(UIColor *tint) {
    if (!SGLiquidGlassEnabled() || !SGTintedLiquidGlassAvailable()) return nil;
    if (@available(iOS 26.0, *)) {
        UIGlassEffect *effect = [UIGlassEffect effectWithStyle:UIGlassEffectStyleClear];
        effect.tintColor = tint;
        return effect;
    }
    return nil;
}

static UIVisualEffectView *newPane(void) {
    UIVisualEffectView *glass = [[UIVisualEffectView alloc] initWithEffect:SGGlassEffect()];
    glass.userInteractionEnabled = NO;
    // A pane goes in at index 0, but a host that rebuilds its content puts that in at index 0 too
    // and the pane would end up over it. Depth keeps a pane behind whatever the host draws.
    glass.layer.zPosition = -1;
    return glass;
}

UIVisualEffectView *SGGlassFor(UIView *host, const void *key) {
    UIVisualEffectView *glass = objc_getAssociatedObject(host, key);
    if (!glass) {
        glass = newPane();
        objc_setAssociatedObject(host, key, glass, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (glass.superview != host) [host insertSubview:glass atIndex:0];
    return glass;
}

static char kPanesKey;

UIVisualEffectView *SGGlassAt(UIView *host, NSUInteger index) {
    NSMutableArray<UIVisualEffectView *> *panes = objc_getAssociatedObject(host, &kPanesKey);
    if (!panes) {
        panes = [NSMutableArray array];
        objc_setAssociatedObject(host, &kPanesKey, panes, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    while (panes.count <= index) [panes addObject:newPane()];
    UIVisualEffectView *glass = panes[index];
    glass.hidden = NO;
    if (glass.superview != host) [host insertSubview:glass atIndex:0];
    return glass;
}

void SGHideGlassFrom(UIView *host, NSUInteger count) {
    NSArray<UIVisualEffectView *> *panes = objc_getAssociatedObject(host, &kPanesKey);
    for (NSUInteger i = count; i < panes.count; i++) panes[i].hidden = YES;
}

void SGShapeGlass(UIView *glass, CGFloat radius, BOOL capsule) {
    Class config = NSClassFromString(@"UICornerConfiguration");
    Class cornerRadius = NSClassFromString(@"UICornerRadius");
    id shape = nil;
    if (config && [glass respondsToSelector:@selector(setCornerConfiguration:)]) {
        if (capsule && [config respondsToSelector:@selector(capsuleConfiguration)]) {
            shape = [config capsuleConfiguration];
        } else if ([config respondsToSelector:@selector(configurationWithUniformRadius:)] && [cornerRadius respondsToSelector:@selector(fixedRadius:)]) {
            shape = [config configurationWithUniformRadius:[cornerRadius fixedRadius:radius]];
        }
    }
    if (shape) {
        [glass setCornerConfiguration:shape];
        glass.clipsToBounds = NO;
    } else {
        glass.layer.cornerRadius = capsule ? glass.bounds.size.height / 2 : radius;
        glass.layer.cornerCurve = kCACornerCurveContinuous;
        glass.clipsToBounds = YES;
    }
}

void SGSoftenScrollEdge(UIScrollView *scrollView) {
    if (!scrollView || !scrollView.window || !SGLiquidGlassScrollEdgeAvailable()) return;
    if (@available(iOS 26.0, *)) {
        // Top edge (Phase 13, CH-AC-04): 0 Blur = soft fade (default), 1 Solid = hard band, 2 Off = none.
        static char setKey;
        NSInteger mode = SGInt(@"spotifyglass.appearance.topEdge", 0);
        if (mode < 0 || mode > 2) mode = 0;
        UIScrollEdgeEffect *top = scrollView.topEdgeEffect;
        if (!top) return;
        NSNumber *last = objc_getAssociatedObject(scrollView, &setKey);
        if (last && last.integerValue == mode) return;
        NSNumber *hadStyle = last ? @1 : nil;
        if ([top isKindOfClass:UIView.class]) ((UIView *)top).hidden = mode == 2;
        if (mode == 0) top.style = UIScrollEdgeEffectStyle.softStyle;
        else if (mode == 1) top.style = UIScrollEdgeEffectStyle.hardStyle;
        objc_setAssociatedObject(scrollView, &setKey, @(mode), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if (!hadStyle) {
            static dispatch_once_t once;
            dispatch_once(&once, ^{ SGLog(@"top edge: first scroll view %@", NSStringFromClass(scrollView.class)); });
        }
    }
}
