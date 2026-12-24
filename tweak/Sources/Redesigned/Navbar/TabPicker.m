// "Add a Tab" in the Phase 13 look (CH-MI-07): Name, Link (Choose a link or any spotify: URI)
// and an icon grid, written for Spotium. The page builds the same layout entries the Navbar editor
// uses (SGRNavbarLayout/SGRSetNavbarLayout) and routes only links Spotify's dispatcher can open.
#import "Core/SGCore.h"
#import "Settings/SGLook.h"
#import "Settings/SGModPage.h"
#import "Settings/SGPageStyle.h"
#import "Navbar.h"
#import "Shared/Navigation/Links.h"

@interface SGRTabPickerPage : SGModPage
@end

static NSArray<NSDictionary *> *pickerPresets(void) {
    return @[
        @{SGRNavbarTitle: @"Home", SGRNavbarURI: @"spotify:home", SGRNavbarIcon: @"home"},
        @{SGRNavbarTitle: @"Search", SGRNavbarURI: @"spotify:search", SGRNavbarIcon: @"search"},
        @{SGRNavbarTitle: @"Your Library", SGRNavbarURI: @"spotify:collection", SGRNavbarIcon: @"collection"},
        @{SGRNavbarTitle: @"Liked Songs", SGRNavbarURI: @"spotify:collection:tracks", SGRNavbarIcon: @"heart"},
        @{SGRNavbarTitle: @"Playlists", SGRNavbarURI: @"spotify:playlists", SGRNavbarIcon: @"playlist"},
        @{SGRNavbarTitle: @"Albums", SGRNavbarURI: @"spotify:collection:albums", SGRNavbarIcon: @"album"},
        @{SGRNavbarTitle: @"Artists", SGRNavbarURI: @"spotify:collection:artists", SGRNavbarIcon: @"artist"},
        @{SGRNavbarTitle: @"Podcasts", SGRNavbarURI: @"spotify:collection:podcasts", SGRNavbarIcon: @"podcasts"},
        @{SGRNavbarTitle: @"Audiobooks", SGRNavbarURI: @"spotify:collection:audiobooks", SGRNavbarIcon: @"audiobook"},
        @{SGRNavbarTitle: @"Downloads", SGRNavbarURI: @"spotify:collection:downloads", SGRNavbarIcon: @"downloaded"},
        @{SGRNavbarTitle: @"Your Episodes", SGRNavbarURI: @"spotify:collection:your-episodes", SGRNavbarIcon: @"bookmark"},
        @{SGRNavbarTitle: @"Browse", SGRNavbarURI: @"spotify:browse", SGRNavbarIcon: @"browse"},
        @{SGRNavbarTitle: @"New Releases", SGRNavbarURI: @"spotify:new-releases", SGRNavbarIcon: @"star"},
        @{SGRNavbarTitle: @"Made For You", SGRNavbarURI: @"spotify:made-for-you", SGRNavbarIcon: @"user"},
        @{SGRNavbarTitle: @"Concerts", SGRNavbarURI: @"spotify:concerts", SGRNavbarIcon: @"events"},
        @{SGRNavbarTitle: @"Queue", SGRNavbarURI: @"spotify:now-playing:queue", SGRNavbarIcon: @"queue"},
        @{SGRNavbarTitle: @"Create", SGRNavbarURI: @"spotify:create-menu", SGRNavbarIcon: @"plus"},
    ];
}

static NSArray<NSDictionary *> *openablePresets(void) {
    NSMutableArray<NSDictionary *> *kept = [NSMutableArray array];
    for (NSDictionary *tab in pickerPresets()) {
        NSString *via = nil;
        SGLinkRoute route = SGSpotifyURIRoute([NSURL URLWithString:tab[SGRNavbarURI]], &via);
        if (route != SGLinkRouteNone) [kept addObject:tab];
    }
    return kept;
}

static NSArray<NSDictionary *> *iconChoices(void) {
    return @[
        @{@"icon": @"home", @"symbol": @"house.fill"}, @{@"icon": @"search", @"symbol": @"magnifyingglass"},
        @{@"icon": @"collection", @"symbol": @"square.stack.fill"}, @{@"icon": @"heart", @"symbol": @"heart.fill"},
        @{@"icon": @"playlist", @"symbol": @"music.note.list"}, @{@"icon": @"album", @"symbol": @"square.stack"},
        @{@"icon": @"artist", @"symbol": @"person.2.fill"}, @{@"icon": @"podcasts", @"symbol": @"mic.fill"},
        @{@"icon": @"audiobook", @"symbol": @"book.fill"}, @{@"icon": @"downloaded", @"symbol": @"arrow.down.circle.fill"},
        @{@"icon": @"bookmark", @"symbol": @"bookmark.fill"}, @{@"icon": @"browse", @"symbol": @"square.grid.2x2.fill"},
        @{@"icon": @"star", @"symbol": @"star.fill"}, @{@"icon": @"user", @"symbol": @"person.fill"},
        @{@"icon": @"events", @"symbol": @"calendar"}, @{@"icon": @"queue", @"symbol": @"list.bullet"},
        @{@"icon": @"plus", @"symbol": @"plus.circle.fill"}, @{@"icon": @"radio", @"symbol": @"dot.radiowaves.left.and.right"},
        @{@"icon": @"gears", @"symbol": @"gearshape.fill"}, @{@"icon": @"spotifyLogo", @"symbol": @"music.note"},
    ];
}

// The saved layout plus Spotify's own tabs in their order, as NavbarSettings.m's navbarEntries builds it.
static NSMutableArray<NSMutableDictionary *> *layoutEntries(void) {
    NSArray<NSString *> *stock = SGRNavbarStock();
    NSMutableArray<NSMutableDictionary *> *entries = [NSMutableArray array];
    NSMutableSet<NSString *> *seen = [NSMutableSet set];
    for (NSDictionary *entry in SGRNavbarLayout()) {
        NSString *ident = entry[SGRNavbarID];
        if (![ident isKindOfClass:NSString.class] || [seen containsObject:ident]) continue;
        if (!entry[SGRNavbarURI] && ![stock containsObject:ident]) continue;
        [seen addObject:ident];
        [entries addObject:[entry mutableCopy]];
    }
    for (NSString *ident in stock) {
        if ([seen containsObject:ident]) continue;
        [entries addObject:[@{SGRNavbarID: ident, SGRNavbarTitle: ident} mutableCopy]];
    }
    return entries;
}

@interface SGRLookLinkPage : SGPage
@end

@implementation SGRLookLinkPage {
    NSArray<NSDictionary *> *_presets;
    void (^_chose)(NSString *title, NSString *uri, NSString *icon);
}
- (instancetype)initWithChosen:(void (^)(NSString *title, NSString *uri, NSString *icon))chosen {
    if (!(self = [super initWithStyle:UITableViewStyleInsetGrouped])) return nil;
    self.title = @"Choose a Link";
    _presets = openablePresets();
    _chose = chosen;
    return self;
}
- (void)viewDidLoad {
    [super viewDidLoad];
    SGLookStyle(self);
}
- (NSInteger)numberOfSectionsInTableView:(UITableView *)table { return 2; }
- (NSInteger)tableView:(UITableView *)table numberOfRowsInSection:(NSInteger)section {
    return section == 0 ? (NSInteger)_presets.count : 1;
}
- (UIView *)tableView:(UITableView *)table viewForHeaderInSection:(NSInteger)section {
    return SGLookSectionHeader(section == 0 ? @"Spotify pages" : @"Anywhere else");
}
- (CGFloat)tableView:(UITableView *)table heightForHeaderInSection:(NSInteger)section { return 34; }
- (CGFloat)tableView:(UITableView *)table heightForFooterInSection:(NSInteger)section { return CGFLOAT_MIN; }
- (UITableViewCell *)tableView:(UITableView *)table cellForRowAtIndexPath:(NSIndexPath *)path {
    UITableViewCell *cell = SGDequeueCell(table, @"link");
    cell.backgroundColor = SGLookCard();
    cell.selectionStyle = UITableViewCellSelectionStyleDefault;
    if (path.section == 0) {
        NSDictionary *tab = _presets[(NSUInteger)path.row];
        SGFillCell(cell, tab[SGRNavbarTitle], tab[SGRNavbarURI], nil, nil);
    } else {
        SGFillCell(cell, @"Any link…", @"Paste a share link or a spotify: URI", nil, @"link");
    }
    UIListContentConfiguration *content = (UIListContentConfiguration *)cell.contentConfiguration;
    content.textProperties.font = SGLookTitleFont();
    content.secondaryTextProperties.font = SGLookSubtitleFont();
    cell.contentConfiguration = content;
    return cell;
}
- (void)promptForLink {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Any link" message:@"Paste a share link or a spotify: URI." preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field) {
        field.placeholder = @"spotify:playlist:…";
        field.autocapitalizationType = UITextAutocapitalizationTypeNone;
        field.autocorrectionType = UITextAutocorrectionTypeNo;
    }];
    [alert addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Use link" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        NSURL *url = SGSpotifyURIFromText(alert.textFields.firstObject.text);
        NSString *uri = url.absoluteString;
        if (!uri.length) return;
        NSString *via = nil;
        SGLinkRoute route = SGSpotifyURIRoute(url, &via);
        if (route == SGLinkRouteNone) {
            UIAlertController *refuse = [UIAlertController alertControllerWithTitle:@"Can't open that link"
                message:[NSString stringWithFormat:@"Spotify has nowhere to open %@, so it would not work as a tab.", uri]
                preferredStyle:UIAlertControllerStyleAlert];
            [refuse addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleCancel handler:nil]];
            [self presentViewController:refuse animated:YES completion:nil];
            return;
        }
        if (self->_chose) self->_chose(nil, uri, @"star");
        [self.navigationController popViewControllerAnimated:YES];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}
- (void)tableView:(UITableView *)table didSelectRowAtIndexPath:(NSIndexPath *)path {
    [table deselectRowAtIndexPath:path animated:YES];
    if (path.section == 0) {
        NSDictionary *tab = _presets[(NSUInteger)path.row];
        if (_chose) _chose(tab[SGRNavbarTitle], tab[SGRNavbarURI], tab[SGRNavbarIcon]);
        [self.navigationController popViewControllerAnimated:YES];
        return;
    }
    [self promptForLink];
}
@end

@interface SGRLookIconButton : UIControl
@property (nonatomic, copy) NSString *iconName;
@property (nonatomic, copy) void (^chose)(NSString *iconName);
@property (nonatomic, strong) UIImageView *glyph;
@end

@implementation SGRLookIconButton
- (void)layoutSubviews {
    [super layoutSubviews];
    self.glyph.center = CGPointMake(CGRectGetMidX(self.bounds), CGRectGetMidY(self.bounds));
}
- (void)tapped { if (self.chose) self.chose(self.iconName); }
@end

static NSString *iconLabel(NSString *name) {
    NSMutableString *out = [NSMutableString string];
    for (NSUInteger i = 0; i < name.length; i++) {
        unichar c = [name characterAtIndex:i];
        if (i > 0 && c >= 'A' && c <= 'Z') {
            unichar previous = [name characterAtIndex:i - 1];
            if (previous >= 'a' && previous <= 'z') [out appendString:@" "];
        }
        [out appendFormat:@"%C", c];
    }
    return out.capitalizedString;
}

@interface SGRLookIconHost : UIView
@property (nonatomic, strong) NSArray<UIView *> *buttons;
@property (nonatomic) NSInteger count;
@end

@implementation SGRLookIconHost
- (void)layoutSubviews {
    [super layoutSubviews];
    NSInteger columns = 5;
    NSInteger rows = (self.count + columns - 1) / columns;
    CGFloat inset = 14, gap = 8;
    CGFloat side = MIN(52, (self.bounds.size.width - 2 * inset - gap * (columns - 1)) / columns);
    side = MAX(28, side);
    CGFloat total = rows * side + MAX(0, rows - 1) * gap;
    CGFloat top = MAX(8, (self.bounds.size.height - total) / 2);
    for (NSUInteger i = 0; i < self.buttons.count; i++) {
        NSInteger row = (NSInteger)i / columns, column = (NSInteger)i % columns;
        self.buttons[i].frame = CGRectMake(inset + column * (side + gap), top + row * (side + gap), side, side);
    }
}
@end

static UIView *iconGrid(NSString *selected, void (^chose)(NSString *iconName)) {
    NSArray<NSDictionary *> *icons = iconChoices();
    SGRLookIconHost *host = [[SGRLookIconHost alloc] initWithFrame:CGRectMake(0, 0, 320, 250)];
    host.backgroundColor = SGLookCard();
    host.layer.cornerRadius = 12;
    host.layer.cornerCurve = kCACornerCurveContinuous;
    host.clipsToBounds = YES;
    host.count = (NSInteger)icons.count;
    NSMutableArray<UIView *> *buttons = [NSMutableArray array];
    for (NSUInteger i = 0; i < icons.count; i++) {
        NSDictionary *choice = icons[i];
        BOOL on = [choice[@"icon"] isEqualToString:selected];
        SGRLookIconButton *button = [[SGRLookIconButton alloc] initWithFrame:CGRectMake(0, 0, 52, 52)];
        button.iconName = choice[@"icon"];
        button.chose = chose;
        button.backgroundColor = on ? [SGLookAccent() colorWithAlphaComponent:0.22] : [UIColor colorWithWhite:1 alpha:0.06];
        button.layer.cornerRadius = 12;
        button.layer.cornerCurve = kCACornerCurveContinuous;
        if (on) { button.layer.borderWidth = 1.5; button.layer.borderColor = SGLookAccent().CGColor; }
        UIImageView *glyph = SGSymbolView(choice[@"symbol"], 21, UIImageSymbolWeightSemibold, 28);
        glyph.tintColor = on ? SGLookAccent() : UIColor.whiteColor;
        [button addSubview:glyph];
        button.glyph = glyph;
        button.isAccessibilityElement = YES;
        button.accessibilityLabel = iconLabel(choice[@"icon"]);
        button.accessibilityTraits = on ? UIAccessibilityTraitButton | UIAccessibilityTraitSelected : UIAccessibilityTraitButton;
        [button addTarget:button action:@selector(tapped) forControlEvents:UIControlEventTouchUpInside];
        [buttons addObject:button];
        [host addSubview:button];
    }
    host.buttons = buttons;
    [host setNeedsLayout];
    return host;
}

@implementation SGRTabPickerPage {
    NSString *_name, *_uri, *_iconName;
}

- (instancetype)init {
    if (!(self = [super initWithTitle:@"Add a Tab" intro:nil sections:@[] footer:nil])) return nil;
    _iconName = @"star";
    return self;
}

- (NSString *)linkLabel {
    if (!_uri.length) return @"Choose";
    for (NSDictionary *tab in pickerPresets()) if ([tab[SGRNavbarURI] isEqualToString:_uri]) return tab[SGRNavbarTitle];
    return _uri;
}

- (void)promptName {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Name" message:@"What the tab is called in the editor." preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field) {
        field.placeholder = @"Name";
        field.text = self->_name;
        field.clearButtonMode = UITextFieldViewModeWhileEditing;
    }];
    [alert addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Save" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        self->_name = [alert.textFields.firstObject.text copy];
        [self reloadLook];
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)addTab {
    if (!_uri.length) {
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Choose a link first" message:@"Pick one of Spotify's pages or paste a link before adding the tab." preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleCancel handler:nil]];
        [self presentViewController:alert animated:YES completion:nil];
        return;
    }
    NSString *via = nil;
    SGLinkRoute route = SGSpotifyURIRoute([NSURL URLWithString:_uri], &via);
    if (route == SGLinkRouteNone) {
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Can't open that link"
            message:[NSString stringWithFormat:@"Spotify has nowhere to open %@, so it would not work as a tab.", _uri]
            preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleCancel handler:nil]];
        [self presentViewController:alert animated:YES completion:nil];
        return;
    }
    NSString *title = _name.length ? _name : [self linkLabel];
    if (!title.length || [title isEqualToString:@"Choose"]) title = _uri;
    NSMutableDictionary *entry = [@{SGRNavbarID: NSUUID.UUID.UUIDString, SGRNavbarTitle: title,
                                    SGRNavbarURI: _uri, SGRNavbarIcon: _iconName.length ? _iconName : @"star"} mutableCopy];
    NSMutableArray<NSMutableDictionary *> *entries = layoutEntries();
    [entries addObject:entry];
    SGRSetNavbarLayout(entries);
    SGRRefreshTabBar();
    SGLog(@"navbar: added tab %@ -> %@ (%@)", title, _uri, entry[SGRNavbarIcon]);
    [self.navigationController popViewControllerAnimated:YES];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self reloadLook];
}

- (void)viewDidLoad {
    self.look = YES;
    __weak SGRTabPickerPage *weakSelf = self;
    SGModRow *name = SGStatActionRow(@"Name", nil, ^NSString *{
        SGRTabPickerPage *strong = weakSelf;
        return strong && strong->_name.length ? strong->_name : @"Optional";
    }, ^{ [weakSelf promptName]; });
    SGModRow *link = SGStatActionRow(@"Link", nil, ^NSString *{ return [weakSelf linkLabel]; }, ^{
        SGRTabPickerPage *strong = weakSelf;
        if (!strong) return;
        SGRLookLinkPage *picker = [[SGRLookLinkPage alloc] initWithChosen:^(NSString *title, NSString *uri, NSString *icon) {
            strong->_uri = [uri copy];
            strong->_iconName = [icon copy] ?: @"star";
            if (title.length && !strong->_name.length) strong->_name = [title copy];
        }];
        [strong.navigationController pushViewController:picker animated:YES];
    });
    SGModRow *icons = SGLookCustomRow(250, ^UIView *{
        SGRTabPickerPage *strong = weakSelf;
        NSString *selected = strong ? strong->_iconName : @"star";
        return iconGrid(selected, ^(NSString *iconName) {
            SGRTabPickerPage *inner = weakSelf;
            if (!inner) return;
            inner->_iconName = [iconName copy];
            [inner reloadLook];
        });
    });
    SGModRow *add = SGActionRow(@"Add Tab", @"Put this tab on the bar", ^{ [weakSelf addTab]; });
    add.color = SGLookBlue();
    [super viewDidLoad];
    [self replaceSections:@[
        SGSection(nil, @[
            SGLookCustomRow(170, ^UIView *{
                return SGLookPreviewCard(@"Add any page Spotify can open to the tab bar, with its own name and icon.", SGLookHeroPreview(@"Add a Tab", @"Name, link and icon", @"Spotify pages or any spotify: link", @"plus.circle.fill"));
            }),
        ]),
        SGSection(nil, @[name, link]),
        SGNotedSection(@"Icon", @[icons], @"Icons use Spotify's own glyph names (or SF Symbols when Apple-style icons is on)."),
        SGSection(nil, @[add]),
    ]];
}
@end

UIViewController *SGRTabPickerPageMake(void) {
    return [SGRTabPickerPage new];
}
