// A page of sections of rows, the shape of every feature's settings page.
#import "SGPage.h"

// A row is a switch when it has a key, a link to another page when it has a page and a slider when it has
// a number. A flag row
// switches one of Spotify's remote-config flags: on forces it (off for a forceOff row, which is how
// a flag Spotify ships on is turned off), the switch off leaves Spotify's own value. A row
// with a value reads one out on the right and is asked again while the page is open; a page row
// with a value reads it out too, next to the chevron, and is asked when the page appears. A row
// with an action runs it when tapped.
@interface SGModRow : NSObject
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, copy) NSString *key;
@property (nonatomic) BOOL defaultOn;
@property (nonatomic) BOOL flag;
@property (nonatomic) BOOL forceOff;
@property (nonatomic, copy) UIViewController *(^page)(void);
@property (nonatomic, copy) NSString *(^value)(void);
@property (nonatomic, copy) void (^action)(void);
@property (nonatomic, copy) NSString *warning;
@property (nonatomic, copy) void (^changed)(BOOL on);   // after the switch is stored; the page reloads
@property (nonatomic, strong) UIColor *color;   // title, subtitle and symbol, for a warning row
@property (nonatomic, copy) NSString *symbol;
// A switch row that changes the whole app draws SGGlowSwitch instead of a UISwitch.
@property (nonatomic) BOOL glows;
// A live setting: flipping it does not add to the "changes need a restart" count.
@property (nonatomic) BOOL noRestart;
// An ⓘ button beside the row's switch, whose tap reads this out under the row's title.
@property (nonatomic, copy) NSString *info;
// A dependent row's availability, asked again whenever a switch on the page is flipped or the page
// comes back from a choice's list. A row whose block answers NO stays in place dimmed and disabled,
// and tapping it points at the switch that enables it. Nil means the row is always available.
@property (nonatomic, copy) BOOL (^visible)(void);
// Status and transient action rows set this YES so an unavailable row is removed instead of shown
// disabled (for example, a tunnel status line that only exists while the tunnel runs).
@property (nonatomic) BOOL hidesWhenUnavailable;
// The switch row that makes this row usable. When nil, SGModPage uses the nearest preceding switch
// row in the same section (for example, the switch a row's `visible` block reads).
@property (nonatomic, weak) SGModRow *controllingRow;
// YES for a row drawn as a switch by the page itself (`key`) or by a custom card (`SGLookSwitchRow`).
@property (nonatomic) BOOL isSwitch;
// A choice row's: a line under each name in its list, in the same order, and what runs once one is stored.
@property (nonatomic, copy) NSArray<NSString *> *choiceNotes;
@property (nonatomic, copy) NSString *choiceFooter;   // under a choice row's list
@property (nonatomic, copy) void (^chosen)(NSInteger index);
// A slider row's (SGSliderRow): its range and step, and the blocks that read its number, store one and
// write one out.
@property (nonatomic) double minimum, maximum, step;
@property (nonatomic, copy) double (^number)(void);
@property (nonatomic, copy) void (^setNumber)(double value);
@property (nonatomic, copy) NSString *(^format)(double value);
// A custom row (SGLook.h): its own view and its height, rebuilt on every reload.
@property (nonatomic, copy) UIView *(^lookView)(void);
@property (nonatomic) CGFloat lookHeight;
// A row that represents a chosen value in a list of options: when this block answers YES the row
// shows the current selection mark and the Selected accessibility trait beside the chevron or
// accessory (if any). Used by option rows that are also actions, such as the mark picker.
@property (nonatomic, copy) BOOL (^selected)(void);
@end

@interface SGModSection : NSObject
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSArray<SGModRow *> *rows;
@property (nonatomic, copy) NSString *footer;
@end

@interface SGModPage : SGPage
// A banner above the sections in place of the intro note (used by the root page's Spotium banner).
@property (nonatomic, strong) UIView *topBanner;
// The Phase 13 look: pure black, rounded cards, uppercase section labels, 15pt rows.
@property (nonatomic) BOOL look;
// A search field in the navigation bar that filters the rows by title and subtitle.
@property (nonatomic) BOOL searchable;
// The sections as they were built, so a settings-wide search can index every row.
@property (nonatomic, copy, readonly) NSArray<SGModSection *> *sections;
// When set, the search field hands each query here instead of filtering this page's own rows.
@property (nonatomic, copy) void (^searchHandler)(NSString *query);
- (instancetype)initWithTitle:(NSString *)title intro:(NSString *)intro sections:(NSArray<SGModSection *> *)sections footer:(NSString *)footer;
// Re-reads every row's visible block and fades rows in or out, for an action that changes what shows.
- (void)refreshVisibility;
// Rebuilds every row in place (after a custom row changed a setting).
- (void)reloadLook;
// Replaces the whole list of sections and reloads, for a page whose rows depend on what was picked
// on the page before it opened.
- (void)replaceSections:(NSArray<SGModSection *> *)sections;
@end

// The intro of every page whose switches the hooks read at launch.
extern NSString *const SGRestartNote;

// Localized text for a disabled dependent row's hint, given the controlling switch's title. The App
// layer installs the localized implementation (Shared/Localization) so Settings stays below Shared.
typedef NSString *(^SGModDependentHintProvider)(NSString *parentTitle);
void SGModPageSetDependentHintProvider(SGModDependentHintProvider provider);

SGModRow *SGSwitchRow(NSString *title, NSString *subtitle, NSString *key);   // on until switched off
SGModRow *SGHideRow(NSString *title, NSString *subtitle, NSString *key);     // off until switched on
// A switch for something the mod adds rather than takes away: off until it is asked for.
SGModRow *SGOptionRow(NSString *title, NSString *subtitle, NSString *key);
SGModRow *SGFlagRow(NSString *title, NSString *key);   // forces one of Spotify's flags on
SGModRow *SGKillRow(NSString *title, NSString *key);   // forces a flag Spotify ships on off
SGModRow *SGStatRow(NSString *title, NSString *(^value)(void));
SGModRow *SGActionRow(NSString *title, NSString *subtitle, void (^action)(void));
// Red, with a warning symbol: something is wrong and tapping the row says what to do about it.
SGModRow *SGWarningRow(NSString *title, NSString *subtitle, void (^action)(void));
SGModRow *SGPageRow(NSString *title, UIViewController *(^page)(void));
// A setting picked from a list of names, stored under `key` as the index into it: the row reads the
// name of the current one out and opens a list of them, a checkmark against that one.
SGModRow *SGChoiceRow(NSString *title, NSString *subtitle, NSString *key, NSArray<NSString *> *choices, NSInteger fallback);
// A number on a slider under the row's title, written out by `format` on the right: the thumb snaps to
// `step` and each step is stored through `set` as the thumb reaches it, so a setting applying as it
// changes applies while it is dragged. `subtitle` may be nil.
SGModRow *SGSliderRow(NSString *title, NSString *subtitle, double minimum, double maximum, double step,
                      double (^get)(void), void (^set)(double value), NSString *(^format)(double value));
SGModRow *SGLinkRow(NSString *title, NSString *subtitle, NSString *url);
SGModRow *SGStatActionRow(NSString *title, NSString *subtitle, NSString *(^value)(void), void (^action)(void));
SGModSection *SGSection(NSString *title, NSArray<SGModRow *> *rows);
SGModSection *SGNotedSection(NSString *title, NSArray<SGModRow *> *rows, NSString *footer);
// Gives a row its leading symbol, drawn on a tile unless the row has a colour of its own.
SGModRow *SGWithSymbol(SGModRow *row, NSString *symbol);
