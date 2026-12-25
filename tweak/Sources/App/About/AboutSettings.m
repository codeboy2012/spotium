#import "Core/SGCore.h"
#import "Settings/SGPageStyle.h"
#import "About.h"
#import "WebsiteAPI.h"
#import "App/Onboarding/Onboarding.h"
#import "App/LookPages.h"
#import "App/Banner/DevelopmentBanner.h"
#import "Shared/Localization/SGLocalization.h"

// Every key of the mod's is under one prefix, so a reset is a sweep of the defaults with the stock
// marker of SGPrefs.h left behind; the hooks read them at launch, so it ends in a restart.
static void resetAll(void) {
    NSUserDefaults *store = NSUserDefaults.standardUserDefaults;
    NSUInteger removed = 0;
    for (NSString *key in [store persistentDomainForName:NSBundle.mainBundle.bundleIdentifier].allKeys) {
        if (![key hasPrefix:@"spotifyglass."]) continue;
        [store removeObjectForKey:key];
        removed++;
    }
    [store setBool:YES forKey:SGKeyStock];
    SGLog(@"reset: removed %lu keys", (unsigned long)removed);
    SGRestartSpotify();
}

void SGConfirmResetSettings(void) {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:SGLocalized(@"reset.title")
                                                                  message:SGLocalized(@"reset.message")
                                                           preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:SGLocalized(@"reset.confirm") style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) { resetAll(); }]];
    [alert addAction:[UIAlertAction actionWithTitle:SGLocalized(@"reset.cancel") style:UIAlertActionStyleCancel handler:nil]];
    [SGTopController() presentViewController:alert animated:YES completion:nil];
}

static SGModRow *withSymbol(SGModRow *row, NSString *symbol) {
    row.symbol = symbol;
    return row;
}

// Which build this is, whether GitHub has a newer release, and where to reach the mod: without these
// rows a build that is already installed has no way of telling its user that anything moved on.
UIViewController *SGAboutPage(void) {
    SGModRow *reset = withSymbol(SGActionRow(SGLocalized(@"about.reset_all"), nil, ^{ SGConfirmResetSettings(); }), @"trash");
    reset.color = SGRed();
    NSString *spotify = [NSBundle.mainBundle objectForInfoDictionaryKey:@"CFBundleShortVersionString"] ?: @"unknown";
    // The row reads out where the build stands and opens the changelog of everything newer than it.
    SGModRow *updates = SGPageRow(SGLocalized(@"about.updates"), ^UIViewController *{ return SGUpdatePage(); });
    updates.value = ^NSString *{ return SGUpdateStatus(); };
    // Announcements and maintenance notices come from the website API, cached and refreshed in the background.
    SGModRow *announcements = withSymbol(SGPageRow(@"Announcements", ^UIViewController *{ return SGWebsiteNoticesPage(); }), @"megaphone");
    announcements.value = ^NSString *{ return SGWebsiteAPIStatusSummary(); };
    NSMutableArray<SGModRow *> *info = [NSMutableArray arrayWithArray:@[
        updates,
        SGStatRow(SGLocalized(@"about.version"), ^NSString *{ return @(SG_VERSION); }),
        SGStatRow(@"Spotify", ^NSString *{ return spotify; }),
    ]];
#if SG_DEVELOPMENT_PREVIEW
    SGModRow *preview = SGStatRow(SGLocalized(@"devpreview.about_row"), ^NSString *{ return SGLocalizedFormat(@"devpreview.about_value", @(SG_VERSION)); });
    preview.color = [UIColor colorWithRed:1.0 green:0.78 blue:0.12 alpha:1.0];
    [info insertObject:preview atIndex:1];
#endif
    SGModRow *icon = SGAppIconRow();
    if (icon) [info insertObject:icon atIndex:[info indexOfObject:updates] + 1];
    return [[SGModPage alloc] initWithTitle:@"Mod Info" intro:nil sections:@[
        SGSection(nil, info),
        SGSection(nil, @[
            announcements,
            withSymbol(SGLinkRow(@"GitHub", nil, SGRepoURL), @"chevron.left.forwardslash.chevron.right"),
            withSymbol(SGPageRow(SGLocalized(@"about.licenses"), ^UIViewController *{ return SGLicensesPage(); }), @"doc.text"),
            withSymbol(SGActionRow(SGLocalized(@"about.welcome"), nil, ^{ SGShowOnboarding(); }), @"map"),
            withSymbol(SGPageRow(SGLocalized(@"about.app_language"), ^UIViewController *{ return SGAppLanguagePage(); }), @"globe"),
            withSymbol(SGPageRow(SGLocalized(@"about.problem_reports"), ^UIViewController *{ return SGProblemReportsPage(); }), @"exclamationmark.bubble"),
        ]),
        SGSection(nil, @[
            withSymbol(SGPageRow(SGLocalized(@"about.backup_reset"), ^UIViewController *{ return SGLookBackupPage(); }), @"externaldrive"),
        ]),
        SGSection(nil, @[reset]),
    ] footer:nil];
}
