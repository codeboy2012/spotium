#import <math.h>
#import "SGLook.h"
#import "SGPageStyle.h"
#import "Core/SGCore.h"

NSNotificationName const SGLookRestartNeededNotification = @"spotifyglass.look.restartNeeded";

static NSMutableSet<NSString *> *sg_restartChanges;

static NSMutableSet<NSString *> *restartSet(void) {
    if (!sg_restartChanges) sg_restartChanges = [NSMutableSet set];
    return sg_restartChanges;
}

void SGLookNoteRestartNeededFor(NSString *identifier) {
    NSString *key = identifier.length ? identifier : @"change";
    NSMutableSet<NSString *> *set = restartSet();
    if ([set containsObject:key]) return;
    [set addObject:key];
    [NSNotificationCenter.defaultCenter postNotificationName:SGLookRestartNeededNotification object:nil];
}

void SGLookNoteRestartNeeded(void) { SGLookNoteRestartNeededFor(@"change"); }
BOOL SGLookRestartNeeded(void) { return sg_restartChanges.count > 0; }
NSUInteger SGLookRestartChangeCount(void) { return sg_restartChanges.count; }

NSString *SGLookRestartTitle(void) {
    NSUInteger count = SGLookRestartChangeCount();
    if (count == 1) return @"1 change needs a restart";
    if (count > 1) return [NSString stringWithFormat:@"%lu changes need a restart", (unsigned long)count];
    return @"Changes need a restart";
}

void SGLookClearRestartNeeded(void) {
    if (!sg_restartChanges.count) return;
    [sg_restartChanges removeAllObjects];
    [NSNotificationCenter.defaultCenter postNotificationName:SGLookRestartNeededNotification object:nil];
}

static UIColor *sgLookRGB(NSInteger rgb) {
    return [UIColor colorWithRed:((rgb >> 16) & 0xFF) / 255.0
                           green:((rgb >> 8) & 0xFF) / 255.0
                            blue:(rgb & 0xFF) / 255.0 alpha:1];
}

UIColor *SGLookCard(void) { return [UIColor colorWithWhite:0x1C / 255.0 alpha:1]; }
UIColor *SGLookHairline(void) { return [UIColor colorWithWhite:1 alpha:0.08]; }

// The redesigned look's default is the reference's warm rose-red (#FF375F), not green. A chosen
// accent is read from the same key the runtime accent swap uses, so controls match.
UIColor *SGLookAccent(void) {
    NSInteger rgb = SGInt(@"spotifyglass.redesign.accent", 0xFF375F);
    // -1 is the runtime's "Spotify's own green" sentinel (SGRAccent.x), so match its #1ED760;
    // only genuinely invalid stored values fall back to the default rose-red.
    if (rgb == -1) rgb = 0x1ED760;
    else if (rgb < 0 || rgb > 0xFFFFFF) rgb = 0xFF375F;
    return sgLookRGB(rgb);
}
UIColor *SGLookBlue(void) { return sgLookRGB(0x0A84FF); }

UIFont *SGLookTitleFont(void) { return [UIFont systemFontOfSize:15 weight:UIFontWeightRegular]; }
UIFont *SGLookSubtitleFont(void) { return [UIFont systemFontOfSize:12 weight:UIFontWeightRegular]; }
UIFont *SGLookSectionFont(void) { return [UIFont systemFontOfSize:11 weight:UIFontWeightSemibold]; }

@interface UIViewController (SGLookBack)
- (void)sgLookBackTapped;
@end
@implementation UIViewController (SGLookBack)
- (void)sgLookBackTapped { [self.navigationController popViewControllerAnimated:YES]; }
@end

void SGLookStyle(UIViewController *page) {
    if (![page isKindOfClass:UITableViewController.class]) return;
    UITableViewController *table = (UITableViewController *)page;
    page.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    // A single circular back control with a white chevron, as on every reference settings page.
    // A standard bar button item lets iOS 26 draw its own round glass background; earlier systems
    // show the plain chevron. Supplying it here replaces Spotify's default back button cleanly.
    if (page.navigationController.viewControllers.count > 1 && !page.navigationItem.leftBarButtonItem) {
        UIImageSymbolConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:14 weight:UIImageSymbolWeightSemibold];
        UIImage *chevron = [UIImage systemImageNamed:@"chevron.left" withConfiguration:config];
        UIBarButtonItem *back = [[UIBarButtonItem alloc] initWithImage:chevron style:UIBarButtonItemStylePlain
                                                                target:page action:@selector(sgLookBackTapped)];
        back.tintColor = UIColor.whiteColor;
        back.accessibilityLabel = @"Back";
        page.navigationItem.leftBarButtonItem = back;
        page.navigationItem.hidesBackButton = YES;
    }
    table.tableView.backgroundColor = UIColor.blackColor;
    table.tableView.separatorColor = SGLookHairline();
    table.tableView.sectionHeaderTopPadding = 0;
    table.tableView.separatorInset = UIEdgeInsetsMake(0, 16, 0, 0);
    table.tableView.layoutMargins = UIEdgeInsetsMake(0, 20, 0, 20);
    UINavigationBarAppearance *bar = [UINavigationBarAppearance new];
    [bar configureWithTransparentBackground];
    bar.backgroundColor = UIColor.blackColor;
    bar.titleTextAttributes = @{NSForegroundColorAttributeName: UIColor.whiteColor,
                                NSFontAttributeName: [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold]};
    page.navigationItem.largeTitleDisplayMode = UINavigationItemLargeTitleDisplayModeNever;
    page.navigationController.navigationBar.standardAppearance = bar;
    page.navigationController.navigationBar.scrollEdgeAppearance = bar;
    page.navigationController.navigationBar.compactAppearance = bar;
    page.navigationController.navigationBar.tintColor = UIColor.whiteColor;
}

#pragma mark - section header and footer

@interface SGLookSectionHeaderView : UIView
@property (nonatomic, strong) UILabel *label;
@end
@implementation SGLookSectionHeaderView
- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    _label = [UILabel new];
    _label.font = SGLookSectionFont();
    _label.textColor = [UIColor colorWithWhite:1 alpha:0.48];
    _label.lineBreakMode = NSLineBreakByTruncatingTail;
    _label.tag = 0x5347;
    [self addSubview:_label];
    return self;
}
- (void)layoutSubviews {
    [super layoutSubviews];
    self.label.frame = CGRectMake(4, 14, MAX(0, self.bounds.size.width - 8), 14);
}
@end

UIView *SGLookSectionHeader(NSString *title) {
    SGLookSectionHeaderView *view = [[SGLookSectionHeaderView alloc] initWithFrame:CGRectMake(0, 0, 320, 34)];
    view.label.attributedText = [[NSAttributedString alloc] initWithString:title.uppercaseString attributes:@{
        NSFontAttributeName: SGLookSectionFont(),
        NSForegroundColorAttributeName: [UIColor colorWithWhite:1 alpha:0.48],
        NSKernAttributeName: @0.5,
    }];
    view.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    return view;
}

@interface SGLookSectionFooterView : UIView
@property (nonatomic, strong) UILabel *label;
@end
@implementation SGLookSectionFooterView
- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    _label = [UILabel new];
    _label.font = SGLookSubtitleFont();
    _label.textColor = SGGrey();
    SGConfigureWrappingLabel(_label);
    _label.tag = 0x5348;
    [self addSubview:_label];
    return self;
}
- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width = self.bounds.size.width;
    CGFloat height = MAX(0, self.bounds.size.height - 16);
    self.label.frame = CGRectMake(0, 8, width, height);
}
@end

UIView *SGLookSectionFooter(NSString *text) {
    SGLookSectionFooterView *wrapper = [[SGLookSectionFooterView alloc] initWithFrame:CGRectMake(0, 0, 320, 40)];
    wrapper.label.text = text;
    return wrapper;
}

#pragma mark - custom row

SGModRow *SGLookCustomRow(CGFloat height, UIView *(^view)(void)) {
    SGModRow *row = [SGModRow new];
    row.lookHeight = height;
    row.lookView = view;
    return row;
}

#pragma mark - selection marks

static NSInteger selectionStyle(NSInteger style) {
    return style < 0 || style > 3 ? 0 : style;
}

NSString *SGLookSelectionMarkName(NSInteger style) {
    switch (selectionStyle(style)) {
        case 1: return @"X";
        case 2: return @"Filled badge";
        case 3: return @"Dot";
        default: return @"Checkmark";
    }
}

NSString *SGLookSelectionMarkSymbol(NSInteger style) {
    switch (selectionStyle(style)) {
        case 1: return @"xmark";
        case 2: return @"checkmark.circle.fill";
        case 3: return @"circle.fill";
        default: return @"checkmark";
    }
}

CGFloat SGLookSelectionMarkSize(NSInteger style) {
    switch (selectionStyle(style)) {
        case 2: return 17;
        case 3: return 10;
        default: return 13;
    }
}

UIImageView *SGLookSelectionMarkView(void) {
    NSInteger style = SGInt(SGKeyLookCheckmarks, 0);
    UIImageView *mark = SGSymbolView(SGLookSelectionMarkSymbol(style), SGLookSelectionMarkSize(style), UIImageSymbolWeightSemibold, 18);
    mark.tintColor = SGLookBlue();
    mark.isAccessibilityElement = NO;
    mark.accessibilityElementsHidden = YES;
    return mark;
}

#pragma mark - custom switch row

// Shared geometry for the custom card switch row: its layout and measured height must agree.
static const CGFloat kLookCardInset = 16, kLookSwitchWidth = 51, kLookSwitchGap = 8;
static const CGFloat kLookInfoSize = 44, kLookInfoGap = 4, kLookNoteBottom = 12, kLookMinHeight = 72;
static const CGFloat kLookTitleTop = 13, kLookTitleHeight = 20, kLookTitleNoteGap = 2;

static CGFloat switchTextWidth(CGFloat width, BOOL hasInfo) {
    CGFloat rightReserve = kLookCardInset + kLookSwitchWidth + kLookSwitchGap + (hasInfo ? kLookInfoSize + kLookInfoGap : 0);
    return MAX(40, width - rightReserve - kLookCardInset);
}

static CGFloat switchTitleHeight(NSString *title, CGFloat textWidth) {
    if (!title.length) return kLookTitleHeight;
    return MAX(kLookTitleHeight, SGWrappedTextHeight(title, SGLookTitleFont(), textWidth));
}

@interface SGLookSwitchCard : UIView
@property (nonatomic, copy) void (^set)(BOOL on);
@property (nonatomic, strong) UISwitch *toggle;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, copy) NSString *info;
@property (nonatomic, strong) UILabel *titleLabel, *noteLabel;
@property (nonatomic, strong) UIButton *infoButton;
@end

@implementation SGLookSwitchCard
- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    // The whole card toggles the switch, so the touch target is the full row, not only the switch.
    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(cardTapped:)];
    tap.cancelsTouchesInView = NO;
    [self addGestureRecognizer:tap];
    return self;
}
- (void)cardTapped:(UITapGestureRecognizer *)tap {
    CGPoint point = [tap locationInView:self];
    if (CGRectContainsPoint(self.toggle.frame, point)) return;
    if (self.infoButton && CGRectContainsPoint(self.infoButton.frame, point)) return;
    UISwitch *toggle = self.toggle;
    [toggle setOn:!toggle.isOn animated:YES];
    [toggle sendActionsForControlEvents:UIControlEventValueChanged];
}
- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width = self.bounds.size.width, height = self.bounds.size.height;
    [self.toggle sizeToFit];
    CGFloat toggleWidth = self.toggle.bounds.size.width, toggleHeight = self.toggle.bounds.size.height;
    self.toggle.frame = CGRectMake(width - kLookCardInset - toggleWidth, (height - toggleHeight) / 2, toggleWidth, toggleHeight);
    CGFloat textRight = self.toggle.frame.origin.x - kLookSwitchGap;
    if (self.infoButton) {
        self.infoButton.frame = CGRectMake(self.toggle.frame.origin.x - kLookSwitchGap - kLookInfoSize,
                                           (height - kLookInfoSize) / 2, kLookInfoSize, kLookInfoSize);
        textRight = self.infoButton.frame.origin.x - kLookInfoGap;
    }
    CGFloat textWidth = MAX(40, textRight - kLookCardInset);
    BOOL hasNote = self.subtitle.length > 0;
    CGFloat titleHeight = switchTitleHeight(self.title, textWidth);
    self.titleLabel.frame = CGRectMake(kLookCardInset, hasNote ? kLookTitleTop : MAX(kLookTitleTop, (height - titleHeight) / 2), textWidth, titleHeight);
    CGFloat noteTop = kLookTitleTop + titleHeight + kLookTitleNoteGap;
    self.noteLabel.frame = CGRectMake(kLookCardInset, noteTop, textWidth, hasNote ? MAX(0, height - noteTop - kLookNoteBottom) : 0);
}
- (void)toggled {
    if (self.set) self.set(self.toggle.isOn);
}
- (void)infoTapped {
    if (!self.info.length) return;
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:self.title message:self.info preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleCancel handler:nil]];
    [SGTopController() presentViewController:alert animated:YES completion:nil];
}
@end

CGFloat SGLookSwitchRowHeightForTitle(NSString *title, NSString *subtitle, BOOL hasInfo, CGFloat width) {
    CGFloat textWidth = switchTextWidth(width, hasInfo);
    CGFloat titleHeight = switchTitleHeight(title, textWidth);
    if (!subtitle.length) return MAX(56, kLookTitleTop + titleHeight + kLookNoteBottom);
    CGFloat noteTop = kLookTitleTop + titleHeight + kLookTitleNoteGap;
    CGFloat noteHeight = SGWrappedTextHeight(subtitle, SGLookSubtitleFont(), textWidth);
    return MAX(kLookMinHeight, noteTop + noteHeight + kLookNoteBottom);
}

CGFloat SGLookSwitchRowHeight(NSString *subtitle, BOOL hasInfo, CGFloat width) {
    return SGLookSwitchRowHeightForTitle(nil, subtitle, hasInfo, width);
}

SGModRow *SGLookSwitchRowInfo(NSString *title, NSString *subtitle, BOOL (^get)(void), void (^set)(BOOL on), NSString *info) {
    SGModRow *row = [SGModRow new];
    row.title = title;
    row.subtitle = subtitle;
    row.info = info;
    row.isSwitch = YES;
    row.lookView = ^UIView *{
        CGFloat width = 320;
        CGFloat height = SGLookSwitchRowHeightForTitle(title, subtitle, info.length > 0, width);
        SGLookSwitchCard *card = [[SGLookSwitchCard alloc] initWithFrame:CGRectMake(0, 0, width, height)];
        card.backgroundColor = SGLookCard();
        card.layer.cornerRadius = 12;
        card.layer.cornerCurve = kCACornerCurveContinuous;
        card.clipsToBounds = YES;
        card.title = title;
        card.subtitle = subtitle;
        card.info = info;
        card.set = set;
        UILabel *label = [UILabel new];
        label.text = title;
        label.font = SGLookTitleFont();
        label.textColor = UIColor.whiteColor;
        SGConfigureWrappingLabel(label);
        [card addSubview:label];
        card.titleLabel = label;
        UILabel *note = [UILabel new];
        note.text = subtitle;
        note.font = SGLookSubtitleFont();
        note.textColor = SGGrey();
        SGConfigureWrappingLabel(note);
        note.hidden = !subtitle.length;
        [card addSubview:note];
        card.noteLabel = note;
        UISwitch *toggle = [UISwitch new];
        toggle.onTintColor = SGLookAccent();
        toggle.on = get ? get() : NO;
        toggle.accessibilityLabel = title;
        toggle.accessibilityHint = subtitle;
        [toggle addTarget:card action:@selector(toggled) forControlEvents:UIControlEventValueChanged];
        [card addSubview:toggle];
        card.toggle = toggle;
        if (info.length) {
            UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
            UIImageSymbolConfiguration *configuration = [UIImageSymbolConfiguration configurationWithPointSize:17 weight:UIImageSymbolWeightRegular];
            [button setImage:[UIImage systemImageNamed:@"info.circle" withConfiguration:configuration] forState:UIControlStateNormal];
            button.tintColor = SGGrey();
            button.accessibilityLabel = @"About this switch";
            [button addTarget:card action:@selector(infoTapped) forControlEvents:UIControlEventTouchUpInside];
            [card addSubview:button];
            card.infoButton = button;
        }
        [card setNeedsLayout];
        return card;
    };
    return row;
}

SGModRow *SGLookSwitchRow(NSString *title, NSString *subtitle, BOOL (^get)(void), void (^set)(BOOL on)) {
    return SGLookSwitchRowInfo(title, subtitle, get, set, nil);
}

#pragma mark - pills

@interface SGLookPillHost : UIView
@property (nonatomic, strong) UISegmentedControl *control;
@end
@implementation SGLookPillHost
- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat inset = 12;
    // Keep the segment's touch area at least 44pt tall inside the 58pt card row.
    CGFloat height = MIN(44, MAX(28, self.bounds.size.height - 8));
    self.control.frame = CGRectMake(inset, (self.bounds.size.height - height) / 2, MAX(0, self.bounds.size.width - 2 * inset), height);
}
@end

@interface SGLookPillControl : UISegmentedControl
@property (nonatomic, copy) void (^chosen)(NSInteger index);
@end
@implementation SGLookPillControl
- (void)pillChanged {
    if (self.chosen) self.chosen(self.selectedSegmentIndex);
}
@end

UIView *SGLookPills(NSArray<NSString *> *items, NSInteger selected, void (^chosen)(NSInteger index)) {
    SGLookPillHost *host = [[SGLookPillHost alloc] initWithFrame:CGRectMake(0, 0, 320, 52)];
    host.backgroundColor = SGLookCard();
    host.layer.cornerRadius = 12;
    host.layer.cornerCurve = kCACornerCurveContinuous;
    host.clipsToBounds = YES;
    SGLookPillControl *control = [[SGLookPillControl alloc] initWithItems:items];
    control.chosen = chosen;
    control.selectedSegmentIndex = selected >= 0 && selected < (NSInteger)items.count ? selected : UISegmentedControlNoSegment;
    // Reference segmented controls sit on a darker track with a neutral selected pill.
    control.selectedSegmentTintColor = [UIColor colorWithWhite:0x58 / 255.0 alpha:1];
    control.backgroundColor = [UIColor colorWithWhite:0x2C / 255.0 alpha:1];
    CGFloat fontSize = items.count > 3 ? 12 : 13;
    [control setTitleTextAttributes:@{NSForegroundColorAttributeName: [UIColor colorWithWhite:1 alpha:0.62], NSFontAttributeName: [UIFont systemFontOfSize:fontSize weight:UIFontWeightMedium]} forState:UIControlStateNormal];
    [control setTitleTextAttributes:@{NSForegroundColorAttributeName: UIColor.whiteColor, NSFontAttributeName: [UIFont systemFontOfSize:fontSize weight:UIFontWeightSemibold]} forState:UIControlStateSelected];
    control.accessibilityLabel = [items componentsJoinedByString:@", "];
    [control addTarget:control action:@selector(pillChanged) forControlEvents:UIControlEventValueChanged];
    [host addSubview:control];
    host.control = control;
    [host setNeedsLayout];
    return host;
}

#pragma mark - choice cards

@interface SGLookChoiceButton : UIControl
@property (nonatomic) NSInteger index;
@property (nonatomic, copy) void (^chose)(NSInteger index);
@end

@interface SGLookChoiceButtonView : SGLookChoiceButton
@property (nonatomic, strong) UIImageView *icon;
@property (nonatomic, strong) UILabel *titleLabel, *subLabel;
@property (nonatomic, strong) UIImageView *selectedMark;
@end

@implementation SGLookChoiceButtonView
- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width = self.bounds.size.width;
    self.icon.frame = CGRectMake((width - 28) / 2, 14, 28, 28);
    CGFloat textWidth = MAX(0, width - 10);
    UIFont *titleFont = self.titleLabel.font ?: [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
    CGFloat titleHeight = MAX(16, SGWrappedTextHeight(self.titleLabel.text, titleFont, textWidth));
    self.titleLabel.frame = CGRectMake(5, 48, textWidth, titleHeight);
    UIFont *subFont = self.subLabel.font ?: [UIFont systemFontOfSize:10 weight:UIFontWeightRegular];
    CGFloat subY = CGRectGetMaxY(self.titleLabel.frame) + 2;
    CGFloat subHeight = MAX(12, SGWrappedTextHeight(self.subLabel.text, subFont, textWidth));
    self.subLabel.frame = CGRectMake(5, subY, textWidth, subHeight);
    if (self.selectedMark) self.selectedMark.frame = CGRectMake(MAX(0, width - 24), 4, 20, 20);
}
@end

@implementation SGLookChoiceButton
- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    self.alpha = highlighted ? 0.6 : 1;
}
- (void)tapped {
    if (self.chose) self.chose(self.index);
}
@end

@interface SGLookChoiceHost : UIView
@property (nonatomic, strong) NSArray<SGLookChoiceButton *> *buttons;
@end
@implementation SGLookChoiceHost
- (void)layoutSubviews {
    [super layoutSubviews];
    NSUInteger count = self.buttons.count;
    if (!count) return;
    CGFloat gap = 8, insetTop = 2;
    CGFloat width = MAX(40, (self.bounds.size.width - gap * (count - 1)) / count);
    CGFloat height = MAX(60, self.bounds.size.height - 6 - insetTop);
    for (NSUInteger i = 0; i < count; i++) {
        self.buttons[i].frame = CGRectMake(i * (width + gap), insetTop, width, height);
    }
}
@end

UIView *SGLookChoiceCards(NSArray<NSDictionary *> *cards, NSInteger selected, void (^chosen)(NSInteger index)) {
    SGLookChoiceHost *host = [[SGLookChoiceHost alloc] initWithFrame:CGRectMake(0, 0, 320, 142)];
    NSMutableArray<SGLookChoiceButton *> *buttons = [NSMutableArray array];
    CGFloat fontSize = cards.count > 3 ? 12 : 13;
    for (NSUInteger i = 0; i < cards.count; i++) {
        NSDictionary *card = cards[i];
        SGLookChoiceButtonView *button = [[SGLookChoiceButtonView alloc] initWithFrame:CGRectMake(0, 0, 90, 132)];
        button.index = (NSInteger)i;
        button.chose = chosen;
        BOOL on = (NSInteger)i == selected;
        button.backgroundColor = on ? [SGLookAccent() colorWithAlphaComponent:0.16] : SGLookCard();
        button.layer.cornerRadius = 14;
        button.layer.cornerCurve = kCACornerCurveContinuous;
        button.layer.borderWidth = on ? 2 : 0;
        button.layer.borderColor = SGLookAccent().CGColor;
        NSString *glyph = card[@"symbol"];
        if (glyph.length) {
            UIImageView *icon = SGSymbolView(glyph, 21, UIImageSymbolWeightSemibold, 28);
            icon.tintColor = on ? SGLookAccent() : UIColor.whiteColor;
            [button addSubview:icon];
            button.icon = icon;
        }
        UILabel *title = [UILabel new];
        title.text = card[@"title"];
        title.font = [UIFont systemFontOfSize:fontSize weight:UIFontWeightSemibold];
        title.textColor = UIColor.whiteColor;
        title.textAlignment = NSTextAlignmentCenter;
        SGConfigureWrappingLabel(title);
        [button addSubview:title];
        button.titleLabel = title;
        UILabel *sub = [UILabel new];
        sub.text = card[@"subtitle"];
        sub.font = [UIFont systemFontOfSize:10 weight:UIFontWeightRegular];
        sub.textColor = SGGrey();
        sub.textAlignment = NSTextAlignmentCenter;
        SGConfigureWrappingLabel(sub);
        [button addSubview:sub];
        button.subLabel = sub;
        if (on) {
            // Shape as well as colour: the chosen card carries a filled blue badge with the
            // selected mark style, so the choice reads without colour.
            UIImageView *mark = SGLookSelectionMarkView();
            mark.tintColor = UIColor.whiteColor;
            mark.backgroundColor = SGLookBlue();
            mark.layer.cornerRadius = 10;
            mark.clipsToBounds = YES;
            [button addSubview:mark];
            button.selectedMark = mark;
        }
        [button addTarget:button action:@selector(tapped) forControlEvents:UIControlEventTouchUpInside];
        button.isAccessibilityElement = YES;
        button.accessibilityLabel = title.text;
        button.accessibilityValue = on ? [NSString stringWithFormat:@"%@, selected", sub.text ?: @""] : sub.text;
        button.accessibilityTraits = on ? UIAccessibilityTraitButton | UIAccessibilityTraitSelected : UIAccessibilityTraitButton;
        [buttons addObject:button];
        [host addSubview:button];
    }
    host.buttons = buttons;
    host.isAccessibilityElement = NO;
    [host setNeedsLayout];
    return host;
}

#pragma mark - swatches

@interface SGLookSwatchButton : UIControl
@property (nonatomic) NSInteger index;
@property (nonatomic, copy) void (^chose)(NSInteger index);
@end

@implementation SGLookSwatchButton {
    UIView *_dot;
    UIView *_ring;
    UIImageView *_check;
}
- (instancetype)initWithFrame:(CGRect)frame color:(UIColor *)color selected:(BOOL)selected label:(NSString *)label {
    if (!(self = [super initWithFrame:frame])) return nil;
    self.isAccessibilityElement = YES;
    self.accessibilityLabel = label;
    self.accessibilityTraits = selected ? UIAccessibilityTraitButton | UIAccessibilityTraitSelected : UIAccessibilityTraitButton;
    _dot = [UIView new];
    _dot.backgroundColor = color;
    _dot.layer.cornerRadius = 18;
    _dot.userInteractionEnabled = NO;
    [self addSubview:_dot];
    if (selected) {
        _ring = [UIView new];
        _ring.layer.cornerRadius = 22;
        _ring.layer.borderWidth = 2;
        _ring.layer.borderColor = UIColor.whiteColor.CGColor;
        _ring.userInteractionEnabled = NO;
        [self addSubview:_ring];
        _check = SGSymbolView(@"checkmark", 12, UIImageSymbolWeightBold, 16);
        _check.tintColor = UIColor.whiteColor;
        _check.userInteractionEnabled = NO;
        [self addSubview:_check];
    }
    [self addTarget:self action:@selector(tapped) forControlEvents:UIControlEventTouchUpInside];
    return self;
}
- (void)layoutSubviews {
    [super layoutSubviews];
    CGPoint center = CGPointMake(CGRectGetMidX(self.bounds), CGRectGetMidY(self.bounds));
    _dot.bounds = CGRectMake(0, 0, 36, 36);
    _dot.center = center;
    _ring.bounds = CGRectMake(0, 0, 44, 44);
    _ring.center = center;
    _check.center = center;
}
- (void)tapped {
    if (self.chose) self.chose(self.index);
}
@end

static UIColor *swatchColor(NSNumber *rgb) {
    NSInteger value = rgb.integerValue;
    if (value < 0) return [UIColor colorWithRed:0x1E / 255.0 green:0xD7 / 255.0 blue:0x60 / 255.0 alpha:1];
    return [UIColor colorWithRed:((value >> 16) & 0xFF) / 255.0 green:((value >> 8) & 0xFF) / 255.0 blue:(value & 0xFF) / 255.0 alpha:1];
}

@interface SGLookSwatchHost : UIView
@property (nonatomic, strong) NSArray<UIView *> *buttons;
@property (nonatomic) NSInteger count;
@end
@implementation SGLookSwatchHost
- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat inset = 14, gap = 8, side = 44, rowGap = 10;
    NSInteger columns = MAX(1, (NSInteger)floor((self.bounds.size.width - 2 * inset + gap) / (side + gap)));
    NSInteger rows = (self.count + columns - 1) / columns;
    CGFloat total = rows * side + MAX(0, rows - 1) * rowGap;
    CGFloat top = MAX(8, (self.bounds.size.height - total) / 2);
    for (NSUInteger i = 0; i < self.buttons.count; i++) {
        NSInteger row = (NSInteger)i / columns, column = (NSInteger)i % columns;
        self.buttons[i].frame = CGRectMake(inset + column * (side + gap), top + row * (side + rowGap), side, side);
    }
}
@end

UIView *SGLookSwatchGrid(NSArray<NSNumber *> *colors, NSInteger selected, void (^chosen)(NSInteger index)) {
    SGLookSwatchHost *host = [[SGLookSwatchHost alloc] initWithFrame:CGRectMake(0, 0, 320, 124)];
    host.count = (NSInteger)colors.count;
    host.backgroundColor = SGLookCard();
    host.layer.cornerRadius = 12;
    host.layer.cornerCurve = kCACornerCurveContinuous;
    host.clipsToBounds = YES;
    NSMutableArray<UIView *> *buttons = [NSMutableArray array];
    for (NSUInteger i = 0; i < colors.count; i++) {
        NSInteger value = colors[i].integerValue;
        NSString *label = value < 0 ? @"Spotify green" : [NSString stringWithFormat:@"Accent colour #%06lX", (long)value];
        SGLookSwatchButton *button = [[SGLookSwatchButton alloc] initWithFrame:CGRectMake(0, 0, 44, 44)
                                                                        color:swatchColor(colors[i]) selected:(NSInteger)i == selected label:label];
        button.index = (NSInteger)i;
        button.chose = chosen;
        [buttons addObject:button];
        [host addSubview:button];
    }
    host.buttons = buttons;
    [host setNeedsLayout];
    return host;
}

#pragma mark - restart bar

@interface SGLookRestartBarView : UIView
@property (nonatomic, copy) void (^onRestart)(void);
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UIButton *button;
@end

@implementation SGLookRestartBarView
- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    self.backgroundColor = [UIColor colorWithWhite:0x2A / 255.0 alpha:0.98];
    self.layer.cornerRadius = 28;
    self.layer.cornerCurve = kCACornerCurveContinuous;
    self.layer.borderWidth = 1;
    self.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.12].CGColor;
    self.clipsToBounds = YES;
    _titleLabel = [UILabel new];
    _titleLabel.text = SGLookRestartTitle();
    _titleLabel.font = [UIFont systemFontOfSize:13.5 weight:UIFontWeightSemibold];
    _titleLabel.textColor = [UIColor colorWithWhite:1 alpha:0.92];
    _titleLabel.lineBreakMode = NSLineBreakByTruncatingTail;
    _titleLabel.tag = 0x534A;
    [self addSubview:_titleLabel];
    _button = [UIButton buttonWithType:UIButtonTypeSystem];
    [_button setTitle:@"Restart" forState:UIControlStateNormal];
    [_button setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    _button.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    _button.backgroundColor = SGLookBlue();
    _button.layer.cornerRadius = 22;
    _button.accessibilityLabel = @"Restart Spotify";
    [_button addTarget:self action:@selector(restartTapped) forControlEvents:UIControlEventTouchUpInside];
    [self addSubview:_button];
    return self;
}
- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width = self.bounds.size.width, height = self.bounds.size.height;
    CGFloat buttonWidth = 82, buttonHeight = 44;
    self.button.frame = CGRectMake(width - 11 - buttonWidth, (height - buttonHeight) / 2, buttonWidth, buttonHeight);
    self.titleLabel.frame = CGRectMake(18, 0, MAX(40, self.button.frame.origin.x - 18 - 10), height);
}
- (void)restartTapped {
    void (^onRestart)(void) = self.onRestart;
    SGLookClearRestartNeeded();
    if (onRestart) onRestart();
    else SGRestartSpotify();
}
@end

UIView *SGLookRestartBar(void (^restart)(void)) {
    SGLookRestartBarView *bar = [[SGLookRestartBarView alloc] initWithFrame:CGRectMake(0, 0, 320, 56)];
    bar.onRestart = restart;
    bar.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    return bar;
}
