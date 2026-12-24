// The sleep timer (SleepTimer.h), written for Spotium. A quarter-second check fades the output near
// the end and pauses when the timer is up. End-of-album finds the last context track from the
// player's future tracks, ignoring hand-queued tracks and autoplay.
#import "Core/SGLog.h"
#import "Core/SGPrefs.h"
#import "Headers/SPTPlayer.h"
#import "Shared/Lyrics/Lyrics.h"
#import "Shared/Player/PlayerState.h"
#import "Shared/Player/SpeedPitch.h"
#import "Shared/Player/SleepTimer.h"

static const NSTimeInterval kCheckInterval = 0.25;
static const NSTimeInterval kStopBeforeEnd = 0.5;
static const float kFadeDepthDb = 60;
static const NSTimeInterval kFadeSeconds[] = {0, 10, 30, 60, 120};
static const NSInteger kDefaultFade = 2;   // 30 s
static const NSTimeInterval kRestoreDelay = 1;

static SGSleepTimerMode sg_mode;
static NSDate *sg_endDate;
static NSString *sg_trackURI, *sg_contextURI;
static NSTimer *sg_checkTimer;
static BOOL sg_loggedFade;

NSArray<NSString *> *SGSleepTimerFadeNames(void) {
    return @[@"Off", @"10 s", @"30 s", @"1 minute", @"2 minutes"];
}

NSInteger SGSleepTimerFadeChoice(void) {
    NSInteger choice = SGInt(SGKeySleepTimerFade, kDefaultFade);
    NSInteger count = (NSInteger)(sizeof kFadeSeconds / sizeof *kFadeSeconds);
    return choice >= 0 && choice < count ? choice : kDefaultFade;
}

NSTimeInterval SGSleepTimerFade(void) {
    return kFadeSeconds[SGSleepTimerFadeChoice()];
}

SGSleepTimerMode SGSleepTimerCurrentMode(void) {
    return sg_mode;
}

NSDate *SGSleepTimerEnd(void) {
    return sg_mode == SGSleepTimerAtTime ? sg_endDate : nil;
}

float SGSleepTimerGain(NSTimeInterval left, NSTimeInterval fade) {
    if (fade <= 0 || left >= fade) return 1;
    double progress = 1 - MAX(left, 0) / fade;
    return powf(10, -(kFadeDepthDb / 20.0f) * (float)progress);
}

static NSString *uriOf(id value) {
    if ([value isKindOfClass:NSURL.class]) return [(NSURL *)value absoluteString];
    return [value isKindOfClass:NSString.class] ? value : nil;
}

static BOOL metadataTrue(SPTPlayerTrack *track, NSString *key) {
    NSDictionary *metadata = [track respondsToSelector:@selector(metadata)] ? track.metadata : nil;
    if (![metadata isKindOfClass:NSDictionary.class]) return NO;
    id value = metadata[key];
    return [value isKindOfClass:NSString.class] && [value isEqualToString:@"true"];
}

static NSString *trackProvider(SPTPlayerTrack *track) {
    if (![track respondsToSelector:@selector(provider)]) return nil;
    id provider = track.provider;
    return [provider isKindOfClass:NSString.class] ? provider : nil;
}

static BOOL fromAutoplay(SPTPlayerTrack *track) {
    return [trackProvider(track) isEqualToString:@"autoplay"] || metadataTrue(track, @"autoplay.is_autoplay");
}

static BOOL isContextTrack(id object) {
    if (![object isKindOfClass:NSClassFromString(@"SPTPlayerTrack")]) return NO;
    SPTPlayerTrack *track = object;
    if (!uriOf(track.URI)) return NO;
    if ([trackProvider(track) isEqualToString:@"queue"]) return NO;
    return !metadataTrue(track, @"is_queued") && !fromAutoplay(track);
}

BOOL SGSleepTimerOnLastOfContext(SPTPlayerState *state) {
    id future = [state respondsToSelector:@selector(future)] ? state.future : nil;
    SPTPlayerTrack *next = nil;
    for (id track in [future isKindOfClass:NSArray.class] ? future : @[]) {
        if (isContextTrack(track)) { next = track; break; }
    }
    if (!next || !state.options.repeatingContext) return next == nil;
    NSString *nextURI = uriOf(next.URI);
    if ([nextURI isEqualToString:uriOf(state.track.URI)]) return YES;
    id past = [state respondsToSelector:@selector(reverse)] ? state.reverse : nil;
    for (id track in [past isKindOfClass:NSArray.class] ? past : @[]) {
        if ([track isKindOfClass:NSClassFromString(@"SPTPlayerTrack")] && [uriOf([(SPTPlayerTrack *)track URI]) isEqualToString:nextURI]) return YES;
    }
    return NO;
}

NSTimeInterval SGSleepTimerTrackLeft(SPTPlayerState *state) {
    double duration = [state respondsToSelector:@selector(duration)] ? state.duration : 0;
    if (duration <= 0) return -1;
    id<SPTPlayer> player = SGKaraokePlayer();
    SPTPlayerState *live = player.state ?: state;
    double position = [live respondsToSelector:@selector(position)] ? live.position : 0;
    if (position < 0) return -1;
    return MAX(0, duration - position);
}

static void stopTimer(void) {
    [sg_checkTimer invalidate];
    sg_checkTimer = nil;
    sg_mode = SGSleepTimerOff;
    sg_endDate = nil;
    sg_trackURI = nil;
    sg_contextURI = nil;
    sg_loggedFade = NO;
}

// Seconds until the pause, -1 when not yet in sight, 0 to pause now.
static NSTimeInterval secondsLeft(SPTPlayerState *state) {
    if (sg_mode == SGSleepTimerAtTime) return MAX(0, sg_endDate.timeIntervalSinceNow);
    if (!state) return -1;
    NSString *playing = uriOf(state.track.URI);
    if (sg_mode == SGSleepTimerEndOfTrack) {
        if (![playing isEqualToString:sg_trackURI]) return 0;
        return SGSleepTimerTrackLeft(state);
    }
    if (sg_mode == SGSleepTimerEndOfAlbum) {
        NSString *context = uriOf(state.contextURI);
        if (![context isEqualToString:sg_contextURI] || fromAutoplay(state.track)) return 0;
        return SGSleepTimerOnLastOfContext(state) ? SGSleepTimerTrackLeft(state) : -1;
    }
    return -1;
}

static void check(void) {
    if (sg_mode == SGSleepTimerOff) return;
    id<SPTPlayer> player = SGKaraokePlayer();
    SPTPlayerState *state = [player respondsToSelector:@selector(state)] ? player.state : nil;
    if (sg_mode != SGSleepTimerAtTime && !state) return;
    NSTimeInterval left = secondsLeft(state);
    BOOL up = sg_mode == SGSleepTimerAtTime ? (sg_endDate && left <= 0) : (left >= 0 && left < kStopBeforeEnd);
    if (!up) {
        NSTimeInterval fade = SGSleepTimerFade();
        double duration = [state respondsToSelector:@selector(duration)] ? state.duration : 0;
        if (sg_mode != SGSleepTimerAtTime && duration > 0) fade = MIN(fade, duration);
        float gain = left >= 0 ? SGSleepTimerGain(left, fade) : 1;
        if (gain < 1 && !sg_loggedFade) {
            sg_loggedFade = YES;
            SGLog(@"sleep timer: fading over %.0f s, %.1f s left (mode %ld)", fade, left, (long)sg_mode);
        }
        SGPlayerSetGain(gain);
        return;
    }
    SGSleepTimerMode finished = sg_mode;
    stopTimer();
    if (state && !state.isPaused && [player respondsToSelector:@selector(pause:)]) [player pause:nil];
    SGLog(@"sleep timer: up (mode %ld), paused", (long)finished);
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(kRestoreDelay * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (sg_mode == SGSleepTimerOff) SGPlayerSetGain(1);
    });
}

void SGSetSleepTimer(SGSleepTimerMode mode, NSTimeInterval seconds) {
    stopTimer();
    if (mode == SGSleepTimerOff || (mode == SGSleepTimerAtTime && seconds <= 0)) {
        SGPlayerSetGain(1);
        return;
    }
    id<SPTPlayer> player = SGKaraokePlayer();
    SPTPlayerState *state = [player respondsToSelector:@selector(state)] ? player.state : nil;
    sg_mode = mode;
    if (mode == SGSleepTimerAtTime) sg_endDate = [NSDate dateWithTimeIntervalSinceNow:seconds];
    sg_trackURI = uriOf(state.track.URI);
    sg_contextURI = uriOf(state.contextURI);
    SGLog(@"sleep timer: set (mode %ld, %.0f s), fade %.0f s", (long)mode, seconds, SGSleepTimerFade());
    sg_checkTimer = [NSTimer timerWithTimeInterval:kCheckInterval repeats:YES block:^(NSTimer *timer) { check(); }];
    [NSRunLoop.mainRunLoop addTimer:sg_checkTimer forMode:NSRunLoopCommonModes];
    check();
}

void SGSleepTimerAdd(NSTimeInterval seconds) {
    NSDate *end = SGSleepTimerEnd();
    NSTimeInterval remaining = end && end.timeIntervalSinceNow > 0 ? end.timeIntervalSinceNow : 0;
    SGSetSleepTimer(SGSleepTimerAtTime, remaining + seconds);
}
