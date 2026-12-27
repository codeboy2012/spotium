// What SGRKaraokeView.m links against, answering the way the phone would for one track playing on a
// clock of the harness's own: the lines are whatever main.m keeps, the position runs from the launch
// line's -at at -rate, and holds at -pauseAt for -holdFor seconds before it runs on.
#import <UIKit/UIKit.h>
#import "Shared/Lyrics/Lyrics.h"
#import "Shared/LyricsSources/LyricsSources.h"
#import "Settings/SGModPage.h"
#import "Shared/Player/PlayerState.h"
#import "Shared/LyricsTranslation/LyricsTranslation.h"

UIColor *SGGreen(void) { return [UIColor colorWithRed:0.12 green:0.84 blue:0.38 alpha:1]; }
UIColor *SGRAccentColor(void) { return nil; }

// PlayerControl is linked through LocalFiles.m; the lyrics harness does not play anything.
id SGPlayerInstance(void) { return nil; }
SPTPlayerState *SGPlayerState(void) { return nil; }

NSString *const SGPlayerTransitionNotification = @"spotifyglass.playerTransition";
NSString *const SGPlayerTransitionEndedNotification = @"spotifyglass.playerTransitionEnded";
CFTimeInterval SGPlayerTransitionEnds(void) { return 0; }

void SGRPlayFeedback(NSInteger feedback) {}
void SGPlayFeedback(NSInteger feedback) {}   // the name it has had since Haptics moved to Shared

// On-device translation is Swift (OnDeviceTranslation.swift), which this Objective-C harness does not
// compile; SGRKaraokeView links against the class for its translation menu. HEAD's LyricsTranslation.m
// still carries its own placeholder, so the harness opts into this stand-in explicitly.
#ifdef HARNESS_STUB_ON_DEVICE_TRANSLATION
@implementation SGOnDeviceTranslation
+ (BOOL)translationAvailable { return NO; }
+ (BOOL)appleIntelligenceAvailable:(NSString *)languageTag { return NO; }
+ (void)translate:(NSArray<NSString *> *)lines to:(NSString *)languageTag
             done:(void (^)(NSArray<NSString *> *lines, NSString *error))done {
    if (done) done(nil, @"On-device translation is not available in the lyrics harness.");
}
+ (void)translateWithAppleIntelligence:(NSArray<NSString *> *)lines to:(NSString *)languageTag song:(NSString *)song
                              progress:(void (^)(NSArray<NSString *> *lines))progress
                                  done:(void (^)(NSArray<NSString *> *lines, NSString *error))done {
    if (done) done(nil, @"On-device translation is not available in the lyrics harness.");
}
@end
#endif
#ifndef HARNESS_SOURCES_CHAIN
NSString *SGLyricsCreditFor(NSString *trackID) { return @"the harness"; }
// -translateTo es: the language the Lyrics page would ask translations for.
NSString *SGLyricsTranslationLanguage(void) { return [NSUserDefaults.standardUserDefaults stringForKey:@"translateTo"]; }
#endif

// The remote-config flags the lyrics sources ask Spotify to hold open; the harness has no flag list.
void SGRegisterFlagForcer(BOOL beatsOverride, id atLaunch, id locked) {}

// The lyrics source chain's other providers, which the imported LRC tests do not ask but link against.
SGLyricsAsk SGBiniLyricsAsk = ^(SGLyricsQuery *query, void (^done)(SGLyricsResult *result)) { done(nil); };
SGLyricsAsk SGMusixmatchAsk = ^(SGLyricsQuery *query, void (^done)(SGLyricsResult *result)) { done(nil); };
SGLyricsAsk SGUnisonAsk = ^(SGLyricsQuery *query, void (^done)(SGLyricsResult *result)) { done(nil); };
SGLyricsAsk SGNetEaseAsk = ^(SGLyricsQuery *query, void (^done)(SGLyricsResult *result)) { done(nil); };
SGLyricsAsk SGLrcLibAsk = ^(SGLyricsQuery *query, void (^done)(SGLyricsResult *result)) { done(nil); };
SGLyricsAsk SGPetitLyricsAsk = ^(SGLyricsQuery *query, void (^done)(SGLyricsResult *result)) { done(nil); };
SGLyricsAsk SGQQMusicAsk = ^(SGLyricsQuery *query, void (^done)(SGLyricsResult *result)) { done(nil); };
SGLyricsAsk SGKuGouAsk = ^(SGLyricsQuery *query, void (^done)(SGLyricsResult *result)) { done(nil); };
SGLyricsAsk SGGeniusAsk = ^(SGLyricsQuery *query, void (^done)(SGLyricsResult *result)) { done(nil); };

// Line meanings: -title and -artist name the track Genius is searched for, and the setting's key
// (-spotifyglass.lyricsMeanings 3) turns them on.
@interface SGHarnessTrack : NSObject
@property (nonatomic, copy) NSString *trackTitle, *artistName;
@property (nonatomic, strong) NSDictionary *metadata;
@end
@implementation SGHarnessTrack
@end
id SGKaraokeTrackFor(NSString *trackID) {
    SGHarnessTrack *track = [SGHarnessTrack new];
    track.trackTitle = [NSUserDefaults.standardUserDefaults stringForKey:@"title"];
    track.artistName = [NSUserDefaults.standardUserDefaults stringForKey:@"artist"];
    return track;
}
SGModRow *SGChoiceRow(NSString *title, NSString *subtitle, NSString *key, NSArray *choices, NSInteger fallback) { return nil; }
SGModRow *SGOptionRow(NSString *title, NSString *subtitle, NSString *key) { return nil; }
SGModRow *SGStatActionRow(NSString *title, NSString *subtitle, NSString *(^value)(void), void (^action)(void)) { return nil; }
SGModSection *SGNotedSection(NSString *title, NSArray<SGModRow *> *rows, NSString *footer) { return nil; }
UIViewController *SGTopController(void) {
    UIWindowScene *scene = (UIWindowScene *)UIApplication.sharedApplication.connectedScenes.anyObject;
    UIViewController *top = scene.windows.firstObject.rootViewController;
    while (top.presentedViewController) top = top.presentedViewController;
    return top;
}

static NSArray<SGKaraokeLine *> *sg_lines;
static double sg_from = -1, sg_rate = 1, sg_pauseAt = -1, sg_holdFor = 0;
static CFTimeInterval sg_since, sg_heldAt;

void SGHarnessStartClock(double at, double rate, double pauseAt, double holdFor) {
    sg_from = at;
    sg_rate = rate;
    sg_pauseAt = pauseAt;
    sg_holdFor = holdFor;
    sg_since = CACurrentMediaTime();
    sg_heldAt = 0;
}

NSString *SGKaraokePlayingTrack(void) { return @"harness"; }
NSArray<SGKaraokeLine *> *SGKaraokeLinesForTrack(NSString *trackID) { return sg_lines; }
void SGKaraokeKeepLines(NSString *trackID, NSArray<SGKaraokeLine *> *lines) { sg_lines = lines; }

NSInteger SGKaraokePositionMs(void) {
    if (sg_from < 0) return -1;
    CFTimeInterval now = CACurrentMediaTime();
    double at = sg_from + (now - sg_since) * 1000 * sg_rate;
    if (sg_pauseAt >= 0 && at >= sg_pauseAt) {
        // Held where it was asked to stop, then on from there as if never stopped.
        if (!sg_heldAt) sg_heldAt = now;
        if (sg_holdFor <= 0 || now - sg_heldAt < sg_holdFor) return (NSInteger)sg_pauseAt;
        SGHarnessStartClock(sg_pauseAt, sg_rate, -1, 0);
        return (NSInteger)sg_pauseAt;
    }
    return (NSInteger)at;
}

double SGKaraokePlaybackSpeed(void) { return sg_from >= 0 ? sg_rate : 1; }

void SGKaraokeSeek(NSInteger ms) { SGHarnessStartClock(ms, sg_rate, -1, 0); }

// The Lyrics page's delay; the harness reads the same key the app stores.
NSInteger SGKaraokeDelayMs(void) {
    return [NSUserDefaults.standardUserDefaults integerForKey:@"spotifyglass.lyricsDelay"];
}
