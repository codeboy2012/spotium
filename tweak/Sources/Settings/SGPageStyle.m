#import "SGPageStyle.h"
#import "Core/SGCore.h"
#import <objc/runtime.h>

static UIFont *sg_titleFont, *sg_subtitleFont;

UIColor *SGGrey(void) { return [UIColor colorWithWhite:0xB3 / 255.0 alpha:1]; }
UIFont *SGTitleFont(void) { return sg_titleFont ?: [UIFont systemFontOfSize:13 weight:UIFontWeightBold]; }
UIFont *SGSubtitleFont(void) { return sg_subtitleFont ?: [UIFont systemFontOfSize:11]; }

UIImageView *SGSymbolView(NSString *name, CGFloat size, UIImageSymbolWeight weight, CGFloat box) {
    UIImage *image = [UIImage systemImageNamed:name withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:size weight:weight]];
    UIImageView *view = [[UIImageView alloc] initWithImage:image];
    view.tintColor = UIColor.whiteColor;
    view.contentMode = UIViewContentModeCenter;
    view.frame = CGRectMake(0, 0, box, box);
    return view;
}

void SGConfigureWrappingLabel(UILabel *label) {
    if (!label) return;
    label.numberOfLines = 0;
    label.lineBreakMode = NSLineBreakByWordWrapping;
    if (@available(iOS 14.0, *)) label.lineBreakStrategy = NSLineBreakStrategyNone;
}

CGFloat SGWrappedTextHeight(NSString *text, UIFont *font, CGFloat width) {
    if (!text.length) return 0;
    NSMutableParagraphStyle *paragraph = [NSMutableParagraphStyle new];
    paragraph.lineBreakMode = NSLineBreakByWordWrapping;
    paragraph.hyphenationFactor = 0;
    if (@available(iOS 14.0, *)) paragraph.lineBreakStrategy = NSLineBreakStrategyNone;
    NSAttributedString *string = [[NSAttributedString alloc] initWithString:text attributes:@{
        NSFontAttributeName: font ?: SGSubtitleFont(),
        NSParagraphStyleAttributeName: paragraph,
    }];
    return ceil([string boundingRectWithSize:CGSizeMake(MAX(1, width), CGFLOAT_MAX)
                                     options:NSStringDrawingUsesLineFragmentOrigin | NSStringDrawingUsesFontLeading
                                     context:nil].size.height);
}

// A grey note in a wrapper view, for the table header and footer.
UIView *SGNote(NSString *text) {
    UILabel *label = [UILabel new];
    label.text = text;
    label.font = SGSubtitleFont();
    label.textColor = SGGrey();
    SGConfigureWrappingLabel(label);
    UIView *wrapper = [UIView new];
    [wrapper addSubview:label];
    return wrapper;
}

// Header and footer views keep the height they are given, so size them to their text. Only the
// size is compared: the table moves the footer's origin itself, and reassigning on that would
// loop forever.
void SGFitNote(UITableView *table, UIView *wrapper, CGFloat top, CGFloat bottom) {
    UILabel *label = wrapper.subviews.firstObject;
    if ([label isKindOfClass:UILabel.class]) SGConfigureWrappingLabel(label);
    CGFloat inset = table.layoutMargins.left;
    CGFloat width = table.bounds.size.width - 2 * inset;
    CGFloat height = SGWrappedTextHeight(label.text, label.font, width);
    label.frame = CGRectMake(inset, top, width, height);
    CGSize size = CGSizeMake(table.bounds.size.width, top + height + bottom);
    if (CGSizeEqualToSize(wrapper.bounds.size, size)) return;
    wrapper.frame = (CGRect){wrapper.frame.origin, size};
    if (wrapper == table.tableHeaderView) table.tableHeaderView = wrapper;
    else table.tableFooterView = wrapper;
}

CGFloat SGBarsHeight(UIView *view) {
    UIWindow *window = view.window;
    if (!window) return 0;
    __block CGFloat top = window.bounds.size.height;
    SGForEachView(window, ^(UIView *v) {
        NSString *name = NSStringFromClass(v.class);
        BOOL bar = [name containsString:@"NowPlaying_BarPageImpl"] || [name isEqualToString:@"_TtC23NavigationUI_TabBarImpl10TabBarView"];
        if (!bar || v.hidden || v.alpha == 0 || v.bounds.size.height == 0) return;
        top = MIN(top, SGFrameIn(v, window).origin.y);
    });
    return window.bounds.size.height - top;
}

// The now playing bar and the tab bar float over the content, and the safe area does not cover
// them, so the pages inset themselves by however much of the window the bars take.
void SGInsetForBars(UITableView *table) {
    CGFloat bottom = MAX(0, SGBarsHeight(table) - table.safeAreaInsets.bottom);
    if (table.contentInset.bottom == bottom) return;
    UIEdgeInsets inset = table.contentInset;
    inset.bottom = bottom;
    table.contentInset = inset;
    table.verticalScrollIndicatorInsets = inset;
}

// A readable column for the iPad interface's pages when a regular-width window (iPad landscape, Mac)
// is wider than a phone and the cards would otherwise run from edge to edge with each switch far
// from its label. Compact widths are left exactly as they were.
static const CGFloat kReadablePageWidth = 700;
static char kSGPageConstrainedKey;

void SGConstrainWidePage(UIViewController *page) {
    if (![page isKindOfClass:UITableViewController.class] || !page.isViewLoaded) return;
    UITableView *table = ((UITableViewController *)page).tableView;
    UIView *parent = table.superview;
    if (!parent) return;
    CGFloat available = parent.bounds.size.width;
    BOOL regular = page.traitCollection.horizontalSizeClass == UIUserInterfaceSizeClassRegular;
    BOOL wide = regular && available > kReadablePageWidth + 32;
    if (!wide) {
        // Compact widths after a rotation, Split View or window resize must return to the full
        // parent width, but only undo a frame this helper applied; leave system frames alone.
        if (objc_getAssociatedObject(table, &kSGPageConstrainedKey)) {
            CGRect frame = table.frame;
            if (fabs(CGRectGetMinX(frame)) >= 0.5 || fabs(CGRectGetWidth(frame) - available) >= 0.5) {
                table.frame = CGRectMake(0, CGRectGetMinY(frame), available, CGRectGetHeight(frame));
            }
            objc_setAssociatedObject(table, &kSGPageConstrainedKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        return;
    }
    CGFloat width = kReadablePageWidth;
    CGFloat x = floor((available - width) / 2);
    CGRect frame = table.frame;
    if (fabs(CGRectGetMinX(frame) - x) >= 0.5 || fabs(CGRectGetWidth(frame) - width) >= 0.5) {
        table.frame = CGRectMake(x, CGRectGetMinY(frame), width, CGRectGetHeight(frame));
    }
    objc_setAssociatedObject(table, &kSGPageConstrainedKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    // The strip either side of the column shows the page's own background, not the system's.
    if (table.backgroundColor && parent.backgroundColor != table.backgroundColor) parent.backgroundColor = table.backgroundColor;
}

// The pages follow the running look's black and accent colour, read here by their keys so the page
// framework depends on no layer: the native look's AMOLED switch and accent (Native/Appearance), or the
// redesign's accent (Redesigned/Kit/SGRAccent.h), which is always black.
static NSString *const kAmoledKey = @"spotifyglass.amoled";
static NSString *const kAccentKey = @"spotifyglass.accent";
static NSString *const kRedesignAccentKey = @"spotifyglass.redesign.accent";

static UIColor *lookAccent(void) {
    NSInteger rgb = SGInt(SGRedesignedUI() ? kRedesignAccentKey : kAccentKey, -1);
    if (rgb < 0 || rgb > 0xFFFFFF) return nil;
    return [UIColor colorWithRed:((rgb >> 16) & 0xFF) / 255.0 green:((rgb >> 8) & 0xFF) / 255.0 blue:(rgb & 0xFF) / 255.0 alpha:1];
}

static BOOL lookBlack(void) {
    return SGRedesignedUI() || SGFlag(kAmoledKey, NO);
}

UIColor *SGGreen(void) { return lookAccent() ?: [UIColor colorWithRed:0x1E / 255.0 green:0xD7 / 255.0 blue:0x60 / 255.0 alpha:1]; }
UIColor *SGRed(void) { return [UIColor colorWithRed:0xF1 / 255.0 green:0x5E / 255.0 blue:0x6B / 255.0 alpha:1]; }
UIColor *SGPageBackground(void) { return lookBlack() ? UIColor.blackColor : [UIColor colorWithWhite:0x12 / 255.0 alpha:1]; }
// Spotify's own elevated grey on its dark grey; iOS's own card grey on the AMOLED black.
UIColor *SGCardBackground(void) { return [UIColor colorWithWhite:(lookBlack() ? 0x1C : 0x2A) / 255.0 alpha:1]; }

UIImage *SGTileImage(NSString *symbol) {
    UIImageSymbolConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:14 weight:UIImageSymbolWeightMedium];
    UIImage *glyph = [[UIImage systemImageNamed:symbol withConfiguration:config] imageWithTintColor:UIColor.whiteColor renderingMode:UIImageRenderingModeAlwaysOriginal];
    CGRect box = CGRectMake(0, 0, 28, 28);
    UIImage *tile = [[[UIGraphicsImageRenderer alloc] initWithSize:box.size] imageWithActions:^(UIGraphicsImageRendererContext *ctx) {
        [[UIColor colorWithWhite:1 alpha:0.12] setFill];
        [[UIBezierPath bezierPathWithRoundedRect:box cornerRadius:7] fill];
        CGSize size = glyph.size;
        [glyph drawInRect:CGRectMake((box.size.width - size.width) / 2, (box.size.height - size.height) / 2, size.width, size.height)];
    }];
    return [tile imageWithRenderingMode:UIImageRenderingModeAlwaysOriginal];
}

const CGFloat SGSectionHeaderHeight = 38;
const CGFloat SGSectionGap = 20;

// Every page below draws Spotify's own list row: a 13pt white title over an 11pt grey subtitle,
// with an optional symbol in the leading slot.
void SGFillCell(UITableViewCell *cell, NSString *title, NSString *subtitle, UIColor *color, NSString *symbolName) {
    UIListContentConfiguration *content = [UIListContentConfiguration subtitleCellConfiguration];
    content.text = title;
    content.secondaryText = subtitle;
    content.textProperties.font = SGTitleFont();
    content.textProperties.color = color ?: UIColor.whiteColor;
    content.textProperties.lineBreakMode = NSLineBreakByTruncatingTail;
    content.secondaryTextProperties.font = SGSubtitleFont();
    content.secondaryTextProperties.color = SGGrey();
    content.secondaryTextProperties.numberOfLines = 0;
    content.secondaryTextProperties.lineBreakMode = NSLineBreakByWordWrapping;
    content.textToSecondaryTextVerticalPadding = 0;
    content.directionalLayoutMargins = NSDirectionalEdgeInsetsMake(10, 16, 10, 16);
    if (symbolName) {
        content.image = [UIImage systemImageNamed:symbolName withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:15 weight:UIImageSymbolWeightRegular]];
        content.imageProperties.tintColor = color ?: UIColor.whiteColor;
        content.imageToTextPadding = 14;
    }
    cell.contentConfiguration = content;
    cell.backgroundColor = SGCardBackground();
    cell.accessoryView = nil;
    cell.selectionStyle = UITableViewCellSelectionStyleNone;
}

UIView *SGSectionHeader(UITableView *table, NSString *title) {
    UILabel *label = [UILabel new];
    label.text = title.uppercaseString;
    label.font = SGSubtitleFont();
    label.textColor = SGGrey();
    label.frame = CGRectMake(16, 20, table.bounds.size.width - 32, 14);
    label.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    UIView *header = [[UIView alloc] initWithFrame:CGRectMake(0, 0, table.bounds.size.width, SGSectionHeaderHeight)];
    [header addSubview:label];
    return header;
}

static const CGFloat kFooterTop = 8, kFooterBottom = 4;

static CGFloat footerTextHeight(UITableView *table, NSString *text) {
    // An inset grouped table narrows its footers by its side margins, and the label wraps at that width.
    CGFloat inset = table.style == UITableViewStyleInsetGrouped ? table.layoutMargins.left + table.layoutMargins.right : 0;
    CGFloat width = MAX(table.bounds.size.width - inset - 32, 100);
    return SGWrappedTextHeight(text, SGSubtitleFont(), width);
}

UIView *SGSectionFooter(UITableView *table, NSString *text) {
    UILabel *label = [UILabel new];
    label.text = text;
    label.font = SGSubtitleFont();
    label.textColor = SGGrey();
    SGConfigureWrappingLabel(label);
    label.frame = CGRectMake(16, kFooterTop, table.bounds.size.width - 32, footerTextHeight(table, text));
    label.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    UIView *footer = [[UIView alloc] initWithFrame:CGRectMake(0, 0, table.bounds.size.width, SGSectionFooterHeight(table, text))];
    [footer addSubview:label];
    return footer;
}

CGFloat SGSectionFooterHeight(UITableView *table, NSString *text) {
    return kFooterTop + footerTextHeight(table, text) + kFooterBottom;
}

// System list content labels (UIListContentConfiguration) can hyphenate long words at line ends.
// This cell turns hyphenation off for every multi-line label it lays out, so titles and subtitles
// wrap at word boundaries without splitting words.
@interface SGSettingsCell : UITableViewCell
@end

@implementation SGSettingsCell
- (void)layoutSubviews {
    [super layoutSubviews];
    SGForEachView(self, ^(UIView *view) {
        if (![view isKindOfClass:UILabel.class]) return;
        UILabel *label = (UILabel *)view;
        if (label.numberOfLines == 1) return;
        if (@available(iOS 14.0, *)) label.lineBreakStrategy = NSLineBreakStrategyNone;
    });
}
@end

UITableViewCell *SGDequeueCell(UITableView *table, NSString *identifier) {
    return [table dequeueReusableCellWithIdentifier:identifier]
        ?: [[SGSettingsCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:identifier];
}

static CGFloat brightness(UIColor *color) {
    CGFloat white = 0;
    [color getWhite:&white alpha:NULL];
    return white;
}

// Spotify's list labels carry its typeface: 13pt titles and 11pt grey subtitles.
void SGAdoptFonts(UIView *list, UIView *row) {
    if (sg_titleFont && sg_subtitleFont) return;
    SGForEachView(list, ^(UIView *v) {
        if (![v isKindOfClass:UILabel.class] || SGIsInside(v, row)) return;
        UILabel *label = (UILabel *)v;
        if (label.text.length < 2) return;
        CGFloat size = label.font.pointSize, white = brightness(label.textColor);
        if (size == 13 && !sg_titleFont) sg_titleFont = label.font;
        if (size == 11 && !sg_subtitleFont && white > 0.3 && white < 0.95) sg_subtitleFont = label.font;
    });
}

UIViewController *SGTopController(void) {
    UIViewController *top = nil;
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:UIWindowScene.class]) continue;
        for (UIWindow *window in ((UIWindowScene *)scene).windows) {
            if (window.hidden) continue;
            if (!top || window.isKeyWindow) top = window.rootViewController;
        }
    }
    while (top.presentedViewController) top = top.presentedViewController;
    return top;
}

#ifndef SG_DEVELOPMENT_PREVIEW
#define SG_DEVELOPMENT_PREVIEW 0
#endif
#if SG_DEVELOPMENT_PREVIEW
NSString *const SGRepoURL = @"https://github.com/codeboy2012/spotium";
NSString *const SGIssueFormURL = @"https://github.com/codeboy2012/spotium/issues/new?template=bug_report.yml";
#else
NSString *const SGRepoURL = @"https://github.com/codeboy2012/PwEevee";
NSString *const SGIssueFormURL = @"https://github.com/codeboy2012/PwEevee/issues";
#endif

void SGOpenURL(NSString *url) {
    NSURL *target = url ? [NSURL URLWithString:url] : nil;
    if (!target) return;
    dispatch_async(dispatch_get_main_queue(), ^{
        [UIApplication.sharedApplication openURL:target options:@{} completionHandler:nil];
    });
}
