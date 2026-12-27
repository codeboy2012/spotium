#import "Core/SGCore.h"
#import "Settings/SGPageStyle.h"
#import "Shared/Localization/SGLocalization.h"
#import "DevelopmentBanner.h"

#ifndef SG_DEVELOPMENT_PREVIEW
#define SG_DEVELOPMENT_PREVIEW 0
#endif

#ifndef SG_VERSION
#define SG_VERSION "0.0.0"
#endif

NSString *SGDevelopmentPreviewWarning(void) {
    return SGLocalizedFormat(@"devpreview.warning", SGSpotiumVersionDisplay());
}

#if SG_DEVELOPMENT_PREVIEW
// A persistent amber card. It has no control, no dismiss button and no state in which it hides;
// every visit to Mod Settings constructs it again from the compiled version and localization table.
static const CGFloat kOuterMargin = 16;
static const CGFloat kTopInset = 10;
static const CGFloat kCardGap = 4;
static const CGFloat kCardPad = 14;
static const CGFloat kIconSize = 22;
static const CGFloat kIconGap = 10;
static const CGFloat kTitleGap = 5;
static const CGFloat kMinCardHeight = 68;

static CGFloat headerCardWidth(CGFloat width) {
    return MAX(0, width - 32);
}

@interface SGDevelopmentWarningCard : UIView
@end

@implementation SGDevelopmentWarningCard {
    UILabel *_title, *_body;
    UIImageView *_icon;
}

static UIColor *amberFill(void) {
    return [UIColor colorWithRed:1.0 green:0.78 blue:0.12 alpha:1.0];
}

static UIColor *amberInk(void) {
    return [UIColor colorWithWhite:0.06 alpha:1.0];
}

static UIFont *scaledFont(UIFont *base, UIFontTextStyle style) {
    return [[UIFontMetrics metricsForTextStyle:style] scaledFontForFont:base];
}

static UIFont *warningTitleFont(void) {
    return scaledFont([UIFont systemFontOfSize:14 weight:UIFontWeightBold], UIFontTextStyleHeadline);
}

static UIFont *warningBodyFont(void) {
    return scaledFont([UIFont systemFontOfSize:13 weight:UIFontWeightSemibold], UIFontTextStyleSubheadline);
}

static CGFloat warningTextWidth(CGFloat cardWidth) {
    return MAX(0, cardWidth - kCardPad * 2 - kIconSize - kIconGap);
}

- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    self.isAccessibilityElement = YES;
    self.accessibilityTraits = UIAccessibilityTraitStaticText;
    self.backgroundColor = amberFill();
    self.layer.cornerRadius = 14;
    self.layer.cornerCurve = kCACornerCurveContinuous;
    self.layer.borderWidth = 1;
    self.layer.borderColor = [UIColor colorWithRed:0.55 green:0.38 blue:0.0 alpha:1.0].CGColor;
    self.userInteractionEnabled = YES;

    _icon = SGSymbolView(@"exclamationmark.triangle.fill", 18, UIImageSymbolWeightBold, kIconSize);
    _icon.tintColor = amberInk();
    _icon.userInteractionEnabled = NO;
    [self addSubview:_icon];

    _title = [UILabel new];
    _title.text = SGLocalized(@"devpreview.title");
    _title.font = warningTitleFont();
    _title.adjustsFontForContentSizeCategory = YES;
    _title.textColor = amberInk();
    _title.numberOfLines = 0;
    _title.lineBreakMode = NSLineBreakByWordWrapping;
    _title.userInteractionEnabled = NO;
    [self addSubview:_title];

    _body = [UILabel new];
    _body.text = SGDevelopmentPreviewWarning();
    _body.font = warningBodyFont();
    _body.adjustsFontForContentSizeCategory = YES;
    _body.textColor = amberInk();
    _body.numberOfLines = 0;
    _body.lineBreakMode = NSLineBreakByWordWrapping;
    _body.userInteractionEnabled = NO;
    [self addSubview:_body];

    self.accessibilityLabel = [_title.text stringByAppendingFormat:@". %@", _body.text];
    return self;
}

- (CGSize)sizeThatFits:(CGSize)size {
    CGFloat width = MAX(0, size.width);
    CGFloat textWidth = warningTextWidth(width);
    CGFloat titleHeight = ceil([_title sizeThatFits:CGSizeMake(textWidth, CGFLOAT_MAX)].height);
    CGFloat bodyHeight = ceil([_body sizeThatFits:CGSizeMake(textWidth, CGFLOAT_MAX)].height);
    CGFloat height = kCardPad + titleHeight + kTitleGap + bodyHeight + kCardPad;
    return CGSizeMake(width, MAX(kMinCardHeight, height));
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width = CGRectGetWidth(self.bounds), height = CGRectGetHeight(self.bounds);
    CGFloat textX = kCardPad + kIconSize + kIconGap;
    CGFloat textWidth = warningTextWidth(width);
    CGFloat titleHeight = ceil([_title sizeThatFits:CGSizeMake(textWidth, CGFLOAT_MAX)].height);
    _icon.frame = CGRectMake(kCardPad, kCardPad, kIconSize, kIconSize);
    _title.frame = CGRectMake(textX, kCardPad, textWidth, titleHeight);
    CGFloat bodyY = kCardPad + titleHeight + kTitleGap;
    CGFloat bodyHeight = MAX(0, height - bodyY - kCardPad);
    _body.frame = CGRectMake(textX, bodyY, textWidth, bodyHeight);
}

@end

@interface SGDevelopmentPreviewHeaderView : UIView
@end

@implementation SGDevelopmentPreviewHeaderView {
    SGDevelopmentWarningCard *_warning;
    UIView *_banner;
}

- (instancetype)initWithBanner:(UIView *)banner {
    if (!(self = [super initWithFrame:CGRectZero])) return nil;
    self.backgroundColor = UIColor.clearColor;
    _banner = banner;
    _warning = [[SGDevelopmentWarningCard alloc] initWithFrame:CGRectZero];
    if (_warning) [self addSubview:_warning];
    if (_banner) [self addSubview:_banner];
    return self;
}

- (CGSize)sizeThatFits:(CGSize)size {
    CGFloat width = MAX(0, size.width);
    CGFloat warningHeight = [_warning sizeThatFits:CGSizeMake(headerCardWidth(width), CGFLOAT_MAX)].height;
    CGSize bannerSize = _banner ? [_banner sizeThatFits:CGSizeMake(width, CGFLOAT_MAX)] : CGSizeZero;
    return CGSizeMake(width, kTopInset + warningHeight + kCardGap + bannerSize.height);
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width = CGRectGetWidth(self.bounds);
    CGFloat warningHeight = [_warning sizeThatFits:CGSizeMake(headerCardWidth(width), CGFLOAT_MAX)].height;
    _warning.frame = CGRectMake(kOuterMargin, kTopInset, headerCardWidth(width), warningHeight);
    CGFloat bannerHeight = _banner ? [_banner sizeThatFits:CGSizeMake(width, CGFLOAT_MAX)].height : 0;
    _banner.frame = CGRectMake(0, kTopInset + warningHeight + kCardGap, width, bannerHeight);
}

@end
#endif

UIView *SGDevelopmentPreviewTopView(UIView *existing) {
#if SG_DEVELOPMENT_PREVIEW
    return [[SGDevelopmentPreviewHeaderView alloc] initWithBanner:existing];
#else
    return existing;
#endif
}
