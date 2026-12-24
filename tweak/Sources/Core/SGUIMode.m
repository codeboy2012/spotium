#import "SGUIMode.h"
#import "SGCapabilities.h"
#import "SGLog.h"
#import "SGPrefs.h"

BOOL SGRedesignAvailable(void) {
    if (@available(iOS 18.0, *)) return YES;
    return NO;
}

// PwEevee v1.0.2 stored this acknowledgement with the switch when the redesign was turned on below
// iOS 26; iOS 18 now runs the redesign without it, so it is cleaned up whenever settings are read.
// This is idempotent and leaves the stored redesign switch itself untouched.
static void migrateLegacyPreferences(void) {
    NSUserDefaults *store = NSUserDefaults.standardUserDefaults;
    if ([store objectForKey:SGKeyRedesignUntested]) [store removeObjectForKey:SGKeyRedesignUntested];
}

BOOL SGRedesignedUI(void) {
    static BOOL on;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        migrateLegacyPreferences();
        on = SGRedesignedUIStored();
        SGLog(@"ui: %@%@", on ? @"redesigned" : @"native", SGRedesignAvailable() ? @"" : @" (the redesign needs iOS 18)");
    });
    return on;
}

BOOL SGNativeUI(void) {
    return !SGRedesignedUI();
}

BOOL SGRedesignedUIStored(void) {
    migrateLegacyPreferences();
    // The stored switch is left alone below iOS 18 rather than turned off: a phone updated to
    // iOS 18 gets the redesign it was last asked for back.
    return SGRedesignAvailable() && SGFlag(SGKeyRedesign, NO);
}
