// Phase 14 rendered look-page harness. It launches the real Phase 13 pages from the shipped sources
// in a dark navigation controller on the iOS simulator, so screenshots show actual UIKit output of
// SGLook/SGModPage/LookPages/AIContent/FontImport/TabPicker/ListeningStatsPage, with stubs.m standing in
// for Spotify and network dependencies.
//
//   xcrun simctl launch <udid> com.vojta.phase14lookharness page=accent [set=key:value ...]
//       [toggle=<section>.<row>] [swatch=<section>.<row>:<i>] [pill=<section>.<row>:<i>]
//       [card=<section>.<row>:<i>] [slider=<section>.<row>:<value>] [select=<section>.<row>] [back] [dump] [keep] [scroll=<points>]
//
// `set=key:value` stores a value before the page opens (for state screenshots). Without `keep`, every
// spotifyglass.* preference is cleared first so captures are deterministic. Actions run one every
// 0.7 s from 1.2 s in; `dump` logs the visible rows, preference values and restart bar state.
#import <UIKit/UIKit.h>
#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import "Settings/SGLook.h"
#import "App/LookPages.h"
#import "App/WorkshopPages.h"
#import "App/SettingsSearch.h"
#import "Shared/AIContent/AIContent.h"
#import "Shared/Lyrics/Lyrics.h"
#import "Shared/Fonts/Fonts.h"
#import "Shared/ListeningStats/ListeningStats.h"
#import "Shared/Flags/Flags.h"
#import "Redesigned/Navbar/Navbar.h"
#import "hook_checks.h"

// Settings-wide search fixture (CH-MI-05): the real SGSettingsSearchPage over a small root fixture
// with an Appearance section (a page row and a switch), a page with a nested page, and a choice row.
@interface SGSearchFixtureAccentPage : SGModPage
@end
@implementation SGSearchFixtureAccentPage
@end
@interface SGSearchFixturePronunciationPage : SGModPage
@end
@implementation SGSearchFixturePronunciationPage
@end
@interface SGSearchFixtureRootPage : SGModPage
@end
@implementation SGSearchFixtureRootPage
@end

static UIViewController *searchFixtureAccentPage(void) {
    SGSearchFixtureAccentPage *page = [[SGSearchFixtureAccentPage alloc] initWithTitle:@"Accent fixture" intro:nil
        sections:@[SGSection(nil, @[SGStatRow(@"Accent preview", ^NSString *{ return @""; })])] footer:nil];
    page.look = YES;
    return page;
}

static UIViewController *searchFixturePronunciationPage(void) {
    SGModRow *alphabet = SGChoiceRow(@"Alphabet", @"Script for the readings under the lyrics (Latin or Hangul)", SGKeyLyricsAlphabet, @[@"Latin", @"Hangul"], 0);
    SGSearchFixturePronunciationPage *page = [[SGSearchFixturePronunciationPage alloc] initWithTitle:@"Pronunciation fixture" intro:nil
        sections:@[SGSection(nil, @[alphabet])] footer:nil];
    page.look = YES;
    return page;
}

static UIViewController *searchFixturePlayerPage(void) {
    SGModPage *page = [[SGModPage alloc] initWithTitle:@"Player fixture" intro:nil
        sections:@[SGSection(@"Lyrics", @[SGPageRow(@"Pronunciation", ^UIViewController *{ return searchFixturePronunciationPage(); })])] footer:nil];
    page.look = YES;
    return page;
}

static NSArray<SGModSection *> *searchFixtureSections(void) {
    return @[
        SGSection(@"Appearance", @[
            SGPageRow(@"Accent colour", ^UIViewController *{ return searchFixtureAccentPage(); }),
            SGOptionRow(@"Redesigned UI", nil, @"spotifyglass.redesign"),
        ]),
        SGSection(nil, @[
            SGPageRow(@"Player", ^UIViewController *{ return searchFixturePlayerPage(); }),
            SGPageRow(@"Mod Info", ^UIViewController *{ return searchFixtureAccentPage(); }),
        ]),
    ];
}

static UIViewController *searchFixtureRootPage(void) {
    SGSearchFixtureRootPage *page = [[SGSearchFixtureRootPage alloc] initWithTitle:@"Spotium fixture" intro:nil
        sections:searchFixtureSections() footer:nil];
    page.look = YES;
    return page;
}

static UIViewController *searchFixtureSearchPage(void) {
    return SGSettingsSearchPage(^NSArray<SGModSection *> *{ return searchFixtureSections(); },
                                ^UIViewController *{ return searchFixtureRootPage(); });
}

static UIViewController *pageNamed(NSString *name) {
    if ([name isEqualToString:@"settingssearch"]) return searchFixtureSearchPage();
    if ([name isEqualToString:@"accent"]) return SGLookAccentPickerPage();
    if ([name isEqualToString:@"glass"]) return SGLookGlassPage();
    if ([name isEqualToString:@"checkmarks"]) return SGLookCheckmarksPage();
    if ([name isEqualToString:@"lyrics-style"]) return SGLookLyricsStylePage();
    if ([name isEqualToString:@"timing"]) return SGLookLyricsTimingPage();
    if ([name isEqualToString:@"translations"]) return SGLookLyricsTranslationsPage();
    if ([name isEqualToString:@"pronunciation"]) return SGLookLyricsPronunciationPage();
    if ([name isEqualToString:@"meanings"]) return SGLookLyricsMeaningsPage();
    if ([name isEqualToString:@"lock"]) return SGLookLockScreenLyricsPage();
    if ([name isEqualToString:@"home"]) return SGLookHomeSettingsPage();
    if ([name isEqualToString:@"search"]) return SGLookSearchSettingsPage();
    if ([name isEqualToString:@"library"]) return SGLookLibrarySettingsPage();
    if ([name isEqualToString:@"labs"]) return SGLabsPage();
    if ([name isEqualToString:@"tabbar"]) return SGLookTabBarPage();
    if ([name isEqualToString:@"updates"]) return SGLookUpdatesPage();
    if ([name isEqualToString:@"backup"]) return SGLookBackupPage();
    if ([name isEqualToString:@"sleep"]) return SGLookSleepTimerPage();
    if ([name isEqualToString:@"vibrations"]) return SGLookVibrationsPage();
    if ([name isEqualToString:@"ai"]) return SGLookAIContentPage();
    if ([name isEqualToString:@"addtab"]) return SGRTabPickerPageMake();
    if ([name isEqualToString:@"font"]) {
        NSArray<SGModRow *> *rows = SGAppFontRows();
        return rows.firstObject.page ? rows.firstObject.page() : nil;
    }
    if ([name isEqualToString:@"stats"]) return SGListeningStatsPage();
    if ([name isEqualToString:@"workshop"]) return SGWorkshopPage();
    return nil;
}

static void findViews(UIView *root, Class kind, NSMutableArray *found) {
    if ([root isKindOfClass:kind]) [found addObject:root];
    for (UIView *sub in root.subviews) findViews(sub, kind, found);
}

// The harness stands in for Spotify's floating bars so the reference's persistent mini player and
// tab bar are present under every page. SGBarsHeight/SGInsetForBars recognise this class name.
@interface NowPlaying_BarPageImpl : UIView
@end
@implementation NowPlaying_BarPageImpl
@end

static UIImageView *dockSymbol(NSString *name, CGFloat size, UIColor *tint) {
    UIImageSymbolConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:size weight:UIImageSymbolWeightSemibold];
    UIImageView *view = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:name withConfiguration:config]];
    view.tintColor = tint;
    view.contentMode = UIViewContentModeCenter;
    return view;
}

static UIView *makeHarnessDock(CGFloat width, CGFloat safeBottom) {
    CGFloat content = 112;
    NowPlaying_BarPageImpl *dock = [[NowPlaying_BarPageImpl alloc] initWithFrame:CGRectMake(0, UIScreen.mainScreen.bounds.size.height - content - safeBottom, width, content + safeBottom)];
    dock.backgroundColor = UIColor.clearColor;
    dock.userInteractionEnabled = NO;
    dock.autoresizingMask = UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleWidth;

    UIView *panel = [[UIView alloc] initWithFrame:CGRectMake(0, 0, width, content + safeBottom)];
    panel.backgroundColor = [UIColor colorWithWhite:0x0A / 255.0 alpha:1];
    panel.userInteractionEnabled = NO;
    panel.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [dock addSubview:panel];
    UIView *line = [[UIView alloc] initWithFrame:CGRectMake(0, 0, width, 0.5)];
    line.backgroundColor = [UIColor colorWithWhite:1 alpha:0.08];
    line.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [panel addSubview:line];

    // Mini player: rounded dark card with warm artwork, title, subtitle and transport controls.
    CGFloat cardWidth = width - 16;
    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(8, 6, cardWidth, 46)];
    card.backgroundColor = [UIColor colorWithWhite:0x24 / 255.0 alpha:1];
    card.layer.cornerRadius = 11;
    card.layer.cornerCurve = kCACornerCurveContinuous;
    card.layer.borderWidth = 0.5;
    card.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.06].CGColor;
    [panel addSubview:card];

    UIView *art = [[UIView alloc] initWithFrame:CGRectMake(6, 6, 34, 34)];
    art.layer.cornerRadius = 6;
    art.layer.cornerCurve = kCACornerCurveContinuous;
    art.clipsToBounds = YES;
    CAGradientLayer *gradient = [CAGradientLayer layer];
    gradient.frame = art.bounds;
    gradient.colors = @[(id)[UIColor colorWithRed:0xFF / 255.0 green:0x8A / 255.0 blue:0x3D / 255.0 alpha:1].CGColor,
                        (id)[UIColor colorWithRed:0xE0 / 255.0 green:0x35 / 255.0 blue:0x5F / 255.0 alpha:1].CGColor,
                        (id)[UIColor colorWithRed:0x6B / 255.0 green:0x3F / 255.0 blue:0xA0 / 255.0 alpha:1].CGColor];
    gradient.startPoint = CGPointMake(0, 0);
    gradient.endPoint = CGPointMake(1, 1);
    [art.layer addSublayer:gradient];
    UIImageView *artGlyph = dockSymbol(@"music.note", 12, [UIColor colorWithWhite:1 alpha:0.9]);
    artGlyph.frame = art.bounds;
    [art addSubview:artGlyph];
    [card addSubview:art];

    UILabel *title = [UILabel new];
    title.text = @"Focus";
    title.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
    title.textColor = UIColor.whiteColor;
    title.frame = CGRectMake(48, 5, MAX(60, cardWidth - 48 - 96), 18);
    [card addSubview:title];
    UILabel *artist = [UILabel new];
    artist.text = @"Johann Sebastian Bach · Goldberg Variations";
    artist.font = [UIFont systemFontOfSize:10.5 weight:UIFontWeightRegular];
    artist.textColor = [UIColor colorWithWhite:1 alpha:0.52];
    artist.frame = CGRectMake(48, 24, MAX(60, cardWidth - 48 - 96), 14);
    [card addSubview:artist];

    NSArray<NSString *> *controls = @[@"hifispeaker", @"pause.fill", @"forward.end.fill"];
    CGFloat right = cardWidth - 8;
    for (NSString *name in controls.reverseObjectEnumerator) {
        UIImageView *glyph = dockSymbol(name, 14, UIColor.whiteColor);
        glyph.frame = CGRectMake(right - 24, 11, 24, 24);
        [card addSubview:glyph];
        right -= 29;
    }

    NSArray<NSArray<NSString *> *> *tabs = @[@[@"house.fill", @"Home"], @[@"magnifyingglass", @"Search"],
                                             @[@"books.vertical.fill", @"Your Library"], @[@"circle.grid.2x2.fill", @"Premium"],
                                             @[@"plus.circle.fill", @"Create"]];
    CGFloat slot = width / (CGFloat)tabs.count;
    for (NSUInteger i = 0; i < tabs.count; i++) {
        UIColor *tint = i == 0 ? UIColor.whiteColor : [UIColor colorWithWhite:0x8E / 255.0 alpha:1];
        UIImageView *glyph = dockSymbol(tabs[i][0], 17, tint);
        glyph.frame = CGRectMake(slot * i + (slot - 30) / 2, 56, 30, 24);
        [panel addSubview:glyph];
        UILabel *label = [UILabel new];
        label.text = tabs[i][1];
        label.font = [UIFont systemFontOfSize:9.5 weight:UIFontWeightMedium];
        label.textColor = tint;
        label.textAlignment = NSTextAlignmentCenter;
        label.frame = CGRectMake(slot * i, 80, slot, 12);
        [panel addSubview:label];
    }
    return dock;
}

@interface AppDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@property (nonatomic, strong) UINavigationController *nav;
@property (nonatomic, copy) NSArray<NSString *> *actions;
- (void)startWithWindow:(UIWindow *)window;
@end

@interface SceneDelegate : UIResponder <UIWindowSceneDelegate>
@property (nonatomic, strong) UIWindow *window;
@end

@implementation SceneDelegate
- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)connectionOptions {
    if (![scene isKindOfClass:UIWindowScene.class]) return;
    UIWindow *window = [[UIWindow alloc] initWithWindowScene:(UIWindowScene *)scene];
    self.window = window;
    [(AppDelegate *)UIApplication.sharedApplication.delegate startWithWindow:window];
}
@end

@implementation AppDelegate

- (UITableView *)tableFor:(UIViewController *)top {
    if ([top isKindOfClass:UITableViewController.class]) return ((UITableViewController *)top).tableView;
    NSMutableArray<UITableView *> *tables = [NSMutableArray array];
    findViews(top.view, UITableView.class, tables);
    return tables.firstObject;
}

- (NSIndexPath *)pathFrom:(NSString *)text {
    NSArray<NSString *> *at = [text componentsSeparatedByString:@"."];
    if (at.count < 2) return nil;
    return [NSIndexPath indexPathForRow:at[1].integerValue inSection:at[0].integerValue];
}

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)options {
    NSArray<NSString *> *args = NSProcessInfo.processInfo.arguments;
    if ([args containsObject:@"hooktest"]) SGPhase14RunHookChecks();
    return YES;
}

- (void)startWithWindow:(UIWindow *)window {
    NSArray<NSString *> *args = NSProcessInfo.processInfo.arguments;
    if ([args containsObject:@"hooktest"]) return;
    self.window = window;
    NSUserDefaults *store = NSUserDefaults.standardUserDefaults;
    if (![args containsObject:@"keep"]) {
        for (NSString *key in store.dictionaryRepresentation.allKeys) {
            if ([key hasPrefix:@"spotifyglass."]) [store removeObjectForKey:key];
        }
    }
    // The redesign is on for all look captures, as it is when these pages are opened on a phone.
    SGSetEnabled(SGKeyRedesign, YES);
    NSString *pageName = @"accent";
    NSMutableArray<NSString *> *actions = [NSMutableArray array];
    for (NSUInteger i = 1; i < args.count; i++) {
        NSString *arg = args[i];
        if ([arg hasPrefix:@"page="]) {
            pageName = [arg substringFromIndex:5];
            continue;
        }
        if ([arg hasPrefix:@"set="]) {
            NSString *pair = [arg substringFromIndex:4];
            NSRange colon = [pair rangeOfString:@":"];
            if (colon.location == NSNotFound) continue;
            NSString *key = [pair substringToIndex:colon.location];
            NSString *value = [pair substringFromIndex:colon.location + 1];
            if ([value isEqualToString:@"true"]) [store setBool:YES forKey:key];
            else if ([value isEqualToString:@"false"]) [store setBool:NO forKey:key];
            else if (value.integerValue == 0 && ![value isEqualToString:@"0"]) [store setObject:value forKey:key];
            else if ([value hasPrefix:@"0x"]) [store setInteger:strtoll(value.UTF8String, NULL, 0) forKey:key];
            else [store setInteger:value.integerValue forKey:key];
            continue;
        }
        if ([arg isEqualToString:@"keep"]) continue;
        [actions addObject:arg];
    }
    self.actions = actions;

    self.window.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    self.window.backgroundColor = UIColor.blackColor;

    // A minimal root so the pushed page gets the standard back chevron, as in Spotify's stack.
    SGModPage *root = [[SGModPage alloc] initWithTitle:@"Spotium" intro:nil sections:@[] footer:nil];
    root.look = YES;
    root.navigationItem.backButtonDisplayMode = UINavigationItemBackButtonDisplayModeMinimal;
    self.nav = [[UINavigationController alloc] initWithRootViewController:root];
    self.nav.navigationBar.tintColor = UIColor.whiteColor;
    self.nav.navigationBar.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    self.nav.view.backgroundColor = UIColor.blackColor;
    self.window.rootViewController = self.nav;
    [self.window makeKeyAndVisible];

    // The reference keeps the live mini player and tab bar visible under every settings page.
    CGFloat safeBottom = self.window.safeAreaInsets.bottom;
    if (safeBottom <= 0) safeBottom = 34;
    [self.window addSubview:makeHarnessDock(self.window.bounds.size.width, safeBottom)];

    UIViewController *page = pageNamed(pageName);
    if (!page) {
        NSLog(@"[phase14] unknown page %@", pageName);
    } else {
        [self.nav pushViewController:page animated:NO];
        NSLog(@"[phase14] page %@ -> %@", pageName, NSStringFromClass(page.class));
    }

    __weak AppDelegate *weakSelf = self;
    [actions enumerateObjectsUsingBlock:^(NSString *action, NSUInteger i, BOOL *stop) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)((1.2 + 0.7 * i) * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            NSLog(@"[phase14] action %@", action);
            [weakSelf run:action];
        });
    }];
}

- (void)run:(NSString *)action {
    UIViewController *top = self.nav.topViewController;
    UITableView *table = [self tableFor:top];
    NSArray<NSString *> *parts = [action componentsSeparatedByString:@"="];
    NSString *verb = parts.firstObject, *value = parts.count > 1 ? parts[1] : @"";

    if ([verb isEqualToString:@"back"]) {
        [self.nav popViewControllerAnimated:NO];
    } else if ([verb isEqualToString:@"scroll"]) {
        CGFloat max = MAX(-table.adjustedContentInset.top, table.contentSize.height - table.bounds.size.height + table.adjustedContentInset.bottom);
        [table setContentOffset:CGPointMake(0, MIN(MAX(0, value.doubleValue - table.adjustedContentInset.top), max)) animated:NO];
    } else if ([verb isEqualToString:@"toggle"]) {
        UITableViewCell *cell = [table cellForRowAtIndexPath:[self pathFrom:value]];
        NSMutableArray<UISwitch *> *switches = [NSMutableArray array];
        findViews(cell, UISwitch.class, switches);
        UISwitch *toggle = switches.firstObject;
        [toggle setOn:!toggle.isOn animated:NO];
        [toggle sendActionsForControlEvents:UIControlEventValueChanged];
        NSLog(@"[phase14] toggled switch in %@ -> %d", value, toggle.isOn);
    } else if ([verb isEqualToString:@"swatch"] || [verb isEqualToString:@"card"]) {
        NSArray<NSString *> *at = [value componentsSeparatedByString:@":"];
        UITableViewCell *cell = [table cellForRowAtIndexPath:[self pathFrom:at[0]]];
        NSMutableArray<UIControl *> *controls = [NSMutableArray array];
        findViews(cell, UIControl.class, controls);
        NSMutableArray<UIControl *> *picks = [NSMutableArray array];
        for (UIControl *control in controls) {
            if ([control isKindOfClass:UISwitch.class] || [control isKindOfClass:UISegmentedControl.class] || [control isKindOfClass:UIButton.class]) continue;
            [picks addObject:control];
        }
        [picks sortUsingComparator:^NSComparisonResult(UIControl *a, UIControl *b) {
            // Row-major: swatch and icon grids wrap onto several lines.
            CGFloat ay = a.frame.origin.y, by = b.frame.origin.y;
            if (fabs(ay - by) > 4) return ay < by ? NSOrderedAscending : NSOrderedDescending;
            return a.frame.origin.x < b.frame.origin.x ? NSOrderedAscending : (a.frame.origin.x > b.frame.origin.x ? NSOrderedDescending : NSOrderedSame);
        }];
        NSInteger index = at.count > 1 ? at[1].integerValue : 0;
        if (index >= 0 && index < (NSInteger)picks.count) {
            [picks[(NSUInteger)index] sendActionsForControlEvents:UIControlEventTouchUpInside];
            NSLog(@"[phase14] pressed %@ control %ld of %lu", verb, (long)index, (unsigned long)picks.count);
        } else {
            NSLog(@"[phase14] %@ index %ld out of range (%lu controls)", verb, (long)index, (unsigned long)picks.count);
        }
    } else if ([verb isEqualToString:@"slider"]) {
        NSArray<NSString *> *at = [value componentsSeparatedByString:@":"];
        UITableViewCell *cell = [table cellForRowAtIndexPath:[self pathFrom:at[0]]];
        NSMutableArray<UISlider *> *sliders = [NSMutableArray array];
        findViews(cell, UISlider.class, sliders);
        UISlider *slider = sliders.firstObject;
        if (slider && at.count > 1) {
            slider.value = at[1].floatValue;
            [slider sendActionsForControlEvents:UIControlEventValueChanged];
            NSLog(@"[phase14] slider %@ -> %.0f", at[0], slider.value);
        } else {
            NSLog(@"[phase14] no slider in %@", value);
        }
    } else if ([verb isEqualToString:@"pill"]) {
        NSArray<NSString *> *at = [value componentsSeparatedByString:@":"];
        UITableViewCell *cell = [table cellForRowAtIndexPath:[self pathFrom:at[0]]];
        NSMutableArray<UISegmentedControl *> *pills = [NSMutableArray array];
        findViews(cell, UISegmentedControl.class, pills);
        UISegmentedControl *pill = pills.firstObject;
        NSInteger index = at.count > 1 ? at[1].integerValue : 0;
        if (index >= 0 && index < (NSInteger)pill.numberOfSegments) {
            pill.selectedSegmentIndex = index;
            [pill sendActionsForControlEvents:UIControlEventValueChanged];
            NSLog(@"[phase14] pill %@ -> %ld", at[0], (long)index);
        }
    } else if ([verb isEqualToString:@"select"] || [verb isEqualToString:@"open"]) {
        NSIndexPath *path = [self pathFrom:value];
        UITableViewCell *cell = [table cellForRowAtIndexPath:path];
        if (!cell) {
            NSLog(@"[phase14] no cell at %@", value);
            return;
        }
        [table.delegate tableView:table didSelectRowAtIndexPath:path];
        NSLog(@"[phase14] selected %@ -> %@", value, NSStringFromClass(self.nav.topViewController.class));
    } else if ([verb isEqualToString:@"search"]) {
        UISearchController *controller = top.navigationItem.searchController;
        if (!controller) {
            NSLog(@"[phase14] no search controller on %@", NSStringFromClass(top.class));
        } else {
            controller.searchBar.text = value;
            id<UISearchResultsUpdating> updater = controller.searchResultsUpdater;
            [updater updateSearchResultsForSearchController:controller];
            NSLog(@"[phase14] searched %@", value);
        }
    } else if ([verb isEqualToString:@"tap"]) {
        // tap=<x>,<y>: a real touch at a window point, through the view's gesture/control hit testing.
        NSArray<NSString *> *xy = [value componentsSeparatedByString:@","];
        CGPoint point = CGPointMake(xy.firstObject.doubleValue, xy.count > 1 ? xy[1].doubleValue : 0);
        UIView *hit = [self.window hitTest:point withEvent:nil];
        NSLog(@"[phase14] tap at %@ hits %@", NSStringFromCGPoint(point), NSStringFromClass(hit.class));
        if ([hit isKindOfClass:UIControl.class]) [((UIControl *)hit) sendActionsForControlEvents:UIControlEventTouchUpInside];
    } else if ([verb isEqualToString:@"describe"]) {
        for (NSInteger section = 0; section < table.numberOfSections; section++) {
            for (NSInteger row = 0; row < [table numberOfRowsInSection:section]; row++) {
                NSIndexPath *path = [NSIndexPath indexPathForRow:row inSection:section];
                UITableViewCell *cell = [table cellForRowAtIndexPath:path];
                UIListContentConfiguration *content = [cell.contentConfiguration isKindOfClass:UIListContentConfiguration.class]
                    ? (UIListContentConfiguration *)cell.contentConfiguration : nil;
                NSString *title = content.text ?: @"?";
                NSString *subtitle = content.secondaryText ?: @"";
                NSLog(@"[phase14] row %ld.%ld title=%@ subtitle=%@ height=%.0fpt",
                      (long)section, (long)row, title, subtitle, [table rectForRowAtIndexPath:path].size.height);
            }
        }
    } else if ([verb isEqualToString:@"dump"]) {
        NSDictionary *all = store_dump();
        for (NSString *key in [all.allKeys sortedArrayUsingSelector:@selector(compare:)]) {
            if ([key hasPrefix:@"spotifyglass."]) NSLog(@"[phase14] stored %@ = %@", key, all[key]);
        }
        NSLog(@"[phase14] dump top=%@ sections=%ld restart=%d count=%lu title=%@ contentHeight=%.0f", NSStringFromClass(top.class),
              (long)table.numberOfSections, SGLookRestartNeeded(), (unsigned long)SGLookRestartChangeCount(),
              SGLookRestartTitle(), table.contentSize.height);
        NSArray<SGModSection *> *pageSections = [top isKindOfClass:SGModPage.class] ? ((SGModPage *)top).sections : @[];
        for (NSInteger section = 0; section < table.numberOfSections; section++) {
            NSMutableArray<NSString *> *rows = [NSMutableArray array];
            for (NSInteger row = 0; row < [table numberOfRowsInSection:section]; row++) {
                NSIndexPath *path = [NSIndexPath indexPathForRow:row inSection:section];
                UITableViewCell *cell = [table cellForRowAtIndexPath:path];
                NSString *title = cell ? [(UIListContentConfiguration *)cell.contentConfiguration text] : nil;
                if (!title) {
                    NSMutableArray<UILabel *> *labels = [NSMutableArray array];
                    if (cell) findViews(cell.contentView, UILabel.class, labels);
                    title = labels.firstObject.text ?: @"?";
                }
                [rows addObject:[NSString stringWithFormat:@"%@ (%.0fpt)", title, [table rectForRowAtIndexPath:path].size.height]];
            }
            NSString *sectionTitle = section < (NSInteger)pageSections.count ? pageSections[(NSUInteger)section].title : nil;
            NSLog(@"[phase14] section %ld [%@]: %@", (long)section, sectionTitle ?: @"", [rows componentsJoinedByString:@", "]);
        }
        UIView *bar = nil;
        UIView *barHost = top.navigationController.view ?: top.view;
        for (UIView *view in barHost.subviews) if (!view.hidden && view.bounds.size.height == 56) bar = view;
        NSLog(@"[phase14] restartBar %@", bar ? [NSString stringWithFormat:@"%@ in %@", NSStringFromCGRect(bar.frame), NSStringFromClass(barHost.class)] : @"not shown");
        UIView *dock = nil;
        for (UIView *view in self.window.subviews) if ([view isKindOfClass:NowPlaying_BarPageImpl.class]) dock = view;
        CGFloat r = 0, g = 0, b = 0, a = 0;
        [SGLookAccent() getRed:&r green:&g blue:&b alpha:&a];
        NSInteger accent = ((NSInteger)lround(MIN(1, MAX(0, r)) * 255) << 16) | ((NSInteger)lround(MIN(1, MAX(0, g)) * 255) << 8) | (NSInteger)lround(MIN(1, MAX(0, b)) * 255);
        BOOL clearsDock = NO;
        if (bar && dock) {
            CGRect barFrame = [bar convertRect:bar.bounds toView:self.window];
            CGRect dockFrame = [dock convertRect:dock.bounds toView:self.window];
            clearsDock = CGRectGetMaxY(barFrame) <= CGRectGetMinY(dockFrame) + 0.5;
        }
        NSLog(@"[phase14] lookAccent=#%06lX dock=%d dockInsetBottom=%.0f restartBarAboveDock=%d", (long)accent, dock != nil, table.contentInset.bottom, clearsDock);
        [table layoutIfNeeded];
    }
}

static NSDictionary *store_dump(void) {
    return NSUserDefaults.standardUserDefaults.dictionaryRepresentation;
}

@end

int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass(AppDelegate.class));
    }
}
