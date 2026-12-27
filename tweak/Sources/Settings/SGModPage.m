#import <CoreText/SFNTLayoutTypes.h>
#import <QuartzCore/QuartzCore.h>
#import "SGModPage.h"
#import "SGPageStyle.h"
#import "SGLook.h"
#import "SGGlowSwitch.h"
#import "Core/SGCore.h"

NSString *const SGRestartNote = @"Changes apply after you restart Spotify.";

static SGModDependentHintProvider sgDependentHintProvider;

void SGModPageSetDependentHintProvider(SGModDependentHintProvider provider) {
    sgDependentHintProvider = [provider copy];
}

static NSString *SGModDependentHint(NSString *parentTitle) {
    NSString *title = parentTitle ?: @"";
    return sgDependentHintProvider ? sgDependentHintProvider(title)
                                   : [NSString stringWithFormat:@"Turn on %@ to change this setting.", title];
}

@implementation SGModRow
@end

@implementation SGModSection
@end

SGModRow *SGSwitchRow(NSString *title, NSString *subtitle, NSString *key) {
    SGModRow *row = [SGModRow new];
    row.title = title;
    row.subtitle = subtitle;
    row.key = key;
    row.defaultOn = YES;
    row.isSwitch = YES;
    return row;
}

SGModRow *SGHideRow(NSString *title, NSString *subtitle, NSString *key) {
    SGModRow *row = SGSwitchRow(title, subtitle, key);
    row.defaultOn = NO;
    return row;
}

// A switch for something the mod adds rather than takes away: off until it is asked for.
SGModRow *SGOptionRow(NSString *title, NSString *subtitle, NSString *key) {
    SGModRow *row = SGSwitchRow(title, subtitle, key);
    row.defaultOn = NO;
    return row;
}

SGModRow *SGFlagRow(NSString *title, NSString *key) {
    SGModRow *row = SGHideRow(title, nil, key);
    row.flag = YES;
    row.isSwitch = NO;
    return row;
}

// A flag Spotify ships on: the switch forces it off.
SGModRow *SGKillRow(NSString *title, NSString *key) {
    SGModRow *row = SGFlagRow(title, key);
    row.forceOff = YES;
    return row;
}

SGModRow *SGStatRow(NSString *title, NSString *(^value)(void)) {
    SGModRow *row = [SGModRow new];
    row.title = title;
    row.value = value;
    return row;
}

SGModRow *SGActionRow(NSString *title, NSString *subtitle, void (^action)(void)) {
    SGModRow *row = [SGModRow new];
    row.title = title;
    row.subtitle = subtitle;
    row.action = action;
    return row;
}

// Red, with a warning symbol. SGFillCell tints the title and the symbol; the cell below takes the
// colour down to the subtitle too, so the whole row reads as the warning it is.
SGModRow *SGWarningRow(NSString *title, NSString *subtitle, void (^action)(void)) {
    SGModRow *row = SGActionRow(title, subtitle, action);
    row.color = SGRed();
    row.symbol = @"exclamationmark.triangle.fill";
    return row;
}

// No subtitle: a list of pages reads as a list, not as a wall of explanations.
SGModRow *SGPageRow(NSString *title, UIViewController *(^page)(void)) {
    SGModRow *row = [SGModRow new];
    row.title = title;
    row.page = page;
    return row;
}

// The list a choice row opens: the names it was given, each over its note where it has one, a green
// checkmark against the one set. Picking one writes the index, tells the row, and goes back, where the row
// it came from reads the new name out and the page it sits on rebuilds around it.
// A stored index outside the current list fall back to the row's default, then to the first entry,
// everywhere the row value and the choice list read it.
static NSInteger SGChoiceIndex(NSInteger index, NSInteger fallback, NSUInteger count) {
    if (!count) return NSNotFound;
    if (index >= 0 && index < (NSInteger)count) return index;
    if (fallback >= 0 && fallback < (NSInteger)count) return fallback;
    return 0;
}

@interface SGChoicePage : SGPage
- (instancetype)initWithTitle:(NSString *)title key:(NSString *)key choices:(NSArray<NSString *> *)choices notes:(NSArray<NSString *> *)notes
                       footer:(NSString *)footer fallback:(NSInteger)fallback chosen:(void (^)(NSInteger index))chosen;
@end

@implementation SGChoicePage {
    NSString *_key;
    NSArray<NSString *> *_choices, *_notes;
    NSInteger _fallback;
    void (^_chosen)(NSInteger index);
    UIView *_footer;
}

- (instancetype)initWithTitle:(NSString *)title key:(NSString *)key choices:(NSArray<NSString *> *)choices notes:(NSArray<NSString *> *)notes
                       footer:(NSString *)footer fallback:(NSInteger)fallback chosen:(void (^)(NSInteger index))chosen {
    if (!(self = [super initWithStyle:UITableViewStyleInsetGrouped])) return nil;
    self.title = title;
    _key = key;
    _choices = choices;
    _notes = notes;
    _fallback = fallback;
    _chosen = chosen;
    _footer = footer ? SGNote(footer) : nil;
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.tableView.tableFooterView = _footer;
}

- (void)viewWillLayoutSubviews {
    [super viewWillLayoutSubviews];
    if (_footer) SGFitNote(self.tableView, _footer, 16, 24);
}


- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    SGInsetForBars(self.tableView);
}

- (NSInteger)tableView:(UITableView *)table numberOfRowsInSection:(NSInteger)section {
    return (NSInteger)_choices.count;
}

- (CGFloat)tableView:(UITableView *)table heightForHeaderInSection:(NSInteger)section {
    return CGFLOAT_MIN;
}

- (CGFloat)tableView:(UITableView *)table heightForFooterInSection:(NSInteger)section {
    return CGFLOAT_MIN;
}

- (UITableViewCell *)tableView:(UITableView *)table cellForRowAtIndexPath:(NSIndexPath *)path {
    UITableViewCell *cell = SGDequeueCell(table, @"choice");
    if (path.row < 0 || (NSUInteger)path.row >= _choices.count) return cell;
    NSUInteger index = (NSUInteger)path.row;
    SGFillCell(cell, _choices[index], index < _notes.count ? _notes[index] : nil, nil, nil);
    cell.selectionStyle = UITableViewCellSelectionStyleDefault;
    cell.accessibilityTraits = UIAccessibilityTraitButton;
    NSInteger selected = SGChoiceIndex(SGInt(_key, _fallback), _fallback, _choices.count);
    if ((NSInteger)index == selected) {
        // Selected-item mark style (CH-AC-17): checkmark, X, filled badge or dot, in blue. One
        // shared helper decides the symbol so this list, the font list and the style picker agree.
        cell.accessoryView = SGLookSelectionMarkView();
        cell.accessibilityTraits |= UIAccessibilityTraitSelected;
    }
    return cell;
}

- (void)tableView:(UITableView *)table didSelectRowAtIndexPath:(NSIndexPath *)path {
    [table deselectRowAtIndexPath:path animated:NO];
    if (path.row < 0 || (NSUInteger)path.row >= _choices.count) return;
    SGSetInt(_key, path.row);
    if (_chosen) _chosen(path.row);
    [table reloadData];
    [self.navigationController popViewControllerAnimated:YES];
}

@end

// No key on the row: the key lives in the blocks, so the page draws the row as the link it is
// rather than as a switch. The notes and the callback are read off the row when its list opens, so they
// can be set after this returns.
SGModRow *SGChoiceRow(NSString *title, NSString *subtitle, NSString *key, NSArray<NSString *> *choices, NSInteger fallback) {
    SGModRow *row = [SGModRow new];
    row.title = title;
    row.subtitle = subtitle;
    row.value = ^NSString *{
        if (!choices.count) return nil;
        NSInteger index = SGChoiceIndex(SGInt(key, fallback), fallback, choices.count);
        return choices[(NSUInteger)index];
    };
    row.controllingRow = nil;
    __weak SGModRow *weakRow = row;
    row.page = ^UIViewController *{
        return [[SGChoicePage alloc] initWithTitle:title key:key choices:choices notes:weakRow.choiceNotes footer:weakRow.choiceFooter fallback:fallback chosen:weakRow.chosen];
    };
    return row;
}

SGModRow *SGSliderRow(NSString *title, NSString *subtitle, double minimum, double maximum, double step,
                      double (^get)(void), void (^set)(double value), NSString *(^format)(double value)) {
    SGModRow *row = [SGModRow new];
    row.title = title;
    row.subtitle = subtitle;
    row.minimum = minimum;
    row.maximum = maximum;
    row.step = step;
    row.number = get;
    row.setNumber = set;
    row.format = format;
    return row;
}

SGModRow *SGLinkRow(NSString *title, NSString *subtitle, NSString *url) {
    return SGActionRow(title, subtitle, ^{ SGOpenURL(url); });
}

// A value on the right and a tap: the Updates row reads its status out of About/Update.m every tick,
// and a tap asks the site again instead of waiting for the six hour cache to lapse.
SGModRow *SGStatActionRow(NSString *title, NSString *subtitle, NSString *(^value)(void), void (^action)(void)) {
    SGModRow *row = [SGModRow new];
    row.title = title;
    row.subtitle = subtitle;
    row.value = value;
    row.action = action;
    return row;
}

SGModSection *SGSection(NSString *title, NSArray<SGModRow *> *rows) {
    SGModSection *s = [SGModSection new];
    s.title = title;
    s.rows = rows;
    return s;
}

SGModSection *SGNotedSection(NSString *title, NSArray<SGModRow *> *rows, NSString *footer) {
    SGModSection *s = SGSection(title, rows);
    s.footer = footer;
    return s;
}

SGModRow *SGWithSymbol(SGModRow *row, NSString *symbol) {
    row.symbol = symbol;
    return row;
}

static CGFloat valueWidth(NSString *text, UIFont *font) {
    if (!text.length) return 0;
    return ceil([text sizeWithAttributes:@{NSFontAttributeName: font}].width);
}

// What a page row carrying a value shows on the right: the value, then the chevron, the same
// distance apart as Spotify's own rows keep them. The value never shrinks or hyphenates; a value
// wider than `maxWidth` is cut with a tail ellipsis, and callers put longer values under the title.
static UIView *valueAndChevron(NSString *text, CGFloat maxWidth) {
    UILabel *label = [UILabel new];
    label.font = SGTitleFont();
    label.textColor = SGGrey();
    label.text = text;
    label.numberOfLines = 1;
    label.lineBreakMode = NSLineBreakByTruncatingTail;
    label.isAccessibilityElement = NO;
    [label sizeToFit];
    CGFloat labelWidth = MIN(CGRectGetWidth(label.bounds), MAX(40, maxWidth));
    label.bounds = CGRectMake(0, 0, labelWidth, CGRectGetHeight(label.bounds));
    UIImageView *chevron = SGSymbolView(@"chevron.right", 13, UIImageSymbolWeightSemibold, 16);
    chevron.isAccessibilityElement = NO;
    CGFloat height = MAX(label.bounds.size.height, chevron.bounds.size.height);
    UIView *box = [[UIView alloc] initWithFrame:CGRectMake(0, 0, labelWidth + 6 + chevron.bounds.size.width, height)];
    box.isAccessibilityElement = NO;
    label.center = CGPointMake(labelWidth / 2, height / 2);
    chevron.center = CGPointMake(box.bounds.size.width - chevron.bounds.size.width / 2, height / 2);
    [box addSubview:label];
    [box addSubview:chevron];
    return box;
}

// A switch or glow switch inside a cell's accessory box (the box also holds the ⓘ button).
static UIControl *SGToggleInView(UIView *view) {
    if ([view isKindOfClass:UISwitch.class] || [view isKindOfClass:SGGlowSwitch.class]) return (UIControl *)view;
    for (UIView *sub in view.subviews) {
        UIControl *found = SGToggleInView(sub);
        if (found) return found;
    }
    return nil;
}

// On means the row's own override is in place; anything else, including the opposite override
// somebody set from the All flags page, reads as off.
static BOOL flagRowOn(SGModRow *row) {
    id value = SGFlagOverride(row.key);
    return value && [value boolValue] != row.forceOff;
}

// A flag something of the mod's forces (Core/SGFlagForce.h: the redesign, the Search switches): its row
// shows what is forced and takes no touch, so the flag has one place to change.
static BOOL flagRowLocked(SGModRow *row) {
    return row.flag && SGLockedFlagValue(row.key, NULL) != nil;
}

// What a locked row shows: the forced value, read the row's way, so a Disable Canvas row reads on
// while Canvas is forced off.
static BOOL lockedRowOn(SGModRow *row) {
    id value = SGLockedFlagValue(row.key, NULL);
    return value ? [value boolValue] != row.forceOff : YES;
}

#pragma mark - the slider row

// On the row's step, counted from its minimum, without the float noise of getting there.
static double snapped(SGModRow *row, double value) {
    if (row.step > 0) value = row.minimum + round(round((value - row.minimum) / row.step) * row.step * 1e6) / 1e6;
    return MAX(row.minimum, MIN(row.maximum, value));
}

// Figures that do not shift sideways as they change, in whatever face the titles are in.
static UIFont *tabular(UIFont *font) {
    UIFontDescriptor *descriptor = [font.fontDescriptor fontDescriptorByAddingAttributes:@{
        UIFontDescriptorFeatureSettingsAttribute: @[@{UIFontFeatureTypeIdentifierKey: @(kNumberSpacingType),
                                                     UIFontFeatureSelectorIdentifierKey: @(kMonospacedNumbersSelector)}],
    }];
    return [UIFont fontWithDescriptor:descriptor size:font.pointSize];
}

// A step at a time for VoiceOver, or a twentieth of the range where the steps are too fine to swipe through.
@interface SGModSlider : UISlider
@property (nonatomic) float spokenStep;
@end

@implementation SGModSlider

- (void)accessibilityIncrement {
    self.value += self.spokenStep;
    [self sendActionsForControlEvents:UIControlEventValueChanged];
}

- (void)accessibilityDecrement {
    self.value -= self.spokenStep;
    [self sendActionsForControlEvents:UIControlEventValueChanged];
}

@end

// The Audio effects page's slider row (Shared/AudioEffects/AudioEffectsPage.m), for any page: the title and the
// value over a slider in the accent colour, a subtitle between them when there is one, each step stored
// as the thumb reaches it.
@interface SGModSliderCell : UITableViewCell
@property (nonatomic) BOOL look;
+ (CGFloat)heightFor:(SGModRow *)row width:(CGFloat)width;
- (void)showRow:(SGModRow *)row;
- (void)setDependentDisabled:(BOOL)disabled hint:(NSString *)hint;
@end

@implementation SGModSliderCell {
    SGModRow *_row;
    UILabel *_title, *_subtitle, *_value;
    SGModSlider *_slider;
    double _shown;
    BOOL _detents;   // few enough steps that the thumb jumps between them as it is dragged
}

static const CGFloat kSliderTop = 12, kSliderLine = 18, kSliderSubtitle = 14, kSliderGap = 6, kSliderHeight = 28, kSliderBottom = 10;

static CGFloat sliderSubtitleHeight(NSString *subtitle, CGFloat width) {
    if (!subtitle.length) return 0;
    CGFloat textWidth = MAX(60, width - 32);
    return MAX(kSliderSubtitle, SGWrappedTextHeight(subtitle, SGSubtitleFont(), textWidth));
}

+ (CGFloat)heightFor:(SGModRow *)row width:(CGFloat)width {
    return kSliderTop + kSliderLine + (row.subtitle ? sliderSubtitleHeight(row.subtitle, width) : 0) + kSliderGap + kSliderHeight + kSliderBottom;
}

- (void)setDependentDisabled:(BOOL)disabled hint:(NSString *)hint {
    _slider.enabled = !disabled;
    // A disabled UISlider still hit-tests itself; without this the row never gets the tap to nudge
    // its controlling switch.
    _slider.userInteractionEnabled = !disabled;
    _slider.accessibilityHint = disabled ? hint : _row.subtitle;
    self.selectionStyle = disabled ? UITableViewCellSelectionStyleDefault : UITableViewCellSelectionStyleNone;
    self.contentView.alpha = disabled ? 0.42 : 1;
}

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)identifier {
    if (!(self = [super initWithStyle:style reuseIdentifier:identifier])) return nil;
    self.selectionStyle = UITableViewCellSelectionStyleNone;
    _title = [UILabel new];
    _title.textColor = UIColor.whiteColor;
    _title.numberOfLines = 1;
    _title.lineBreakMode = NSLineBreakByTruncatingTail;
    _title.isAccessibilityElement = NO;
    _subtitle = [UILabel new];
    _subtitle.textColor = SGGrey();
    SGConfigureWrappingLabel(_subtitle);
    _subtitle.isAccessibilityElement = NO;
    _value = [UILabel new];
    _value.textColor = SGGrey();
    _value.textAlignment = NSTextAlignmentRight;
    _value.numberOfLines = 1;
    _value.lineBreakMode = NSLineBreakByTruncatingTail;
    _value.isAccessibilityElement = NO;
    _slider = [SGModSlider new];
    _slider.maximumTrackTintColor = [UIColor colorWithWhite:1 alpha:0.16];
    [_slider addTarget:self action:@selector(moved) forControlEvents:UIControlEventValueChanged];
    [_slider addTarget:self action:@selector(released) forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside | UIControlEventTouchCancel];
    for (UIView *view in @[_title, _subtitle, _value, _slider]) [self.contentView addSubview:view];
    return self;
}

- (void)showRow:(SGModRow *)row {
    _row = row;
    NSInteger count = row.step > 0 ? (NSInteger)lround((row.maximum - row.minimum) / row.step) : 0;
    _detents = count > 0 && count <= 24;
    _title.font = SGTitleFont();
    _subtitle.font = SGSubtitleFont();
    _value.font = tabular(SGTitleFont());
    _title.text = row.title;
    _subtitle.font = SGSubtitleFont();
    _subtitle.text = row.subtitle;
    SGConfigureWrappingLabel(_subtitle);
    _subtitle.hidden = !row.subtitle;
    _slider.minimumTrackTintColor = self.look ? SGLookAccent() : SGGreen();
    _slider.minimumValue = (float)row.minimum;
    _slider.maximumValue = (float)row.maximum;
    _slider.spokenStep = (float)(count > 0 && count <= 40 ? row.step : snapped(row, row.minimum + (row.maximum - row.minimum) / 20) - row.minimum);
    _shown = snapped(row, row.number());
    _slider.value = (float)_shown;
    _slider.accessibilityLabel = row.title;
    _slider.accessibilityHint = row.subtitle;
    [self showValue];
}

- (void)showValue {
    _value.text = _row.format ? _row.format(_shown) : [NSString stringWithFormat:@"%g", _shown];
    _slider.accessibilityValue = _value.text;
    [self setNeedsLayout];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width = self.contentView.bounds.size.width, side = 16, y = kSliderTop;
    [_value sizeToFit];
    CGFloat valueWidth = MAX(_value.bounds.size.width, 44);
    _value.frame = CGRectMake(width - side - valueWidth, y, valueWidth, kSliderLine);
    _title.frame = CGRectMake(side, y, CGRectGetMinX(_value.frame) - side - 8, kSliderLine);
    y += kSliderLine;
    if (_row.subtitle) {
        CGFloat subtitleHeight = sliderSubtitleHeight(_row.subtitle, width);
        _subtitle.frame = CGRectMake(side, y, width - 2 * side, subtitleHeight);
        y += subtitleHeight;
    }
    _slider.frame = CGRectMake(side, y + kSliderGap, width - 2 * side, kSliderHeight);
}

- (void)moved {
    double value = snapped(_row, _slider.value);
    if (_detents) _slider.value = (float)value;
    if (value == _shown) return;
    _shown = value;
    if (_row.setNumber) _row.setNumber(value);
    [self showValue];
}

- (void)released {
    [_slider setValue:(float)_shown animated:YES];
}

@end

#pragma mark - the page

@interface SGModPage () <UISearchResultsUpdating>
@end

@implementation SGModPage {
    NSArray<SGModSection *> *_sections;
    NSArray<NSArray<SGModRow *> *> *_shown;   // each section's rows that show now (SGModRow.visible)
    UIView *_intro;
    UIView *_footer;
    NSArray<NSArray<NSNumber *> *> *_disabled;   // 1 for rows kept visible but dimmed and disabled
    NSTimer *_ticker;
    BOOL _live;
    UISearchController *_search;
    NSString *_query;
    NSString *_handlerQuery;
    UIView *_restartBar;
}

- (NSArray<SGModSection *> *)sections {
    return _sections;
}

- (instancetype)initWithTitle:(NSString *)title intro:(NSString *)intro sections:(NSArray<SGModSection *> *)sections footer:(NSString *)footer {
    if (!(self = [super initWithStyle:UITableViewStyleInsetGrouped])) return nil;
    self.title = title;
    _sections = sections;
    [self reloadShown];
    _intro = intro ? SGNote(intro) : nil;
    _footer = footer ? SGNote(footer) : nil;
    // A page row reads its value out when the page appears rather than on the ticker, so only the
    // rows whose numbers climb on their own keep one running.
    for (SGModSection *s in sections) for (SGModRow *row in s.rows) _live |= row.value && !row.page;
    return self;
}

- (NSArray<NSArray<SGModRow *> *> *)rowsToShowWithDisabled:(NSArray<NSArray<NSNumber *> *> * __strong *)outDisabled {
    NSMutableArray<NSArray<SGModRow *> *> *shown = [NSMutableArray arrayWithCapacity:_sections.count];
    NSMutableArray<NSArray<NSNumber *> *> *disabled = [NSMutableArray arrayWithCapacity:_sections.count];
    for (SGModSection *s in _sections) {
        NSMutableArray<SGModRow *> *rows = [NSMutableArray arrayWithCapacity:s.rows.count];
        NSMutableArray<NSNumber *> *flags = [NSMutableArray arrayWithCapacity:s.rows.count];
        for (SGModRow *row in s.rows) {
            BOOL available = !row.visible || row.visible();
            if (!available && row.hidesWhenUnavailable) continue;
            if (_query.length) {
                NSString *haystack = [NSString stringWithFormat:@"%@ %@", row.title ?: @"", row.subtitle ?: @""];
                if ([haystack rangeOfString:_query options:NSCaseInsensitiveSearch].location == NSNotFound) continue;
            }
            [rows addObject:row];
            [flags addObject:@(!available)];
        }
        [shown addObject:rows];
        [disabled addObject:flags];
    }
    if (outDisabled) *outDisabled = disabled;
    return shown;
}

- (NSArray<NSArray<SGModRow *> *> *)rowsToShow {
    return [self rowsToShowWithDisabled:NULL];
}

- (void)reloadShown {
    NSArray<NSArray<NSNumber *> *> *disabled = nil;
    _shown = [self rowsToShowWithDisabled:&disabled];
    _disabled = disabled;
}

- (BOOL)rowDisabledAt:(NSIndexPath *)path {
    if (!path || path.section < 0 || path.section >= (NSInteger)_disabled.count) return NO;
    NSArray<NSNumber *> *flags = _disabled[(NSUInteger)path.section];
    return path.row >= 0 && path.row < (NSInteger)flags.count && flags[(NSUInteger)path.row].boolValue;
}

// The switch row that enables this row: the one it names, or the nearest preceding switch row
// in the same section (a card switch has no key, so isSwitch marks it too).
- (SGModRow *)controllingRowForRow:(SGModRow *)row atPath:(NSIndexPath *)path {
    SGModRow *declared = row.controllingRow;
    if (declared) {
        for (NSArray<SGModRow *> *rows in _shown) {
            if ([rows indexOfObjectIdenticalTo:declared] != NSNotFound) return declared;
        }
        return nil;
    }
    if (!path || path.section < 0 || path.section >= (NSInteger)_shown.count) return nil;
    NSArray<SGModRow *> *rows = _shown[(NSUInteger)path.section];
    NSArray<NSNumber *> *flags = path.section < (NSInteger)_disabled.count ? _disabled[(NSUInteger)path.section] : nil;
    NSUInteger index = [rows indexOfObjectIdenticalTo:row];
    if (index == NSNotFound || index == 0) return nil;
    for (NSUInteger i = index; i-- > 0;) {
        SGModRow *candidate = rows[i];
        // Skip another dependent switch: its own parent further up is the switch to nudge.
        if (i < flags.count && flags[i].boolValue) continue;
        if (candidate.isSwitch) return candidate;
    }
    return nil;
}

- (NSString *)dependentHintForRow:(SGModRow *)row atPath:(NSIndexPath *)path {
    SGModRow *parent = [self controllingRowForRow:row atPath:path];
    if (!parent.title.length) return nil;
    return SGModDependentHint(parent.title);
}

// Shake the switch that enables a dependent row and say what it is for. The switch is scrolled
// into view first when the disabled row is far below it.
- (void)nudgeParentForRow:(SGModRow *)row atPath:(NSIndexPath *)path {
    SGModRow *parent = [self controllingRowForRow:row atPath:path];
    if (!parent) return;
    NSIndexPath *target = nil;
    for (NSUInteger section = 0; section < _shown.count && !target; section++) {
        NSUInteger index = [_shown[section] indexOfObjectIdenticalTo:parent];
        if (index != NSNotFound) target = [NSIndexPath indexPathForRow:(NSInteger)index inSection:(NSInteger)section];
    }
    if (!target) return;
    UITableView *table = self.tableView;
    UITableViewCell *cell = [table cellForRowAtIndexPath:target];
    if (!cell) {
        [table scrollToRowAtIndexPath:target atScrollPosition:UITableViewScrollPositionMiddle animated:NO];
        [table layoutIfNeeded];
        cell = [table cellForRowAtIndexPath:target];
    }
    if (cell) {
        CAKeyframeAnimation *shake = [CAKeyframeAnimation animationWithKeyPath:@"transform.translation.x"];
        shake.values = @[@0, @-7, @7, @-4, @4, @0];
        shake.duration = 0.36;
        shake.calculationMode = kCAAnimationLinear;
        [cell.contentView.layer removeAnimationForKey:@"sg.dependent.nudge"];
        [cell.contentView.layer addAnimation:shake forKey:@"sg.dependent.nudge"];
    }
    if (!SGDesignedForIPadOnMac()) {
        UIImpactFeedbackGenerator *haptic = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
        [haptic prepare];
        [haptic impactOccurred];
    }
    NSString *hint = SGModDependentHint(parent.title);
    if (hint.length) UIAccessibilityPostNotification(UIAccessibilityAnnouncementNotification, hint);
}

// The rows that are to show now fade in where they sit and the others fade out, and whatever came in is
// scrolled into view: it opens under the switch that brought it, which may be the page's last row. Answers
// whether anything moved; `done` runs once it has, and only then.
- (BOOL)showRowsThen:(void (^)(void))done {
    NSArray<NSArray<NSNumber *> *> *nextDisabled = nil;
    NSArray<NSArray<SGModRow *> *> *next = [self rowsToShowWithDisabled:&nextDisabled];
    if ([next isEqualToArray:_shown]) {
        if ([nextDisabled isEqualToArray:_disabled]) return NO;
        _disabled = nextDisabled;
        [self.tableView reloadData];
        if (done) done();
        return YES;
    }
    NSMutableArray<NSIndexPath *> *gone = [NSMutableArray array], *coming = [NSMutableArray array];
    __block BOOL disabledChanged = NO;
    [_sections enumerateObjectsUsingBlock:^(SGModSection *s, NSUInteger section, BOOL *stop) {
        NSArray<SGModRow *> *before = self->_shown[section], *after = next[section];
        NSArray<NSNumber *> *oldFlags = section < self->_disabled.count ? self->_disabled[section] : nil;
        NSArray<NSNumber *> *newFlags = section < nextDisabled.count ? nextDisabled[section] : nil;
        [before enumerateObjectsUsingBlock:^(SGModRow *row, NSUInteger i, BOOL *stop) {
            NSUInteger now = [after indexOfObjectIdenticalTo:row];
            if (now == NSNotFound) {
                [gone addObject:[NSIndexPath indexPathForRow:(NSInteger)i inSection:(NSInteger)section]];
                return;
            }
            BOOL wasDisabled = i < oldFlags.count && oldFlags[i].boolValue;
            BOOL isDisabled = now < newFlags.count && newFlags[now].boolValue;
            if (wasDisabled != isDisabled) disabledChanged = YES;
        }];
        [after enumerateObjectsUsingBlock:^(SGModRow *row, NSUInteger i, BOOL *stop) {
            if (![before containsObject:row]) [coming addObject:[NSIndexPath indexPathForRow:(NSInteger)i inSection:(NSInteger)section]];
        }];
    }];
    UITableView *table = self.tableView;
    // A switch can both show/hide a row and enable/disable rows already on screen. A batch insert
    // does not reconfigure those existing cells, so reload the table for that combined change.
    if (disabledChanged) {
        _shown = next;
        _disabled = nextDisabled;
        [table reloadData];
        [table layoutIfNeeded];
        if (coming.count) {
            CGRect rows = CGRectNull;
            for (NSIndexPath *path in coming) rows = CGRectUnion(rows, [table rectForRowAtIndexPath:path]);
            CGFloat room = table.bounds.size.height - table.adjustedContentInset.top - table.adjustedContentInset.bottom;
            rows.size.height = MIN(rows.size.height, room);
            [table scrollRectToVisible:rows animated:NO];
        }
        if (done) done();
        return YES;
    }
    [table performBatchUpdates:^{
        self->_shown = next;
        self->_disabled = nextDisabled;
        [table deleteRowsAtIndexPaths:gone withRowAnimation:UITableViewRowAnimationFade];
        [table insertRowsAtIndexPaths:coming withRowAnimation:UITableViewRowAnimationFade];
    } completion:^(BOOL finished) {
        if (coming.count) {
            CGRect rows = CGRectNull;
            for (NSIndexPath *path in coming) rows = CGRectUnion(rows, [table rectForRowAtIndexPath:path]);
            CGFloat room = table.bounds.size.height - table.adjustedContentInset.top - table.adjustedContentInset.bottom;
            rows.size.height = MIN(rows.size.height, room);
            [table scrollRectToVisible:rows animated:YES];
        }
        if (done) done();
    }];
    return YES;
}

// The row a switch or an ⓘ belongs to, by the cell it sits in: rows coming and going move the rows under
// them, so a position remembered when the cell was made may be stale.
- (NSIndexPath *)pathOf:(UIView *)control {
    UIView *view = control;
    while (view && ![view isKindOfClass:UITableViewCell.class]) view = view.superview;
    return view ? [self.tableView indexPathForCell:(UITableViewCell *)view] : nil;
}

// A banner header is given the table's width and asked for the height its content needs.
static void SGFitBanner(UITableView *table, UIView *banner) {
    CGFloat width = table.bounds.size.width;
    if (width <= 0) return;
    CGSize size = CGSizeMake(width, [banner sizeThatFits:CGSizeMake(width, CGFLOAT_MAX)].height);
    if (CGSizeEqualToSize(banner.bounds.size, size) && table.tableHeaderView == banner) return;
    banner.frame = (CGRect){banner.frame.origin, size};
    table.tableHeaderView = banner;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    if (self.look) SGLookStyle(self);
    if (self.searchable && !_search) {
        _search = [[UISearchController alloc] initWithSearchResultsController:nil];
        _search.searchResultsUpdater = self;
        _search.obscuresBackgroundDuringPresentation = NO;
        _search.searchBar.placeholder = @"Search";
        _search.searchBar.tintColor = SGLookAccent();
        _search.searchBar.searchTextField.textColor = UIColor.whiteColor;
        self.navigationItem.searchController = _search;
        self.navigationItem.hidesSearchBarWhenScrolling = NO;
        self.definesPresentationContext = YES;
    }
    self.tableView.tableHeaderView = self.topBanner && !_intro ? self.topBanner : _intro;
    self.tableView.tableFooterView = _footer;
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(restartNeeded) name:SGLookRestartNeededNotification object:nil];
}

- (void)dealloc {
    [NSNotificationCenter.defaultCenter removeObserver:self];
}

- (void)updateSearchResultsForSearchController:(UISearchController *)searchController {
    NSString *query = searchController.searchBar.text ?: @"";
    if (self.searchHandler) {
        if ([query isEqualToString:_handlerQuery ?: @""]) return;
        _handlerQuery = [query copy];
        _query = @"";
        self.searchHandler(query);
        return;
    }
    if ([query isEqualToString:_query ?: @""]) return;
    _query = [query copy];
    [self showRowsThen:nil];
}

- (void)viewWillLayoutSubviews {
    [super viewWillLayoutSubviews];
    if (self.topBanner && !_intro) SGFitBanner(self.tableView, self.topBanner);
    else if (_intro) SGFitNote(self.tableView, _intro, 24, 0);
    if (_footer) SGFitNote(self.tableView, _footer, 16, 24);
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    SGInsetForBars(self.tableView);
    [self placeRestartBar];
}

- (void)refreshVisibility {
    [self showRowsThen:nil];
}

- (void)reloadLook {
    [self reloadShown];
    [self.tableView reloadData];
}

- (void)replaceSections:(NSArray<SGModSection *> *)sections {
    _sections = sections;
    [self reloadShown];
    _live = NO;
    for (SGModSection *s in sections) for (SGModRow *row in s.rows) _live |= row.value && !row.page;
    if (self.isViewLoaded) [self.tableView reloadData];
}

// The floating bar Look shows while changed settings wait for a restart.
- (void)restartNeeded {
    if (!SGLookRestartNeeded()) return;
    [self placeRestartBar];
}

- (void)placeRestartBar {
    // The table is the controller's own view, so a bar added to it would sit inside the scroll view
    // (behind its wrapper and moving with the content). Float it on the navigation controller's view
    // instead, and hide it whenever another page is on top.
    UIView *host = self.navigationController.view ?: self.view.window;
    BOOL visible = SGLookRestartNeeded() && self.isViewLoaded && self.view.window != nil
        && (!self.navigationController || self.navigationController.topViewController == self);
    if (!visible || !host) {
        _restartBar.hidden = YES;
        return;
    }
    if (!_restartBar) _restartBar = SGLookRestartBar(^{ SGRestartSpotify(); });
    if (_restartBar.superview != host) [host addSubview:_restartBar];
    [host bringSubviewToFront:_restartBar];
    UILabel *restartTitle = (UILabel *)[_restartBar viewWithTag:0x534A];
    if ([restartTitle isKindOfClass:UILabel.class]) restartTitle.text = SGLookRestartTitle();
    _restartBar.hidden = NO;
    // Float above the mini player and tab bar, as the reference does, rather than over them.
    CGFloat bottom = MAX(host.safeAreaInsets.bottom, SGBarsHeight(host));
    CGFloat width = MIN(360, host.bounds.size.width - 32);
    _restartBar.frame = CGRectMake((host.bounds.size.width - width) / 2, host.bounds.size.height - bottom - 12 - 56, width, 56);
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    // Reloaded whether or not anything ticks: a choice row is showing whatever was picked on the
    // page it opened, which is gone by the time this one comes back, and may bring rows or take them.
    [self reloadShown];
    [self.tableView reloadData];
    [self placeRestartBar];
    if (!_live) return;
    // The counters climb while the page is open; the labels are written straight into the cells so
    // that a reload never lands under a switch being dragged. A cancelled back swipe appears the
    // page again without it ever disappearing, so the old timer goes first.
    [_ticker invalidate];
    _ticker = [NSTimer scheduledTimerWithTimeInterval:1 target:self selector:@selector(readValues) userInfo:nil repeats:YES];
}

- (void)viewDidDisappear:(BOOL)animated {
    [super viewDidDisappear:animated];
    [_ticker invalidate];
    _ticker = nil;
    _restartBar.hidden = YES;
}

- (void)readValues {
    for (UITableViewCell *cell in self.tableView.visibleCells) {
        SGModRow *row = [self rowAt:[self.tableView indexPathForCell:cell]];
        if (!row.value || row.page) continue;
        NSString *text = row.value();
        cell.accessibilityValue = text;
        UILabel *label = (UILabel *)cell.accessoryView;
        if ([label isKindOfClass:UILabel.class]) {
            label.text = text;
            [label sizeToFit];
            [cell setNeedsLayout];
            continue;
        }
        // A value that did not fit on the right is shown under the title; refresh it in place.
        if (!row.page && [cell.contentConfiguration isKindOfClass:UIListContentConfiguration.class]) {
            UIListContentConfiguration *content = (UIListContentConfiguration *)cell.contentConfiguration;
            content.secondaryText = row.subtitle.length ? [NSString stringWithFormat:@"%@\n%@", row.subtitle, text] : text;
            cell.contentConfiguration = content;
            [cell setNeedsLayout];
        }
    }
}

- (SGModRow *)rowAt:(NSIndexPath *)path {
    return _shown[(NSUInteger)path.section][(NSUInteger)path.row];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)table {
    return (NSInteger)_sections.count;
}

- (NSInteger)tableView:(UITableView *)table numberOfRowsInSection:(NSInteger)section {
    return (NSInteger)_shown[(NSUInteger)section].count;
}

// A slider row is laid out by hand; every other row sizes itself. Card switches and sliders measure
// their subtitle so long notes wrap fully instead of truncating at a fixed height.
- (CGFloat)tableView:(UITableView *)table heightForRowAtIndexPath:(NSIndexPath *)path {
    SGModRow *row = [self rowAt:path];
    CGFloat width = MAX(120, table.bounds.size.width - table.layoutMargins.left - table.layoutMargins.right);
    if (row.lookView) {
        if (row.isSwitch) return SGLookSwitchRowHeightForTitle(row.title, row.subtitle, row.info.length > 0, width);
        return row.lookHeight > 0 ? row.lookHeight : UITableViewAutomaticDimension;
    }
    return row.number ? [SGModSliderCell heightFor:row width:width] : UITableViewAutomaticDimension;
}

// A section whose rows are all hidden (or filtered out by search) keeps its slot but shows no
// header, footer or gap, so a page never leaves an empty labelled section behind.
- (BOOL)sectionEmptied:(NSInteger)section {
    if (section < 0 || section >= (NSInteger)_shown.count) return NO;
    return _sections[(NSUInteger)section].rows.count > 0 && _shown[(NSUInteger)section].count == 0;
}

- (UIView *)tableView:(UITableView *)table viewForHeaderInSection:(NSInteger)section {
    if ([self sectionEmptied:section]) return nil;
    NSString *title = _sections[(NSUInteger)section].title;
    if (!title) return nil;
    return self.look ? SGLookSectionHeader(title) : SGSectionHeader(table, title);
}

- (CGFloat)tableView:(UITableView *)table heightForHeaderInSection:(NSInteger)section {
    if ([self sectionEmptied:section]) return 0;
    if (self.look) return _sections[(NSUInteger)section].title ? 34 : 12;
    return _sections[(NSUInteger)section].title ? SGSectionHeaderHeight : SGSectionGap;
}

- (UIView *)tableView:(UITableView *)table viewForFooterInSection:(NSInteger)section {
    if ([self sectionEmptied:section]) return nil;
    NSString *footer = _sections[(NSUInteger)section].footer;
    if (!footer) return nil;
    if (!self.look) return SGSectionFooter(table, footer);
    UIView *wrap = SGLookSectionFooter(footer);
    if (!wrap) return nil;
    CGFloat width = table.bounds.size.width - 40;
    CGFloat height = SGWrappedTextHeight(footer, SGLookSubtitleFont(), width);
    wrap.frame = CGRectMake(0, 0, MAX(0, width), height + 16);
    return wrap;
}

- (CGFloat)tableView:(UITableView *)table heightForFooterInSection:(NSInteger)section {
    if ([self sectionEmptied:section]) return CGFLOAT_MIN;
    NSString *footer = _sections[(NSUInteger)section].footer;
    if (!footer) return CGFLOAT_MIN;
    if (!self.look) return SGSectionFooterHeight(table, footer);
    CGFloat inset = 20, width = table.bounds.size.width - 2 * inset;
    return SGWrappedTextHeight(footer, SGLookSubtitleFont(), width) + 16;
}

- (UITableViewCell *)tableView:(UITableView *)table cellForRowAtIndexPath:(NSIndexPath *)path {
    SGModRow *row = [self rowAt:path];
    BOOL disabled = [self rowDisabledAt:path];
    NSString *hint = disabled ? [self dependentHintForRow:row atPath:path] : nil;
    if (row.lookView) {
        UITableViewCell *cell = SGDequeueCell(table, @"look");
        cell.backgroundColor = UIColor.clearColor;
        cell.contentView.backgroundColor = UIColor.clearColor;
        cell.selectionStyle = disabled ? UITableViewCellSelectionStyleDefault : UITableViewCellSelectionStyleNone;
        cell.separatorInset = UIEdgeInsetsMake(0, CGFLOAT_MAX, 0, 0);
        cell.contentView.alpha = disabled ? 0.42 : 1;
        cell.accessibilityHint = hint;
        UIView *old = [cell.contentView viewWithTag:0x5349];
        [old removeFromSuperview];
        UIView *custom = row.lookView();
        custom.tag = 0x5349;
        custom.frame = cell.contentView.bounds;
        custom.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        custom.userInteractionEnabled = !disabled;
        if (disabled) {
            // The page itself stays the accessible element while its switch and buttons cannot be used.
            custom.isAccessibilityElement = YES;
            custom.accessibilityLabel = row.title;
            custom.accessibilityHint = hint;
            custom.accessibilityTraits = UIAccessibilityTraitButton | UIAccessibilityTraitNotEnabled;
        }
        [cell.contentView addSubview:custom];
        return cell;
    }
    if (row.number) {
        SGModSliderCell *cell = [table dequeueReusableCellWithIdentifier:@"slider"] ?: [[SGModSliderCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"slider"];
        cell.backgroundColor = self.look ? SGLookCard() : SGCardBackground();
        cell.look = self.look;
        [cell showRow:row];
        [cell setDependentDisabled:disabled hint:hint];
        cell.accessibilityHint = hint;
        return cell;
    }
    UITableViewCell *cell = SGDequeueCell(table, @"row");
    cell.contentView.alpha = 1;
    cell.accessibilityHint = hint;
    cell.accessibilityValue = nil;
    cell.accessibilityTraits = 0;
    SGFillCell(cell, row.title, row.subtitle, row.color, row.symbol);
    UIListContentConfiguration *content = (UIListContentConfiguration *)cell.contentConfiguration;
    if (self.look) {
        content.textProperties.font = SGLookTitleFont();
        content.secondaryTextProperties.font = SGLookSubtitleFont();
        cell.backgroundColor = SGLookCard();
    }
    if (row.color) content.secondaryTextProperties.color = row.color;
    BOOL tile = row.symbol && !row.color;
    if (tile) content.image = SGTileImage(row.symbol);
    cell.contentConfiguration = content;
    cell.separatorInset = UIEdgeInsetsMake(0, row.symbol ? (tile ? 58 : 48) : 16, 0, 0);

    if (row.key) {
        BOOL locked = flagRowLocked(row);
        // A lock that beats an override shows over one; the others give way to it.
        BOOL beats = NO;
        if (locked) SGLockedFlagValue(row.key, &beats);
        BOOL showsLock = locked && (beats || !SGFlagOverride(row.key));
        BOOL on = row.flag ? (showsLock ? lockedRowOn(row) : flagRowOn(row)) : SGFlag(row.key, row.defaultOn);
        UIControl *toggle;
        if (row.glows) {
            SGGlowSwitch *glow = [SGGlowSwitch new];
            glow.on = on;
            glow.accessibilityLabel = row.title;
            glow.accessibilityHint = row.subtitle;
            toggle = glow;
        } else {
            UISwitch *plain = [UISwitch new];
            plain.onTintColor = self.look ? SGLookAccent() : SGGreen();
            plain.on = on;
            plain.accessibilityLabel = row.title;
            plain.accessibilityHint = row.subtitle;
            toggle = plain;
        }
        toggle.enabled = !locked && !disabled;
        // A disabled switch would swallow the tap; letting it through is what gets the row asked.
        toggle.userInteractionEnabled = !locked && !disabled;
        if (disabled && hint.length) toggle.accessibilityHint = hint;
        [toggle addTarget:self action:@selector(toggled:) forControlEvents:UIControlEventValueChanged];
        cell.accessoryView = row.info ? [self infoButtonBeside:toggle] : toggle;
        cell.accessoryView.userInteractionEnabled = !disabled;
        // The whole row toggles, matching the Settings app; a tap on the switch or ⓘ still wins.
        cell.selectionStyle = UITableViewCellSelectionStyleDefault;
        cell.accessibilityTraits = UIAccessibilityTraitButton;
    } else if (row.page) {
        NSString *shown = row.value ? row.value() : nil;
        CGFloat maxValue = MAX(80, table.bounds.size.width * 0.40);
        // A long value (for example a localized status) goes under the title so the title keeps its
        // room; the chevron stays the only accessory.
        if (shown.length && valueWidth(shown, SGTitleFont()) > maxValue) {
            content.secondaryText = row.subtitle.length ? [NSString stringWithFormat:@"%@\n%@", row.subtitle, shown] : shown;
            cell.contentConfiguration = content;
            cell.accessoryView = SGSymbolView(@"chevron.right", 13, UIImageSymbolWeightSemibold, 16);
        } else {
            cell.accessoryView = shown ? valueAndChevron(shown, maxValue) : SGSymbolView(@"chevron.right", 13, UIImageSymbolWeightSemibold, 16);
        }
        if (shown.length) cell.accessibilityValue = shown;
        if (self.look) [self tintDisclosure:cell.accessoryView];
        cell.selectionStyle = UITableViewCellSelectionStyleDefault;
        cell.accessibilityTraits = UIAccessibilityTraitButton;
    } else if (row.value) {
        NSString *shown = row.value();
        CGFloat maxValue = MAX(80, table.bounds.size.width * 0.45);
        if (shown.length && valueWidth(shown, SGTitleFont()) > maxValue) {
            content.secondaryText = row.subtitle.length ? [NSString stringWithFormat:@"%@\n%@", row.subtitle, shown] : shown;
            cell.contentConfiguration = content;
        } else {
            UILabel *label = [UILabel new];
            label.font = SGTitleFont();
            label.textColor = SGGrey();
            label.text = shown;
            label.numberOfLines = 1;
            label.lineBreakMode = NSLineBreakByTruncatingTail;
            label.isAccessibilityElement = NO;
            [label sizeToFit];
            CGFloat labelWidth = MIN(CGRectGetWidth(label.bounds), maxValue);
            label.bounds = CGRectMake(0, 0, labelWidth, CGRectGetHeight(label.bounds));
            cell.accessoryView = label;
        }
        cell.accessibilityValue = shown;
        cell.selectionStyle = row.action ? UITableViewCellSelectionStyleDefault : UITableViewCellSelectionStyleNone;
        if (row.action) cell.accessibilityTraits = UIAccessibilityTraitButton;
    } else if (row.action) {
        cell.selectionStyle = UITableViewCellSelectionStyleDefault;
        cell.accessibilityTraits = UIAccessibilityTraitButton;
    }
    if (row.selected && row.selected()) {
        cell.accessoryView = SGLookSelectionMarkView();
        cell.accessibilityTraits |= UIAccessibilityTraitSelected;
    }
    if (disabled) {
        cell.contentView.alpha = 0.42;
        cell.selectionStyle = UITableViewCellSelectionStyleDefault;
        cell.accessibilityTraits |= UIAccessibilityTraitButton | UIAccessibilityTraitNotEnabled;
        if (cell.accessoryView) cell.accessoryView.userInteractionEnabled = NO;
    }
    return cell;
}

// A tap on a switch row toggles its switch through the same value-changed path as a direct tap.
- (void)toggleRowAtPath:(NSIndexPath *)path {
    UITableViewCell *cell = [self.tableView cellForRowAtIndexPath:path];
    if (!cell) return;
    UIControl *toggle = SGToggleInView(cell.accessoryView);
    if ([toggle isKindOfClass:UISwitch.class]) {
        UISwitch *plain = (UISwitch *)toggle;
        [plain setOn:!plain.isOn animated:YES];
        [self toggled:plain];
    } else if ([toggle isKindOfClass:SGGlowSwitch.class]) {
        SGGlowSwitch *glow = (SGGlowSwitch *)toggle;
        [glow setOn:!glow.isOn animated:YES];
        [glow sendActionsForControlEvents:UIControlEventValueChanged];
    }
}

- (void)tableView:(UITableView *)table didSelectRowAtIndexPath:(NSIndexPath *)path {
    SGModRow *row = [self rowAt:path];
    if ([self rowDisabledAt:path]) {
        [table deselectRowAtIndexPath:path animated:NO];
        [self nudgeParentForRow:row atPath:path];
        return;
    }
    if (flagRowLocked(row)) {
        [table deselectRowAtIndexPath:path animated:YES];
        [self explainLock];
        return;
    }
    if (row.key && !row.page && !row.action) {
        [table deselectRowAtIndexPath:path animated:NO];
        [self toggleRowAtPath:path];
        return;
    }
    if (row.page) {
        [table deselectRowAtIndexPath:path animated:YES];
        [self.navigationController pushViewController:row.page() animated:YES];
        return;
    }
    if (!row.action) return;
    row.action();
    [table deselectRowAtIndexPath:path animated:YES];
    [self readValues];
}

// Blue disclosure chevrons in the reference look, including inside a value-plus-chevron accessory.
- (void)tintDisclosure:(UIView *)view {
    if ([view isKindOfClass:UIImageView.class]) ((UIImageView *)view).tintColor = SGLookBlue();
    for (UIView *sub in view.subviews) [self tintDisclosure:sub];
}

// The ⓘ to the left of the switch, the grey of a subtitle, 44pt across so the touch target meets
// the minimum size next to the switch.
- (UIView *)infoButtonBeside:(UIControl *)toggle {
    UIButton *info = [UIButton buttonWithType:UIButtonTypeSystem];
    UIImageSymbolConfiguration *symbol = [UIImageSymbolConfiguration configurationWithPointSize:17 weight:UIImageSymbolWeightRegular];
    [info setImage:[UIImage systemImageNamed:@"info.circle" withConfiguration:symbol] forState:UIControlStateNormal];
    info.tintColor = SGGrey();
    info.accessibilityLabel = @"About this switch";
    [info addTarget:self action:@selector(infoTapped:) forControlEvents:UIControlEventTouchUpInside];
    [toggle sizeToFit];
    CGFloat side = 44, gap = 4, height = MAX(side, toggle.bounds.size.height);
    UIView *box = [[UIView alloc] initWithFrame:CGRectMake(0, 0, side + gap + toggle.bounds.size.width, height)];
    info.frame = CGRectMake(0, (height - side) / 2, side, side);
    toggle.frame = CGRectMake(side + gap, (height - toggle.bounds.size.height) / 2, toggle.bounds.size.width, toggle.bounds.size.height);
    [box addSubview:info];
    [box addSubview:toggle];
    return box;
}

- (void)infoTapped:(UIButton *)button {
    NSIndexPath *path = [self pathOf:button];
    if (!path) return;
    SGModRow *row = [self rowAt:path];
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:row.title message:row.info preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

// A UISwitch or an SGGlowSwitch, both answering isOn.
- (void)toggled:(UIControl *)toggle {
    BOOL on = [(UISwitch *)toggle isOn];
    NSIndexPath *path = [self pathOf:toggle];
    if (!path) return;
    SGModRow *row = [self rowAt:path];
    if (row.flag) SGSetFlagOverride(row.key, on ? @(!row.forceOff) : nil);
    else SGSetEnabled(row.key, on);
    if (self.look && !row.flag && row.key && !row.noRestart) SGLookNoteRestartNeededFor(row.key);
    if (row.changed) row.changed(on);
    // A glowing switch is let finish its slide before the reload puts a new one in its place; rows coming
    // or going are let finish first too.
    NSTimeInterval wait = [toggle isKindOfClass:SGGlowSwitch.class] ? 0.45 : 0;
    void (^reload)(void) = ^{
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(wait * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{ [self.tableView reloadData]; });
    };
    BOOL moved = [self showRowsThen:row.changed ? reload : nil];
    if (row.changed && !moved) reload();
    if (on && row.warning) [self warn:row];
}

// A locked row will not move, and nothing on it says why.
- (void)explainLock {
    UIAlertController *alert = [UIAlertController
        alertControllerWithTitle:@"Overridden by another setting"
                         message:@"Another switch is forcing this flag, so the row shows what it forces instead of taking a value of its own."
                  preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)warn:(SGModRow *)row {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:[row.title stringByAppendingString:@" is unstable"]
                                                                  message:row.warning
                                                           preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"Open GitHub" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
        SGOpenURL(SGRepoURL);
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

@end
