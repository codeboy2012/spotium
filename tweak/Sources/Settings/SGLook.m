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
// accent is read from the same key the runtime accent swap uses, so previews and controls match.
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
    _label.numberOfLines = 0;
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

#pragma mark - gradients and samples

static void fitGradient(UIView *view) {
    for (CALayer *layer in view.layer.sublayers) {
        if ([layer.name isEqualToString:@"sgLookGradient"]) layer.frame = view.bounds;
    }
}

// A warm cover-art stand-in: orange to rose to violet, like the reference previews' album art,
// independent of the user's accent so the accent colour is only shown on controls.
@interface SGLookArtTile : UIView
@property (nonatomic, strong) UIImageView *glyph;
@end
@implementation SGLookArtTile
- (instancetype)initWithFrame:(CGRect)frame symbol:(NSString *)symbol {
    if (!(self = [super initWithFrame:frame])) return nil;
    self.layer.cornerRadius = 7;
    self.layer.cornerCurve = kCACornerCurveContinuous;
    self.clipsToBounds = YES;
    CAGradientLayer *gradient = [CAGradientLayer layer];
    gradient.name = @"sgLookGradient";
    gradient.colors = @[(id)sgLookRGB(0xFF8A3D).CGColor,
                        (id)sgLookRGB(0xE0355F).CGColor,
                        (id)sgLookRGB(0x6B3FA0).CGColor];
    gradient.locations = @[@0.0, @0.55, @1.0];
    gradient.startPoint = CGPointMake(0, 0);
    gradient.endPoint = CGPointMake(1, 1);
    [self.layer addSublayer:gradient];
    _glyph = SGSymbolView(symbol.length ? symbol : @"music.note", 15, UIImageSymbolWeightSemibold, 24);
    _glyph.tintColor = [UIColor colorWithWhite:1 alpha:0.92];
    [self addSubview:_glyph];
    return self;
}
- (void)layoutSubviews {
    [super layoutSubviews];
    fitGradient(self);
    self.glyph.center = CGPointMake(CGRectGetMidX(self.bounds), CGRectGetMidY(self.bounds));
}
@end

@interface SGLookTextSampleView : UIView
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *subtitleLabel;
@property (nonatomic, strong) SGLookArtTile *glyph;
@end
@implementation SGLookTextSampleView
- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width = self.bounds.size.width, height = self.bounds.size.height;
    CGFloat artSide = MIN(48, height - 24);
    self.glyph.frame = CGRectMake(width - 16 - artSide, (height - artSide) / 2, artSide, artSide);
    CGFloat textWidth = MAX(40, width - 16 - 14 - artSide - 12);
    self.titleLabel.frame = CGRectMake(16, height / 2 - 17, textWidth, 22);
    self.subtitleLabel.frame = CGRectMake(16, height / 2 + 5, textWidth, 16);
}
@end

UIView *SGLookTextSample(NSString *title, NSString *subtitle, NSString *symbol) {
    SGLookTextSampleView *sample = [[SGLookTextSampleView alloc] initWithFrame:CGRectMake(0, 0, 320, 104)];
    sample.backgroundColor = SGLookCard();
    sample.layer.cornerRadius = 14;
    sample.layer.cornerCurve = kCACornerCurveContinuous;
    sample.clipsToBounds = YES;
    UILabel *titleLabel = [UILabel new];
    titleLabel.text = title;
    titleLabel.font = [UIFont systemFontOfSize:19 weight:UIFontWeightBold];
    titleLabel.textColor = UIColor.whiteColor;
    titleLabel.adjustsFontSizeToFitWidth = YES;
    titleLabel.minimumScaleFactor = 0.7;
    [sample addSubview:titleLabel];
    sample.titleLabel = titleLabel;
    UILabel *subtitleLabel = [UILabel new];
    subtitleLabel.text = subtitle;
    subtitleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightRegular];
    subtitleLabel.textColor = [UIColor colorWithWhite:1 alpha:0.62];
    subtitleLabel.adjustsFontSizeToFitWidth = YES;
    subtitleLabel.minimumScaleFactor = 0.75;
    [sample addSubview:subtitleLabel];
    sample.subtitleLabel = subtitleLabel;
    SGLookArtTile *glyph = [[SGLookArtTile alloc] initWithFrame:CGRectZero symbol:symbol];
    [sample addSubview:glyph];
    sample.glyph = glyph;
    return sample;
}

static UIView *sgFakeSwitch(UIColor *tint) {
    UIView *track = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 32, 19)];
    track.backgroundColor = tint;
    track.layer.cornerRadius = 9.5;
    track.layer.cornerCurve = kCACornerCurveContinuous;
    UIView *knob = [[UIView alloc] initWithFrame:CGRectMake(15, 2, 15, 15)];
    knob.backgroundColor = UIColor.whiteColor;
    knob.layer.cornerRadius = 7.5;
    knob.layer.shadowColor = UIColor.blackColor.CGColor;
    knob.layer.shadowOpacity = 0.22;
    knob.layer.shadowRadius = 1.5;
    knob.layer.shadowOffset = CGSizeMake(0, 1);
    [track addSubview:knob];
    return track;
}

@interface SGLookHeroSampleView : UIView
@property (nonatomic, strong) UIView *backChip, *badge, *fakeRow;
@property (nonatomic, strong) UIImageView *backGlyph, *badgeGlyph;
@property (nonatomic, strong) SGLookArtTile *topArt;
@property (nonatomic, strong) UILabel *topLabel, *eyebrowLabel, *titleLabel, *subtitleLabel;
@end
@implementation SGLookHeroSampleView
- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width = self.bounds.size.width, height = self.bounds.size.height;
    self.backChip.frame = CGRectMake(10, 8, 22, 22);
    self.backChip.layer.cornerRadius = 11;
    self.backGlyph.frame = CGRectMake(10, 8, 22, 22);
    self.topLabel.frame = CGRectMake(36, 8, MAX(40, width - 72), 22);
    self.topArt.frame = CGRectMake(width - 10 - 22, 8, 22, 22);
    CGFloat badgeSide = 34;
    self.badge.frame = CGRectMake(width - 12 - badgeSide, 42, badgeSide, badgeSide);
    self.badge.layer.cornerRadius = badgeSide / 2;
    self.badgeGlyph.frame = self.badge.bounds;
    CGFloat textWidth = MAX(60, width - 12 - 12 - badgeSide - 10);
    self.titleLabel.frame = CGRectMake(14, 39, textWidth, 21);
    self.subtitleLabel.frame = CGRectMake(14, 60, textWidth, 15);
    CGFloat rowHeight = 28, rowY = height - 11 - rowHeight;
    self.fakeRow.frame = CGRectMake(11, rowY, MAX(0, width - 22), rowHeight);
    self.fakeRow.layer.cornerRadius = 8;
    self.eyebrowLabel.frame = CGRectMake(10, 0, MAX(30, self.fakeRow.bounds.size.width - 54), rowHeight);
    UIView *toggle = [self.fakeRow viewWithTag:0x5357];
    toggle.frame = CGRectMake(MAX(0, self.fakeRow.bounds.size.width - 10 - 32), (rowHeight - 19) / 2, 32, 19);
    self.topArt.layer.cornerRadius = 5;
}
@end

// The compact live-UI preview used at the top of each feature page: a mock Spotify mini screen on
// a near-black canvas, with a warm cover tile, a title and the page's control in the accent colour.
UIView *SGLookHeroPreview(NSString *eyebrow, NSString *title, NSString *subtitle, NSString *symbol) {
    SGLookHeroSampleView *sample = [[SGLookHeroSampleView alloc] initWithFrame:CGRectMake(0, 0, 320, 116)];
    sample.backgroundColor = sgLookRGB(0x101012);
    sample.layer.cornerRadius = 14;
    sample.layer.cornerCurve = kCACornerCurveContinuous;
    sample.layer.borderWidth = 1;
    sample.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.07].CGColor;
    sample.clipsToBounds = YES;

    UIView *backChip = [UIView new];
    backChip.backgroundColor = [UIColor colorWithWhite:1 alpha:0.10];
    [sample addSubview:backChip];
    sample.backChip = backChip;
    UIImageView *backGlyph = SGSymbolView(@"chevron.left", 10, UIImageSymbolWeightSemibold, 22);
    backGlyph.tintColor = [UIColor colorWithWhite:1 alpha:0.82];
    [sample addSubview:backGlyph];
    sample.backGlyph = backGlyph;

    UILabel *topLabel = [UILabel new];
    topLabel.text = @"Starboy";
    topLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
    topLabel.textColor = [UIColor colorWithWhite:1 alpha:0.9];
    topLabel.textAlignment = NSTextAlignmentCenter;
    [sample addSubview:topLabel];
    sample.topLabel = topLabel;

    SGLookArtTile *topArt = [[SGLookArtTile alloc] initWithFrame:CGRectZero symbol:@"music.note"];
    [sample addSubview:topArt];
    sample.topArt = topArt;

    UILabel *titleLabel = [UILabel new];
    titleLabel.text = title;
    titleLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightBold];
    titleLabel.textColor = UIColor.whiteColor;
    titleLabel.adjustsFontSizeToFitWidth = YES;
    titleLabel.minimumScaleFactor = 0.65;
    [sample addSubview:titleLabel];
    sample.titleLabel = titleLabel;
    UILabel *subtitleLabel = [UILabel new];
    subtitleLabel.text = subtitle;
    subtitleLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightRegular];
    subtitleLabel.textColor = [UIColor colorWithWhite:1 alpha:0.55];
    subtitleLabel.adjustsFontSizeToFitWidth = YES;
    subtitleLabel.minimumScaleFactor = 0.7;
    [sample addSubview:subtitleLabel];
    sample.subtitleLabel = subtitleLabel;

    UIView *badge = [UIView new];
    badge.backgroundColor = SGLookAccent();
    [sample addSubview:badge];
    sample.badge = badge;
    UIImageView *badgeGlyph = SGSymbolView(symbol.length ? symbol : @"play.fill", 13, UIImageSymbolWeightBold, 34);
    badgeGlyph.tintColor = UIColor.whiteColor;
    [badge addSubview:badgeGlyph];
    sample.badgeGlyph = badgeGlyph;

    UIView *fakeRow = [UIView new];
    fakeRow.backgroundColor = [UIColor colorWithWhite:1 alpha:0.075];
    [sample addSubview:fakeRow];
    sample.fakeRow = fakeRow;
    UILabel *eyebrowLabel = [UILabel new];
    eyebrowLabel.text = eyebrow;
    eyebrowLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightMedium];
    eyebrowLabel.textColor = [UIColor colorWithWhite:1 alpha:0.82];
    eyebrowLabel.adjustsFontSizeToFitWidth = YES;
    eyebrowLabel.minimumScaleFactor = 0.75;
    [fakeRow addSubview:eyebrowLabel];
    sample.eyebrowLabel = eyebrowLabel;
    UIView *toggle = sgFakeSwitch(SGLookAccent());
    toggle.tag = 0x5357;
    [fakeRow addSubview:toggle];
    return sample;
}

@interface SGLookLyricSampleView : UIView
@property (nonatomic, strong) UIView *bar;
@property (nonatomic, strong) UILabel *lineLabel, *secondaryLabel, *noteLabel;
@end
@implementation SGLookLyricSampleView
- (void)layoutSubviews {
    [super layoutSubviews];
    fitGradient(self);
    CGFloat width = self.bounds.size.width;
    self.lineLabel.frame = CGRectMake(18, 21, MAX(0, width - 36), 26);
    self.bar.frame = CGRectMake((width - 26) / 2, 51, 26, 3);
    self.secondaryLabel.frame = CGRectMake(18, 60, MAX(0, width - 36), 18);
    self.noteLabel.frame = CGRectMake(18, 88, MAX(0, width - 36), 12);
}
@end

// Centred lyric preview on a near-black canvas: one bright active line, an accent underline, a
// quieter second line and a small spaced caption. No full-card accent wash.
UIView *SGLookLyricPreview(NSString *line, NSString *secondary, NSString *note) {
    SGLookLyricSampleView *sample = [[SGLookLyricSampleView alloc] initWithFrame:CGRectMake(0, 0, 320, 116)];
    sample.backgroundColor = sgLookRGB(0x101012);
    sample.layer.cornerRadius = 14;
    sample.layer.cornerCurve = kCACornerCurveContinuous;
    sample.layer.borderWidth = 1;
    sample.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.07].CGColor;
    sample.clipsToBounds = YES;
    CAGradientLayer *gradient = [CAGradientLayer layer];
    gradient.name = @"sgLookGradient";
    gradient.colors = @[(id)[UIColor colorWithWhite:1 alpha:0.045].CGColor,
                        (id)[UIColor colorWithWhite:0 alpha:0].CGColor];
    gradient.startPoint = CGPointMake(0.5, 0);
    gradient.endPoint = CGPointMake(0.5, 1);
    [sample.layer addSublayer:gradient];
    UIView *bar = [UIView new];
    bar.backgroundColor = SGLookAccent();
    bar.layer.cornerRadius = 1.5;
    [sample addSubview:bar];
    sample.bar = bar;
    UILabel *lineLabel = [UILabel new];
    lineLabel.text = line;
    lineLabel.font = [UIFont systemFontOfSize:20 weight:UIFontWeightBold];
    lineLabel.textColor = UIColor.whiteColor;
    lineLabel.textAlignment = NSTextAlignmentCenter;
    lineLabel.adjustsFontSizeToFitWidth = YES;
    lineLabel.minimumScaleFactor = 0.6;
    [sample addSubview:lineLabel];
    sample.lineLabel = lineLabel;
    UILabel *secondaryLabel = [UILabel new];
    secondaryLabel.text = secondary;
    secondaryLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
    secondaryLabel.textColor = [UIColor colorWithWhite:1 alpha:0.62];
    secondaryLabel.textAlignment = NSTextAlignmentCenter;
    secondaryLabel.adjustsFontSizeToFitWidth = YES;
    secondaryLabel.minimumScaleFactor = 0.7;
    [sample addSubview:secondaryLabel];
    sample.secondaryLabel = secondaryLabel;
    UILabel *noteLabel = [UILabel new];
    noteLabel.attributedText = [[NSAttributedString alloc] initWithString:note.uppercaseString attributes:@{
        NSFontAttributeName: [UIFont systemFontOfSize:9.5 weight:UIFontWeightSemibold],
        NSForegroundColorAttributeName: [UIColor colorWithWhite:1 alpha:0.42],
        NSKernAttributeName: @0.7,
    }];
    noteLabel.textAlignment = NSTextAlignmentCenter;
    [sample addSubview:noteLabel];
    sample.noteLabel = noteLabel;
    return sample;
}

@interface SGLookPreviewCardView : UIView
@property (nonatomic, strong) UIView *box;
@property (nonatomic, strong) UILabel *note;
@end
@implementation SGLookPreviewCardView
- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width = self.bounds.size.width;
    self.box.frame = CGRectMake(0, 0, width, 116);
    CGFloat captionHeight = MAX(20, self.bounds.size.height - 122);
    self.note.frame = CGRectMake(3, 121, MAX(0, width - 6), captionHeight);
}
@end

UIView *SGLookPreviewCard(NSString *caption, UIView *sample) {
    SGLookPreviewCardView *card = [[SGLookPreviewCardView alloc] initWithFrame:CGRectMake(0, 0, 320, 160)];
    card.backgroundColor = UIColor.clearColor;
    UIView *box = sample ?: SGLookTextSample(@"Aa", @"Preview", nil);
    box.frame = CGRectMake(0, 0, 320, 116);
    [card addSubview:box];
    card.box = box;
    UILabel *note = [UILabel new];
    note.text = caption;
    note.font = SGLookSubtitleFont();
    note.textColor = [UIColor colorWithWhite:1 alpha:0.5];
    note.numberOfLines = 0;
    [card addSubview:note];
    card.note = note;
    return card;
}

#pragma mark - custom row

SGModRow *SGLookCustomRow(CGFloat height, UIView *(^view)(void)) {
    SGModRow *row = [SGModRow new];
    row.lookHeight = height;
    row.lookView = view;
    return row;
}

#pragma mark - custom switch row

// Shared geometry for the custom card switch row: its layout and measured height must agree.
static const CGFloat kLookCardInset = 16, kLookSwitchWidth = 51, kLookSwitchGap = 8;
static const CGFloat kLookInfoSize = 30, kLookInfoGap = 6, kLookNoteTop = 35, kLookNoteBottom = 12, kLookMinHeight = 72;
static const CGFloat kLookTitleHeight = 20;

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
    BOOL hasSubtitle = self.subtitle.length > 0;
    self.titleLabel.frame = CGRectMake(kLookCardInset, hasSubtitle ? 13 : (height - kLookTitleHeight) / 2, textWidth, kLookTitleHeight);
    self.noteLabel.frame = CGRectMake(kLookCardInset, kLookNoteTop, textWidth, hasSubtitle ? MAX(0, height - kLookNoteTop - kLookNoteBottom) : 0);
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

CGFloat SGLookSwitchRowHeight(NSString *subtitle, BOOL hasInfo, CGFloat width) {
    if (!subtitle.length) return 56;
    CGFloat rightReserve = kLookCardInset + kLookSwitchWidth + kLookSwitchGap + (hasInfo ? kLookInfoSize + kLookInfoGap : 0);
    CGFloat textWidth = MAX(40, width - rightReserve - kLookCardInset);
    CGFloat noteHeight = ceil([subtitle boundingRectWithSize:CGSizeMake(textWidth, CGFLOAT_MAX)
                                                    options:NSStringDrawingUsesLineFragmentOrigin
                                                 attributes:@{NSFontAttributeName: SGLookSubtitleFont()}
                                                    context:nil].size.height);
    return MAX(kLookMinHeight, kLookNoteTop + noteHeight + kLookNoteBottom);
}

SGModRow *SGLookSwitchRowInfo(NSString *title, NSString *subtitle, BOOL (^get)(void), void (^set)(BOOL on), NSString *info) {
    SGModRow *row = [SGModRow new];
    row.title = title;
    row.subtitle = subtitle;
    row.info = info;
    row.isSwitch = YES;
    row.lookView = ^UIView *{
        CGFloat width = 320;
        CGFloat height = SGLookSwitchRowHeight(subtitle, info.length > 0, width);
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
        label.adjustsFontSizeToFitWidth = YES;
        label.minimumScaleFactor = 0.75;
        [card addSubview:label];
        card.titleLabel = label;
        UILabel *note = [UILabel new];
        note.text = subtitle;
        note.font = SGLookSubtitleFont();
        note.textColor = SGGrey();
        note.numberOfLines = 0;
        note.lineBreakMode = NSLineBreakByWordWrapping;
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
    CGFloat height = MIN(34, MAX(28, self.bounds.size.height - 20));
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
@end

@implementation SGLookChoiceButtonView
- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width = self.bounds.size.width;
    self.icon.frame = CGRectMake((width - 28) / 2, 18, 28, 28);
    self.titleLabel.frame = CGRectMake(4, 54, width - 8, 16);
    self.subLabel.frame = CGRectMake(4, 72, width - 8, 28);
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
    SGLookChoiceHost *host = [[SGLookChoiceHost alloc] initWithFrame:CGRectMake(0, 0, 320, 138)];
    NSMutableArray<SGLookChoiceButton *> *buttons = [NSMutableArray array];
    CGFloat fontSize = cards.count > 3 ? 11 : 12;
    for (NSUInteger i = 0; i < cards.count; i++) {
        NSDictionary *card = cards[i];
        SGLookChoiceButtonView *button = [[SGLookChoiceButtonView alloc] initWithFrame:CGRectMake(0, 0, 90, 124)];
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
        title.adjustsFontSizeToFitWidth = YES;
        title.minimumScaleFactor = 0.75;
        [button addSubview:title];
        button.titleLabel = title;
        UILabel *sub = [UILabel new];
        sub.text = card[@"subtitle"];
        sub.font = [UIFont systemFontOfSize:9.5 weight:UIFontWeightRegular];
        sub.textColor = SGGrey();
        sub.textAlignment = NSTextAlignmentCenter;
        sub.numberOfLines = 2;
        [button addSubview:sub];
        button.subLabel = sub;
        [button addTarget:button action:@selector(tapped) forControlEvents:UIControlEventTouchUpInside];
        button.isAccessibilityElement = YES;
        button.accessibilityLabel = title.text;
        button.accessibilityValue = sub.text;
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
    _titleLabel.adjustsFontSizeToFitWidth = YES;
    _titleLabel.minimumScaleFactor = 0.8;
    _titleLabel.tag = 0x534A;
    [self addSubview:_titleLabel];
    _button = [UIButton buttonWithType:UIButtonTypeSystem];
    [_button setTitle:@"Restart" forState:UIControlStateNormal];
    [_button setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    _button.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    _button.backgroundColor = SGLookBlue();
    _button.layer.cornerRadius = 17;
    _button.accessibilityLabel = @"Restart Spotify";
    [_button addTarget:self action:@selector(restartTapped) forControlEvents:UIControlEventTouchUpInside];
    [self addSubview:_button];
    return self;
}
- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width = self.bounds.size.width, height = self.bounds.size.height;
    CGFloat buttonWidth = 82, buttonHeight = 34;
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
