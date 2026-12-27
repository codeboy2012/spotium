// Settings: a Mod Settings row at the end of Spotify's settings list opens the mod's own page: the
// Appearance card with Redesigned UI, then a page per part of Spotify, each holding what that part
// offers in the stored look (App/Pages.m: Navbar, Player, and Home & Library for the native look), Audio
// effects (Shared/AudioEffects), Web Player and Local Files (in either look and applying straight away), Premium, ads & privacy
// and Labs, and All flags, a searchable list of every flag with an override per flag. A Spotium
// banner at the top opens Mod Info (the build, its updates and links); there is no second Mod Info
// row at the bottom. The same row leads the side drawer's list (trees/test6.txt), above
// Your plan, so the page is a tap from Home, and holding Home on the tab bar opens it too. The tweaks read the switches when they run, so a change
// shows after Spotify restarts; the tab editor on the Navbar page applies as soon as the bar lays
// out again.
//
// Tree (trees/settings.txt): SettingsListViewController.view > SettingsListCollectionView of
//   Element_List cells 402x56: 24pt icon at x 12, 13pt white title and 11pt grey subtitle at
//   x 48, 12pt chevron on the right. A pushed page (trees/settings notifications opened.txt) is a
//   UITableView bg #121212: header with an 11pt grey description at (16, 24), 53pt cells with the
#import "Core/SGCore.h"
#import "Settings/SGPage.h"
#import "Settings/SGPageStyle.h"
#import "Settings/SGModPage.h"
#import "Settings/SGLook.h"
#import "App/LookPages.h"
#import "App/WorkshopPages.h"
#import "Native/Home/Home.h"
#import "Shared/AdBlock/AdBlock.h"
#import "Shared/Flags/Flags.h"
#import "Shared/AudioEffects/AudioEffectsPage.h"
#import "Shared/LocalFiles/LocalFiles.h"
#import "Shared/LiveActivity/LiveActivity.h"
#import "Shared/WebPlayer/WebPlayer.h"
#import "Shared/AIContent/AIContent.h"
#import "Shared/ListeningStats/ListeningStats.h"
#import "Shared/Pixie/PixieDownloads.h"
#import "App/Onboarding/EnvironmentWarning.h"
#import "App/About/About.h"
#import "App/Banner/Banner.h"
#import "App/Banner/DevelopmentBanner.h"
#import "Shared/Localization/SGLocalization.h"
#import "SettingsSearch.h"
#import "Pages.h"

static const CGFloat kRowHeight = 56;
static char kRowKey, kInsetKey;

static SGModRow *pageRow(NSString *title, NSString *symbol, UIViewController *(^page)(void)) {
    return SGWithSymbol(SGPageRow(title, page), symbol);
}

// The pages reached from the root list. modSettingsRootSections() below uses these for both the
// root page and the settings-wide search index, so the two cannot drift apart.
static NSArray<SGModRow *> *modSettingsPartRows(void) {
    // The audio effects work on the sound, so both looks have them, with what they are doing beside the chevron.
    SGModRow *audioEffects = pageRow(@"Audio effects", @"slider.vertical.3", ^UIViewController *{ return SGDSPSettingsPage(); });
    audioEffects.value = ^NSString *{ return SGDSPSummary(); };
    SGModRow *webPlayer = pageRow(@"Web Player", @"globe", ^UIViewController *{ return SGWebPlayerSettingsPage(); });
    webPlayer.value = ^NSString *{ return SGWebPlayerSummary(); };
    SGModRow *localFiles = pageRow(@"Local Files", @"folder", ^UIViewController *{ return SGLocalFilesSettingsPage(); });
    // AI content markers (Phase 7) and listening stats (Phase 7), under either look.
    SGModRow *aiContent = pageRow(@"AI content", @"sparkles", ^UIViewController *{ return SGAIContentSettingsPage(); });
    aiContent.value = ^NSString *{ return SGAIContentSummary(); };
    SGModRow *listeningStats = pageRow(@"Listening stats", @"chart.bar.fill", ^UIViewController *{ return SGListeningStatsPage(); });
    listeningStats.value = ^NSString *{ return SGListeningSummary(); };
    // Pixie's engine page (Offline Backup, Export, Lyrics, Troubleshooting, About) or, without the engine,
    // a page that says so. Its value reads the engine state, so the row and the page tell the same story.
    SGModRow *pixie = pageRow(@"Pixie Download Manager", @"arrow.down.circle.fill", ^UIViewController *{ return SGPixieSettingsPage(); });
    pixie.value = ^NSString *{ return SGPixieRowSummary(); };
    // Home & Library holds only the native look's switches, so the redesign has no such page; the
    // Live Activity works under both, and only where ActivityKit's card does.
    SGModRow *sleepTimer = pageRow(@"Sleep timer", @"moon.zzz", ^UIViewController *{ return SGLookSleepTimerPage(); });
    sleepTimer.value = ^NSString *{ return SGLookSleepSummary(); };
    SGModRow *lockScreen = pageRow(@"Lock-screen lyrics", @"lock", ^UIViewController *{ return SGLookLockScreenLyricsPage(); });
    lockScreen.value = ^NSString *{ return SGLookLockScreenSummary(); };
    SGModRow *updates = pageRow(@"Updates", @"arrow.down.circle", ^UIViewController *{ return SGLookUpdatesPage(); });
    updates.value = ^NSString *{ return SGUpdateStatus(); };
    // Workshop: local and built-in content, presets and diagnostics in one place.
    SGModRow *workshop = pageRow(SGLocalized(@"workshop.title"), @"square.grid.2x2", ^UIViewController *{ return SGWorkshopPage(); });
    workshop.value = ^NSString *{ return SGWorkshopSummary(); };
    NSMutableArray<SGModRow *> *parts = [NSMutableArray arrayWithArray:@[
        pageRow(@"Navbar", @"dock.rectangle", ^UIViewController *{ return SGNavbarPage(); }),
        pageRow(@"Tab bar & mini player", @"rectangle.bottomthird.inset.filled", ^UIViewController *{ return SGLookTabBarPage(); }),
        pageRow(@"Player", @"play.circle", ^UIViewController *{ return SGPlayerSettingsPage(); }),
        workshop,
        sleepTimer,
    ]];
    // Lock-screen lyrics need an iOS lock screen, which the Mac iPad compatibility environment lacks.
    if (!SGDesignedForIPadOnMac()) [parts addObject:lockScreen];
    [parts addObjectsFromArray:@[
        audioEffects,
        aiContent,
        listeningStats,
        webPlayer,
        localFiles,
        pixie,
        updates,
        pageRow(@"Backup & reset", @"externaldrive", ^UIViewController *{ return SGLookBackupPage(); }),
    ]];
    if (SGRedesignedUIStored()) {
        [parts insertObject:pageRow(@"Home", @"house", ^UIViewController *{ return SGLookHomeSettingsPage(); }) atIndex:0];
        [parts insertObject:pageRow(@"Search", @"magnifyingglass", ^UIViewController *{ return SGLookSearchSettingsPage(); }) atIndex:1];
        [parts insertObject:pageRow(@"Library", @"square.stack", ^UIViewController *{ return SGLookLibrarySettingsPage(); }) atIndex:2];
    }
    if (@available(iOS 17.0, *)) {
        if (!SGDesignedForIPadOnMac()) {
            SGModRow *liveActivity = pageRow(@"Live Activity", @"platter.filled.top.iphone", ^UIViewController *{ return SGLiveActivitySettingsPage(); });
            liveActivity.value = ^NSString *{ return SGLiveActivitySummary(); };
            [parts addObject:liveActivity];
        }
    }
    if (!SGRedesignedUIStored()) [parts addObject:pageRow(@"Home & Library", @"house", ^UIViewController *{ return SGHomeSettingsPage(); })];
    return parts;
}

static UIViewController *modSettingsPage(void);
static UIViewController *settingsSearchPage(void);

// One builder for the root sections, shared by the root page and the settings-wide search index.
// `includeSearchRow` is NO for search itself, so the Search all settings row is not its own result.
static NSArray<SGModSection *> *modSettingsRootSections(BOOL includeSearchRow) {
    NSMutableArray<SGModSection *> *sections = [NSMutableArray array];
    // A build the lock screen cannot open leads the page, above the tweaks: it is the one thing here
    // that no switch can put right, and it is worth reading before anything else.
    SGModRow *signing = SGSigningWarningRow();
    if (signing) [sections addObject:SGSection(nil, @[signing])];
    // Environment warnings (Phase 7): wrong Spotify version, another lyrics tweak, or Spotify's
    // Info.plist missing a key a feature needs. Each row opens an alert; no launch alert.
    NSArray<SGModRow *> *environment = SGEnvironmentWarningRows();
    if (environment.count) [sections addObject:SGSection(nil, environment)];
    NSMutableArray<SGModRow *> *parts = [NSMutableArray arrayWithArray:modSettingsPartRows()];
    if (includeSearchRow) {
        // Search across every page and subpage, not only the rows on this screen (CH-MI-05).
        SGModRow *search = pageRow(SGLocalized(@"search.all"), @"magnifyingglass", ^UIViewController *{ return settingsSearchPage(); });
        [parts insertObject:search atIndex:0];
    }
    [sections addObjectsFromArray:@[
        SGAppearanceSection(),
        SGSection(nil, parts),
        SGSection(nil, @[
            pageRow(@"Premium, ads & privacy", @"hand.raised", ^UIViewController *{ return SGAdsSettingsPage(); }),
            pageRow(@"Labs", @"testtube.2", ^UIViewController *{ return SGLabsPage(); }),
        ]),
        SGSection(nil, @[
            pageRow(@"All flags", @"flag", ^UIViewController *{ return SGAllFlagsPage(); }),
        ]),
    ]];
    return sections;
}

static UIViewController *settingsSearchPage(void) {
    return SGSettingsSearchPage(^NSArray<SGModSection *> *{ return modSettingsRootSections(NO); },
                                ^UIViewController *{ return modSettingsPage(); });
}

static UIViewController *modSettingsPage(void) {
    // Opening the page is the only thing that asks; the cache keeps it to once every six hours.
    SGCheckForUpdate(NO);
    SGModPage *page = [[SGModPage alloc] initWithTitle:SGSpotiumIdentity() intro:nil
                                               sections:modSettingsRootSections(YES) footer:nil];
    page.topBanner = SGDevelopmentPreviewTopView(SGSpotiumBannerView());
    page.look = YES;
    page.searchable = YES;
    return page;
}

#pragma mark - row in the settings list and the side drawer

// The last row of Spotify's settings list, chevron and all, or the first of the side drawer's,
// drawn like the drawer's own rows: no chevron, icon and title 4pt further in.
@interface SGModSettingsRow : UIControl
@property (nonatomic) BOOL drawer;
@end

@implementation SGModSettingsRow {
    UIImageView *_icon;
    UILabel *_title;
    UIImageView *_chevron;
}

- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    _icon = SGSymbolView(@"slider.horizontal.3", 20, UIImageSymbolWeightRegular, 24);
    _title = [UILabel new];
    _title.text = @"Mod Settings";
    _title.textColor = UIColor.whiteColor;
    _title.isAccessibilityElement = NO;
    _icon.isAccessibilityElement = NO;
    _chevron = SGSymbolView(@"chevron.right", 11, UIImageSymbolWeightSemibold, 12);
    _chevron.isAccessibilityElement = NO;
    self.isAccessibilityElement = YES;
    self.accessibilityLabel = @"Mod Settings";
    self.accessibilityHint = @"Opens Spotium settings";
    self.accessibilityTraits = UIAccessibilityTraitButton;
    for (UIView *v in @[_icon, _title, _chevron]) [self addSubview:v];
    [self addTarget:self action:@selector(open) forControlEvents:UIControlEventTouchUpInside];
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    _title.font = SGTitleFont();
    CGFloat width = self.bounds.size.width, height = self.bounds.size.height, lead = self.drawer ? 4 : 0;
    _icon.frame = CGRectMake(12 + lead, (height - 24) / 2, 24, 24);
    _title.frame = CGRectMake(48 + lead, 0, width - 96, height);
    _chevron.frame = CGRectMake(width - 24, (height - 12) / 2, 12, 12);
    _chevron.hidden = self.drawer;
}

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    self.alpha = highlighted ? 0.5 : 1;
}

static UINavigationController *navigationIn(UIViewController *page) {
    if ([page isKindOfClass:UINavigationController.class]) return (UINavigationController *)page;
    for (UIViewController *child in page.childViewControllers) {
        UINavigationController *found = navigationIn(child);
        if (found) return found;
    }
    return nil;
}

// The drawer is presented over the app, so its row closes it first and pushes onto the stack it
// was covering, the way the drawer's own rows open their pages.
- (void)open {
    UIViewController *owner = nil;
    for (UIResponder *r = self; r && !owner; r = r.nextResponder) {
        if ([r isKindOfClass:UIViewController.class]) owner = (UIViewController *)r;
    }
    UIViewController *presenting = self.drawer ? owner.presentingViewController : nil;
    if (!presenting) {
        SGShowPage(owner, modSettingsPage());
        return;
    }
    [presenting dismissViewControllerAnimated:YES completion:^{
        SGShowPage(navigationIn(presenting).topViewController ?: presenting, modSettingsPage());
    }];
}

@end

// The tab bar's controller holds no stack itself; the selected tab's sits among its parent's children.
void SGOpenModSettings(UIView *source) {
    UIViewController *owner = nil;
    for (UIResponder *r = source; r && !owner; r = r.nextResponder) {
        if ([r isKindOfClass:UIViewController.class]) owner = (UIViewController *)r;
    }
    UINavigationController *nav = nil;
    for (UIViewController *page = owner; page && !nav; page = page.parentViewController) nav = navigationIn(page);
    SGShowPage(nav.topViewController ?: SGTopController(), modSettingsPage());
}

// At the end of the settings list, or above the first row of the drawer's, with the inset for it
// added again whenever Spotify resets the inset.
static void placeRow(UICollectionView *list, SGModSettingsRow *row) {
    SGAdoptFonts(list, row);
    CGFloat bottom = list.contentSize.height;
    row.hidden = !row.drawer && bottom <= 0;
    row.frame = CGRectMake(0, row.drawer ? -kRowHeight : bottom, list.bounds.size.width, kRowHeight);

    UIEdgeInsets inset = list.contentInset;
    NSValue *applied = objc_getAssociatedObject(list, &kInsetKey);
    if (applied && UIEdgeInsetsEqualToEdgeInsets(inset, applied.UIEdgeInsetsValue)) return;
    if (row.drawer) inset.top += kRowHeight;
    else inset.bottom += kRowHeight;
    objc_setAssociatedObject(list, &kInsetKey, [NSValue valueWithUIEdgeInsets:inset], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    list.contentInset = inset;
}

// Media quality, Playback, Account and most of the rest of settings are the same controller class
// as the list they were opened from, which is why the row turned up at the end of all of them.
// What is on the navigation stack is not that controller though: every page in the app is wrapped
// in a MusicAppPageHostingViewController (trees/settings notifications opened.txt), and Spotify
// pushes a settings sub page as a page of its own, leaving the list it came from on the stack
// underneath. So the settings list inside the lowest wrapper that holds one is the list the row
// belongs at the end of, and a controller with no stack to be found on keeps the row rather than
// losing it.
static UIViewController *settingsListIn(UIViewController *page, Class kind) {
    if ([page isKindOfClass:kind]) return page;
    for (UIViewController *child in page.childViewControllers) {
        UIViewController *found = settingsListIn(child, kind);
        if (found) return found;
    }
    return nil;
}

static BOOL isSettingsRoot(UIViewController *list) {
    for (UIViewController *page in list.navigationController.viewControllers) {
        UIViewController *found = settingsListIn(page, list.class);
        if (found) return found == list;
    }
    return YES;
}

%hook _TtC21Settings_PlatformImpl26SettingsListViewController
- (void)viewDidLayoutSubviews {
    %orig;
    BOOL root = isSettingsRoot((UIViewController *)self);
    for (UIView *sub in ((UIViewController *)self).view.subviews) {
        if (![sub isKindOfClass:UICollectionView.class]) continue;
        SGModSettingsRow *row = objc_getAssociatedObject(sub, &kRowKey);
        // A page that laid itself out before it was on the stack looked like the list for as long
        // as that took; the row goes again as soon as it can be seen for what it is.
        if (!root) {
            [row removeFromSuperview];
            objc_setAssociatedObject(sub, &kRowKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            continue;
        }
        if (row) continue;
        row = [[SGModSettingsRow alloc] initWithFrame:CGRectZero];
        objc_setAssociatedObject(sub, &kRowKey, row, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [sub addSubview:row];
    }
}
%end

// The drawer's list (trees/test6.txt: SideDrawerListCollectionView under the profile header, Your
// plan its first cell) is one of several collection views on the page, so it is found by name.
%hook _TtC23SideDrawer_ListPageImpl18ListViewController
- (void)viewDidLayoutSubviews {
    %orig;
    SGForEachView(((UIViewController *)self).view, ^(UIView *v) {
        if (![v isKindOfClass:UICollectionView.class] || ![NSStringFromClass(v.class) containsString:@"SideDrawerListCollectionView"]) return;
        if (objc_getAssociatedObject(v, &kRowKey)) return;
        SGModSettingsRow *row = [[SGModSettingsRow alloc] initWithFrame:CGRectZero];
        row.drawer = YES;
        objc_setAssociatedObject(v, &kRowKey, row, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [v addSubview:row];
    });
}
%end

// The lists lay out after their controllers and again whenever their content changes.
%hook UICollectionView
- (void)layoutSubviews {
    %orig;
    SGModSettingsRow *row = objc_getAssociatedObject(self, &kRowKey);
    if (row) placeRow(self, row);
}
%end

%ctor {
    %init;
    SGRequireClasses(@[@"_TtC21Settings_PlatformImpl26SettingsListViewController", @"_TtC23SideDrawer_ListPageImpl18ListViewController"]);
    SGRegisterPages();
    SGCheckSigningOnce();
    SGLogEnvironmentState();
    SGWatchForUpdates();
    SGWatchForProblemReports();
}
