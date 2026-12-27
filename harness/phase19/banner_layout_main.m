#import <UIKit/UIKit.h>
#import "App/Banner/DevelopmentBanner.h"

// Minimal stand-in for the page style helper used to draw the warning icon. The test exercises the
// real DevelopmentBanner layout code; it does not need the rest of the Settings framework.
UIImageView *SGSymbolView(NSString *name, CGFloat size, UIImageSymbolWeight weight, CGFloat box) {
    (void)name; (void)size; (void)weight;
    return [[UIImageView alloc] initWithFrame:CGRectMake(0, 0, box, box)];
}

@interface SGFakeSpotiumBanner : UIView
@end
@implementation SGFakeSpotiumBanner
- (CGSize)sizeThatFits:(CGSize)size {
    return CGSizeMake(size.width, 92);
}
@end

static int checks = 0, failures = 0;
static void check(BOOL condition, NSString *what) {
    checks++;
    if (!condition) {
        failures++;
        fprintf(stderr, "FAIL: %s\n", what.UTF8String);
    }
}

static void collectViews(UIView *view, NSMutableArray<UIView *> *out) {
    [out addObject:view];
    for (UIView *child in view.subviews) collectViews(child, out);
}

static void checkWidth(CGFloat width) {
    UIView *banner = [[SGFakeSpotiumBanner alloc] initWithFrame:CGRectZero];
    UIView *top = SGDevelopmentPreviewTopView(banner);
    check(top != banner, @"development preview wraps the existing banner");
    CGSize fitting = [top sizeThatFits:CGSizeMake(width, CGFLOAT_MAX)];
    top.frame = CGRectMake(0, 0, width, fitting.height);
    [top setNeedsLayout];
    [top layoutIfNeeded];
    check(top.subviews.count == 2, @"header contains the warning card and existing banner");
    UIView *warning = top.subviews.firstObject;
    UIView *placedBanner = top.subviews.lastObject;
    check(warning != placedBanner && placedBanner == banner, @"existing banner stays the second subview");
    check(fabs(CGRectGetMinX(warning.frame) - 16) < 0.01, @"warning card has 16pt horizontal margin");
    check(fabs(CGRectGetMinY(warning.frame) - 10) < 0.01, @"warning card has 10pt top inset");
    check(fabs(CGRectGetWidth(warning.frame) - (width - 32)) < 0.01, @"warning card uses the available width");
    check(CGRectGetMinY(placedBanner.frame) >= CGRectGetMaxY(warning.frame) + 4 - 0.01,
          @"existing banner starts below the warning card with a 4pt gap");
    check(fabs(CGRectGetHeight(top.frame) - CGRectGetMaxY(placedBanner.frame)) < 0.01,
          @"header height includes the top inset, card and gap");

    NSMutableArray<UIView *> *views = [NSMutableArray array];
    collectViews(warning, views);
    UILabel *title = nil, *body = nil;
    NSInteger controls = 0;
    for (UIView *view in views) {
        if ([view isKindOfClass:UIControl.class]) controls++;
        if ([view isKindOfClass:UILabel.class]) {
            UILabel *label = (UILabel *)view;
            if ([label.text containsString:@"Development Preview"]) title = label;
            else if ([label.text containsString:@"You can use this build daily"]) body = label;
        }
    }
    check(title != nil && body != nil, @"warning card renders title and warning text");
    if (title && body) {
        check([title.text isEqualToString:@"Development Preview — Alpha"], @"title is localized for English");
        check([body.text isEqualToString:@"Spotium v4 · Development Build 159. You can use this build daily, but bugs and incomplete features are expected. Please report any issues you encounter."],
              @"public-alpha warning body has the exact dynamic wording with the Spotium v4 build identity");
        check(title.numberOfLines == 0 && body.numberOfLines == 0, @"title and body can wrap");
        check(title.adjustsFontForContentSizeCategory && body.adjustsFontForContentSizeCategory,
              @"labels respond to Dynamic Type");
        check(CGRectGetMinX(title.frame) >= 14 && CGRectGetMaxX(title.frame) <= CGRectGetWidth(warning.bounds) - 14 + 0.01,
              @"title stays inside the card padding");
        check(CGRectGetMaxY(title.frame) <= CGRectGetMinY(body.frame) + 0.01,
              @"title and body do not overlap");
        check(CGRectGetMaxY(body.frame) <= CGRectGetHeight(warning.bounds) + 0.01,
              @"body stays inside the warning card");
        check(CGRectGetMaxY(title.frame) <= CGRectGetHeight(warning.bounds) + 0.01,
              @"title stays inside the warning card");
    }
    check(controls == 0, @"warning has no dismiss button or other control");
    check(warning.isAccessibilityElement && (warning.accessibilityTraits & UIAccessibilityTraitStaticText),
          @"warning exposes a static-text accessibility element");
    NSLog(@"[phase19banner] width=%.0f height=%.1f preferredCategory=%@", width, fitting.height,
          [UIFont preferredFontForTextStyle:UIFontTextStyleSubheadline].pointSize > 0 ? @"scaled" : @"unscaled");
    check(fitting.height >= 10 + 68 + 4 + 92, @"header is tall enough for the minimum card, gap and banner");
}

int main(int argc, char *argv[]) {
    (void)argc; (void)argv;
    @autoreleasepool {
        // Materialize the application's preferred content size category if UIKit provides one.
        (void)UIApplication.sharedApplication;
        checkWidth(320);
        checkWidth(280);
        checkWidth(375);
        if (failures) {
            fprintf(stderr, "%d/%d banner layout checks failed\n", failures, checks);
            return 1;
        }
        printf("banner layout: %d/%d checks passed\n", checks, checks);
        return 0;
    }
}
