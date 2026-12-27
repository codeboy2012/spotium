#import "SGRTabBarFade.h"
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>

static char kFadeKey;

@implementation SGRTabBarFadeView
+ (Class)layerClass {
    return CAGradientLayer.class;
}
- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    self.userInteractionEnabled = NO;
    self.hidden = YES;
    self.accessibilityElementsHidden = YES;
    CAGradientLayer *gradient = (CAGradientLayer *)self.layer;
    gradient.colors = @[
        (id)[UIColor.blackColor colorWithAlphaComponent:0].CGColor,
        (id)[UIColor.blackColor colorWithAlphaComponent:0.78].CGColor,
        (id)UIColor.blackColor.CGColor,
    ];
    gradient.locations = @[@0.0, @0.6, @1.0];
    gradient.startPoint = CGPointMake(0.5, 0.0);
    gradient.endPoint = CGPointMake(0.5, 1.0);
    return self;
}
@end

void SGRSyncTabBarFade(UIView *stockBar, BOOL enabled, UIView *host) {
    if (!stockBar) return;
    SGRTabBarFadeView *fade = objc_getAssociatedObject(stockBar, &kFadeKey);
    if (!fade) {
        fade = [[SGRTabBarFadeView alloc] initWithFrame:CGRectZero];
        objc_setAssociatedObject(stockBar, &kFadeKey, fade, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (enabled) {
        if (fade.superview != stockBar) [stockBar insertSubview:fade atIndex:0];
        // The glass host can be taller than Spotify's stock bar and extends upward; cover it whole.
        CGRect frame = (host && host.superview == stockBar && !CGRectIsEmpty(host.frame)) ? host.frame : stockBar.bounds;
        fade.frame = frame;
    }
    fade.hidden = !enabled;
}
