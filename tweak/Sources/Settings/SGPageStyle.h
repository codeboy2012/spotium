// Spotify's own list look, for every page of the mod's: a 13pt white title over an 11pt grey
// subtitle on #121212, 38pt uppercase section headers, green switches.
#import <UIKit/UIKit.h>

UIColor *SGGrey(void);
UIColor *SGGreen(void);
UIColor *SGRed(void);
UIColor *SGPageBackground(void);
UIColor *SGCardBackground(void);
UIFont *SGTitleFont(void);
UIFont *SGSubtitleFont(void);
// Takes the 13pt and 11pt fonts off Spotify's own settings list, once, so the pages match it.
void SGAdoptFonts(UIView *list, UIView *exclude);

// Readable wrapping for Spotium-owned labels: unlimited lines, word wrapping, and no hyphenation or
// mid-word breaks at any width or text size. Heights measured for these labels must use
// SGWrappedTextHeight so layout and drawing agree.
void SGConfigureWrappingLabel(UILabel *label);
CGFloat SGWrappedTextHeight(NSString *text, UIFont *font, CGFloat width);

UIImageView *SGSymbolView(NSString *name, CGFloat size, UIImageSymbolWeight weight, CGFloat box);
// A symbol on a rounded grey square, the leading icon of a row that opens a page.
UIImage *SGTileImage(NSString *symbol);
// A grey note in a wrapper view, for a table header or footer; SGFitNote sizes it to its text.
UIView *SGNote(NSString *text);
void SGFitNote(UITableView *table, UIView *wrapper, CGFloat top, CGFloat bottom);
// The now playing bar and the tab bar float over the content, so a page insets itself under them.
void SGInsetForBars(UITableView *table);
// The iPad interface also runs in resizable Mac windows. On a regular-width window wider than a
// readable column (about 700 pt) the page is centred at that width, as Apple's own iPad settings
// are; phone widths and compact split views keep the full width.
void SGConstrainWidePage(UIViewController *page);
// Height of the floating mini player and tab bar from the bottom of the window, safe area included.
// Zero when the host has no Spotify bars (e.g. a standalone harness without them).
CGFloat SGBarsHeight(UIView *view);

extern const CGFloat SGSectionHeaderHeight;
extern const CGFloat SGSectionGap;   // above a section with no header, so its card does not touch the one before
void SGFillCell(UITableViewCell *cell, NSString *title, NSString *subtitle, UIColor *color, NSString *symbolName);
UIView *SGSectionHeader(UITableView *table, NSString *title);
UIView *SGSectionFooter(UITableView *table, NSString *text);
CGFloat SGSectionFooterHeight(UITableView *table, NSString *text);
// Returns a settings cell whose list labels never hyphenate or split words across lines.
UITableViewCell *SGDequeueCell(UITableView *table, NSString *identifier);

void SGOpenURL(NSString *url);
extern NSString *const SGRepoURL;
// Bug-report entry point: the structured GitHub issue form in a preview build, the legacy
// repository's Issues page in production.
extern NSString *const SGIssueFormURL;
// The controller on top of the key window, through whatever is presented over it.
UIViewController *SGTopController(void);
