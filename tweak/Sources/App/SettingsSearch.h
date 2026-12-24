// Settings-wide search (CH-MI-05). Takes the root sections of Mod Settings and the root page
// factory, walks every page and its subpages through SGModPage's sections, and offers a search page
// that jumps to the page holding a match. Matching and ordering live in Settings/SGSearchIndex so
// the host harness can test them.
#import <UIKit/UIKit.h>
#import "Settings/SGModPage.h"

NS_ASSUME_NONNULL_BEGIN

// `rootSections` is asked once, the first time the search field is used. It must include every root
// section the user sees (Appearance, the parts, extra rows), without the Search all settings row.
// `rootPage` builds the root page, so a result that is a root-level switch opens the page that holds
// it. Page rows open their own page; rows inside a subpage open that subpage (up to two levels deep).
UIViewController *SGSettingsSearchPage(NSArray<SGModSection *> *(^rootSections)(void),
                                       UIViewController *(^rootPage)(void));

NS_ASSUME_NONNULL_END
