#import "Core/SGCore.h"
#import "SGRGlass.h"
#import "SGRTokens.h"

SGRGlassLook SGRGlassCurrentLook(void) {
    switch (SGGlassMaterialFor(SGLiquidGlassEnabled(), SGRReduceTransparency())) {
        case SGGlassMaterialLiquid: return SGRGlassLookLiquid;
        case SGGlassMaterialBlur: return SGRGlassLookBlur;
        case SGGlassMaterialSolid: return SGRGlassLookSolid;
    }
    return SGRGlassLookSolid;
}

UITabBarAppearance *SGRTabBarFallbackAppearanceForReduceTransparency(BOOL reduceTransparency) {
    // When Liquid Glass is on and available the system bar draws its own glass and takes no
    // appearance; otherwise (iOS 18, or the master Liquid Glass switch off on iOS 26+) it gets the
    // dark material fallback so it stays readable.
    if (SGLiquidGlassEnabled()) return nil;
    UITabBarAppearance *appearance = [UITabBarAppearance new];
    if (reduceTransparency) {
        [appearance configureWithOpaqueBackground];
        appearance.backgroundEffect = nil;
        appearance.backgroundColor = [UIColor colorWithWhite:0.06 alpha:1];
    } else {
        [appearance configureWithTransparentBackground];
        appearance.backgroundEffect = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemChromeMaterialDark];
        appearance.backgroundColor = [UIColor colorWithWhite:0 alpha:0.45];
    }
    appearance.shadowColor = [UIColor colorWithWhite:1 alpha:0.12];
    return appearance;
}

UITabBarAppearance *SGRTabBarFallbackAppearance(void) {
    return SGRTabBarFallbackAppearanceForReduceTransparency(SGRReduceTransparency());
}

UIButtonConfiguration *SGRGlassButtonConfiguration(BOOL prominent, UIColor *fallbackFill) {
    if (SGLiquidGlassEnabled()) {
        if (@available(iOS 26.0, *)) {
            return prominent ? [UIButtonConfiguration prominentGlassButtonConfiguration]
                             : [UIButtonConfiguration glassButtonConfiguration];
        }
    }
    UIButtonConfiguration *config = [UIButtonConfiguration filledButtonConfiguration];
    config.baseBackgroundColor = fallbackFill ?: SGRSolidGlassFill();
    config.cornerStyle = UIButtonConfigurationCornerStyleCapsule;
    return config;
}

static UIView *newShape(SGRGlassLook look) {
    UIView *shape;
    switch (look) {
        case SGRGlassLookLiquid:
            shape = [[UIVisualEffectView alloc] initWithEffect:SGGlassEffect()];
            break;
        case SGRGlassLookBlur:
            shape = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemThinMaterialDark]];
            break;
        case SGRGlassLookSolid:
            shape = [UIView new];
            shape.backgroundColor = SGRSolidGlassFill();
            break;
    }
    shape.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    shape.userInteractionEnabled = NO;
    return shape;
}

#pragma mark - inside a control

static char kInsideLookKey, kFilmKey;

// The film that makes a shape prominent, inside the effect's own content view so the corners clip it.
static void keepFilm(UIView *shape, BOOL prominent, SGRGlassLook look) {
    if (look == SGRGlassLookSolid) {
        shape.backgroundColor = prominent ? [SGRSolidGlassFill() colorWithAlphaComponent:0.26] : SGRSolidGlassFill();
        return;
    }
    UIView *film = objc_getAssociatedObject(shape, &kFilmKey);
    if (!prominent) {
        film.hidden = YES;
        return;
    }
    UIView *content = [shape isKindOfClass:UIVisualEffectView.class] ? ((UIVisualEffectView *)shape).contentView : shape;
    if (!film) {
        film = [UIView new];
        film.backgroundColor = [UIColor colorWithWhite:1 alpha:0.14];
        film.userInteractionEnabled = NO;
        film.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        objc_setAssociatedObject(shape, &kFilmKey, film, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    film.hidden = NO;
    if (film.superview != content) [content addSubview:film];
    // The effect's content view does not clip, so the film carries the shape's corners itself; square ones
    // drew a lighter rectangle around the playlist's Play capsule (harness, 2026-09-17).
    if (!CGRectEqualToRect(film.frame, content.bounds)) {
        film.frame = content.bounds;
        film.layer.cornerRadius = MIN(content.bounds.size.width, content.bounds.size.height) / 2;
        film.layer.cornerCurve = kCACornerCurveContinuous;
    }
}

static UIView *glassInside(UIView *control, const void *key, CGSize size, BOOL capsule, BOOL prominent) {
    if (!control || !key) return nil;
    SGRGlassLook look = SGRGlassCurrentLook();
    UIView *shape = objc_getAssociatedObject(control, key);
    if (shape && [objc_getAssociatedObject(shape, &kInsideLookKey) integerValue] != look) {
        [shape removeFromSuperview];
        shape = nil;
    }
    if (!shape) {
        shape = newShape(look);
        shape.accessibilityElementsHidden = YES;
        shape.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin
                               | UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleBottomMargin;
        objc_setAssociatedObject(shape, &kInsideLookKey, @(look), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(control, key, shape, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (shape.superview != control) [control addSubview:shape];
    // First among the control's subviews, so the glyph the control draws is genuinely after the shape in the
    // tree. The shape used to be added last and pushed back with zPosition -1 instead, which sorts the
    // compositing but not what glass takes for its backdrop: on the phone the glyph above it was captured
    // into it, so the button showed a soft ghost of its icon through the glass and no icon over it
    // (issue #39, iOS 26.1). The simulator's glass does not refract and shows neither order failing, so this
    // one is ordered the plain way rather than by depth. Re-asserted on every pass the caller makes, since a
    // control that rebuilds its content puts that in at index 0 too and would end up under the shape.
    if (control.subviews.firstObject != shape) [control insertSubview:shape atIndex:0];
    shape.hidden = size.width <= 0 || size.height <= 0;
    CGRect bounds = CGRectMake(0, 0, size.width, size.height);
    if (!CGRectEqualToRect(shape.bounds, bounds)) {
        shape.bounds = bounds;
        SGShapeGlass(shape, MIN(size.width, size.height) / 2, capsule);
    }
    keepFilm(shape, prominent, look);
    CGPoint middle = CGPointMake(CGRectGetMidX(control.bounds), CGRectGetMidY(control.bounds));
    if (!CGPointEqualToPoint(shape.center, middle)) shape.center = middle;
    return shape;
}

UIView *SGRGlassInside(UIView *control, const void *key, CGFloat side) {
    return glassInside(control, key, CGSizeMake(side, side), YES, NO);
}

UIView *SGRGlassCapsuleInside(UIView *control, const void *key, CGSize size, BOOL prominent) {
    return glassInside(control, key, size, YES, prominent);
}
