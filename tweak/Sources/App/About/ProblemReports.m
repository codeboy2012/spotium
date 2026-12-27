#import "About.h"
#import "App/Onboarding/Onboarding.h"
#import "Core/SGCore.h"
#import "Settings/SGPageStyle.h"
#import "Shared/Diagnostics/SGProblemReportStore.h"
#import "Shared/Localization/SGLocalization.h"

static NSDictionary *SGDiagnosticContext(void) {
    NSData *usage = SGUsageBody();
    NSDictionary *body = usage ? [NSJSONSerialization JSONObjectWithData:usage options:0 error:nil] : @{};
    NSMutableDictionary *context = [body isKindOfClass:NSDictionary.class] ? [body mutableCopy] : [NSMutableDictionary dictionary];
    context[@"appLanguage"] = SGAppLanguageCode();
    context[@"reporter"] = @"local-only";
    context[@"note"] = @"";
    return context;
}

static UIViewController *SGTopPresenter(void) {
    UIViewController *top = SGTopController();
    while (top.presentedViewController && !top.presentedViewController.isBeingDismissed) top = top.presentedViewController;
    return top;
}

static void SGShareReport(NSURL *url) {
    if (!url || ![NSFileManager.defaultManager fileExistsAtPath:url.path]) return;
    UIViewController *top = SGTopPresenter();
    if (!top) return;
    UIActivityViewController *sheet = [[UIActivityViewController alloc] initWithActivityItems:@[url] applicationActivities:nil];
    sheet.popoverPresentationController.sourceView = top.view;
    sheet.popoverPresentationController.sourceRect = CGRectMake(CGRectGetMidX(top.view.bounds), CGRectGetMidY(top.view.bounds), 1, 1);
    [top presentViewController:sheet animated:YES completion:nil];
}

static void SGReportFailure(void) {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:SGLocalized(@"problem.create_failed")
                                                                   message:SGLocalized(@"problem.create_failed_message")
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:SGLocalized(@"reset.cancel") style:UIAlertActionStyleCancel handler:nil]];
    [SGTopPresenter() presentViewController:alert animated:YES completion:nil];
}

static void SGComposeDiagnosticReport(void) {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:SGLocalized(@"problem.note_title")
                                                                   message:SGLocalized(@"problem.note_message")
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field) {
        field.placeholder = SGLocalized(@"problem.note_placeholder");
        field.clearButtonMode = UITextFieldViewModeWhileEditing;
    }];
    [alert addAction:[UIAlertAction actionWithTitle:SGLocalized(@"reset.cancel") style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:SGLocalized(@"problem.note_submit") style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        NSMutableDictionary *context = [SGDiagnosticContext() mutableCopy];
        NSString *note = [alert.textFields.firstObject.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
        if (note.length) context[@"note"] = note;
        NSURL *url = SGWriteProblemReport(@"diagnostic", context, NULL);
        if (!url) {
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.35 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{ SGReportFailure(); });
            return;
        }
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.35 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{ SGShareReport(url); });
    }]];
    UIViewController *top = SGTopPresenter();
    if (top) [top presentViewController:alert animated:YES completion:nil];
}

static NSString *SGReportDate(NSDictionary *report) {
    static NSISO8601DateFormatter *reader, *fractionalReader;
    static NSDateFormatter *writer;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        reader = [NSISO8601DateFormatter new];
        fractionalReader = [NSISO8601DateFormatter new];
        fractionalReader.formatOptions = NSISO8601DateFormatWithInternetDateTime | NSISO8601DateFormatWithFractionalSeconds;
        writer = [NSDateFormatter new];
        writer.dateStyle = NSDateFormatterMediumStyle;
        writer.timeStyle = NSDateFormatterShortStyle;
    });
    NSString *stamp = [report[@"createdAt"] isKindOfClass:NSString.class] ? report[@"createdAt"] : @"";
    NSDate *date = stamp.length ? ([fractionalReader dateFromString:stamp] ?: [reader dateFromString:stamp]) : nil;
    return date ? [writer stringFromDate:date] : stamp;
}

static NSString *SGReportTitle(NSDictionary *report) {
    NSString *kind = [report[@"kind"] isKindOfClass:NSString.class] ? report[@"kind"] : @"";
    NSDictionary *context = [report[@"context"] isKindOfClass:NSDictionary.class] ? report[@"context"] : @{};
    NSString *note = [context[@"note"] isKindOfClass:NSString.class] ? context[@"note"] : @"";
    if (note.length) return note;
    if ([kind isEqualToString:@"uncaught-exception"]) return SGLocalized(@"problem.kind_crash");
    return SGLocalized(@"problem.kind_diagnostic");
}

static UIViewController *SGStoredReportsPage(void) {
    NSArray<NSDictionary *> *reports = SGReadProblemReports(NULL);
    NSMutableArray<SGModRow *> *rows = [NSMutableArray array];
    if (!reports.count) {
        [rows addObject:SGStatRow(SGLocalized(@"problem.list_empty"), ^NSString *{ return @""; })];
    }
    for (NSDictionary *report in reports) {
        NSURL *url = report[@"url"];
        NSString *created = SGReportDate(report);
        NSString *subtitle = created.length ? SGLocalizedFormat(@"problem.created_fmt", created) : @"";
        SGModRow *row = SGActionRow(SGReportTitle(report), subtitle, ^{ SGShareReport(url); });
        row.symbol = [report[@"kind"] isEqualToString:@"uncaught-exception"] ? @"exclamationmark.triangle" : @"doc.text";
        [rows addObject:row];
    }
    NSMutableArray<SGModSection *> *sections = [NSMutableArray arrayWithObject:SGSection(nil, rows)];
    if (reports.count) {
        SGModRow *clear = SGActionRow(SGLocalized(@"problem.delete_all"), SGLocalized(@"problem.delete_subtitle"), ^{
            SGDeleteAllProblemReports(NULL);
        });
        clear.color = SGRed();
        clear.symbol = @"trash";
        [sections addObject:SGSection(nil, @[clear])];
    }
    SGModPage *page = [[SGModPage alloc] initWithTitle:SGLocalized(@"problem.list") intro:nil sections:sections footer:SGLocalized(@"problem.list_footer")];
    return page;
}

UIViewController *SGProblemReportsPage(void) {
    SGInstallProblemReportExceptionCapture();
    NSMutableArray<SGModSection *> *sections = [NSMutableArray array];
    NSURL *pending = SGProblemReportPendingCrashURL();
    if (pending) {
        SGModRow *share = SGActionRow(SGLocalized(@"problem.pending_share"), SGLocalized(@"problem.pending_subtitle"), ^{
            SGAcknowledgeProblemReport(pending);
            SGShareReport(pending);
        });
        share.symbol = @"exclamationmark.triangle.fill";
        SGModRow *dismiss = SGActionRow(SGLocalized(@"problem.pending_dismiss"), nil, ^{
            SGAcknowledgeProblemReport(pending);
        });
        dismiss.symbol = @"xmark.circle";
        [sections addObject:SGSection(SGLocalized(@"problem.pending"), @[share, dismiss])];
    }

    SGModRow *create = SGActionRow(SGLocalized(@"problem.create"), SGLocalized(@"problem.create_subtitle"), ^{ SGComposeDiagnosticReport(); });
    create.symbol = @"plus.bubble";
    SGModRow *share = SGActionRow(SGLocalized(@"problem.share"), SGLocalized(@"problem.share_subtitle"), ^{
        SGShareReport(SGReadProblemReports(NULL).firstObject[@"url"]);
    });
    share.symbol = @"square.and.arrow.up";
    share.visible = ^BOOL { return SGReadProblemReports(NULL).count > 0; };
    share.hidesWhenUnavailable = YES;
    SGModRow *stored = SGPageRow(SGLocalized(@"problem.list"), ^UIViewController *{ return SGStoredReportsPage(); });
    stored.subtitle = SGLocalized(@"problem.list_subtitle");
    stored.symbol = @"doc.on.doc";
    SGModRow *clear = SGActionRow(SGLocalized(@"problem.delete_all"), SGLocalized(@"problem.delete_subtitle"), ^{ SGDeleteAllProblemReports(NULL); });
    clear.symbol = @"trash";
    clear.color = SGRed();
    clear.visible = ^BOOL { return SGReadProblemReports(NULL).count > 0; };
    clear.hidesWhenUnavailable = YES;
    SGModRow *count = SGStatRow(SGLocalized(@"problem.count"), ^NSString *{ return [NSString stringWithFormat:@"%lu", (unsigned long)SGReadProblemReports(NULL).count]; });
    count.symbol = @"doc.text";
    [sections addObject:SGSection(nil, @[count, create, share, stored, clear])];

    // Reporting outside the app: the GitHub form asks for the details a maintainer needs, and the
    // email row stays as a fallback. Neither attaches a report unless the user does so explicitly.
    SGModRow *github = SGLinkRow(SGLocalized(@"about.report_issue"), SGLocalized(@"problem.github_subtitle"), SGIssueFormURL);
    github.symbol = @"ladybug";
    SGModRow *email = SGLinkRow(SGLocalized(@"about.email_support"), @"codeboy2012@spotium.dpdns.org", @"mailto:codeboy2012@spotium.dpdns.org");
    email.symbol = @"envelope";
    [sections addObject:SGSection(nil, @[github, email])];

    return [[SGModPage alloc] initWithTitle:SGLocalized(@"problem.reports") intro:nil sections:sections footer:SGLocalized(@"problem.footer")];
}

UIViewController *SGAppLanguagePage(void) {
    NSArray<NSString *> *names = SGAppLanguageNames();
    NSArray<NSString *> *codes = SGAppLanguageCodes();
    NSMutableArray<NSString *> *notes = [NSMutableArray arrayWithObject:SGLocalizedFormat(@"language.spotify_language",
        SGAppLanguageDisplayNameForCode(SGResolveAppLanguage(NSLocale.preferredLanguages, 0)))];
    for (NSUInteger i = 1; i < codes.count; i++) {
        [notes addObject:[codes[i] isEqualToString:@"en"] ? SGLocalized(@"language.builtin") : SGLocalized(@"language.status")];
    }
    SGModRow *language = SGChoiceRow(SGLocalized(@"language.title"), SGLocalized(@"language.subtitle"), SGKeyAppLanguage, names, 0);
    language.symbol = @"globe";
    language.choiceNotes = notes;
    language.choiceFooter = SGLocalized(@"language.footer");
    SGModRow *spotifyLanguage = SGStatRow(SGLocalized(@"language.spotify_language_label"), ^NSString *{
        return SGAppLanguageDisplayNameForCode(SGAppLanguageCodeForIndex(0, NSLocale.preferredLanguages));
    });
    spotifyLanguage.symbol = @"music.note";
    SGModRow *help = SGLinkRow(SGLocalized(@"language.help_translate"), nil, SGRepoURL);
    help.symbol = @"character.book.closed";
    SGModPage *page = [[SGModPage alloc] initWithTitle:SGLocalized(@"language.title") intro:nil sections:@[
        SGSection(nil, @[language, spotifyLanguage]),
        SGSection(nil, @[help]),
    ] footer:SGLocalized(@"language.footer")];
    return page;
}

// After an uncaught exception is captured, offer the report once the app is next usable. The prompt
// waits for Spotify's own startup screens and the welcome tour rather than covering them.
static BOOL sgCrashPromptOffered;

static void SGOfferPendingCrashReport(NSInteger tries) {
    if (sgCrashPromptOffered || !SGAskAfterCrashEnabled()) return;
    NSURL *url = SGProblemReportPendingCrashURL();
    if (!url) return;
    UIViewController *top = SGTopController();
    BOOL busy = !top || SGOnboardingShowing() || [top isKindOfClass:UIAlertController.class] || top.presentedViewController != nil;
    if (busy) {
        if (tries <= 0) {
            SGLog(@"problem report notice: screen stayed busy; kept for Mod Info > Problem reports");
            return;
        }
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(4 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            SGOfferPendingCrashReport(tries - 1);
        });
        return;
    }
    sgCrashPromptOffered = YES;
    SGAcknowledgeProblemReport(url);
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:SGLocalized(@"crash.prompt_title")
                                                                   message:SGLocalized(@"crash.prompt_message")
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [sheet addAction:[UIAlertAction actionWithTitle:SGLocalized(@"crash.prompt_share") style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.35 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{ SGShareReport(url); });
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:SGLocalized(@"crash.prompt_view") style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.35 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            SGShowPage(SGTopController(), SGProblemReportsPage());
        });
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:SGLocalized(@"crash.prompt_cancel") style:UIAlertActionStyleCancel handler:nil]];
    [top presentViewController:sheet animated:YES completion:nil];
    SGLog(@"problem report notice: offered a local crash report");
}

void SGWatchForProblemReports(void) {
    static BOOL launched;
    [NSNotificationCenter.defaultCenter addObserverForName:UIApplicationDidBecomeActiveNotification
                                                    object:nil
                                                     queue:NSOperationQueue.mainQueue
                                                usingBlock:^(NSNotification *note) {
        if (launched) return;
        launched = YES;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(4 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            SGOfferPendingCrashReport(10);
        });
    }];
}
