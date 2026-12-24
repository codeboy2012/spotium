// Phase 13 settings look: pure black pages, inset cards, small uppercase section labels, preview
// cards, swatch grids, pill/segmented pickers and a restart bar. Every helper here is Spotium-owned
// UIKit; none copies artwork, glyphs or binaries from the reference app.
//
// The preference keys below are read by the layers that act on them (Core/SGGlass.m reads the top
// edge and glass touch keys by their string values, as Core cannot import Settings).
#import <UIKit/UIKit.h>
#import "SGModPage.h"

// 0 = Blur (soft fade, default), 1 = Solid (hard bar), 2 = Off (no top edge effect).
#define SGKeyLookTopEdge @"spotifyglass.appearance.topEdge"
// Liquid Glass reacts to touch on iOS 26+, default on.
#define SGKeyLookGlassTouch @"spotifyglass.appearance.glassTouch"
// 0 = Checkmark (default), 1 = X instead of checkmarks, 2 = Filled icon, 3 = Dot.
#define SGKeyLookCheckmarks @"spotifyglass.appearance.checkmarks"

// Posted when a setting changed that only applies after Spotify restarts, so visible pages can show
// the floating "changes need a restart" bar.
extern NSNotificationName const SGLookRestartNeededNotification;

UIColor *SGLookCard(void);
UIColor *SGLookHairline(void);
UIColor *SGLookAccent(void);
// Blue action tint: chevrons, links and the Restart button, as in the reference design.
UIColor *SGLookBlue(void);
UIFont *SGLookTitleFont(void);
UIFont *SGLookSubtitleFont(void);
UIFont *SGLookSectionFont(void);

// Styles a page in the Phase 13 settings look: pure black background, inset grouped cards, small
// uppercase section labels, white 15pt titles and 12pt grey notes.
void SGLookStyle(UIViewController *page);
UIView *SGLookSectionHeader(NSString *title);
UIView *SGLookSectionFooter(NSString *text);

// A rounded preview card, the way Look leads its settings pages: a large card with an illustration
// stand-in (title, sample text) and a caption, or a custom sample view (`sample`).
UIView *SGLookPreviewCard(NSString *caption, UIView *sample);
UIView *SGLookTextSample(NSString *title, NSString *subtitle, NSString *symbol);
// A larger player-style header sample: an eyebrow, a title and subtitle beside an accent artwork tile.
UIView *SGLookHeroPreview(NSString *eyebrow, NSString *title, NSString *subtitle, NSString *symbol);
// A lyric-line preview with a highlighted line, a second line (translation or reading) and a note.
UIView *SGLookLyricPreview(NSString *line, NSString *secondary, NSString *note);

// A row that draws its own view inside a card, `height` points tall. The block runs whenever the
// page reloads, so views read the current state.
SGModRow *SGLookCustomRow(CGFloat height, UIView *(^view)(void));
// A card-style switch row for values that are not a plain BOOL default (an integer choice, or a
// switch whose state is worked out from other keys). `set` runs with the new value.
SGModRow *SGLookSwitchRow(NSString *title, NSString *subtitle, BOOL (^get)(void), void (^set)(BOOL on));
// The same card-style switch with an ⓘ button that explains what the switch does.
SGModRow *SGLookSwitchRowInfo(NSString *title, NSString *subtitle, BOOL (^get)(void), void (^set)(BOOL on), NSString *info);
// The full height a card switch needs for its note at `width`; long notes wrap instead of clipping
// at two lines. `hasInfo` reserves the ⓘ button's space beside the switch.
CGFloat SGLookSwitchRowHeight(NSString *subtitle, BOOL hasInfo, CGFloat width);

// Pill segmented picker (Off/On, or any short list). `chosen` runs after a new index is selected.
UIView *SGLookPills(NSArray<NSString *> *items, NSInteger selected, void (^chosen)(NSInteger index));
// A group of selectable style/preview cards side by side (lyric looks, font samples).
UIView *SGLookChoiceCards(NSArray<NSDictionary *> *cards, NSInteger selected, void (^chosen)(NSInteger index));
// A grid of circular accent swatches. `colors` holds 0xRRGGBB numbers.
UIView *SGLookSwatchGrid(NSArray<NSNumber *> *colors, NSInteger selected, void (^chosen)(NSInteger index));

// "Changes need a restart" bookkeeping and the floating restart bar. Each distinct identifier counts
// once until the app restarts or the user clears it.
void SGLookNoteRestartNeeded(void);
void SGLookNoteRestartNeededFor(NSString *identifier);
BOOL SGLookRestartNeeded(void);
NSUInteger SGLookRestartChangeCount(void);
NSString *SGLookRestartTitle(void);
void SGLookClearRestartNeeded(void);
UIView *SGLookRestartBar(void (^restart)(void));
