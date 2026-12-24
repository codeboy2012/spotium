#import "SettingsSearch.h"
#import "Settings/SGSearchIndex.h"
#import "Settings/SGPageStyle.h"
#import "Shared/Localization/SGLocalization.h"

// A matched row plus the page factory that shows it. The factory belongs to the page the row lives
// on, so a result always lands on a page that can be built again: choice rows build their own pages
// from weak row references and must not be re-opened from a discarded row.
@interface SGSearchResult : NSObject
@property (nonatomic, strong) SGSearchEntry *entry;
@property (nonatomic, copy) UIViewController *(^page)(void);
@end

@implementation SGSearchResult
@end

static void sgCollectRows(SGModPage *page, UIViewController *(^pageFactory)(void), NSString *trail,
                          NSInteger level, NSMutableArray<SGSearchResult *> *out, NSMutableSet<NSString *> *visited) {
    if (!page.sections.count || level > 2) return;
    for (SGModSection *section in page.sections) {
        for (SGModRow *row in section.rows) {
            if (!row.title.length) continue;
            if (row.visible && !row.visible()) continue;
            SGSearchEntry *entry = [[SGSearchEntry alloc] initWithTitle:row.title subtitle:row.subtitle
                                                              pageTitle:trail sectionTitle:section.title];
            SGSearchResult *result = [SGSearchResult new];
            result.entry = entry;
            result.page = pageFactory;
            [out addObject:result];
            // A choice row has a key and opens a picker, not a subpage: do not build it just to index.
            if (!row.page || row.key.length || level >= 2) continue;
            NSString *next = trail.length ? [NSString stringWithFormat:@"%@ › %@", trail, row.title] : row.title;
            if ([visited containsObject:next]) continue;
            [visited addObject:next];
            UIViewController *subpage = row.page();
            if ([subpage isKindOfClass:SGModPage.class]) {
                sgCollectRows((SGModPage *)subpage, row.page, next, level + 1, out, visited);
            }
        }
    }
}

static NSArray<SGSearchResult *> *sgBuildIndex(NSArray<SGModSection *> *rootSections,
                                               UIViewController *(^rootPage)(void)) {
    NSMutableArray<SGSearchResult *> *out = [NSMutableArray array];
    NSMutableSet<NSString *> *visited = [NSMutableSet set];
    for (SGModSection *section in rootSections) {
        for (SGModRow *root in section.rows) {
            if (!root.title.length) continue;
            if (root.visible && !root.visible()) continue;
            SGSearchEntry *entry = [[SGSearchEntry alloc] initWithTitle:root.title subtitle:root.subtitle
                                                              pageTitle:@"Mod Settings" sectionTitle:section.title];
            SGSearchResult *result = [SGSearchResult new];
            result.entry = entry;
            // A root-level switch or action opens the root page; a page row opens its own page.
            result.page = root.page ?: rootPage;
            [out addObject:result];
            if (!root.page || root.key.length) continue;
            if ([visited containsObject:root.title]) continue;
            [visited addObject:root.title];
            UIViewController *page = root.page();
            if ([page isKindOfClass:SGModPage.class]) {
                sgCollectRows((SGModPage *)page, root.page, root.title, 0, out, visited);
            }
        }
    }
    return out;
}

static NSArray<SGModSection *> *sgResultSections(NSArray<SGSearchResult *> *matches) {
    NSMutableArray<NSString *> *order = [NSMutableArray array];
    NSMutableDictionary<NSString *, NSMutableArray<SGModRow *> *> *byPage = [NSMutableDictionary dictionary];
    for (SGSearchResult *result in matches) {
        NSString *group = result.entry.path.length ? result.entry.path : @"Mod Settings";
        NSMutableArray<SGModRow *> *rows = byPage[group];
        if (!rows) {
            rows = [NSMutableArray array];
            byPage[group] = rows;
            [order addObject:group];
        }
        SGModRow *row = SGPageRow(result.entry.title, result.page);
        if (result.entry.subtitle.length) row.subtitle = result.entry.subtitle;
        else if (result.entry.sectionTitle.length) row.subtitle = result.entry.sectionTitle;
        [rows addObject:row];
    }
    NSMutableArray<SGModSection *> *sections = [NSMutableArray array];
    for (NSString *group in order) [sections addObject:SGSection(group, byPage[group])];
    return sections;
}

UIViewController *SGSettingsSearchPage(NSArray<SGModSection *> *(^rootSections)(void),
                                       UIViewController *(^rootPage)(void)) {
    __block __weak SGModPage *weakPage = nil;
    __block NSArray<SGSearchResult *> *index = nil;
    __block NSArray<SGSearchEntry *> *entries = nil;
    SGModRow *hint = SGStatRow(SGLocalized(@"search.hint"), ^NSString *{ return @""; });
    SGModPage *page = [[SGModPage alloc] initWithTitle:SGLocalized(@"search.title") intro:nil
                                               sections:@[SGSection(nil, @[hint])] footer:nil];
    page.look = YES;
    page.searchable = YES;
    page.searchHandler = ^(NSString *query) {
        SGModPage *strongPage = weakPage;
        if (!strongPage) return;
        NSString *folded = SGSearchFold(query);
        if (!folded.length) {
            [strongPage replaceSections:@[SGSection(nil, @[hint])]];
            return;
        }
        if (!index) {
            index = sgBuildIndex(rootSections ? rootSections() : @[], rootPage);
            NSMutableArray<SGSearchEntry *> *list = [NSMutableArray arrayWithCapacity:index.count];
            for (SGSearchResult *result in index) [list addObject:result.entry];
            entries = list;
        }
        NSMutableArray<SGSearchResult *> *results = [NSMutableArray array];
        for (NSNumber *matched in SGSearchEntriesMatchingIndices(entries, query)) {
            [results addObject:index[matched.unsignedIntegerValue]];
        }
        if (!results.count) {
            SGModRow *none = SGStatRow(SGLocalized(@"search.none"), ^NSString *{ return @""; });
            [strongPage replaceSections:@[SGSection(nil, @[none])]];
            return;
        }
        [strongPage replaceSections:sgResultSections(results)];
    };
    weakPage = page;
    return page;
}
