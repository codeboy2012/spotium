#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

// SPNavigationController's own states: 0 shows the bar, 1 gives it the page's own alpha, 2 hides it.
FOUNDATION_EXPORT NSInteger const SGPageTransitionBarStateShown;
FOUNDATION_EXPORT NSInteger const SGPageTransitionBarStateHidden;

// A page that asks for no bar needs the bar taken away at the start of the transition; on iOS 26+
// the Liquid Glass path otherwise keeps it alive, invisible and still 54pt tall, through the push.
BOOL SGPageTransitionShouldTakeBarAtStart(NSInteger preferredState, BOOL liquidGlassAvailable,
                                          BOOL prefersLiquidGlassNavigationBar, BOOL navigationBarHidden);

NS_ASSUME_NONNULL_END
