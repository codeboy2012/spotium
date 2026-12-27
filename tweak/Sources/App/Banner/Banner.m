#import "Core/SGCore.h"
#import "Settings/SGPage.h"
#import "Settings/SGPageStyle.h"
#import "App/About/About.h"
#import "Banner.h"
#import "SGBannerArt.h"

// A card with the supplied transparent Spotium art on the left and a line of plain information beside it.
// The whole card is one button, like a settings row, and opens Mod Info from wherever it sits.
@interface SGSpotiumBanner : UIControl
@end

@implementation SGSpotiumBanner {
    UIView *_card;
    UIImageView *_icon, *_chevron;
    UILabel *_title, *_subtitle;
}

- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    self.backgroundColor = UIColor.clearColor;
    self.isAccessibilityElement = YES;
    self.accessibilityTraits = UIAccessibilityTraitButton;
    self.accessibilityLabel = [NSString stringWithFormat:@"%@. Tap for version details, updates and links.", SGSpotiumVersionDisplay()];

    _card = [UIView new];
    _card.userInteractionEnabled = NO;
    _card.backgroundColor = SGCardBackground();
    _card.layer.cornerRadius = 14;
    _card.layer.cornerCurve = kCACornerCurveContinuous;
    _card.layer.borderWidth = 0.5;
    _card.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.08].CGColor;
    [self addSubview:_card];

    _icon = [[UIImageView alloc] initWithImage:SGSpotiumBannerArt()];
    _icon.contentMode = UIViewContentModeScaleAspectFit;
    _icon.userInteractionEnabled = NO;
    [_card addSubview:_icon];

    _title = [UILabel new];
    _title.text = SGSpotiumIdentity();
    _title.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    _title.textColor = UIColor.whiteColor;
    _title.lineBreakMode = NSLineBreakByTruncatingTail;
    _title.userInteractionEnabled = NO;
    [_card addSubview:_title];

    // The build number comes only from the compiled preview metadata: public builds never show it.
    NSInteger build = SGSpotiumDevelopmentBuild();
    _subtitle = [UILabel new];
    _subtitle.text = build > 0
        ? [NSString stringWithFormat:@"Development Build %ld · Tap for details and updates", (long)build]
        : @"Tap for version details, updates and links";
    _subtitle.font = [UIFont systemFontOfSize:12];
    _subtitle.textColor = SGGrey();
    _subtitle.numberOfLines = 2;
    _subtitle.lineBreakMode = NSLineBreakByWordWrapping;
    _subtitle.lineBreakStrategy = NSLineBreakStrategyNone;
    _subtitle.userInteractionEnabled = NO;
    [_card addSubview:_subtitle];

    _chevron = SGSymbolView(@"chevron.right", 12, UIImageSymbolWeightSemibold, 12);
    _chevron.tintColor = SGGrey();
    _chevron.userInteractionEnabled = NO;
    [_card addSubview:_chevron];

    [self addTarget:self action:@selector(tapped) forControlEvents:UIControlEventTouchUpInside];
    return self;
}

- (CGSize)sizeThatFits:(CGSize)size {
    return CGSizeMake(size.width, 84);
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width = self.bounds.size.width, height = self.bounds.size.height;
    _card.frame = CGRectMake(16, 10, MAX(0, width - 32), MAX(0, height - 20));
    CGFloat cardHeight = CGRectGetHeight(_card.bounds), side = MIN(48, MAX(0, cardHeight - 14));
    _icon.frame = CGRectMake(10, (cardHeight - side) / 2, side, side);
    CGFloat textX = CGRectGetMaxX(_icon.frame) + 12;
    CGFloat chevronX = CGRectGetWidth(_card.bounds) - 14 - 12;
    CGFloat textWidth = MAX(0, chevronX - 8 - textX);
    _title.frame = CGRectMake(textX, cardHeight / 2 - 21, textWidth, 19);
    _subtitle.frame = CGRectMake(textX, cardHeight / 2 - 2, textWidth, 30);
    _chevron.frame = CGRectMake(chevronX, (cardHeight - 12) / 2, 12, 12);
}

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    self.alpha = highlighted ? 0.6 : 1;
}

- (void)tapped {
    UIViewController *owner = nil;
    for (UIResponder *responder = self; responder && !owner; responder = responder.nextResponder) {
        if ([responder isKindOfClass:UIViewController.class]) owner = (UIViewController *)responder;
    }
    SGShowPage(owner ?: SGTopController(), SGAboutPage());
}

@end

UIView *SGSpotiumBannerView(void) {
    return [[SGSpotiumBanner alloc] initWithFrame:CGRectZero];
}
