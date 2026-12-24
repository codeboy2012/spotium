// The rule behind Shake to report (PrivacyShake.x), kept apart so a host test can check it.
#import <Foundation/Foundation.h>

// YES when the switch is on, nothing is covering the screen, and no shake report opened this soon
// after the last one. `now` and `last` are seconds on any steady clock; 0 or less means never.
BOOL SGShakeToReportShouldOpen(BOOL enabled, BOOL busy, NSTimeInterval now, NSTimeInterval last);
