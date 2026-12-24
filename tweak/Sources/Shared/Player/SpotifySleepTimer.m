// Follows Spotify's own sleep timer (the player's menu sheet) with the same Fade out choice and
// curve as the mod's timer. It only reads the timer from the player state; Spotify still pauses.
// A quarter-second check runs while playback or a followed timer needs it. When the timer goes off,
// the lowered gain is held until Spotify pauses, then restored a second later. A canceled timer
// restores the gain at once. When the mod's timer is running, this stands aside.
#import "Core/SGLog.h"
#import "Core/SGFlagForce.h"
#import "Headers/SPTPlayer.h"
#import "Shared/Lyrics/Lyrics.h"
#import "Shared/Player/PlayerState.h"
#import "Shared/Player/SleepTimer.h"
#import "Shared/Player/SpeedPitch.h"

static NSString *const kNativeFadeFlag = @"ios-feature-sleeptimer.enable_fade_out";
static const NSInteger kNativeAtTime = 1, kNativeEndOfTrack = 2;
static const NSTimeInterval kCheckInterval = 0.25;
static const NSTimeInterval kNearEnd = 2;
static const NSTimeInterval kRestoreDelay = 1;
static const NSTimeInterval kWaitForPause = 5;

static NSTimer *sg_nativeTimer;
static NSString *sg_followedKey, *sg_endedKey, *sg_followedTrack;
static NSTimeInterval sg_lastLeft = -1;
static BOOL sg_followed = NO;
static BOOL sg_lowered = NO;
static NSDate *sg_holdEnd;
static BOOL sg_stoodAside = NO;

static NSString *uriOf(id value) {
    if ([value isKindOfClass:NSURL.class]) return [(NSURL *)value absoluteString];
    return [value isKindOfClass:NSString.class] ? value : nil;
}

static void restoreGain(BOOL immediately) {
    sg_lowered = NO;
    if (SGSleepTimerCurrentMode() != SGSleepTimerOff) return;
    if (immediately) {
        SGPlayerSetGain(1);
        return;
    }
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(kRestoreDelay * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (!sg_lowered && !sg_holdEnd && SGSleepTimerCurrentMode() == SGSleepTimerOff) SGPlayerSetGain(1);
    });
}

static void markEnded(NSString *reason) {
    SGLog(@"sleep timer: Spotify's timer up (%@, %.1f s left), holding gain for its pause", reason, sg_lastLeft);
    sg_endedKey = sg_followedKey;
    sg_followedKey = nil;
    sg_followed = NO;
    sg_lastLeft = -1;
    sg_holdEnd = [NSDate dateWithTimeIntervalSinceNow:kWaitForPause];
}

static void follow(SPTPlayerState *state, NSString *key, NSInteger type, NSDate *at) {
    NSString *playing = uriOf(state.track.URI);
    if (![key isEqualToString:sg_followedKey]) {
        sg_followedKey = key;
        sg_followed = YES;
        sg_followedTrack = playing;
        sg_stoodAside = NO;
        SGLog(@"sleep timer: following Spotify's (type %ld), fade %.0f s", (long)type, SGSleepTimerFade());
    }
    if ([SGForcedFlagValue(kNativeFadeFlag) boolValue]) {
        if (!sg_stoodAside) SGLog(@"sleep timer: Spotify's own Fade out flag is on, leaving the fade to Spotify");
        sg_stoodAside = YES;
        if (sg_lowered) restoreGain(YES);
        return;
    }
    if (type == kNativeEndOfTrack && ![playing isEqualToString:sg_followedTrack]) {
        if (sg_lastLeft >= 0 && sg_lastLeft < kNearEnd) {
            markEnded(@"track ended");
            return;
        }
        sg_followedTrack = playing;
    }
    NSTimeInterval left = type == kNativeAtTime && at ? MAX(0, at.timeIntervalSinceNow) : SGSleepTimerTrackLeft(state);
    sg_lastLeft = left;
    if (type == kNativeAtTime && left <= 0) {
        markEnded(@"time came");
        return;
    }
    if (state.isPaused && sg_lowered && left >= 0 && left < kNearEnd) {
        markEnded(@"Spotify paused");
        return;
    }
    NSTimeInterval fade = SGSleepTimerFade();
    double duration = [state respondsToSelector:@selector(duration)] ? state.duration : 0;
    if (type == kNativeEndOfTrack && duration > 0) fade = MIN(fade, duration);
    float gain = left >= 0 ? SGSleepTimerGain(left, fade) : 1;
    if (gain < 1 && !sg_lowered) SGLog(@"sleep timer: fading Spotify's timer over %.0f s, %.1f s left", fade, left);
    if (gain < 1 || sg_lowered) SGPlayerSetGain(gain);
    sg_lowered = gain < 1;
}

static void checkNative(SPTPlayerState *syncState);

static void updateWatch(SPTPlayerState *state) {
    BOOL needed = (state.isPlaying && !state.isPaused) || sg_followed || sg_holdEnd || sg_lowered;
    if (needed == (sg_nativeTimer != nil)) return;
    if (!needed) {
        [sg_nativeTimer invalidate];
        sg_nativeTimer = nil;
        return;
    }
    sg_nativeTimer = [NSTimer timerWithTimeInterval:kCheckInterval repeats:YES block:^(NSTimer *timer) { checkNative(nil); }];
    [NSRunLoop.mainRunLoop addTimer:sg_nativeTimer forMode:NSRunLoopCommonModes];
}

static void checkNative(SPTPlayerState *syncState) {
    id<SPTPlayer> player = SGKaraokePlayer();
    SPTPlayerState *state = [player respondsToSelector:@selector(state)] ? player.state : syncState;
    if (!state) return;
    SPTSleepTimer *timer = [state respondsToSelector:@selector(sleepTimer)] ? state.sleepTimer : nil;
    NSInteger type = [timer respondsToSelector:@selector(type)] ? timer.type : 0;
    NSDate *at = nil;
    if (type == kNativeAtTime && [timer respondsToSelector:@selector(timestamp)]) {
        id stamp = timer.timestamp;
        if ([stamp isKindOfClass:NSDate.class]) at = stamp;
    }
    if (type != kNativeEndOfTrack && !(type == kNativeAtTime && at)) type = 0;
    NSString *key = type ? [NSString stringWithFormat:@"%ld|%.3f", (long)type, at.timeIntervalSince1970] : nil;
    if (!key) sg_endedKey = nil;

    if (sg_holdEnd) {
        if (state.isPaused || sg_holdEnd.timeIntervalSinceNow <= 0) {
            SGLog(@"sleep timer: Spotify's %@, gain restored", state.isPaused ? @"paused" : @"did not pause");
            sg_holdEnd = nil;
            restoreGain(NO);
        }
    } else if (SGSleepTimerCurrentMode() != SGSleepTimerOff) {
        sg_lowered = NO;
        sg_followedKey = nil;
        sg_followed = NO;
    } else if (key && ![key isEqualToString:sg_endedKey]) {
        follow(state, key, type, at);
    } else if (sg_followed) {
        if (!key && sg_lastLeft >= 0 && sg_lastLeft < kNearEnd) {
            markEnded(@"timer cleared near its end");
        } else {
            SGLog(@"sleep timer: Spotify's timer canceled%@", sg_lowered ? @", gain restored" : @"");
            sg_followedKey = nil;
            sg_followed = NO;
            sg_lastLeft = -1;
            if (sg_lowered) restoreGain(YES);
        }
    }
    updateWatch(state);
}

@interface SGSpotifyTimerObserver : NSObject <SGPlayerStateObserver>
@end

@implementation SGSpotifyTimerObserver
- (void)playerStateDidChange:(SPTPlayerState *)state {
    if (state) checkNative(state);
}
@end

__attribute__((constructor)) static void watchSpotifyTimer(void) {
    static SGSpotifyTimerObserver *observer;
    observer = [SGSpotifyTimerObserver new];
    SGAddPlayerStateObserver(observer);
}
