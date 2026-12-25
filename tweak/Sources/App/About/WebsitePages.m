// The Announcements page reached from Mod Info. It reads only the cached, validated notices and
// status from WebsiteAPI.m, draws them at once, and refreshes in the background; a refresh or a
// dismissal rebuilds the rows in place. Dismissals are stored per channel with the server's
// dismissId (id plus content revision), so a changed notice can appear again.
#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import "UpdateParser.h"
#import "WebsiteAPI.h"

@interface SGWebsiteNoticesPage : SGModPage
@end

@implementation SGWebsiteNoticesPage

- (instancetype)init {
    if (!(self = [super initWithTitle:@"Announcements"
                                  intro:@"Service status and announcements from the Spotium website API. Saved copies are shown when the service cannot be reached."
                               sections:@[]
                                 footer:nil])) return nil;
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(serviceChanged)
                                               name:SGWebsiteAPIDidUpdateNotification object:nil];
    SGWebsiteAPIRefresh(NO);
    return self;
}

- (void)dealloc {
    [NSNotificationCenter.defaultCenter removeObserver:self];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    [self serviceChanged];
}

- (void)serviceChanged {
    // A refresh that lands before the page appears is drawn by viewDidLoad instead.
    if (!self.isViewLoaded) return;
    [self replaceSections:[self sections]];
}

- (NSString *)hintForNotice:(NSDictionary *)notice {
    BOOL dismissible = [notice[@"dismissible"] boolValue];
    NSString *url = notice[@"url"];
    if (dismissible && url.length) return @"Tap to open or dismiss";
    if (dismissible) return @"Tap to dismiss";
    if (url.length) return @"Tap to open";
    return nil;
}

- (void)offerNotice:(NSDictionary *)notice {
    NSString *dismissId = notice[@"dismissId"];
    NSString *url = notice[@"url"];
    BOOL dismissible = [notice[@"dismissible"] boolValue];
    if (!dismissible) {
        if (url.length) SGOpenURL(url);
        return;
    }
    UIViewController *top = SGTopController();
    if (!top) return;
    __weak SGWebsiteNoticesPage *weakSelf = self;
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:notice[@"title"]
                                                                  message:nil
                                                           preferredStyle:UIAlertControllerStyleActionSheet];
    if (url.length) {
        [sheet addAction:[UIAlertAction actionWithTitle:@"Open link" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
            SGOpenURL(url);
        }]];
    }
    [sheet addAction:[UIAlertAction actionWithTitle:@"Dismiss" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) {
        __strong SGWebsiteNoticesPage *strongSelf = weakSelf;
        if (!strongSelf) return;
        SGWebsiteAPIDismissNotice(dismissId);
        [strongSelf serviceChanged];
    }]];
    [sheet addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    sheet.popoverPresentationController.sourceView = top.view;
    sheet.popoverPresentationController.sourceRect = CGRectMake(CGRectGetMidX(top.view.bounds), CGRectGetMidY(top.view.bounds), 1, 1);
    [top presentViewController:sheet animated:YES completion:nil];
}

- (NSArray<SGModSection *> *)sections {
    NSMutableArray<SGModSection *> *result = [NSMutableArray array];
    NSString *maintenance = SGWebsiteAPIMaintenanceMessage();
    if (maintenance.length) {
        SGModRow *row = [SGModRow new];
        row.title = @"Service notice";
        row.subtitle = maintenance;
        row.symbol = @"exclamationmark.triangle.fill";
        row.color = [UIColor colorWithRed:1.0 green:0.78 blue:0.12 alpha:1.0];
        [result addObject:SGSection(@"Service status", @[row])];
    }

    NSMutableArray<SGModRow *> *rows = [NSMutableArray array];
    NSArray<NSDictionary<NSString *, id> *> *notices = SGWebsiteAPIVisibleNotices();
    if (!SGWebsiteAPIHasCachedData() && notices.count == 0) {
        SGModRow *row = [SGModRow new];
        row.title = @"No data yet";
        row.subtitle = @"Announcements have not been loaded yet. They refresh automatically when the Spotium service is reachable.";
        row.symbol = @"hourglass";
        [rows addObject:row];
    } else if (notices.count == 0) {
        SGModRow *row = [SGModRow new];
        row.title = @"No announcements";
        row.subtitle = @"There are no active announcements right now.";
        row.symbol = @"checkmark.circle";
        [rows addObject:row];
    }
    __weak SGWebsiteNoticesPage *weakSelf = self;
    for (NSDictionary<NSString *, id> *notice in notices) {
        SGModRow *row = [SGModRow new];
        row.title = notice[@"title"];
        NSString *body = notice[@"body"];
        NSString *hint = [self hintForNotice:notice];
        row.subtitle = hint.length ? [body stringByAppendingFormat:@"\n\n%@", hint] : body;
        BOOL critical = [notice[@"level"] isEqualToString:@"critical"];
        row.symbol = critical ? @"exclamationmark.triangle.fill" : @"megaphone";
        if (critical) row.color = [UIColor colorWithRed:1.0 green:0.42 blue:0.38 alpha:1.0];
        if ([notice[@"dismissible"] boolValue] || [notice[@"url"] length]) {
            row.action = ^{
                __strong SGWebsiteNoticesPage *strongSelf = weakSelf;
                [strongSelf offerNotice:notice];
            };
        }
        [rows addObject:row];
    }
    [result addObject:SGNotedSection(@"Announcements", rows,
        @"Announcements come from the Spotium service. Dismissing one remembers its current version; if its content changes, it can appear again.")];
    return result;
}

@end

UIViewController *SGWebsiteNoticesPage(void) {
    return [SGWebsiteNoticesPage new];
}
