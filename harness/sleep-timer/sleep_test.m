#import <Foundation/Foundation.h>
#import "Headers/SPTPlayer.h"
#import "Shared/Player/PlayerState.h"
#import "Shared/Player/SleepTimer.h"

// Test stand-ins for the player state the timer reads and the output gain it sets.
@interface SPTPlayerTrack ()
@property (nonatomic, readwrite, copy) id URI;
@property (nonatomic, readwrite, copy) id artistURI;
@property (nonatomic, readwrite, copy) NSString *artistName, *trackTitle;
@property (nonatomic, readwrite, copy) NSDictionary<NSString *, NSString *> *metadata;
@property (nonatomic, readwrite, copy) id provider;
@end
@implementation SPTPlayerTrack
@end

@interface SPTPlayerOptions ()
@property (nonatomic, readwrite) BOOL shufflingContext, repeatingContext, repeatingTrack;
@end
@implementation SPTPlayerOptions
@end

@interface SPTSleepTimer ()
@property (nonatomic, readwrite) NSInteger type;
@property (nonatomic, readwrite, copy) NSDate *timestamp;
@end
@implementation SPTSleepTimer
@end

@interface SPTPlayerState ()
@property (nonatomic, readwrite) SPTPlayerTrack *track;
@property (nonatomic, readwrite) id contextURI;
@property (nonatomic, readwrite) SPTPlayerOptions *options;
@property (nonatomic, readwrite) BOOL isPaused, isPlaying, isLoading;
@property (nonatomic, readwrite) double position, positionAsOfTimestamp, duration;
@property (nonatomic, readwrite) NSArray *future, *reverse;
@property (nonatomic, readwrite) SPTSleepTimer *sleepTimer;
@end
@implementation SPTPlayerState
@end

static SPTPlayerState *sg_testState;
static BOOL sg_testPaused;
static float sg_lastGain;
static NSMutableArray *sg_testObservers;
static NSMutableArray<NSNumber *> *sg_gainLog;

@interface SGTestPlayer : NSObject <SPTPlayer>
@end
@implementation SGTestPlayer
- (SPTPlayerState *)state { return sg_testState; }
- (void)pause:(id)options { sg_testPaused = YES; if (sg_testState) sg_testState.isPaused = YES; }
- (void)resume:(id)options {}
- (void)skipToNextTrack {}
- (void)seekTo:(double)seconds {}
- (void)addPlayerObserver:(id)observer {}
- (id)skipToNextTrackWithOptions:(id)options { return nil; }
- (id)skipToPreviousTrackWithOptions:(id)options { return nil; }
- (id)skipToNextTrackWithOptions:(id)options track:(SPTPlayerTrack *)track { return nil; }
- (id)setShufflingContext:(BOOL)on { return nil; }
- (id)setRepeatingContext:(BOOL)on { return nil; }
- (id)setRepeatingTrack:(BOOL)on { return nil; }
@end
static SGTestPlayer *sg_testPlayer;

id SGKaraokePlayer(void) { return sg_testPlayer; }
void SGPlayerSetGain(float gain) { sg_lastGain = gain; [sg_gainLog addObject:@(gain)]; }
id SGForcedFlagValue(NSString *key) { return nil; }
void SGAddPlayerStateObserver(id observer) { if (!sg_testObservers) sg_testObservers = [NSMutableArray array]; [sg_testObservers addObject:observer]; }

static int failures = 0;
#define CHECK(cond, ...) do { if (!(cond)) { failures++; NSLog(@"FAIL: " __VA_ARGS__); } else { NSLog(@"ok: " __VA_ARGS__); } } while (0)

static SPTPlayerTrack *track(NSString *uri, NSString *provider, BOOL queued, BOOL autoplay) {
    SPTPlayerTrack *t = [SPTPlayerTrack new];
    t.URI = uri;
    t.trackTitle = uri;
    if (provider) t.provider = provider;
    NSMutableDictionary *meta = [NSMutableDictionary dictionary];
    if (queued) meta[@"is_queued"] = @"true";
    if (autoplay) meta[@"autoplay.is_autoplay"] = @"true";
    t.metadata = meta;
    return t;
}

static SPTPlayerState *state(NSString *current, NSString *context, NSArray *future, double duration, double position) {
    SPTPlayerState *s = [SPTPlayerState new];
    s.track = track(current, nil, NO, NO);
    s.contextURI = context;
    s.options = [SPTPlayerOptions new];
    s.future = future ?: @[];
    s.reverse = @[];
    s.duration = duration;
    s.position = position;
    s.isPlaying = YES;
    s.isPaused = NO;
    return s;
}

static void runLoop(double seconds) {
    [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:seconds]];
}

int main(void) {
    @autoreleasepool {
        sg_gainLog = [NSMutableArray array];
        sg_testPlayer = [SGTestPlayer new];
        [NSUserDefaults.standardUserDefaults removeObjectForKey:SGKeySleepTimerFade];

        // Fade curve: untouched before the fade, 60 dB down at the pause, smooth in between.
        CHECK(SGSleepTimerGain(31, 30) == 1, @"gain is 1 before the fade");
        CHECK(SGSleepTimerGain(30, 30) == 1, @"gain is 1 at the start of the fade");
        float mid = SGSleepTimerGain(15, 30);
        CHECK(fabsf(mid - 0.0316228f) < 0.0002f, @"gain is 30 dB down at half fade (%.5f)", mid);
        CHECK(fabsf(SGSleepTimerGain(0, 30) - 0.001f) < 0.00001f, @"gain is 60 dB down at the pause (%.5f)", SGSleepTimerGain(0, 30));
        CHECK(SGSleepTimerGain(1, 0) == 1, @"gain is 1 with fade off");
        CHECK(SGSleepTimerFadeNames().count == 5 && SGSleepTimerFade() == 30, @"default fade is 30 s (%@)", SGSleepTimerFadeNames());

        // Track time left and end-of-context checks.
        SPTPlayerState *s = state(@"spotify:track:a", @"spotify:album:ctx", @[track(@"spotify:track:b", nil, NO, NO)], 100, 40);
        CHECK(fabs(SGSleepTimerTrackLeft(s) - 60) < 0.01, @"track left is duration minus position (%.1f)", SGSleepTimerTrackLeft(s));
        CHECK(!SGSleepTimerOnLastOfContext(s), @"next context track means not last");
        s.future = @[track(@"spotify:track:q", @"queue", YES, NO), track(@"spotify:track:z", @"autoplay", NO, YES)];
        CHECK(SGSleepTimerOnLastOfContext(s), @"queued and autoplay tracks do not count as context");
        s.future = @[track(@"spotify:track:a", nil, NO, NO)];
        s.options.repeatingContext = YES;
        CHECK(SGSleepTimerOnLastOfContext(s), @"repeating context can wrap to this track");
        s.options.repeatingContext = NO;
        CHECK(!SGSleepTimerOnLastOfContext(s), @"a following track remains when not repeating");

        // At-time timer, add, cancel.
        sg_testState = state(@"spotify:track:a", @"spotify:album:ctx", @[], 100, 40);
        SGSetSleepTimer(SGSleepTimerAtTime, 1800);
        CHECK(SGSleepTimerCurrentMode() == SGSleepTimerAtTime, @"at-time mode is set");
        NSDate *end = SGSleepTimerEnd();
        CHECK(end && fabs(end.timeIntervalSinceNow - 1800) < 2, @"at-time end is 30 minutes away");
        CHECK(sg_lastGain == 1, @"gain stays 1 far from the pause");
        SGSleepTimerAdd(900);
        CHECK(fabs(SGSleepTimerEnd().timeIntervalSinceNow - 2700) < 3, @"add extends the at-time timer");
        SGSetSleepTimer(SGSleepTimerOff, 0);
        CHECK(SGSleepTimerCurrentMode() == SGSleepTimerOff && SGSleepTimerEnd() == nil, @"cancel clears the timer");
        CHECK(sg_lastGain == 1, @"cancel restores gain");

        // End of track: fades near the end, pauses just before the end.
        sg_testState = state(@"spotify:track:a", @"spotify:album:ctx", @[track(@"spotify:track:b", nil, NO, NO)], 20, 10);
        SGSetSleepTimer(SGSleepTimerEndOfTrack, 0);
        CHECK(SGSleepTimerCurrentMode() == SGSleepTimerEndOfTrack, @"end-of-track mode is set");
        // 10 s left and a 20 s fade: gain is lower than 1.
        CHECK(sg_lastGain < 1, @"end-of-track applies the capped fade (gain %.4f)", sg_lastGain);
        sg_testState.position = 19.7;
        runLoop(0.35);
        CHECK(sg_testPaused, @"end-of-track pauses just before the end");
        CHECK(SGSleepTimerCurrentMode() == SGSleepTimerOff, @"end-of-track clears after pausing");
        runLoop(1.1);
        CHECK(sg_lastGain == 1, @"gain is restored a second after the pause (%.3f)", sg_lastGain);

        // Changing tracks presses end-of-track immediately when the old track ended near its end.
        sg_testPaused = NO;
        sg_testState = state(@"spotify:track:a", @"spotify:album:ctx", @[track(@"spotify:track:b", nil, NO, NO)], 20, 19.0);
        SGSetSleepTimer(SGSleepTimerEndOfTrack, 0);
        sg_testState = state(@"spotify:track:b", @"spotify:album:ctx", @[], 180, 5);
        runLoop(0.35);
        CHECK(sg_testPaused, @"next track after an end-of-track timer pauses");
        CHECK(SGSleepTimerCurrentMode() == SGSleepTimerOff, @"end-of-track timer clears after track change");

        // End of album does not pause while context tracks remain; it pauses on the last.
        sg_testPaused = NO;
        sg_testState = state(@"spotify:track:a", @"spotify:album:ctx", @[track(@"spotify:track:b", nil, NO, NO)], 20, 10);
        SGSetSleepTimer(SGSleepTimerEndOfAlbum, 0);
        runLoop(0.35);
        CHECK(!sg_testPaused && SGSleepTimerCurrentMode() == SGSleepTimerEndOfAlbum, @"end-of-album waits while a context track follows");
        sg_testState = state(@"spotify:track:b", @"spotify:album:ctx", @[], 20, 19.7);
        runLoop(0.35);
        CHECK(sg_testPaused, @"end-of-album pauses near the end of the last context track");
        CHECK(SGSleepTimerCurrentMode() == SGSleepTimerOff, @"end-of-album clears after pausing");

        // Spotify's own timer fade-following through the player state observer.
        runLoop(1.1);
        SGSetSleepTimer(SGSleepTimerOff, 0);
        CHECK(sg_testObservers.count > 0, @"native timer observer registered");
        for (id observer in sg_testObservers) {
            SPTPlayerState *native = state(@"spotify:track:n", @"spotify:album:n", @[], 200, 10);
            SPTSleepTimer *timer = [SPTSleepTimer new];
            timer.type = 1;
            timer.timestamp = [NSDate dateWithTimeIntervalSinceNow:5];
            native.sleepTimer = timer;
            sg_testState = native;
            [observer playerStateDidChange:native];
            CHECK(sg_lastGain > 0.001 && sg_lastGain < 0.01, @"Spotify's at-time timer fades near its end (gain %.5f)", sg_lastGain);
            timer.timestamp = [NSDate dateWithTimeIntervalSinceNow:300];
            [observer playerStateDidChange:native];
            CHECK(sg_lastGain == 1, @"Spotify's timer restored gain when moved later (%.3f)", sg_lastGain);
            break;
        }

        NSLog(@"Sleep timer tests: %d failures", failures);
        return failures ? 1 : 0;
    }
}
