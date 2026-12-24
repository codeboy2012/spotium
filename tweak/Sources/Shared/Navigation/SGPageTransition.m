#import "SGPageTransition.h"

NSInteger const SGPageTransitionBarStateShown = 0;
NSInteger const SGPageTransitionBarStateHidden = 2;

BOOL SGPageTransitionShouldTakeBarAtStart(NSInteger preferredState, BOOL liquidGlassAvailable,
                                          BOOL prefersLiquidGlassNavigationBar, BOOL navigationBarHidden) {
    if (navigationBarHidden) return NO;
    if (preferredState != SGPageTransitionBarStateHidden) return NO;
    if (liquidGlassAvailable && prefersLiquidGlassNavigationBar) return NO;
    return YES;
}
