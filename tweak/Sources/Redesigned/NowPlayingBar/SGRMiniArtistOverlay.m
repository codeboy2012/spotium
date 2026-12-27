#import "SGRMiniArtistOverlay.h"
#import "Core/SGCore.h"
#import <objc/runtime.h>

static char kArtistLabelKey, kArtistTitleKey;
static NSString *const kArtistLabelIdentifier = @"spotium.miniplayer.artist";

static UILabel *overlayIn(UIView *card) {
    return objc_getAssociatedObject(card, &kArtistLabelKey);
}

UILabel *SGRMiniArtistTitleLabel(UIView *card, NSString *titleText, NSString *artistName) {
    if (!card) return nil;
    UILabel *overlay = overlayIn(card);
    __block UILabel *exact = nil;
    __block UILabel *onlyWide = nil;
    __block NSUInteger wideCount = 0;
    SGForEachView(card, ^(UIView *v) {
        if (![v isKindOfClass:UILabel.class] || v == overlay) return;
        UILabel *label = (UILabel *)v;
        if (label.hidden || label.alpha <= 0.01 || !label.text.length) return;
        if (titleText.length) {
            if (!exact && [label.text isEqualToString:titleText]) exact = label;
            return;
        }
        if (label.bounds.size.width < 80) return;
        if (artistName.length && [label.text caseInsensitiveCompare:artistName] == NSOrderedSame) return;
        wideCount++;
        if (!onlyWide) onlyWide = label;
    });
    // Trust only an exact title match when the player state gives a title; a different title can
    // mean Spotify is showing an unrelated label. With no state title, use the single wide label
    // that is not the artist line, or nothing when the choice is ambiguous.
    if (titleText.length) return exact;
    return wideCount == 1 ? onlyWide : nil;
}

void SGRApplyMiniArtistOverlay(UIView *card, BOOL enabled, NSString *titleText,
                               NSString *artistName, UIColor *artistColor) {
    if (!card) return;
    UILabel *artist = overlayIn(card);
    UILabel *previous = objc_getAssociatedObject(card, &kArtistTitleKey);
    if (previous) previous.transform = CGAffineTransformIdentity;

    UILabel *title = (enabled && artistName.length) ? SGRMiniArtistTitleLabel(card, titleText, artistName) : nil;
    BOOL alreadyShown = NO;
    if (title) {
        __block BOOL found = NO;
        SGForEachView(card, ^(UIView *v) {
            if (found || ![v isKindOfClass:UILabel.class] || v == title || v == artist) return;
            UILabel *label = (UILabel *)v;
            if (!label.hidden && label.alpha > 0.01 && label.text.length &&
                [label.text caseInsensitiveCompare:artistName] == NSOrderedSame) found = YES;
        });
        alreadyShown = found;
    }

    if (!title || alreadyShown) {
        if (artist) artist.hidden = YES;
        objc_setAssociatedObject(card, &kArtistTitleKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        return;
    }

    if (!artist) {
        artist = [UILabel new];
        artist.font = [UIFont systemFontOfSize:11 weight:UIFontWeightRegular];
        artist.numberOfLines = 1;
        artist.lineBreakMode = NSLineBreakByTruncatingTail;
        artist.userInteractionEnabled = NO;
        artist.accessibilityIdentifier = kArtistLabelIdentifier;
        objc_setAssociatedObject(card, &kArtistLabelKey, artist, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    artist.textColor = artistColor ?: UIColor.secondaryLabelColor;
    if (artist.superview != card) [card addSubview:artist];
    artist.text = artistName;
    artist.hidden = NO;

    CGRect titleRect = [title convertRect:title.bounds toView:card];
    if (CGRectGetWidth(titleRect) < 20 || CGRectGetHeight(titleRect) < 8) {
        artist.hidden = YES;
        objc_setAssociatedObject(card, &kArtistTitleKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        return;
    }
    CGFloat artistHeight = ceil(artist.font.lineHeight);
    CGFloat gap = 1;
    title.transform = CGAffineTransformMakeTranslation(0, -(gap + artistHeight) / 2.0);
    artist.frame = CGRectMake(CGRectGetMinX(titleRect),
                              CGRectGetMidY(titleRect) + (CGRectGetHeight(titleRect) + gap - artistHeight) / 2.0,
                              CGRectGetWidth(titleRect), artistHeight);
    objc_setAssociatedObject(card, &kArtistTitleKey, title, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
