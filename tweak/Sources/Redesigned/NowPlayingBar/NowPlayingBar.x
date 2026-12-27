// The redesign's now playing bar: the album-coloured card becomes a glass card with round artwork and the
// progress line under the text. Spotify's own labels, buttons and gestures stay in place.
//
// The full screen player morphs the bar's own card and artwork into the cover art. The bar was
// written to hand itself back to Spotify for that animation, from NowPlaying_ViewPageImpl's
// Show/CloseFullscreenAnimatedTransitioning, but Spotify 9.1.78 never runs the player through those,
// so the handback never happened and is gone; if the morph ever reads as a cut, the place to start is
// Shared/Player/PlayerEvents.h, which does fire. What does move with the player is a stand-in of the
// bar, which BarTransition.x keeps glass behind.
//
// Tree (trees/home.txt): NowPlayingBarContainerViewController.view 402x56 > NowPlayingBarViewController.view
//   at {8,0} 386x56 > UIView 386x56 (the painted card) > artwork 40x40 r=4, title stack,
//   progress line 370x2 at the bottom. The glass pane goes on the container's view.
#import "Core/SGCore.h"
#import "Redesigned/Kit/SGRRepaint.h"
#import "Redesigned/Kit/SGRTokens.h"
#import "Shared/LookExtras/SGLookPrefs.h"
#import "Shared/Player/PlayerState.h"
#import "NowPlayingBar.h"
#import "SGRMiniArtistOverlay.h"

static const CGFloat kCardRadius = 24;
static char kGlassKey;
static __weak UIVisualEffectView *sg_cardGlass;
static __weak UIView *sg_cardArtwork;
static NSHashTable<UIViewController *> *sg_barContainers;

CGRect SGRNowPlayingCardFrameIn(UIView *host, CGFloat *radius) {
    UIVisualEffectView *glass = sg_cardGlass;
    if (!glass.superview || !glass.window || !host) return CGRectNull;
    if (radius) *radius = MIN(kCardRadius, glass.bounds.size.height / 2);
    return [host convertRect:glass.bounds fromView:glass];
}

CGRect SGRNowPlayingArtworkFrameIn(UIView *host) {
    UIView *artwork = sg_cardArtwork;
    if (!artwork.window || !host) return CGRectNull;
    return [host convertRect:artwork.bounds fromView:artwork];
}

static UIView *detectColoredCard(UIView *bar) {
    __block UIView *best = nil;
    __block CGFloat bestArea = 0;
    SGForEachView(bar, ^(UIView *v) {
        if ([v isKindOfClass:UIVisualEffectView.class] || SGKeepsColor(v) || !SGLooksLikeCard(v, v.layer.backgroundColor)) return;
        CGFloat area = v.bounds.size.width * v.bounds.size.height;
        if (area > bestArea) { bestArea = area; best = v; }
    });
    return best;
}

// Fallback when nothing is painted: the box around artwork, text and the small buttons.
static CGRect contentBounds(UIView *bar, UIView *target) {
    __block CGRect box = CGRectNull;
    SGForEachView(bar, ^(UIView *v) {
        if (v.hidden || v.alpha == 0) return;
        CGFloat width = v.bounds.size.width;
        BOOL content = ([v isKindOfClass:UIImageView.class] && width >= 20 && width <= 120)
            || [v isKindOfClass:UILabel.class]
            || ([v isKindOfClass:UIControl.class] && width <= 100);
        if (content) box = CGRectUnion(box, SGFrameIn(v, target));
    });
    return CGRectIsNull(box) ? box : CGRectInset(box, -10, -8);
}

static void roundView(UIView *view, CGFloat radius) {
    view.layer.cornerRadius = radius;
    view.layer.cornerCurve = kCACornerCurveContinuous;
}

static void restyleCardContent(UIView *card) {
    SGForEachView(card, ^(UIView *v) {
        CGSize size = v.bounds.size;
        BOOL square = size.width >= 36 && size.width <= 48 && fabs(size.width - size.height) < 1;
        if (!square || v.layer.cornerRadius <= 0) return;
        if (v.layer.cornerRadius >= size.width / 2) {
            if (!sg_cardArtwork) sg_cardArtwork = v;
            return;
        }
        UIView *outer = v;
        // Square cover (CH-MI-06): keep the artwork a soft-cornered square instead of a circle.
        CGFloat coverRadius = SGFlag(SGKeyMiniSquareCover, NO) ? 6 : size.width / 2;
        for (UIView *u = v; u && u != card && CGSizeEqualToSize(u.bounds.size, size); u = u.superview) {
            roundView(u, coverRadius);
            u.clipsToBounds = YES;
            outer = u;
        }
        sg_cardArtwork = outer;
    });
    SGForEachView(card, ^(UIView *v) {
        CGRect f = v.frame;
        if (f.size.height > 3 || f.size.width < 200 || v.superview.bounds.size.height < 40) return;
        CGRect target = CGRectMake(52, card.bounds.size.height - 6, 226, 2);
        if (CGRectEqualToRect(f, target)) return;
        v.frame = target;
        [v setNeedsLayout];
        [v layoutIfNeeded];
    });
}

// Artist under the title (CH-MI-06): the label logic lives in SGRMiniArtistOverlay so it can be
// tested with real UIKit views on the simulator. Off leaves Spotify's bar exactly as it was.
static void applyArtistUnderTitle(UIView *card, SPTPlayerState *state) {
    SPTPlayerTrack *track = state.track;
    NSString *title = [track respondsToSelector:@selector(trackTitle)] ? track.trackTitle : nil;
    NSString *name = [track respondsToSelector:@selector(artistName)] ? track.artistName : nil;
    if (!name.length) {
        NSDictionary *metadata = [track respondsToSelector:@selector(metadata)] ? track.metadata : nil;
        id value = metadata[@"artist_name"];
        if ([value isKindOfClass:NSString.class]) name = value;
    }
    SGRApplyMiniArtistOverlay(card, SGFlag(SGKeyMiniArtist, NO), title, name, SGRSecondary());
}

// Mini player controls (CH-MI-06): Play only hides the skip buttons on the now playing card, and puts
// them back when the choice returns to Play and next. Only Spotify labels naming next/previous/skip
// are touched, and only inside the bar.
static char kMiniHiddenKey;
static void applyMiniControls(UIView *bar) {
    BOOL playOnly = SGInt(SGKeyMiniControls, 0) == 1;
    SGForEachView(bar, ^(UIView *v) {
        NSString *label = v.accessibilityLabel.lowercaseString;
        if (!label.length || !(v.isAccessibilityElement || [v isKindOfClass:UIControl.class])) return;
        BOOL skip = [label containsString:@"next"] || [label containsString:@"previous"] || [label containsString:@"skip"];
        if (!skip) return;
        NSNumber *before = objc_getAssociatedObject(v, &kMiniHiddenKey);
        if (playOnly) {
            if (!before) objc_setAssociatedObject(v, &kMiniHiddenKey, @(v.hidden), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            if (!v.hidden) v.hidden = YES;
        } else if (before) {
            v.hidden = before.boolValue;
            objc_setAssociatedObject(v, &kMiniHiddenKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
    });
}

static void styleNowPlayingBar(UIViewController *container) {
    if (!sg_barContainers) sg_barContainers = [NSHashTable weakObjectsHashTable];
    [sg_barContainers addObject:container];
    UIViewController *barVC = container.childViewControllers.firstObject;
    UIView *bar = barVC.viewIfLoaded ?: container.view;
    sgr_nowPlayingRoot = bar;
    applyMiniControls(bar);

    UIView *card = sgr_nowPlayingCard;
    if (!card || !SGIsInside(card, bar)) card = sgr_nowPlayingCard = detectColoredCard(bar);

    // "Glass now playing bar" off (or the master Liquid Glass switch off): leave Spotify's own card
    // and bar backgrounds untouched and apply only the mini player options that are on.
    if (!SGLiquidGlassNowPlayingEnabled()) {
        UIVisualEffectView *old = objc_getAssociatedObject(container.view, &kGlassKey);
        if (old) {
            old.hidden = YES;
            [old removeFromSuperview];
            objc_setAssociatedObject(container.view, &kGlassKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        sg_cardGlass = nil;
        if (card) applyArtistUnderTitle(card, SGPlayerState());
        return;
    }

    container.view.layer.backgroundColor = NULL;
    SGStripBackgrounds(bar);

    CGRect frame = card ? SGFrameIn(card, container.view) : contentBounds(bar, container.view);
    if (CGRectIsNull(frame)) return;
    frame.size.height = MIN(frame.size.height, 80);
    if (frame.size.height < 30 || frame.size.width < 100) return;

    CGFloat radius = MIN(kCardRadius, frame.size.height / 2);
    if (card) {
        roundView(card, radius);
        restyleCardContent(card);
        applyArtistUnderTitle(card, SGPlayerState());
    }

    UIVisualEffectView *glass = SGGlassFor(container.view, &kGlassKey);
    glass.hidden = NO;
    // Dark whatever the system is set to: the bar is outside the navigation stacks Spotify makes dark, and
    // took the system's light glass on a phone in light mode (TabBar.x).
    if (glass.overrideUserInterfaceStyle != UIUserInterfaceStyleDark) glass.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    sg_cardGlass = glass;
    glass.frame = frame;
    SGShapeGlass(glass, radius, NO);

    static dispatch_once_t once;
    dispatch_once(&once, ^{
        SGLog(@"now playing card %@ at %@ (bar %@, container %@)", card.class, NSStringFromCGRect(frame),
              NSStringFromCGRect(bar.frame), NSStringFromCGRect(container.view.bounds));
    });
}

// Appearance changes (along with a track change) restyle the card in place instead of waiting for a
// restart. The observer is held strongly here and weakly by PlayerState.
void SGRRefreshNowPlayingBar(void) {
    for (UIViewController *container in sg_barContainers.allObjects) {
        if (!container.isViewLoaded) continue;
        styleNowPlayingBar(container);
        [container.view setNeedsLayout];
    }
}

@interface SGRNowPlayingBarObserver : NSObject <SGPlayerStateObserver>
@end

@implementation SGRNowPlayingBarObserver
- (void)playerStateDidChange:(SPTPlayerState *)state {
    dispatch_async(dispatch_get_main_queue(), ^{ SGRRefreshNowPlayingBar(); });
}
@end

static SGRNowPlayingBarObserver *sg_barObserver;

%hook _TtC18NowPlaying_BarImpl36NowPlayingBarContainerViewController
- (void)viewDidLayoutSubviews {
    %orig;
    styleNowPlayingBar((UIViewController *)self);
}
%end

%hook _TtC18NowPlaying_BarImpl27NowPlayingBarViewController
- (void)viewDidLayoutSubviews {
    %orig;
    UIViewController *parent = ((UIViewController *)self).parentViewController;
    if ([NSStringFromClass(parent.class) containsString:@"NowPlayingBarContainer"]) styleNowPlayingBar(parent);
}
%end

%ctor {
    if (!SGRedesignedUI()) return;
    %init;
    sg_barObserver = [SGRNowPlayingBarObserver new];
    SGAddPlayerStateObserver(sg_barObserver);
    SGRequireClasses(@[
        @"_TtC18NowPlaying_BarImpl36NowPlayingBarContainerViewController",
        @"_TtC18NowPlaying_BarImpl27NowPlayingBarViewController",
    ]);
}
