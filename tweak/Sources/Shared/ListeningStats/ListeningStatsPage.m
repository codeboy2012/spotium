// ListeningStats.h says what Listening stats is. This is its page, in the Phase 13 look,
// CH-DA-04): Week/Month/Year/All segmented, the circular "When you listen" plot, the period summary,
// the tops of the period and a History page with import, export and erase.
//
// Adapted for Spotium from Vitrine's Shared/ListeningStats/ListeningStatsPage.m (GPL-3.0; Vitrine
// contributors; audited at commit 25deb9a6c40ed23696f982c8744a3b7daf0757a8; see
// docs/research/vitrine/vitrine-porting-status.md). Spotium changes: plain strings instead of
// Vitrine's localisation macro, Spotium's own alert and share helpers, Spotify's export is written
// as Streaming_History_Audio_Spotium.json, and the Phase 13 Look page.
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#import "Core/SGCore.h"
#import "Settings/SGLook.h"
#import "Settings/SGModPage.h"
#import "Settings/SGPageStyle.h"
#import "Shared/LookExtras/SGLookPrefs.h"
#import "ListeningStats.h"
#import "SGPlayLog.h"

static void showNotice(NSString *title, NSString *message) {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:title message:message preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
    [SGTopController() presentViewController:alert animated:YES completion:nil];
}

static void shareFile(NSURL *url, void (^done)(UIActivityType activity, BOOL completed, NSArray *items, NSError *error)) {
    UIActivityViewController *sheet = [[UIActivityViewController alloc] initWithActivityItems:@[url] applicationActivities:nil];
    UIViewController *owner = SGTopController();
    sheet.popoverPresentationController.sourceView = owner.view;
    sheet.popoverPresentationController.sourceRect = CGRectMake(owner.view.bounds.size.width / 2, owner.view.bounds.size.height / 2, 0, 0);
    sheet.completionWithItemsHandler = ^(UIActivityType activity, BOOL completed, NSArray *items, NSError *error) {
        if (done) done(activity, completed, items, error);
    };
    [owner presentViewController:sheet animated:YES completion:nil];
}

static NSString *dayText(int64_t when) {
    NSDateFormatter *formatter = [NSDateFormatter new];
    formatter.dateStyle = NSDateFormatterMediumStyle;
    formatter.timeStyle = NSDateFormatterNoStyle;
    return [formatter stringFromDate:[NSDate dateWithTimeIntervalSince1970:(NSTimeInterval)when]];
}

static NSString *rangeText(int64_t since, int64_t firstPlay) {
    if (since <= 0) {
        if (firstPlay <= 0) return @"No plays yet";
        since = SGDayStart(firstPlay);
    }
    return [NSString stringWithFormat:@"%@ - %@", dayText(since), dayText((int64_t)time(NULL))];
}

static NSString *hourName(NSInteger hour) {
    NSInteger twelve = hour % 12;
    return [NSString stringWithFormat:@"%ld %@", (long)(twelve == 0 ? 12 : twelve), hour < 12 ? @"AM" : @"PM"];
}

static NSString *whenSummary(const int64_t counts[24]) {
    NSInteger hour = SGBusiestHour(counts);
    if (hour < 0) return @"No plays yet";
    NSString *part = hour >= 5 && hour < 12 ? @"Mornings" : hour >= 12 && hour < 17 ? @"Afternoons" :
                     hour >= 17 && hour < 22 ? @"Evenings" : @"Nights";
    return [NSString stringWithFormat:@"%@, most around %@", part, hourName(hour)];
}

#pragma mark - import, export and erase

static BOOL sg_importing, sg_exporting;

@interface SGStatsExportPicker : NSObject <UIDocumentPickerDelegate>
@property (nonatomic, weak) UITableViewController *page;
@end

@implementation SGStatsExportPicker

- (void)documentPicker:(UIDocumentPickerViewController *)picker didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    UITableViewController *page = self.page;
    sg_importing = YES;
    [page.tableView reloadData];
    UIAccessibilityPostNotification(UIAccessibilityAnnouncementNotification, @"Importing");
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        NSMutableArray<SGPlay *> *plays = [NSMutableArray array];
        NSUInteger files = 0;
        for (NSURL *url in urls) {
            NSData *data = [NSData dataWithContentsOfURL:url options:NSDataReadingMappedIfSafe error:nil];
            NSArray<NSData *> *jsons = [url.pathExtension.lowercaseString isEqualToString:@"zip"] ? SGJSONFilesInZip(data) : (data ? @[data] : @[]);
            for (NSData *json in jsons) {
                NSArray<SGPlay *> *found = SGPlaysFromExport(json);
                if (!found) continue;
                files++;
                [plays addObjectsFromArray:found];
            }
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            sg_importing = NO;
            [page.tableView reloadData];
            if (!files) {
                showNotice(@"No listening history found", @"Pick the StreamingHistory_music or Streaming_History_Audio files of Spotify's data export, or the zip they came in.");
                return;
            }
            NSUInteger added = [SGListeningLog() merge:plays];
            SGLog(@"stats: %lu plays in %lu files, %lu new", (unsigned long)plays.count, (unsigned long)files, (unsigned long)added);
            [page.tableView reloadData];
            showNotice(@"Imported", files == 1
                           ? [NSString stringWithFormat:@"%@ added from 1 file, %lu skipped as already here.", SGLookPlaysText(added), (unsigned long)(plays.count - added)]
                           : [NSString stringWithFormat:@"%@ added from %lu files, %lu skipped as already here.", SGLookPlaysText(added), (unsigned long)files, (unsigned long)(plays.count - added)]);
        });
    });
}

@end

static void pickExport(UITableViewController *page) {
    if (sg_importing) return;
    static SGStatsExportPicker *delegate;
    if (!delegate) delegate = [SGStatsExportPicker new];
    delegate.page = page;
    UIDocumentPickerViewController *picker = [[UIDocumentPickerViewController alloc] initForOpeningContentTypes:@[UTTypeJSON, UTTypeZIP] asCopy:YES];
    picker.allowsMultipleSelection = YES;
    picker.delegate = delegate;
    [SGTopController() presentViewController:picker animated:YES completion:nil];
}

static void exportHistory(UITableViewController *page) {
    if (sg_exporting) return;
    NSArray<SGPlay *> *plays = [SGListeningLog().plays copy];
    if (!plays.count) {
        showNotice(@"Nothing to export", @"No plays are recorded or imported yet.");
        return;
    }
    sg_exporting = YES;
    [page.tableView reloadData];
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        NSData *data = SGExtendedHistoryJSON(plays);
        NSURL *url = [NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:@"Streaming_History_Audio_Spotium.json"]];
        BOOL written = data && [data writeToURL:url atomically:YES];
        dispatch_async(dispatch_get_main_queue(), ^{
            sg_exporting = NO;
            [page.tableView reloadData];
            SGLog(@"stats: %lu plays %@", (unsigned long)plays.count, written ? @"exported" : @"not exported, the file was not written");
            if (!written) {
                showNotice(@"Not exported", @"The file could not be written.");
                return;
            }
            shareFile(url, ^(UIActivityType activity, BOOL completed, NSArray *items, NSError *error) {
                if (completed || !activity) [NSFileManager.defaultManager removeItemAtURL:url error:nil];
            });
        });
    });
}

static void eraseHistory(UITableViewController *page) {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Erase listening history?"
                                                                  message:@"Every play recorded on this phone and every one imported is deleted. Spotify's own history is untouched."
                                                           preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"Erase" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) {
        [SGListeningLog() erase];
        [page.tableView reloadData];
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    [SGTopController() presentViewController:alert animated:YES completion:nil];
}

// History (CH-DA-04): the reference page's History card, with the switches and data actions that
// exist in Spotium. Recap announcements and Spotify account recap screens are not available.
static UIViewController *historyPage(void) {
    SGModPage *holder = [[SGModPage alloc] initWithTitle:@"History" intro:nil sections:@[] footer:nil];
    __weak SGModPage *weakPage = holder;
    SGModRow *import = SGWithSymbol(SGStatActionRow(@"Import Spotify's data export", nil,
                                                    ^NSString *{ return sg_importing ? @"Importing…" : nil; }, nil), @"square.and.arrow.down");
    SGModRow *exportRow = SGWithSymbol(SGStatActionRow(@"Export listening history",
                                                       @"Every play here, as a Streaming_History_Audio file that this page imports again",
                                                       ^NSString *{ return sg_exporting ? @"Exporting…" : nil; }, nil), @"square.and.arrow.up");
    SGModRow *erase = SGWithSymbol(SGActionRow(@"Clear listening history", nil, nil), @"trash");
    erase.color = SGRed();
    SGModPage *page = [[SGModPage alloc] initWithTitle:@"History" intro:nil sections:@[
        SGNotedSection(nil, @[
            SGSwitchRow(@"Record plays", @"Record plays on this phone once they run 30 seconds, or half of a shorter track", SGKeyListeningStats),
        ], @"Everything stays on this phone: the log is in the app's Application Support folder, out of the settings backup."),
        SGNotedSection(@"Spotify data", @[import, exportRow],
                       @"In Spotify's account privacy settings, ask for your data: StreamingHistory_music files, or the extended streaming history's Streaming_History_Audio files. Pick the JSON files or the zip they came in. Plays already here are skipped."),
        SGSection(nil, @[erase]),
    ] footer:nil];
    page.look = YES;
    __weak SGModPage *weak = page;
    import.action = ^{ pickExport(weak); };
    exportRow.action = ^{ exportHistory(weak); };
    erase.action = ^{ eraseHistory(weak); };
    (void)weakPage;
    return page;
}

#pragma mark - the circular "When you listen" plot

@interface SGListeningChartView : UIView
@property (nonatomic, readonly) int64_t *counts;
@property (nonatomic, copy) NSString *summary;
- (instancetype)initWithCounts:(const int64_t *)counts summary:(NSString *)summary;
- (void)updateCounts:(const int64_t *)counts summary:(NSString *)summary;
@end

@implementation SGListeningChartView {
    int64_t _counts[24];
}

- (instancetype)initWithCounts:(const int64_t *)counts summary:(NSString *)summary {
    if (!(self = [super initWithFrame:CGRectMake(0, 0, 260, 240)])) return nil;
    for (int h = 0; h < 24; h++) _counts[h] = counts[h];
    _summary = [summary copy];
    self.backgroundColor = UIColor.clearColor;
    self.opaque = NO;
    self.contentMode = UIViewContentModeRedraw;
    self.isAccessibilityElement = YES;
    self.accessibilityLabel = [NSString stringWithFormat:@"When you listen. %@", summary];
    return self;
}

- (int64_t *)counts { return _counts; }

- (void)updateCounts:(const int64_t *)counts summary:(NSString *)summary {
    BOOL changed = NO;
    for (int h = 0; h < 24; h++) {
        if (_counts[h] != counts[h]) changed = YES;
        _counts[h] = counts[h];
    }
    if (![summary isEqualToString:_summary]) { _summary = [summary copy]; changed = YES; }
    if (!changed) return;
    self.accessibilityLabel = [NSString stringWithFormat:@"When you listen. %@", _summary];
    [self setNeedsDisplay];
}

- (void)drawRect:(CGRect)rect {
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    CGPoint center = CGPointMake(CGRectGetMidX(self.bounds), CGRectGetMidY(self.bounds));
    CGFloat outer = MIN(self.bounds.size.width, self.bounds.size.height) / 2 - 22;
    CGFloat inner = outer - 52;
    [[UIColor colorWithWhite:1 alpha:0.08] setStroke];
    UIBezierPath *ring = [UIBezierPath bezierPathWithArcCenter:center radius:(outer + inner) / 2 startAngle:0 endAngle:M_PI * 2 clockwise:YES];
    ring.lineWidth = outer - inner;
    [ring stroke];

    int64_t most = 0;
    for (int h = 0; h < 24; h++) most = MAX(most, _counts[h]);
    NSInteger busiest = SGBusiestHour(_counts);
    for (int h = 0; h < 24; h++) {
        if (_counts[h] <= 0) continue;
        CGFloat angle = ((CGFloat)h / 24.0) * M_PI * 2 - M_PI_2;
        CGFloat length = 20 + (outer - inner - 8) * ((CGFloat)_counts[h] / (CGFloat)MAX(most, 1));
        CGFloat x0 = center.x + cos(angle) * (inner - 2), y0 = center.y + sin(angle) * (inner - 2);
        CGFloat x1 = center.x + cos(angle) * (inner - 2 - length), y1 = center.y + sin(angle) * (inner - 2 - length);
        CGContextSetLineWidth(ctx, 6);
        CGContextSetLineCap(ctx, kCGLineCapRound);
        UIColor *colour = h == busiest ? SGLookAccent() : [SGLookAccent() colorWithAlphaComponent:0.4];
        CGContextSetStrokeColorWithColor(ctx, colour.CGColor);
        CGContextMoveToPoint(ctx, x0, y0);
        CGContextAddLineToPoint(ctx, x1, y1);
        CGContextStrokePath(ctx);
    }

    NSString *top = @"When you listen";
    NSString *bottom = _summary ?: @"No plays yet";
    NSMutableParagraphStyle *paragraph = [NSMutableParagraphStyle new];
    paragraph.alignment = NSTextAlignmentCenter;
    NSDictionary *topAttrs = @{NSFontAttributeName: [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold],
                               NSForegroundColorAttributeName: UIColor.whiteColor, NSParagraphStyleAttributeName: paragraph};
    NSDictionary *bottomAttrs = @{NSFontAttributeName: [UIFont systemFontOfSize:11 weight:UIFontWeightRegular],
                                  NSForegroundColorAttributeName: SGGrey(), NSParagraphStyleAttributeName: paragraph};
    [top drawInRect:CGRectMake(center.x - 70, center.y - 20, 140, 20) withAttributes:topAttrs];
    [bottom drawInRect:CGRectMake(center.x - 74, center.y + 4, 148, 30) withAttributes:bottomAttrs];
}

@end

#pragma mark - the page

static int64_t periodMs(NSArray<SGPlay *> *plays, int64_t since, int64_t until) {
    int64_t total = 0;
    for (SGPlay *play in plays) {
        if (play.end <= 0 || play.ms <= 0) continue;
        if (since > 0 && play.end < since) continue;
        if (until > 0 && play.end >= until) continue;
        total += play.ms;
    }
    return total;
}

static NSString *headingText(SGLookStatsPeriod period) {
    if (period == SGLookStatsWeek) return @"This week so far";
    if (period == SGLookStatsMonth) return @"This month so far";
    if (period == SGLookStatsYear) return @"This year so far";
    return @"All time";
}

static NSString *daysText(NSUInteger days) {
    if (!days) return @"No plays yet";
    return [NSString stringWithFormat:@"%lu day%@", (unsigned long)days, days == 1 ? @"" : @"s"];
}

@interface SGListeningStatsController : SGPage
@property (nonatomic, strong) UIView *topBanner;
@end

@implementation SGListeningStatsController {
    SGLookStatsPeriod _period;
    UIView *_header;
    UISegmentedControl *_segments;
    UILabel *_heading, *_summary, *_range;
    SGListeningChartView *_clock;
    SGStats *_stats;
    NSArray<SGStatEntry *> *_tracks, *_artists, *_albums;
    NSString *_todayText, *_currentText, *_bestText, *_mostlyText;
}

- (instancetype)init {
    if (!(self = [super initWithStyle:UITableViewStyleInsetGrouped])) return nil;
    self.title = @"Listening stats";
    _period = SGLookStatsWeek;
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    SGLookStyle(self);
    UIView *header = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 320, 388)];
    _header = header;

    _segments = [[UISegmentedControl alloc] initWithItems:@[@"Week", @"Month", @"Year", @"All"]];
    _segments.selectedSegmentIndex = _period;
    _segments.selectedSegmentTintColor = [UIColor colorWithWhite:0x58 / 255.0 alpha:1];
    _segments.backgroundColor = [UIColor colorWithWhite:1 alpha:0.08];
    [_segments setTitleTextAttributes:@{NSForegroundColorAttributeName: UIColor.whiteColor, NSFontAttributeName: [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold]} forState:UIControlStateNormal];
    [_segments setTitleTextAttributes:@{NSForegroundColorAttributeName: UIColor.blackColor, NSFontAttributeName: [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold]} forState:UIControlStateSelected];
    _segments.accessibilityLabel = @"Stats period";
    [_segments addTarget:self action:@selector(periodChanged) forControlEvents:UIControlEventValueChanged];
    [header addSubview:_segments];

    _heading = [UILabel new];
    _heading.font = [UIFont systemFontOfSize:17 weight:UIFontWeightBold];
    _heading.textColor = UIColor.whiteColor;
    [header addSubview:_heading];
    _summary = [UILabel new];
    _summary.font = [UIFont systemFontOfSize:13 weight:UIFontWeightRegular];
    _summary.textColor = SGGrey();
    [header addSubview:_summary];
    int64_t zero[24] = {0};
    SGListeningStatsController *page = self;
    SGListeningChartView *chart = [[SGListeningChartView alloc] initWithCounts:zero summary:@""];
    page.topBanner = chart;
    _clock = chart;
    [header addSubview:_clock];
    _range = [UILabel new];
    _range.font = [UIFont systemFontOfSize:12 weight:UIFontWeightRegular];
    _range.textColor = SGGrey();
    _range.textAlignment = NSTextAlignmentCenter;
    [header addSubview:_range];

    self.tableView.tableHeaderView = header;
    [self refresh];
}

- (void)viewWillLayoutSubviews {
    [super viewWillLayoutSubviews];
    CGFloat width = self.tableView.bounds.size.width;
    _header.frame = CGRectMake(0, 0, width, 388);
    CGFloat inset = 20;
    _segments.frame = CGRectMake(inset, 12, width - 2 * inset, 34);
    _heading.frame = CGRectMake(inset + 4, 62, width - 2 * inset - 8, 22);
    _summary.frame = CGRectMake(inset + 4, 86, width - 2 * inset - 8, 18);
    _clock.frame = CGRectMake((width - 250) / 2, 108, 250, 240);
    _range.frame = CGRectMake(inset, 352, width - 2 * inset, 16);
    if (self.tableView.tableHeaderView != _header) self.tableView.tableHeaderView = _header;
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self refresh];
}

- (void)periodChanged {
    _period = (SGLookStatsPeriod)MAX(0, MIN(3, _segments.selectedSegmentIndex));
    [self refresh];
}

- (void)refresh {
    NSArray<SGPlay *> *plays = SGListeningLog().plays;
    int64_t now = (int64_t)time(NULL);
    int64_t since = SGLookStatsPeriodStart(_period, now);
    _stats = SGStatsBetween(plays, since, 0, 8);
    _tracks = _stats.tracks;
    _artists = _stats.artists;
    _albums = _stats.albums;
    [self refreshOverview];
}

// Updates the chart, the period summary and the listening insights above the tops.
- (void)refreshOverview {
    NSArray<SGPlay *> *plays = SGListeningLog().plays;
    int64_t now = (int64_t)time(NULL);
    int64_t since = SGLookStatsPeriodStart(_period, now);
    int64_t firstPlay = 0;
    for (SGPlay *play in plays) if (play.end > 0 && (firstPlay == 0 || play.end < firstPlay)) firstPlay = play.end;

    int64_t counts[24] = {0};
    SGHourCounts(plays, since, 0, counts);
    [_clock updateCounts:counts summary:whenSummary(counts)];
    _heading.text = headingText(_period);
    NSString *mostly = _stats.topArtist ? [NSString stringWithFormat:@"mostly %@", _stats.topArtist.name] : @"nothing yet";
    _summary.text = [NSString stringWithFormat:@"%@ · %@ · %@", SGLookDurationText(periodMs(plays, since, 0)), SGLookPlaysText(_stats.plays), mostly];
    _range.text = rangeText(since, firstPlay);

    NSUInteger best = 0;
    NSUInteger current = SGPlayStreaks(plays, now, &best);
    _todayText = SGLookDurationText(periodMs(plays, SGDayStart(now), 0));
    _currentText = daysText(current);
    _bestText = daysText(best);
    _mostlyText = _stats.topArtist ? _stats.topArtist.name : @"Nothing yet";
    [self.tableView reloadData];
}

- (NSArray<NSString *> *)sectionTitles { return @[@"Listening", @"Top tracks", @"Top artists", @"Top albums", @"History"]; }
- (NSArray<SGStatEntry *> *)entriesForSection:(NSInteger)section {
    if (section == 1) return _tracks;
    if (section == 2) return _artists;
    if (section == 3) return _albums;
    return nil;
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)table { return 5; }
- (UIView *)tableView:(UITableView *)table viewForHeaderInSection:(NSInteger)section {
    return SGLookSectionHeader([self sectionTitles][(NSUInteger)section]);
}
- (CGFloat)tableView:(UITableView *)table heightForHeaderInSection:(NSInteger)section { return 34; }
- (CGFloat)tableView:(UITableView *)table heightForFooterInSection:(NSInteger)section { return CGFLOAT_MIN; }

- (NSInteger)tableView:(UITableView *)table numberOfRowsInSection:(NSInteger)section {
    if (section == 0) return 4;
    if (section == 4) return 1;
    return MAX(1, (NSInteger)[self entriesForSection:section].count);
}

- (UITableViewCell *)tableView:(UITableView *)table cellForRowAtIndexPath:(NSIndexPath *)path {
    UITableViewCell *cell = SGDequeueCell(table, @"stats");
    cell.backgroundColor = SGLookCard();
    cell.selectionStyle = UITableViewCellSelectionStyleNone;
    cell.accessoryView = nil;
    if (path.section == 0) {
        NSArray<NSString *> *titles = @[@"Today", @"Current streak", @"Best streak", @"Mostly"];
        NSArray<NSString *> *values = @[_todayText ?: @"0 min", _currentText ?: @"No plays yet", _bestText ?: @"No plays yet", _mostlyText ?: @"Nothing yet"];
        NSInteger row = MAX(0, MIN(3, path.row));
        SGFillCell(cell, titles[(NSUInteger)row], values[(NSUInteger)row], nil, nil);
    } else if (path.section == 4) {
        SGFillCell(cell, @"History", @"Import, export or clear listening history", nil, @"clock.arrow.circlepath");
        cell.selectionStyle = UITableViewCellSelectionStyleDefault;
        cell.accessoryView = SGSymbolView(@"chevron.right", 13, UIImageSymbolWeightSemibold, 16);
    } else {
        NSArray<SGStatEntry *> *entries = [self entriesForSection:path.section];
        if (path.row < (NSInteger)entries.count) {
            SGStatEntry *entry = entries[(NSUInteger)path.row];
            SGFillCell(cell, [NSString stringWithFormat:@"%ld. %@", (long)path.row + 1, entry.name], entry.detail, nil, nil);
            UILabel *value = [UILabel new];
            value.font = [UIFont systemFontOfSize:13 weight:UIFontWeightRegular];
            value.textColor = SGGrey();
            value.text = SGLookPlaysText(entry.plays);
            [value sizeToFit];
            cell.accessoryView = value;
        } else {
            SGFillCell(cell, @"Nothing yet", nil, nil, nil);
        }
    }
    UIListContentConfiguration *content = (UIListContentConfiguration *)cell.contentConfiguration;
    content.textProperties.font = SGLookTitleFont();
    content.secondaryTextProperties.font = SGLookSubtitleFont();
    cell.contentConfiguration = content;
    return cell;
}

- (void)tableView:(UITableView *)table didSelectRowAtIndexPath:(NSIndexPath *)path {
    [table deselectRowAtIndexPath:path animated:YES];
    if (path.section == 4) [self.navigationController pushViewController:historyPage() animated:YES];
}

@end

NSString *SGListeningSummary(void) {
    return SGFlag(SGKeyListeningStats, YES) ? @"On" : @"Off";
}

UIViewController *SGListeningStatsPage(void) {
    return [SGListeningStatsController new];
}
