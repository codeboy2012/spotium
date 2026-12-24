#import "Core/SGCore.h"
#import "Settings/SGLook.h"
#import "Settings/SGModPage.h"
#import "Settings/SGPageStyle.h"
#import "AIContent.h"
#import "AIContentCore.h"

// Forces Spotify's AI badge flags while the switches are on. An override from the All flags page
// still wins (the forcer does not beat overrides), so a single flag can still be tested by hand.
__attribute__((constructor)) static void registerAIContentFlags(void) {
    SGFlagForcer current = ^id(NSString *key) {
        return SGAIContentFlagsFor(SGFlag(SGKeyAIBadge, NO), SGFlag(SGKeyAILikely, NO))[key];
    };
    SGRegisterFlagForcer(NO, current, current);
}

@interface SGLookAIArtistRow : UIView
@property (nonatomic, strong) UIView *avatar;
@property (nonatomic, strong) UILabel *nameLabel, *kindLabel, *badgeLabel;
@end
@implementation SGLookAIArtistRow
- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    self.backgroundColor = [UIColor colorWithWhite:1 alpha:0.06];
    self.layer.cornerRadius = 12;
    self.layer.cornerCurve = kCACornerCurveContinuous;
    _avatar = [UIView new];
    _avatar.backgroundColor = [SGLookAccent() colorWithAlphaComponent:0.32];
    _avatar.layer.cornerRadius = 15;
    [self addSubview:_avatar];
    _nameLabel = [UILabel new];
    _nameLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
    _nameLabel.textColor = UIColor.whiteColor;
    [self addSubview:_nameLabel];
    _kindLabel = [UILabel new];
    _kindLabel.text = @"Artist";
    _kindLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightRegular];
    _kindLabel.textColor = SGGrey();
    [self addSubview:_kindLabel];
    _badgeLabel = [UILabel new];
    _badgeLabel.font = [UIFont systemFontOfSize:10 weight:UIFontWeightBold];
    _badgeLabel.textAlignment = NSTextAlignmentCenter;
    _badgeLabel.layer.cornerRadius = 9;
    _badgeLabel.layer.masksToBounds = YES;
    [self addSubview:_badgeLabel];
    return self;
}
- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width = self.bounds.size.width, height = self.bounds.size.height;
    self.avatar.frame = CGRectMake(12, (height - 30) / 2, 30, 30);
    self.nameLabel.frame = CGRectMake(52, 7, MAX(40, width - 52 - 94), 18);
    self.kindLabel.frame = CGRectMake(52, 24, 120, 14);
    self.badgeLabel.frame = CGRectMake(width - 12 - 78, (height - 20) / 2, 78, 20);
}
@end

@interface SGLookAIPreviewView : UIView
@property (nonatomic, strong) SGLookAIArtistRow *aiRow, *likelyRow;
@property (nonatomic, strong) UILabel *heading;
@end
@implementation SGLookAIPreviewView
- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width = self.bounds.size.width;
    self.heading.frame = CGRectMake(12, 8, width - 24, 14);
    self.aiRow.frame = CGRectMake(8, 26, width - 16, 36);
    self.likelyRow.frame = CGRectMake(8, 66, width - 16, 36);
}
@end

static void styleBadge(UILabel *label, NSString *text, BOOL marked) {
    label.text = text;
    label.backgroundColor = marked ? SGLookAccent() : [UIColor colorWithWhite:1 alpha:0.1];
    label.textColor = marked ? UIColor.whiteColor : SGGrey();
}

static UIView *aiPreviewSample(BOOL marked, BOOL likely) {
    SGLookAIPreviewView *view = [[SGLookAIPreviewView alloc] initWithFrame:CGRectMake(0, 0, 320, 104)];
    view.backgroundColor = SGLookCard();
    view.layer.cornerRadius = 16;
    view.layer.cornerCurve = kCACornerCurveContinuous;
    view.clipsToBounds = YES;
    UILabel *heading = [UILabel new];
    heading.text = @"SEARCH RESULTS";
    heading.font = [UIFont systemFontOfSize:9 weight:UIFontWeightSemibold];
    heading.textColor = SGGrey();
    [view addSubview:heading];
    view.heading = heading;
    SGLookAIArtistRow *first = [[SGLookAIArtistRow alloc] initWithFrame:CGRectZero];
    first.nameLabel.text = @"Neon Pulse";
    styleBadge(first.badgeLabel, marked ? @"AI" : @"No badge", marked);
    [view addSubview:first];
    view.aiRow = first;
    SGLookAIArtistRow *second = [[SGLookAIArtistRow alloc] initWithFrame:CGRectZero];
    second.nameLabel.text = @"Glass Harbor";
    BOOL likelyShown = marked && likely;
    styleBadge(second.badgeLabel, marked ? (likelyShown ? @"Likely AI" : @"Not likely") : @"No badge", likelyShown);
    [view addSubview:second];
    view.likelyRow = second;
    return view;
}

UIViewController *SGAIContentSettingsPage(void) {
    __block __weak SGModPage *weakPage = nil;
    __block BOOL previewOn = SGFlag(SGKeyAIBadge, NO);
    SGModRow *badge = SGLookSwitchRowInfo(@"AI badge", @"Marks AI artists in Search and on their artist pages", ^BOOL{
        return SGFlag(SGKeyAIBadge, NO);
    }, ^(BOOL on) {
        SGSetEnabled(SGKeyAIBadge, on);
        previewOn = on;
        SGLookNoteRestartNeededFor(SGKeyAIBadge);
        [weakPage reloadLook];
    }, @"Uses Spotify's own AI artist markers. Some artists and regions show none.");
    SGModRow *likely = SGOptionRow(@"Include likely AI", @"Also mark artists Spotify thinks may be AI", SGKeyAILikely);
    likely.noRestart = YES;
    likely.visible = ^BOOL { return SGFlag(SGKeyAIBadge, NO); };
    likely.changed = ^(BOOL on) { [weakPage reloadLook]; };
    SGModRow *preview = SGLookCustomRow(58, ^UIView *{
        return SGLookPills(@[@"Off", @"On"], previewOn ? 1 : 0, ^(NSInteger index) {
            previewOn = index == 1;
            [weakPage reloadLook];
        });
    });
    SGModPage *page = [[SGModPage alloc] initWithTitle:@"AI content" intro:nil sections:@[
        SGSection(nil, @[
            SGLookCustomRow(170, ^UIView *{
                NSString *caption = previewOn
                    ? @"Badges appear beside the artist name in Search and on artist pages. Preview it here before turning it on."
                    : @"Preview badges are off. Switch Preview to On to see how AI artists are marked.";
                return SGLookPreviewCard(caption, aiPreviewSample(previewOn, SGFlag(SGKeyAILikely, NO)));
            }),
        ]),
        SGSection(@"Badge preview", @[preview]),
        SGSection(nil, @[badge, likely]),
        SGNotedSection(nil, @[SGStatRow(@"Markers", ^NSString *{ return SGAIContentSummary(); })],
                       @"Uses Spotify's own AI artist markers from Spotify 9.2.4 where they exist; some artists and regions show none."),
    ] footer:SGRestartNote];
    weakPage = page;
    page.look = YES;
    return page;
}

NSString *SGAIContentSummary(void) {
    if (!SGFlag(SGKeyAIBadge, NO)) return @"Off";
    return SGFlag(SGKeyAILikely, NO) ? @"AI and likely AI" : @"AI only";
}
