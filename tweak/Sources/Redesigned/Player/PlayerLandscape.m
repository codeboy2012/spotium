// Landscape lyrics: when the redesigned player has its lyrics open and the phone turns sideways,
// this shows a separate dark window with the cover and controls on the left and the karaoke lines
// on the right. The controls fade after a few seconds (unless Auto-hide is off, paused, or VoiceOver
// runs) and come back on a tap of a clear shield. The window turns back to portrait when the phone
// stands up, when the lines close, when the setting is switched off, or with the close button.
//
// Spotify's Info.plist is portrait only. The mod's overlay adds landscape, and this file gives the
// app delegate a portrait answer for every window except the landscape one. Main thread only.
#import <objc/runtime.h>
#import <UIKit/UIKit.h>
#import "Core/SGCore.h"
#import "Redesigned/Kit/SGRKit.h"
#import "Redesigned/Lyrics/SGRKaraokeView.h"
#import "Shared/Lyrics/Lyrics.h"
#import "Shared/Player/PlayerState.h"
#import "Shared/Lyrics/LyricsAwake.h"
#import "Player.h"

static const CGFloat kLFSide = 28, kLFGap = 14, kLFControl = 44, kLFColumnShare = 0.38;
static const NSTimeInterval kLFRest = 4;

static UIWindow *sg_landscapeWindow;
static BOOL sg_landscapeShut;

// This separate landscape window is the phone layout's. The Mac iPad compatibility environment
// uses Spotify's iPad screen as it is, never a fixed-width phone window. iPad keeps its previous
// behaviour and rows.
static BOOL phoneLandscapeAvailable(void) {
    return !SGDesignedForIPadOnMac();
}

static UIButton *landscapeButton(NSString *symbol, CGFloat pointSize, NSString *label, SEL action, id target) {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    UIImage *image = [UIImage systemImageNamed:symbol withConfiguration:
        [UIImageSymbolConfiguration configurationWithPointSize:pointSize weight:UIImageSymbolWeightBold]];
    [button setImage:image forState:UIControlStateNormal];
    button.tintColor = UIColor.whiteColor;
    button.backgroundColor = [UIColor colorWithWhite:1 alpha:0.14];
    button.layer.cornerRadius = kLFControl / 2;
    button.clipsToBounds = YES;
    button.accessibilityLabel = label;
    [button addTarget:target action:action forControlEvents:UIControlEventTouchUpInside];
    return button;
}

@interface SGRLandscapeLyricsController : UIViewController <SGPlayerStateObserver, UIGestureRecognizerDelegate>
@end

@implementation SGRLandscapeLyricsController {
    SGRArtworkField *_field;
    UIImageView *_cover;
    UILabel *_title, *_artist;
    UIStackView *_controls;
    UIButton *_play, *_close, *_prev, *_next;
    UIView *_stage, *_shield;
    SGRKaraokeView *_lyrics;
    NSTimer *_rest;
    UITapGestureRecognizer *_hideTap;
    BOOL _controlsShown;
}

- (UIInterfaceOrientationMask)supportedInterfaceOrientations {
    return sg_landscapeWindow.rootViewController == self ? UIInterfaceOrientationMaskLandscape : UIInterfaceOrientationMaskPortrait;
}

- (BOOL)prefersStatusBarHidden {
    return YES;
}

- (BOOL)prefersHomeIndicatorAutoHidden {
    return YES;
}

- (void)applyFonts {
    _title.font = SGRFont(UIFontTextStyleTitle3, UIFontWeightBold, UIContentSizeCategoryExtraLarge);
    _artist.font = SGRFont(UIFontTextStyleCallout, UIFontWeightRegular, UIContentSizeCategoryExtraLarge);
}

- (void)traitCollectionDidChange:(UITraitCollection *)previous {
    [super traitCollectionDidChange:previous];
    [self applyFonts];
    [self.view setNeedsLayout];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = UIColor.blackColor;

    _field = [[SGRArtworkField alloc] initWithFrame:self.view.bounds];
    _field.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _field.showsBackdrop = YES;
    _field.flows = YES;
    NSString *identity = nil;
    UIImage *art = SGRNowPlayingArtwork(NULL, &identity);
    if (art) [_field setArtwork:art identity:identity animated:NO];
    [self.view addSubview:_field];

    _cover = [UIImageView new];
    _cover.contentMode = UIViewContentModeScaleAspectFill;
    _cover.clipsToBounds = YES;
    _cover.layer.cornerRadius = SGRRadiusArtwork;
    _cover.layer.cornerCurve = kCACornerCurveContinuous;
    _cover.image = art;
    [self.view addSubview:_cover];

    _title = [UILabel new];
    _title.textColor = UIColor.whiteColor;
    _title.numberOfLines = 1;
    _title.lineBreakMode = NSLineBreakByTruncatingTail;
    _artist = [UILabel new];
    _artist.textColor = [UIColor colorWithWhite:1 alpha:0.6];
    _artist.numberOfLines = 1;
    _artist.lineBreakMode = NSLineBreakByTruncatingTail;
    [self applyFonts];
    [self.view addSubview:_title];
    [self.view addSubview:_artist];

    _close = landscapeButton(@"arrow.down.right.and.arrow.up.left", 17, @"Exit full screen", @selector(turnBack), self);
    [self.view addSubview:_close];

    _prev = landscapeButton(@"backward.fill", 22, @"Previous track", @selector(previous), self);
    _play = landscapeButton(@"pause.fill", 26, @"Pause", @selector(togglePlay), self);
    _next = landscapeButton(@"forward.fill", 22, @"Next track", @selector(next), self);
    for (UIButton *button in @[_prev, _play, _next]) {
        [button.widthAnchor constraintEqualToConstant:kLFControl].active = YES;
        [button.heightAnchor constraintEqualToConstant:kLFControl].active = YES;
    }
    _controls = [[UIStackView alloc] initWithArrangedSubviews:@[_prev, _play, _next]];
    _controls.distribution = UIStackViewDistributionEqualSpacing;
    _controls.alignment = UIStackViewAlignmentCenter;
    [self.view addSubview:_controls];

    _stage = [UIView new];
    [self.view addSubview:_stage];
    _lyrics = [[SGRKaraokeView alloc] initWithFrame:CGRectZero];
    _lyrics.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [_stage addSubview:_lyrics];

    _hideTap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(rest)];
    _hideTap.delegate = self;
    _hideTap.enabled = YES;
    [self.view addGestureRecognizer:_hideTap];
    _controlsShown = YES;

    _shield = [[UIView alloc] initWithFrame:self.view.bounds];
    _shield.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _shield.accessibilityElementsHidden = YES;
    [_shield addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(wake)]];
    [_shield addGestureRecognizer:[[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(wake)]];

    SGAddPlayerStateObserver(self);
    [self playerStateDidChange:SGPlayerState()];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(artworkChanged)
                                               name:SGRNowPlayingArtworkDidChangeNotification object:nil];
    // While VoiceOver runs the controls stay up, so the hidden shield is never the only way back.
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(voiceOverChanged:)
                                               name:UIAccessibilityVoiceOverStatusDidChangeNotification object:nil];
}

- (void)dealloc {
    [NSNotificationCenter.defaultCenter removeObserver:self];
    [_rest invalidate];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGRect safe = UIEdgeInsetsInsetRect(self.view.bounds, self.view.safeAreaInsets);
    CGFloat column = round(safe.size.width * kLFColumnShare);
    CGFloat left = CGRectGetMinX(safe) + kLFSide;
    CGFloat titleHeight = ceil(_title.font.lineHeight), artistHeight = ceil(_artist.font.lineHeight);
    CGFloat textHeight = MAX(titleHeight + artistHeight, kLFControl), controlsHeight = kLFControl;
    CGFloat side = MIN(column - kLFSide, safe.size.height - 2 * kLFSide - textHeight - controlsHeight - 2 * kLFGap);
    side = MAX(side, 60);
    CGFloat top = CGRectGetMidY(safe) - (side + kLFGap + textHeight + kLFGap + controlsHeight) / 2;
    _cover.frame = CGRectMake(left, top, side, side);
    CGFloat textTop = CGRectGetMaxY(_cover.frame) + kLFGap;
    _close.frame = CGRectMake(left + side - kLFControl + 10, textTop + (textHeight - kLFControl) / 2, kLFControl, kLFControl);
    CGFloat textWidth = MAX(side - kLFControl, 40);
    _title.frame = CGRectMake(left, textTop + (textHeight - titleHeight - artistHeight) / 2, textWidth, titleHeight);
    _artist.frame = CGRectMake(left, CGRectGetMaxY(_title.frame), textWidth, artistHeight);
    _controls.frame = CGRectMake(left + side * 0.05, textTop + textHeight + kLFGap, side * 0.9, controlsHeight);
    CGFloat linesLeft = left + side + kLFSide;
    _stage.frame = CGRectMake(linesLeft, CGRectGetMinY(safe), MAX(CGRectGetMaxX(safe) - linesLeft, 0), safe.size.height);
    _lyrics.frame = _stage.bounds;
    _shield.frame = self.view.bounds;
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    [self restartRest];
}

// The window comes up clear and fades in as the scene turns, so the screen is never seen upright.
- (void)viewWillTransitionToSize:(CGSize)size withTransitionCoordinator:(id<UIViewControllerTransitionCoordinator>)coordinator {
    [super viewWillTransitionToSize:size withTransitionCoordinator:coordinator];
    UIWindow *window = self.view.window;
    if (!window || window != sg_landscapeWindow || size.width <= size.height) return;
    [coordinator animateAlongsideTransition:^(id<UIViewControllerTransitionCoordinatorContext> context) {
        window.alpha = 1;
    } completion:nil];
}

- (void)artworkChanged {
    NSString *identity = nil;
    UIImage *art = SGRNowPlayingArtwork(NULL, &identity);
    if (!art) return;
    UIImageView *cover = _cover;
    [UIView transitionWithView:cover duration:SGRCrossfade options:UIViewAnimationOptionTransitionCrossDissolve
                    animations:^{ cover.image = art; } completion:nil];
    [_field setArtwork:art identity:identity animated:YES];
}

- (void)playerStateDidChange:(SPTPlayerState *)state {
    if (!state) return;
    _title.text = state.track.trackTitle;
    _artist.text = state.track.artistName;
    [_play setImage:[UIImage systemImageNamed:state.isPaused ? @"play.fill" : @"pause.fill" withConfiguration:
        [UIImageSymbolConfiguration configurationWithPointSize:26 weight:UIImageSymbolWeightBold]] forState:UIControlStateNormal];
    _play.accessibilityLabel = state.isPaused ? @"Play" : @"Pause";
    _field.motionHeld = state.isPaused;
    if (state.isPaused) {
        if (!_controlsShown) [self setControlsShown:YES];
        else [self restartRest];
    } else if (_controlsShown && !_rest && !_shield.superview) {
        [self restartRest];
    }
}

#pragma mark - controls

- (id<SPTPlayer>)player {
    id player = SGKaraokePlayer();
    return [player conformsToProtocol:@protocol(SPTPlayer)] || [player respondsToSelector:@selector(pause:)] ? player : nil;
}

- (void)togglePlay {
    id<SPTPlayer> player = self.player;
    if (SGPlayerState().isPaused) [player resume:nil];
    else [player pause:nil];
    [self restartRest];
}

- (void)previous {
    [self.player skipToPreviousTrackWithOptions:nil];
    [self restartRest];
}

- (void)next {
    [self.player skipToNextTrackWithOptions:nil];
    [self restartRest];
}

- (void)turnBack {
    sg_landscapeShut = YES;
    SGRPlayerShowLandscape(NO);
}

// VoiceOver's two-finger scrub.
- (BOOL)accessibilityPerformEscape {
    [self turnBack];
    return YES;
}

- (void)rest {
    if (!UIAccessibilityIsVoiceOverRunning()) [self setControlsShown:NO];
}

- (void)wake {
    if (!_controlsShown) [self setControlsShown:YES];
}

- (void)voiceOverChanged:(NSNotification *)note {
    if (UIAccessibilityIsVoiceOverRunning()) [self wake];
}

- (void)setControlsShown:(BOOL)shown {
    if (_controlsShown == shown) {
        if (shown) [self restartRest];
        return;
    }
    _controlsShown = shown;
    [_rest invalidate];
    _rest = nil;
    _hideTap.enabled = shown;
    if (shown) {
        [_shield removeFromSuperview];
    } else if (!_shield.superview) {
        _shield.frame = self.view.bounds;
        [self.view addSubview:_shield];
    }
    SGRLandscapeLyricsController *controller = self;
    SGRAnimate(shown ? SGRMotionLayout : SGRMotionFade, ^{
        for (UIView *view in @[controller->_controls, controller->_close, controller->_title, controller->_artist]) view.alpha = shown ? 1 : 0;
        controller->_lyrics.extrasHidden = !shown;
    }, nil);
    if (shown) [self restartRest];
}

- (void)restartRest {
    [_rest invalidate];
    _rest = nil;
    if (!SGEnabled(SGRKeyLyricsLandscapeAutoHide) || SGPlayerState().isPaused || UIAccessibilityIsVoiceOverRunning()) return;
    __weak SGRLandscapeLyricsController *weakSelf = self;
    _rest = [NSTimer scheduledTimerWithTimeInterval:kLFRest repeats:NO block:^(NSTimer *timer) {
        SGRLandscapeLyricsController *strong = weakSelf;
        if (!strong) return;
        if (strong.presentedViewController) [strong restartRest];
        else [strong rest];
    }];
}

// The tap that hides the controls must not seek, open a meaning or press a button.
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer shouldReceiveTouch:(UITouch *)touch {
    UIView *view = touch.view;
    return !([view isDescendantOfView:_controls] || [view isDescendantOfView:_close] ||
             [view isDescendantOfView:_stage] || [view isDescendantOfView:_shield]);
}

@end

#pragma mark - turning

static UIInterfaceOrientationMask (*sg_landscapeOriginalOrientations)(id, SEL, UIApplication *, UIWindow *);

static UIInterfaceOrientationMask landscapeOrientations(id self, SEL _cmd, UIApplication *application, UIWindow *window) {
    if (window && sg_landscapeWindow && window == sg_landscapeWindow) return UIInterfaceOrientationMaskLandscape;
    return sg_landscapeOriginalOrientations ? sg_landscapeOriginalOrientations(self, _cmd, application, window) : UIInterfaceOrientationMaskPortrait;
}

static Method ownLandscapeMethod(Class cls, SEL selector) {
    unsigned int count = 0;
    Method *methods = class_copyMethodList(cls, &count);
    Method own = NULL;
    for (unsigned int i = 0; i < count; i++) {
        if (method_getName(methods[i]) == selector) { own = methods[i]; break; }
    }
    free(methods);
    return own;
}

// The app delegate keeps its own answer for every window but the landscape one. If it has no answer,
// portrait is returned for the rest, matching the original Info.plist. Only a method the delegate
// class itself owns is replaced; an inherited answer is left on its superclass and a new method is
// added to the delegate class instead.
static void installLandscapeOrientationAnswer(void) {
    static BOOL installed;
    id delegate = UIApplication.sharedApplication.delegate;
    if (installed || !delegate || !NSThread.isMainThread) return;
    Class cls = [delegate class];
    SEL selector = @selector(application:supportedInterfaceOrientationsForWindow:);
    Method inherited = class_getInstanceMethod(cls, selector);
    Method method = ownLandscapeMethod(cls, selector);
    if (!method && inherited) sg_landscapeOriginalOrientations = (void *)method_getImplementation(inherited);
    if (method) sg_landscapeOriginalOrientations = (void *)method_setImplementation(method, (IMP)landscapeOrientations);
    else class_addMethod([delegate class], selector, (IMP)landscapeOrientations, "Q@:@@");
    installed = YES;
    SGLog(@"redesign player: landscape orientations on %@ (%@)", NSStringFromClass(cls),
          (method || inherited) ? @"other windows unchanged" : @"portrait for other windows");
}

static UIWindowScene *landscapeScene(void) {
    UIWindowScene *fallback = nil;
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:UIWindowScene.class]) continue;
        if (scene.activationState == UISceneActivationStateForegroundActive) return (UIWindowScene *)scene;
        if (!fallback) fallback = (UIWindowScene *)scene;
    }
    return fallback;
}

static void revealLandscapeWindow(UIWindow *window) {
    if (window && window == sg_landscapeWindow && window.alpha < 1) SGRAnimate(SGRMotionFade, ^{ window.alpha = 1; }, nil);
}

static void requestLandscapeOrientations(UIWindowScene *scene, UIInterfaceOrientationMask mask) {
    __weak UIWindow *window = sg_landscapeWindow;
    if (@available(iOS 16.0, *)) {
        UIWindowSceneGeometryPreferencesIOS *preferences = [[UIWindowSceneGeometryPreferencesIOS alloc] initWithInterfaceOrientations:mask];
        [scene requestGeometryUpdateWithPreferences:preferences errorHandler:^(NSError *error) {
            SGLog(@"redesign player: the landscape turn failed: %@", error.localizedDescription);
            dispatch_async(dispatch_get_main_queue(), ^{ revealLandscapeWindow(window); });
        }];
    }
}

void SGRPlayerShowLandscape(BOOL show) {
    if (!phoneLandscapeAvailable()) show = NO;
    UIWindowScene *scene = landscapeScene();
    if (!scene) return;
    if (show && !sg_landscapeWindow) {
        installLandscapeOrientationAnswer();
        UIWindow *window = [[UIWindow alloc] initWithWindowScene:scene];
        window.windowLevel = UIWindowLevelNormal + 1;
        window.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
        window.alpha = 0;
        window.rootViewController = [SGRLandscapeLyricsController new];
        sg_landscapeWindow = window;
        SGLyricsAwakeSetOwner(window, YES);
        [window makeKeyAndVisible];
        requestLandscapeOrientations(scene, UIInterfaceOrientationMaskLandscape);
        if (UIInterfaceOrientationIsLandscape(scene.interfaceOrientation)) revealLandscapeWindow(window);
        SGLog(@"redesign player: the lyrics turn sideways");
    } else if (!show && sg_landscapeWindow) {
        UIWindow *window = sg_landscapeWindow;
        SGLyricsAwakeSetOwner(window, NO);
        sg_landscapeWindow = nil;
        window.userInteractionEnabled = NO;
        [window.rootViewController dismissViewControllerAnimated:NO completion:nil];
        if (@available(iOS 16.0, *)) [window.rootViewController setNeedsUpdateOfSupportedInterfaceOrientations];
        requestLandscapeOrientations(scene, UIInterfaceOrientationMaskPortrait);
        SGRAnimate(SGRMotionFade, ^{ window.alpha = 0; }, ^(BOOL finished) {
            window.hidden = YES;
            if (sg_landscapeWindow) return;
            for (UIWindow *other in scene.windows) {
                if (other != window && !other.hidden && other.windowLevel == UIWindowLevelNormal) {
                    [other makeKeyWindow];
                    break;
                }
            }
        });
        SGLog(@"redesign player: the lyrics turn back");
    }
}

static void landscapeOrientationChanged(void) {
    if (!phoneLandscapeAvailable()) {
        SGRPlayerShowLandscape(NO);
        return;
    }
    UIDeviceOrientation orientation = UIDevice.currentDevice.orientation;
    if (orientation == UIDeviceOrientationPortrait) sg_landscapeShut = NO;
    if (!SGFlag(SGRKeyLyricsLandscape, NO) || !SGRPlayerLyricsOpen()) {
        SGRPlayerShowLandscape(NO);
        return;
    }
    if (UIDeviceOrientationIsLandscape(orientation)) {
        if (!sg_landscapeShut) SGRPlayerShowLandscape(YES);
    } else if (orientation == UIDeviceOrientationPortrait) {
        SGRPlayerShowLandscape(NO);
    }
}

void SGRPlayerLyricsOrientationChanged(void) {
    landscapeOrientationChanged();
}

__attribute__((constructor)) static void SGRPlayerLandscapeInit(void) {
    if (!SGRedesignedUI() || !phoneLandscapeAvailable()) return;
    dispatch_async(dispatch_get_main_queue(), ^{
        [UIDevice.currentDevice beginGeneratingDeviceOrientationNotifications];
        [NSNotificationCenter.defaultCenter addObserverForName:UIDeviceOrientationDidChangeNotification object:nil
                                                        queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) {
            landscapeOrientationChanged();
        }];
    });
}
