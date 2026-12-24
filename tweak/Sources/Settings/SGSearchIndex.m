#import "SGSearchIndex.h"

@interface SGSearchEntry ()
// Folded once at init, so each keystroke only scans precomputed text instead of refolding every entry.
@property (nonatomic, copy) NSString *foldedTitle;
@property (nonatomic, copy) NSString *foldedSubtitle;
@property (nonatomic, copy) NSString *foldedPage;
@property (nonatomic, copy) NSString *foldedSection;
@property (nonatomic, copy) NSString *foldedHaystack;
@end

@implementation SGSearchEntry

- (instancetype)initWithTitle:(NSString *)title subtitle:(NSString *)subtitle
                    pageTitle:(NSString *)pageTitle sectionTitle:(NSString *)sectionTitle {
    if (!(self = [super init])) return nil;
    _title = [title copy] ?: @"";
    _subtitle = [subtitle copy] ?: @"";
    _pageTitle = [pageTitle copy] ?: @"";
    _sectionTitle = [sectionTitle copy] ?: @"";
    if (_pageTitle.length && _sectionTitle.length) _path = [NSString stringWithFormat:@"%@ › %@", _pageTitle, _sectionTitle];
    else _path = _pageTitle.length ? _pageTitle : _sectionTitle;
    _foldedTitle = SGSearchFold(_title);
    _foldedSubtitle = SGSearchFold(_subtitle);
    _foldedPage = SGSearchFold(_pageTitle);
    _foldedSection = SGSearchFold(_sectionTitle);
    _foldedHaystack = [NSString stringWithFormat:@"%@ %@ %@ %@", _foldedTitle, _foldedSubtitle, _foldedPage, _foldedSection];
    return self;
}

@end

NSString *SGSearchFold(NSString *text) {
    if (![text isKindOfClass:NSString.class] || !text.length) return @"";
    NSString *folded = [text stringByFoldingWithOptions:NSCaseInsensitiveSearch | NSDiacriticInsensitiveSearch | NSWidthInsensitiveSearch
                                                 locale:[NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"]];
    NSArray<NSString *> *words = [folded componentsSeparatedByCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    NSMutableArray<NSString *> *kept = [NSMutableArray array];
    for (NSString *word in words) if (word.length) [kept addObject:word];
    return [kept componentsJoinedByString:@" "];
}

static NSComparisonResult sgCompareText(NSString *a, NSString *b) {
    NSComparisonResult result = [a localizedStandardCompare:b];
    if (result != NSOrderedSame) return result;
    return [a compare:b];
}

NSArray<NSNumber *> *SGSearchEntriesMatchingIndices(NSArray<SGSearchEntry *> *entries, NSString *query) {
    NSString *foldedQuery = SGSearchFold(query);
    if (!foldedQuery.length || !entries.count) return @[];
    NSArray<NSString *> *tokens = [foldedQuery componentsSeparatedByString:@" "];

    NSMutableArray<NSNumber *> *indices = [NSMutableArray array];
    NSMutableDictionary<NSNumber *, NSNumber *> *scores = [NSMutableDictionary dictionary];
    [entries enumerateObjectsUsingBlock:^(SGSearchEntry *entry, NSUInteger index, BOOL *stop) {
        (void)stop;
        NSString *title = entry.foldedTitle;
        NSString *haystack = entry.foldedHaystack;
        for (NSString *token in tokens) {
            if ([haystack rangeOfString:token].location == NSNotFound) return;
        }
        NSInteger score = 2;
        if ([title hasPrefix:foldedQuery]) score = 0;
        else if ([title rangeOfString:foldedQuery].location != NSNotFound) score = 1;
        else {
            // A title word starting with the first token ranks above a match buried in a subtitle.
            NSString *first = tokens.firstObject;
            for (NSString *word in [title componentsSeparatedByString:@" "]) {
                if ([word hasPrefix:first]) { score = 1; break; }
            }
        }
        [indices addObject:@(index)];
        scores[@(index)] = @(score);
    }];

    NSArray<NSNumber *> *order = [indices sortedArrayUsingComparator:^NSComparisonResult(NSNumber *ia, NSNumber *ib) {
        NSUInteger a = ia.unsignedIntegerValue, b = ib.unsignedIntegerValue;
        NSInteger sa = scores[ia].integerValue, sb = scores[ib].integerValue;
        if (sa != sb) return sa < sb ? NSOrderedAscending : NSOrderedDescending;
        SGSearchEntry *ea = entries[a], *eb = entries[b];
        NSComparisonResult result = sgCompareText(ea.foldedTitle, eb.foldedTitle);
        if (result != NSOrderedSame) return result;
        result = sgCompareText(ea.foldedPage, eb.foldedPage);
        if (result != NSOrderedSame) return result;
        result = sgCompareText(ea.foldedSection, eb.foldedSection);
        if (result != NSOrderedSame) return result;
        result = sgCompareText(ea.foldedSubtitle, eb.foldedSubtitle);
        if (result != NSOrderedSame) return result;
        return a < b ? NSOrderedAscending : a > b ? NSOrderedDescending : NSOrderedSame;
    }];
    return order;
}

NSArray<SGSearchEntry *> *SGSearchEntriesMatching(NSArray<SGSearchEntry *> *entries, NSString *query) {
    NSArray<NSNumber *> *indices = SGSearchEntriesMatchingIndices(entries, query);
    NSMutableArray<SGSearchEntry *> *results = [NSMutableArray arrayWithCapacity:indices.count];
    for (NSNumber *index in indices) [results addObject:entries[index.unsignedIntegerValue]];
    return results;
}
