// What the player harness does not compile: the Kit's hooks (SGRAccent.x, SGRRepaint.x), the rest of
// the player's hooks, the lyrics store and the haptics. Everything here answers the way the phone would
// for one track with lyrics, so the redesign's own code is what is being looked at. The player itself
// is a mock the harness drives: SGRHarnessSetTrack reports a track change to every observer.
#import <UIKit/UIKit.h>
#import "Shared/Lyrics/Lyrics.h"
#import "Shared/Shader/SGShaderMetalView.h"
#import "Shared/LyricsMeanings/Meanings.h"
#import "Shared/LyricsTranslation/LyricsTranslation.h"
#import "Shared/LyricsTranslation/CloudTranslation.h"
#import "Headers/SPTPlayer.h"
#import "Shared/Player/PlayerState.h"

#pragma mark - SGRAccent.x, SGRRepaint.x

UIColor *SGGreen(void) { return [UIColor colorWithRed:0.12 green:0.84 blue:0.38 alpha:1]; }
UIColor *SGRAccentColor(void) { return nil; }
__weak UIView *sgr_nowPlayingRoot = nil;
__weak UIView *sgr_nowPlayingCard = nil;
__weak UIView *sgr_lyricsPageRoot = nil;
__weak UIView *sgr_playlistRoot = nil;

#pragma mark - Shared/Player/PlayerEvents.x

NSString *const SGPlayerTransitionNotification = @"spotifyglass.playerTransition";
NSString *const SGPlayerTransitionEndedNotification = @"spotifyglass.playerTransitionEnded";
CFTimeInterval SGPlayerTransitionEnds(void) { return 0; }

#pragma mark - Shared/Player/PlayerState.x

NSString *SGURIString(id uri) {
    if ([uri isKindOfClass:NSString.class]) return uri;
    if ([uri isKindOfClass:NSURL.class]) return ((NSURL *)uri).absoluteString;
    return nil;
}

// A player that plays what the harness tells it to, reporting on the main thread the way
// Shared/Player/PlayerState.x moves Spotify's reports onto it.
@implementation SPTPlayerTrack
@end
@implementation SPTPlayerOptions
@end
@implementation SPTPlayerState
@end

static NSHashTable *sg_observers;
static SPTPlayerState *sg_state;

void SGAddPlayerStateObserver(id observer) {
    if (!sg_observers) sg_observers = [NSHashTable weakObjectsHashTable];
    [sg_observers addObject:observer];
}
SPTPlayerState *SGPlayerState(void) { return sg_state; }

// `imageURI` is the xlarge picture as Spotify's metadata has it, spotify:image:<40 hex digits>, or nil for
// a track whose metadata names none.
void SGRHarnessSetTrack(NSString *uri, NSString *imageURI, BOOL paused) {
    SPTPlayerTrack *track = [SPTPlayerTrack new];
    [track setValue:uri forKey:@"URI"];
    NSMutableDictionary *metadata = [@{@"title": uri} mutableCopy];
    if (imageURI) {
        // The four sizes share the picture's last 24 digits (out/karaoke-diag.log:174-177 on the phone).
        NSString *hash = [imageURI substringFromIndex:imageURI.length - 24];
        metadata[@"image_xlarge_url"] = imageURI;
        metadata[@"image_large_url"] = imageURI;
        metadata[@"image_url"] = [@"spotify:image:ab67616d00001e02" stringByAppendingString:hash];
        metadata[@"image_small_url"] = [@"spotify:image:ab67616d00004851" stringByAppendingString:hash];
    }
    [track setValue:metadata forKey:@"metadata"];
    SPTPlayerState *state = [SPTPlayerState new];
    [state setValue:track forKey:@"track"];
    [state setValue:@(paused) forKey:@"isPaused"];
    [state setValue:@(!paused) forKey:@"isPlaying"];
    sg_state = state;
    for (id<SGPlayerStateObserver> observer in sg_observers.allObjects) [observer playerStateDidChange:state];
}

#pragma mark - Redesigned/Player/PlayerControls.x

void SGRPlayerVanish(UIView *view) {
    view.alpha = 0;
    view.userInteractionEnabled = NO;
    view.accessibilityElementsHidden = YES;
}

// Landscape lyrics (PlayerLandscape.m) are not compiled in this harness, as its README says.
void SGRPlayerShowLandscape(BOOL show) {}
void SGRPlayerLyricsOrientationChanged(void) {}

#pragma mark - Shared/Haptics

void SGPlayFeedback(NSInteger feedback) {}
void SGPrepareFeedback(NSInteger feedback) {}

#pragma mark - Shared/LyricsSources

NSString *SGLyricsCreditFor(NSString *trackID) { return @"the harness"; }

// LocalLyrics.m is not compiled here; the lyrics view observes this notification.
NSNotificationName const SGImportedLRCDidChangeNotification = @"spotifyglass.harness.lrcDidChange";
NSNotificationName const SGLyricsOrderDidChangeNotification = @"spotifyglass.lyricsOrderDidChange";

#pragma mark - Shared/Lyrics/Romanise.m

NSNotificationName const SGLyricsRomanisedDidChangeNotification = @"spotifyglass.harness.romanisedDidChange";
BOOL SGLyricsLooksJapanese(NSArray<SGKaraokeLine *> *lines) { return NO; }
NSString *SGLyricsRomanised(NSString *text, BOOL japanese) { return nil; }
SGLyricsAlphabet SGLyricsAlphabetShown(void) {
    NSInteger value = [[NSUserDefaults standardUserDefaults] integerForKey:SGKeyLyricsAlphabet];
    return value == SGLyricsAlphabetHangul ? SGLyricsAlphabetHangul : SGLyricsAlphabetLatin;
}
NSString *SGLyricsReading(NSString *text, BOOL japanese, SGLyricsAlphabet alphabet) {
    if (alphabet == SGLyricsAlphabetHangul && japanese) return @"텐조우 데 히카루";
    return japanese ? @"tenjou de hikaru" : nil;
}

#pragma mark - Shared/Shader/SGShaderMetalView (Metal is not compiled here)

@implementation SGShaderMetalView
- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) _statusMessage = @"Shader harness stub";
    return self;
}
- (instancetype)initWithCoder:(NSCoder *)coder {
    self = [super initWithCoder:coder];
    if (self) _statusMessage = @"Shader harness stub";
    return self;
}
- (void)refreshShader {}
- (void)setArtworkImage:(UIImage *)image {}
@end

#pragma mark - Shared/LyricsMeanings and UI

@implementation SGLyricsMeaning
@end

void SGLyricsMeaningsFor(NSString *trackID, NSArray<SGKaraokeLine *> *lines,
                         void (^done)(NSDictionary<NSNumber *, NSArray<SGLyricsMeaning *> *> *byLine)) {
    if (done) done(@{});
}
void SGRShowMeanings(NSString *lineText, NSArray<SGLyricsMeaning *> *meanings) {}
UIViewController *SGTopController(void) { return nil; }

#pragma mark - Shared/LyricsTranslation

NSNotificationName const SGLyricsTranslationsDidChangeNotification = @"spotifyglass.harness.translationsDidChange";
NSString *SGLyricsSongName(NSString *trackID) { return @"the harness"; }
NSString *SGLyricsTranslationTarget(void) { return @"en"; }
void SGLyricsSyncSavedTranslation(NSString *track, NSString *language, NSArray<SGKaraokeLine *> *lines) {}
void SGLyricsSaveTranslation(NSString *track, NSString *language, NSArray<SGKaraokeLine *> *lines) {}

@implementation SGOnDeviceTranslation
+ (BOOL)translationAvailable { return NO; }
+ (BOOL)appleIntelligenceAvailable:(NSString *)languageTag { return NO; }
+ (void)translate:(NSArray<NSString *> *)lines to:(NSString *)languageTag
             done:(void (^)(NSArray<NSString *> *lines, NSString *error))done {
    if (done) done(nil, @"On-device translation is not available in the player harness.");
}
+ (void)translateWithAppleIntelligence:(NSArray<NSString *> *)lines to:(NSString *)languageTag song:(NSString *)song
                              progress:(void (^)(NSArray<NSString *> *lines))progress
                                  done:(void (^)(NSArray<NSString *> *lines, NSString *error))done {
    if (done) done(nil, @"On-device translation is not available in the player harness.");
}
@end

NSInteger SGTranslatorChoice(void) { return 1; }
NSString *SGCloudProviderName(void) { return @"harness"; }
BOOL SGCloudProviderNeedsKey(void) { return NO; }
BOOL SGCloudHasKey(void) { return NO; }
void SGLyricsTranslateWithCloud(NSString *trackID, NSArray<SGKaraokeLine *> *lines, NSString *languageTag,
                                void (^done)(NSArray<NSString *> *translations, NSString *error)) {
    if (done) done(nil, @"Cloud translation is not available in the player harness.");
}
void SGLyricsTranslateWithPublic(NSString *trackID, NSArray<SGKaraokeLine *> *lines, NSString *languageTag,
                                 void (^done)(NSArray<NSString *> *translations, NSString *error)) {
    if (done) done(nil, @"Public translation is not available in the player harness.");
}

// Lyrics awake, hold speed, the video chip and credit lookups are not part of the player layout mock.
void SGLyricsAwakeSetOwner(id owner, BOOL open) {}
void SGHoldSpeedCancel(void) {}
BOOL SGApplyHideSwitchToVideo(UIView *root, BOOL hide) { return NO; }
BOOL SGLyricsCreditRequired(NSString *credit) { return NO; }
NSArray *SGLyricsCreditLinks(NSString *text) { return nil; }

#pragma mark - Shared/Lyrics/KaraokeSource.x

static NSArray<SGKaraokeLine *> *sg_lines;
static NSString *sg_track = @"harness";
static NSInteger sg_position;
static CFTimeInterval sg_started;

NSString *SGKaraokePlayingTrack(void) { return sg_track; }
NSArray<SGKaraokeLine *> *SGKaraokeLinesForTrack(NSString *trackID) { return sg_lines; }
void SGKaraokeKeepLines(NSString *trackID, NSArray<SGKaraokeLine *> *lines) { sg_lines = lines; }
void SGKaraokeRequestLyrics(NSString *trackID) {}
id SGKaraokePlayer(void) { return nil; }
SPTPlayerTrack *SGKaraokeTrackFor(NSString *trackID) { return nil; }
void SGKaraokeRememberTrack(SPTPlayerTrack *track) {}

// The song runs on from the moment the harness started it, so the sweep is alive in a screenshot.
NSInteger SGKaraokePositionMs(void) {
    if (!sg_started) return sg_position;
    return sg_position + (NSInteger)((CACurrentMediaTime() - sg_started) * 1000);
}
// The harness has no per-output delay setting; the production getter lives in KaraokeSource.x.
NSInteger SGKaraokeDelayMs(void) { return 0; }
double SGKaraokePlaybackSpeed(void) { return 1; }
void SGKaraokeSeek(NSInteger ms) {
    sg_position = ms;
    sg_started = CACurrentMediaTime();
}
void SGRHarnessPlayFrom(NSInteger ms) { SGKaraokeSeek(ms); }
