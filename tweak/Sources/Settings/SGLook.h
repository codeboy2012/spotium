// Phase 13 settings look: pure black pages, inset cards, small uppercase section labels, swatch
// grids, pill/segmented pickers, choice cards and a restart bar. Every helper here is Spotium-owned
// UIKit; none copies artwork, glyphs or binaries from the reference app. There are no live-preview
// or demo panels: settings pages show only real controls and explanatory text.
//
// The preference keys below are read by the layers that act on them (Core/SGGlass.m reads the top
// edge and glass touch keys by their string values, as Core cannot import Settings).
#import <UIKit/UIKit.h>
#import "SGModPage.h"

// 0 = Blur (soft fade, default), 1 = Solid (hard bar), 2 = Off (no top edge effect).
#define SGKeyLookTopEdge @"spotifyglass.appearance.topEdge"
// Liquid Glass reacts to touch on iOS 26+, default on.
#define SGKeyLookGlassTouch @"spotifyglass.appearance.glassTouch"
// 0 = Checkmark (default), 1 = X, 2 = Filled badge, 3 = Dot. Shown beside the selected item in
// Spotium's own choice lists (not on Spotify's own screens).
#define SGKeyLookCheckmarks @"spotifyglass.appearance.checkmarks"
// Liquid Glass master switch (default on, iOS 26+; older systems always use the dark fallback). Off
// makes Spotium's remaining glass use the dark fallback and turns off the custom surfaces below.
#define SGKeyLookGlass @"spotifyglass.appearance.liquidGlass"
// Spotify's own glass surfaces: navigation bar preference and glass context-menu flag (default on).
#define SGKeyLookGlassSpotify @"spotifyglass.appearance.glassSpotify"
// Spotium's custom tab bar glass (default on; off on iOS 26+ restores Spotify's own tab bar).
#define SGKeyLookGlassTabBar @"spotifyglass.appearance.glassTabBar"
// Spotium's now playing bar glass card (default on; off leaves Spotify's own bar unchanged).
#define SGKeyLookGlassNowPlaying @"spotifyglass.appearance.glassNowPlaying"
// Redesigned playlist Find and Sort button glass (default on; requires the master switch).
#define SGKeyLookGlassPlaylist @"spotifyglass.appearance.glassPlaylist"
// Redesigned full-screen lyrics page glass (default on; requires the master switch).
#define SGKeyLookGlassLyrics @"spotifyglass.appearance.glassLyrics"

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

// The selected-item mark style (0 checkmark, 1 X, 2 filled badge, 3 dot). One place decides the
// symbol, its size and the plain name used in row summaries and VoiceOver, so the picker, the
// summary and the lists that draw the mark always agree. These marks only appear in Spotium's own
// choice lists and font list; Spotify's own screens are unchanged.
NSString *SGLookSelectionMarkName(NSInteger style);
NSString *SGLookSelectionMarkSymbol(NSInteger style);
CGFloat SGLookSelectionMarkSize(NSInteger style);
// A decorative mark for the selected row of a list (the row carries UIAccessibilityTraitSelected).
UIImageView *SGLookSelectionMarkView(void);

// A row that draws its own view inside a card, `height` points tall. The block runs whenever the
// page reloads, so views read the current state.
SGModRow *SGLookCustomRow(CGFloat height, UIView *(^view)(void));
// A card-style switch row for values that are not a plain BOOL default (an integer choice, or a
// switch whose state is worked out from other keys). `set` runs with the new value.
SGModRow *SGLookSwitchRow(NSString *title, NSString *subtitle, BOOL (^get)(void), void (^set)(BOOL on));
// The same card-style switch with an ⓘ button that explains what the switch does.
SGModRow *SGLookSwitchRowInfo(NSString *title, NSString *subtitle, BOOL (^get)(void), void (^set)(BOOL on), NSString *info);
// The full height a card switch needs for its title and note at `width`; long titles and notes wrap
// instead of clipping or shrinking. `hasInfo` reserves the ⓘ button's space beside the switch.
CGFloat SGLookSwitchRowHeight(NSString *subtitle, BOOL hasInfo, CGFloat width);
CGFloat SGLookSwitchRowHeightForTitle(NSString *title, NSString *subtitle, BOOL hasInfo, CGFloat width);

// Pill segmented picker (Off/On, or any short list). `chosen` runs after a new index is selected.
UIView *SGLookPills(NSArray<NSString *> *items, NSInteger selected, void (^chosen)(NSInteger index));
// A group of selectable style cards side by side (lyric looks). The chosen card shows a shape
// mark and the Selected accessibility trait, not only a colour change.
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
