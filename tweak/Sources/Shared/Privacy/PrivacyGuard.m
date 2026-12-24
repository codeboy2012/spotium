#import "PrivacyGuard.h"

static const NSTimeInterval kShakeCooldown = 1.5;

BOOL SGShakeToReportShouldOpen(BOOL enabled, BOOL busy, NSTimeInterval now, NSTimeInterval last) {
    if (!enabled || busy) return NO;
    if (last <= 0 || now < last) return YES;
    return now - last >= kShakeCooldown;
}
