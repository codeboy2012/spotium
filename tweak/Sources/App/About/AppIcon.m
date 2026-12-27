#import "Core/SGCore.h"
#import "Settings/SGPageStyle.h"
#import "About.h"

// The alternate icons come from SGAppIconCatalog.json and SGAppIconPreviews/, both written into the
// IPA by scripts/app-icons.py from icons/. Each entry names the CFBundleAlternateIcons key in the
// Info.plist, so the picker never offers an icon the build does not carry. "Default" asks iOS for the
// primary Spotium icon (a nil alternate name), which is not itself in the selectable collection.
static NSArray<NSDictionary *> *catalogEntries(void) {
    static NSArray<NSDictionary *> *entries;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        NSString *path = [NSBundle.mainBundle pathForResource:@"SGAppIconCatalog" ofType:@"json"];
        NSData *data = path ? [NSData dataWithContentsOfFile:path] : nil;
        id json = data ? [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL] : nil;
        id icons = [json isKindOfClass:NSDictionary.class] ? json[@"icons"] : nil;
        NSMutableArray<NSDictionary *> *list = [NSMutableArray array];
        for (id item in [icons isKindOfClass:NSArray.class] ? icons : @[]) {
            if (![item isKindOfClass:NSDictionary.class]) continue;
            NSString *file = item[@"file"];
            if (![file isKindOfClass:NSString.class] || !file.length) continue;
            NSString *alternate = [item[@"alternate"] isKindOfClass:NSString.class] ? item[@"alternate"] : [@"SGAppIcon_" stringByAppendingString:file];
            NSString *title = [item[@"title"] isKindOfClass:NSString.class] && [item[@"title"] length] ? item[@"title"] : file;
            NSString *category = [item[@"category"] isKindOfClass:NSString.class] ? item[@"category"] : @"Icons";
            NSString *preview = [item[@"preview"] isKindOfClass:NSString.class] ? item[@"preview"] : [NSString stringWithFormat:@"SGAppIconPreviews/%@.png", file];
            [list addObject:@{@"file": file, @"title": title, @"category": category, @"alternate": alternate, @"preview": preview}];
        }
        entries = list;
    });
    return entries;
}

static NSArray<NSDictionary *> *availableEntries(void) {
    NSDictionary *alternates = [NSBundle.mainBundle.infoDictionary[@"CFBundleIcons"] isKindOfClass:NSDictionary.class]
        ? NSBundle.mainBundle.infoDictionary[@"CFBundleIcons"][@"CFBundleAlternateIcons"] : nil;
    NSMutableArray<NSDictionary *> *entries = [NSMutableArray array];
    for (NSDictionary *entry in catalogEntries()) {
        if (![alternates isKindOfClass:NSDictionary.class]) continue;
        if (alternates[entry[@"alternate"]]) [entries addObject:entry];
    }
    return entries;
}

static NSString *currentAlternateName(void) {
    return UIApplication.sharedApplication.alternateIconName;
}

static NSString *titleForCurrentIcon(void) {
    NSString *current = currentAlternateName();
    if (!current) return @"Default";
    for (NSDictionary *entry in catalogEntries()) {
        if ([entry[@"alternate"] isEqualToString:current]) return entry[@"title"];
    }
    return current;
}

// Draw a preview the shape of a Home Screen icon; the source artwork and its alpha are not changed.
static UIImage *iconShaped(UIImage *image, CGFloat side) {
    if (!image) return nil;
    CGRect box = CGRectMake(0, 0, side, side);
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:box.size];
    UIImage *drawn = [renderer imageWithActions:^(__unused UIGraphicsImageRendererContext *ctx) {
        UIBezierPath *shape = [UIBezierPath bezierPathWithRoundedRect:box cornerRadius:side * 0.2237];
        [shape addClip];
        CGFloat scale = MIN(side / image.size.width, side / image.size.height);
        CGSize size = CGSizeMake(image.size.width * scale, image.size.height * scale);
        [image drawInRect:CGRectMake((side - size.width) / 2, (side - size.height) / 2, size.width, size.height)];
    }];
    return [drawn imageWithRenderingMode:UIImageRenderingModeAlwaysOriginal];
}

static UIImage *previewForEntry(NSDictionary *entry, CGFloat side) {
    NSString *relative = entry[@"preview"];
    NSString *path = relative.length ? [NSBundle.mainBundle.bundlePath stringByAppendingPathComponent:relative] : nil;
    UIImage *image = path ? [UIImage imageWithContentsOfFile:path] : nil;
    if (image) return iconShaped(image, side);
    // A build missing a preview still shows a usable tile instead of an empty row.
    return SGTileImage(@"app.fill");
}

@interface SGAppIconPage : SGPage <UISearchBarDelegate>
@end

@implementation SGAppIconPage {
    NSArray<NSDictionary *> *_all;
    NSArray<NSDictionary *> *_shown;
    UISearchBar *_search;
    UIView *_searchHeader, *_footer;
}

- (instancetype)init {
    if (!(self = [super initWithStyle:UITableViewStyleInsetGrouped])) return nil;
    self.title = @"App icon";
    _all = availableEntries();
    _shown = _all;
    _search = [UISearchBar new];
    _search.searchBarStyle = UISearchBarStyleMinimal;
    _search.placeholder = [NSString stringWithFormat:@"Search %lu icons", (unsigned long)_all.count];
    _search.delegate = self;
    _searchHeader = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 320, 52)];
    _searchHeader.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [_searchHeader addSubview:_search];
    _footer = SGNote(@"Default restores the official Spotium icon. The icons are shipped with this build; iOS confirms each change in an alert of its own and keeps the chosen icon across launches.");
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.tableView.tableHeaderView = _searchHeader;
    self.tableView.tableFooterView = _footer;
    self.tableView.keyboardDismissMode = UIScrollViewKeyboardDismissModeOnDrag;
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self.tableView reloadData];
}

- (void)viewWillLayoutSubviews {
    [super viewWillLayoutSubviews];
    _search.frame = CGRectMake(8, 4, self.tableView.bounds.size.width - 16, 44);
    SGFitNote(self.tableView, _footer, 16, 24);
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    SGInsetForBars(self.tableView);
}

- (void)refreshFilter {
    NSString *query = _search.text.lowercaseString;
    if (!query.length) {
        _shown = _all;
        [self.tableView reloadData];
        return;
    }
    NSArray<NSString *> *words = [query componentsSeparatedByString:@" "];
    NSMutableArray<NSDictionary *> *hits = [NSMutableArray array];
    for (NSDictionary *entry in _all) {
        NSString *haystack = [NSString stringWithFormat:@"%@ %@ %@", entry[@"title"], entry[@"category"], entry[@"file"]].lowercaseString;
        BOOL match = YES;
        for (NSString *word in words) {
            if (!word.length) continue;
            if (![haystack containsString:word]) { match = NO; break; }
        }
        if (match) [hits addObject:entry];
    }
    _shown = hits;
    [self.tableView reloadData];
}

- (void)searchBar:(UISearchBar *)bar textDidChange:(NSString *)text {
    [self refreshFilter];
}

- (void)searchBarSearchButtonClicked:(UISearchBar *)bar {
    [bar resignFirstResponder];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)table {
    return 2;
}

- (NSInteger)tableView:(UITableView *)table numberOfRowsInSection:(NSInteger)section {
    return section == 0 ? 1 : (NSInteger)_shown.count;
}

- (UIView *)tableView:(UITableView *)table viewForHeaderInSection:(NSInteger)section {
    return section == 0 ? nil : SGSectionHeader(table, @"Icons");
}

- (CGFloat)tableView:(UITableView *)table heightForHeaderInSection:(NSInteger)section {
    return section == 0 ? SGSectionGap : SGSectionHeaderHeight;
}

- (UITableViewCell *)defaultCellFor:(UITableView *)table {
    UITableViewCell *cell = SGDequeueCell(table, @"default");
    SGFillCell(cell, @"Default", @"Official Spotium icon", nil, nil);
    UIListContentConfiguration *content = (UIListContentConfiguration *)cell.contentConfiguration;
    content.image = SGTileImage(@"app.fill");
    content.imageToTextPadding = 14;
    cell.contentConfiguration = content;
    cell.selectionStyle = UITableViewCellSelectionStyleDefault;
    cell.accessibilityTraits = UIAccessibilityTraitButton;
    if (currentAlternateName() == nil) {
        UIImageView *tick = SGSymbolView(@"checkmark", 13, UIImageSymbolWeightSemibold, 16);
        tick.tintColor = SGGreen();
        tick.isAccessibilityElement = NO;
        cell.accessoryView = tick;
        cell.accessibilityTraits |= UIAccessibilityTraitSelected;
    }
    return cell;
}

- (UITableViewCell *)tableView:(UITableView *)table cellForRowAtIndexPath:(NSIndexPath *)path {
    if (path.section == 0) return [self defaultCellFor:table];
    NSDictionary *entry = _shown[(NSUInteger)path.row];
    UITableViewCell *cell = SGDequeueCell(table, @"icon");
    SGFillCell(cell, entry[@"title"], nil, nil, nil);
    UIListContentConfiguration *content = (UIListContentConfiguration *)cell.contentConfiguration;
    content.image = previewForEntry(entry, 44);
    content.imageToTextPadding = 14;
    cell.contentConfiguration = content;
    cell.selectionStyle = UITableViewCellSelectionStyleDefault;
    cell.accessibilityTraits = UIAccessibilityTraitButton;
    BOOL chosen = [currentAlternateName() isEqualToString:entry[@"alternate"]];
    if (chosen) {
        UIImageView *tick = SGSymbolView(@"checkmark", 13, UIImageSymbolWeightSemibold, 16);
        tick.tintColor = SGGreen();
        tick.isAccessibilityElement = NO;
        cell.accessoryView = tick;
        cell.accessibilityTraits |= UIAccessibilityTraitSelected;
    }
    return cell;
}

- (void)applyAlternateName:(NSString *)name {
    UIApplication *app = UIApplication.sharedApplication;
    if (!app.supportsAlternateIcons) return;
    NSString *current = app.alternateIconName;
    if (!name && !current) return;
    if (name && [current isEqualToString:name]) return;
    __weak SGAppIconPage *weakSelf = self;
    [app setAlternateIconName:name completionHandler:^(NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            SGLog(@"app icon: %@ -> %@", name ?: @"Default", error ?: @"set");
            [weakSelf.tableView reloadData];
            if (!error) return;
            UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"The icon did not change"
                                                                          message:error.localizedDescription
                                                                   preferredStyle:UIAlertControllerStyleAlert];
            [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleCancel handler:nil]];
            UIViewController *top = SGTopController();
            if (top) [top presentViewController:alert animated:YES completion:nil];
        });
    }];
}

- (void)tableView:(UITableView *)table didSelectRowAtIndexPath:(NSIndexPath *)path {
    [table deselectRowAtIndexPath:path animated:YES];
    if (path.section == 0) {
        [self applyAlternateName:nil];
        return;
    }
    if (path.row < 0 || (NSUInteger)path.row >= _shown.count) return;
    [self applyAlternateName:_shown[(NSUInteger)path.row][@"alternate"]];
}

@end

SGModRow *SGAppIconRow(void) {
    if (availableEntries().count == 0) return nil;
    SGModRow *row = SGPageRow(@"App icon", ^UIViewController *{ return [SGAppIconPage new]; });
    row.symbol = @"app.fill";
    row.value = ^NSString *{ return titleForCurrentIcon(); };
    return row;
}
