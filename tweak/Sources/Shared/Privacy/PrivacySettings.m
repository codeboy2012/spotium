#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import "Shared/Diagnostics/SGProblemReportStore.h"
#import "Shared/Localization/SGLocalization.h"
#import "Privacy.h"

// The privacy parts of the Premium, ads & privacy page: telemetry blocking and its counters.
SGModSection *SGPrivacySection(void) {
    SGModRow *block = SGWithSymbol(SGSwitchRow(@"Block telemetry", @"Spotify's own events still go out, since Recents is built from them", SGKeyBlockTelemetry), @"antenna.radiowaves.left.and.right.slash");
    SGModRow *tips = SGWithSymbol(SGPageRow(SGLocalized(@"privacy.tips"), ^UIViewController *{ return SGPrivacyTipsPage(); }), @"hand.raised");
    tips.subtitle = SGLocalized(@"privacy.tips_subtitle");
    return SGSection(@"Privacy", @[block, tips]);
}

SGModSection *SGPrivacyCountersSection(void) {
    NSMutableArray<SGModRow *> *counts = [NSMutableArray array];
    for (NSString *label in SGBlockedLabels()) {
        [counts addObject:SGStatRow(label, ^NSString *{
            return @(SGBlockedCount(label)).stringValue;
        })];
    }
    [counts addObject:SGStatRow(@"Total", ^NSString *{
        return @(SGBlockedCount(nil)).stringValue;
    })];
    [counts addObject:SGActionRow(@"Reset the telemetry counters", nil, ^{ SGResetBlocked(); })];
    return SGSection(@"Telemetry blocked so far", counts);
}

// Privacy & tips (CH-AS-05): the facts behind the switches, in one readable page. Spotium has no
// analytics service of its own, so there is no usage sharing to switch on; its reports stay in
// Documents and leave only through the share sheet.
UIViewController *SGPrivacyTipsPage(void) {
    SGModRow *reports = SGWithSymbol(SGPageRow(@"Problem reports", ^UIViewController *{ return SGProblemReportsPage(); }), @"exclamationmark.bubble");
    reports.subtitle = @"Local diagnostic and crash reports saved on this device";
    SGModRow *reset = SGActionRow(@"Reset the telemetry counters", nil, ^{ SGResetBlocked(); });
    reset.symbol = @"arrow.counterclockwise";
    SGModRow *blocked = SGStatRow(@"Telemetry requests blocked", ^NSString *{ return @(SGBlockedCount(nil)).stringValue; });
    SGModRow *stored = SGStatRow(@"Problem reports stored", ^NSString *{ return @(SGReadProblemReports(NULL).count).stringValue; });

    SGModPage *page = [[SGModPage alloc] initWithTitle:SGLocalized(@"privacy.tips") intro:nil sections:@[
        SGNotedSection(@"What Spotium does not do", @[
            SGStatRow(@"Spotium account", ^NSString *{ return @"Not used"; }),
            SGStatRow(@"Usage analytics", ^NSString *{ return @"Not collected"; }),
            SGStatRow(@"Crash report uploads", ^NSString *{ return @"Never"; }),
        ], @"Spotium does not run an account service or a usage check. Nothing in Spotium uploads usage, crash or problem reports."),
        SGNotedSection(@"On this device", @[blocked, stored, reports, reset],
                       @"Telemetry blocking answers the analytics SDK endpoints itself and counts what it stopped. Spotify's own events still go out, since Recents is built from them. Local crash capture, problem reports and shake to report are on the Premium, ads & privacy page."),
        SGNotedSection(@"Tips", @[
            SGStatRow(@"Share a report", ^NSString *{ return @"Your choice"; }),
            SGStatRow(@"Report retention", ^NSString *{ return @"Until deleted"; }),
        ], @"Reports are local JSON files. Review one before you share it, and use Delete local reports to remove every report from this device."),
    ] footer:nil];
    return page;
}
