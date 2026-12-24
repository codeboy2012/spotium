// Settings-wide search (CH-MI-05): the pure matching and ranking behind the search page. It has no
// UIKit dependency so the host harness can test it: the App layer builds SGSearchEntry objects from
// the root sections and the sections of every SGModPage, and this decides which entries match a
// query and in what order.
#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface SGSearchEntry : NSObject
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, copy) NSString *pageTitle;
@property (nonatomic, copy) NSString *sectionTitle;
@property (nonatomic, copy) NSString *path;   // "Page › Section", or "Page" with no section title

- (instancetype)initWithTitle:(NSString *)title
                     subtitle:(nullable NSString *)subtitle
                    pageTitle:(NSString *)pageTitle
                 sectionTitle:(nullable NSString *)sectionTitle;
@end

// Case- and diacritic-insensitive text with runs of whitespace collapsed, for matching.
NSString *SGSearchFold(NSString *text);

// Indices into `entries` of every entry whose title, subtitle, page title or section title contains
// every word of the query, best first. An empty query matches nothing. Title matches come first
// (prefix, then substring or word prefix), then the rest alphabetically.
NSArray<NSNumber *> *SGSearchEntriesMatchingIndices(NSArray<SGSearchEntry *> *entries, NSString *query);

// The matching entries themselves, in the same order.
NSArray<SGSearchEntry *> *SGSearchEntriesMatching(NSArray<SGSearchEntry *> *entries, NSString *query);

NS_ASSUME_NONNULL_END
