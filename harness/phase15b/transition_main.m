#import <Foundation/Foundation.h>
#import "Shared/Navigation/SGPageTransition.h"

static int failures;
static void check(BOOL ok, NSString *name) {
    printf("%s %s\n", ok ? "PASS" : "FAIL", name.UTF8String);
    if (!ok) failures++;
}

int main(void) {
    @autoreleasepool {
        // A page asking for the hidden bar takes it at the start, except where Liquid Glass keeps it.
        check(SGPageTransitionShouldTakeBarAtStart(SGPageTransitionBarStateHidden, NO, NO, NO),
              @"hidden bar on iOS 18 is taken at the start");
        check(SGPageTransitionShouldTakeBarAtStart(SGPageTransitionBarStateHidden, YES, NO, NO),
              @"hidden bar on iOS 26 without the glass preference is taken at the start");
        check(!SGPageTransitionShouldTakeBarAtStart(SGPageTransitionBarStateHidden, YES, YES, NO),
              @"hidden glass bar on iOS 26 is left to the system");
        check(!SGPageTransitionShouldTakeBarAtStart(SGPageTransitionBarStateShown, NO, NO, NO),
              @"a shown bar is never taken");
        check(!SGPageTransitionShouldTakeBarAtStart(SGPageTransitionBarStateHidden, NO, NO, YES),
              @"a bar that is already hidden is left alone");
        printf("transition checks complete, failures: %d\n", failures);
    }
    return failures ? 1 : 0;
}
