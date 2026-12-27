#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import "AdBlock.h"
#import "Shared/Privacy/Privacy.h"
#import "Shared/Diagnostics/SGProblemReportStore.h"
#import "Shared/Localization/SGLocalization.h"

// The flags Hide ads and Hide upsells force off, plus the header and tooltip flags shown on the
// page. Rows whose flag is forced by a switch on the previous page lock and show that value.
static UIViewController *adFlagsPage(void) {
    return [[SGModPage alloc] initWithTitle:@"Ad and upsell flags" intro:SGRestartNote sections:@[
        SGNotedSection(@"Ads", @[
            SGKillRow(@"Block the ad when the app opens", @"ios-feature-adonappopen.enabled"),
            SGKillRow(@"Block its CTA card", @"ios-feature-adonappopen.cta_card_enabled"),
        ], @"Locked while Hide ads is on."),
        SGNotedSection(@"Upsells", @[
            SGKillRow(@"Hide the shuffle toggle upsell", @"ios-feature-shuffletoggleupsell.is_enabled_pt2"),
            SGKillRow(@"Hide the shuffle upsell in the video player", @"ios-feature-nowplaying-modes.video_first_shuffle_upsell_enabled"),
        ], @"Locked while Hide upsells is on."),
        SGSection(@"Reduce interventions", @[
            SGFlagRow(@"Reduce interventions", @"ios-messaging-reduceinterventions-impl.enabled"),
        ]),
        SGSection(@"Tooltips", @[
            SGKillRow(@"Hide the smart shuffle helper", @"ios-messaging-reduceinterventions-impl.enable_message_smart_shuffle_helper_tooltip"),
            SGKillRow(@"Hide the data saver tip", @"ios-feature-nowplayingbar.data_saver_tooltip"),
            SGKillRow(@"Hide the player suggestions upsell", @"ios-messaging-reduceinterventions-impl.enable_message_reinvent_free_n_p_v_suggestions_upsell"),
            SGKillRow(@"Hide the AI playlist creation tip", @"ios-messaging-reduceinterventions-impl.enable_message_your_library_ai_playlist_creation_tooltip"),
            SGKillRow(@"Hide the watch feed explorer tip", @"ios-messaging-reduceinterventions-impl.enable_message_watch_feed_entity_explorer_tooltip"),
            SGKillRow(@"Hide the account switching tip", @"ios-messaging-reduceinterventions-impl.enable_message_account_switching_tooltip"),
            SGKillRow(@"Hide the concert notifications tip", @"ios-messaging-reduceinterventions-impl.enable_message_live_events_concert_notifications_tooltip"),
            SGKillRow(@"Hide the live event tip", @"ios-messaging-reduceinterventions-impl.enable_message_live_events_event_entity_safe_tooltip"),
            SGKillRow(@"Hide the live event venue tip", @"ios-messaging-reduceinterventions-impl.enable_message_live_events_event_entity_venuename_header_tooltip"),
            SGKillRow(@"Hide the Puffin nudge", @"ios-messaging-reduceinterventions-impl.enable_message_puffin_nudge_end_optimization"),
        ]),
    ] footer:nil];
}

// The switches first and what they have stopped last, so the counters bury no setting.
UIViewController *SGAdsSettingsPage(void) {
    NSMutableArray<SGModRow *> *counts = [NSMutableArray array];
    for (NSString *label in SGAdBlockLabels()) {
        [counts addObject:SGStatRow(label, ^NSString *{
            NSUInteger checked = SGAdBlockChecked(label);
            return checked == NSNotFound ? @(SGAdBlockCount(label)).stringValue
                : [NSString stringWithFormat:@"%lu of %lu", (unsigned long)SGAdBlockCount(label), (unsigned long)checked];
        })];
    }
    [counts addObject:SGStatRow(@"Total", ^NSString *{
        return @(SGAdBlockCount(nil)).stringValue;
    })];
    [counts addObject:SGActionRow(@"Reset the counters", nil, ^{ SGResetAdBlock(); })];

    NSMutableArray<SGModRow *> *ads = [NSMutableArray arrayWithObjects:
        SGWithSymbol(SGSwitchRow(@"Hide ads", @"Filter app ad requests on this device", SGKeyHideAds), @"speaker.slash"),
        SGWithSymbol(SGSwitchRow(@"Hide upsells", @"Hide upgrade prompts in the app", SGKeyHideUpsells), @"hand.raised"), nil];
    if (!SGRedesignedUIStored()) {
        [ads addObject:SGWithSymbol(SGSwitchRow(@"Hide the video carousel in Search", @"Hide video cards in Search", SGKeyHideSearchVideos), @"play.rectangle.on.rectangle")];
    }
    [ads addObject:SGWithSymbol(SGOptionRow(@"Hide social proof in Search", @"Hide listener counts in Search", SGKeyHideSocialProof), @"person.2")];
    SGModRow *flagsRow = SGPageRow(@"Ad and upsell flags", ^UIViewController *{ return adFlagsPage(); });
    flagsRow.subtitle = @"Individual flags behind these switches";
    [ads addObject:SGWithSymbol(flagsRow, @"flag")];

    SGModRow *crash = SGSwitchRow(SGLocalized(@"privacy.local_crash"), SGLocalized(@"privacy.local_crash_subtitle"), SGKeyLocalCrashReports);
    crash.noRestart = YES;
    SGModRow *ask = SGSwitchRow(SGLocalized(@"privacy.ask_crash"), SGLocalized(@"privacy.ask_crash_subtitle"), SGKeyAskAfterCrash);
    ask.noRestart = YES;
    SGModRow *shake = SGOptionRow(SGLocalized(@"privacy.shake_report"), SGLocalized(@"privacy.shake_report_subtitle"), SGKeyShakeToReport);
    shake.noRestart = YES;
    SGModRow *reports = SGPageRow(SGLocalized(@"problem.reports"), ^UIViewController *{ return SGProblemReportsPage(); });
    SGModSection *localReports = SGNotedSection(SGLocalized(@"privacy.reports"), @[
        SGWithSymbol(crash, @"exclamationmark.bubble"),
        SGWithSymbol(ask, @"questionmark.bubble"),
        SGWithSymbol(shake, @"iphone.radiowaves.left.and.right"),
        SGWithSymbol(reports, @"doc.on.doc"),
    ], SGLocalized(@"problem.list_footer"));

    return [[SGModPage alloc] initWithTitle:@"Premium, ads & privacy" intro:SGRestartNote sections:@[
        SGNotedSection(@"Ads & upsells", ads,
                       @"Hiding works on this device only. Audio ads between songs are controlled by Spotify's servers and are not blocked here."),
        SGPrivacySection(),
        localReports,
        SGNotedSection(@"Ads blocked so far", counts,
                       @"\"3 of 214\" is 3 stopped of 214 checked. 0 of 0 means Spotify never asked, so that part does nothing on this version."),
        SGPrivacyCountersSection(),
    ] footer:nil];
}
