// The Live Activity page (App/ModSettings.x links it from the root, under either look).
#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import "Shared/Player/SleepTimer.h"
#import "LiveActivity.h"

static NSArray<NSString *> *viewNames(void) {
    return @[@"Lyrics", @"Queue", @"Control menu"];
}

UIViewController *SGLiveActivitySettingsPage(void) {
    if (SGDesignedForIPadOnMac()) {
        SGModRow *unavailable = SGStatRow(@"Live Activity", ^NSString *{ return @"Not available on Mac"; });
        return [[SGModPage alloc] initWithTitle:@"Live Activity" intro:@"Live Activities are not available on Mac."
            sections:@[SGSection(nil, @[unavailable])] footer:nil];
    }
    SGModRow *on = SGOptionRow(@"Live Activity", nil, SGKeyLiveActivity);
    on.noRestart = YES;
    on.changed = ^(BOOL value) { SGSetLiveActivityEnabled(value); };
    SGModRow *view = SGChoiceRow(@"Shows", nil, SGKeyLiveActivityView, viewNames(), SGLiveActivityLyrics);
    view.controllingRow = on;
    view.visible = ^BOOL { return SGFlag(SGKeyLiveActivity, NO); };
    SGModRow *fade = SGChoiceRow(@"Fade out", @"Before the timer pauses", SGKeySleepTimerFade,
                                 SGSleepTimerFadeNames(), SGSleepTimerFadeChoice());
    return [[SGModPage alloc] initWithTitle:@"Live Activity" intro:nil sections:@[
        SGSection(nil, @[on, view]),
        SGNotedSection(@"Sleep timer", @[fade],
                       @"Fades the sound over the last seconds before the timer pauses, for both the Live Activity's timer and Spotify's own."),
    ] footer:nil];
}

NSString *SGLiveActivitySummary(void) {
    if (SGDesignedForIPadOnMac()) return @"Not available";
    if (!SGFlag(SGKeyLiveActivity, NO)) return @"Off";
    NSInteger index = SGInt(SGKeyLiveActivityView, SGLiveActivityLyrics);
    NSArray<NSString *> *names = viewNames();
    return index >= 0 && index < (NSInteger)names.count ? names[index] : names.firstObject;
}
