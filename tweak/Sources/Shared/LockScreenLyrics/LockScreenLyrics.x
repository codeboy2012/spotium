// Spotify's now playing info passes through with the artist swapped for the current line, and a timer
// sends it again each time the line changes. Spotify itself only ever sees its own dictionary back.
//
// The hooks are installed whether or not the switch is on: turning lock-screen lyrics on or off in
// settings applies at once. While off the info passes through untouched and the timer is stopped.
//
// The timer follows the playback rate rather than running from launch: a paused player's line does not
// move, so working it out four times a second only wakes the phone. The lock screen keeps the line it
// was left on until the sound starts again.
#import <MediaPlayer/MediaPlayer.h>
#import "Core/SGCore.h"
#import "LockScreenLyrics.h"
#import "Shared/Lyrics/Lyrics.h"
#import "Shared/LyricsSources/LyricsSources.h"
#import "Shared/LookExtras/SGLookPrefs.h"
#import "Headers/SPTPlayer.h"

static const NSTimeInterval kTick = 0.25;
// Past a line's sung end by this much, with the next line at least this far off, the artist comes back.
// The Lyrics page (CH-LS-06) sets the gap, 4 s unless changed.
static NSInteger breakMs(void) {
    NSInteger seconds = SGInt(SGKeyLockScreenLyricsGap, 4);
    return (NSInteger)MAX(0, MIN(30, seconds)) * 1000;
}
// About what the lock screen's artist row fits before it cuts the text off.
static const NSUInteger kMaxChars = 30;

// Spotify may set the info from any thread; the timer reads it on the main one.
static NSObject *sg_lock;
static NSDictionary *sg_spotifyInfo;
static CFAbsoluteTime sg_spotifyInfoAt;
static NSString *sg_shownLine;
static BOOL sg_resending;
static NSTimer *sg_timer;

static void setTicking(BOOL on);

static BOOL sameLine(NSString *a, NSString *b) {
    return a == b || [a isEqualToString:b];
}

static NSString *textOf(NSArray<SGKaraokeWord *> *words) {
    SGKaraokeLine *line = [SGKaraokeLine new];
    line.words = words;
    return SGKaraokeLineText(line);
}

// A line longer than the artist row holds, split into even pieces rather than a full one and a stub.
// Each piece shows from its first word's estimated start.
static NSArray<NSArray<SGKaraokeWord *> *> *piecesOf(SGKaraokeLine *line) {
    if (!SGFlag(SGKeyLockScreenLyricsSplit, YES)) return @[line.words ?: @[]];
    NSUInteger length = textOf(line.words).length;
    NSUInteger count = MAX((length + kMaxChars - 1) / kMaxChars, 1);
    NSUInteger target = (length + count - 1) / count;
    NSMutableArray<NSArray<SGKaraokeWord *> *> *pieces = [NSMutableArray array];
    NSMutableArray<SGKaraokeWord *> *piece = [NSMutableArray array];
    NSUInteger pieceLength = 0;
    for (SGKaraokeWord *word in line.words) {
        NSUInteger gap = pieceLength && !word.joined ? 1 : 0;
        NSUInteger withWord = pieceLength ? pieceLength + gap + word.text.length : word.text.length;
        if (pieceLength && (withWord > kMaxChars || (withWord > target && pieces.count + 1 < count))) {
            [pieces addObject:piece];
            piece = [NSMutableArray array];
            withWord = word.text.length;
        }
        [piece addObject:word];
        pieceLength = withWord;
    }
    if (piece.count) [pieces addObject:piece];
    return pieces;
}

// Seconds into the track at `now`, run on from what Spotify last reported.
static double elapsedAt(NSDictionary *info, CFAbsoluteTime reportedAt, CFAbsoluteTime now) {
    double rate = [info[MPNowPlayingInfoPropertyPlaybackRate] doubleValue];
    return [info[MPNowPlayingInfoPropertyElapsedPlaybackTime] doubleValue] + rate * (now - reportedAt);
}

// nil between lines and for a track without synced lyrics, plain text included.
static NSString *lineFor(NSDictionary *info, double elapsed) {
    SPTPlayerState *state = [(id<SPTPlayer>)SGKaraokePlayer() state];
    // The player's track can lag behind the now playing info; its lyrics would then be another song's.
    if (![state.track.trackTitle isEqualToString:info[MPMediaItemPropertyTitle]]) return nil;
    NSString *trackID = SGKaraokePlayingTrack();
    NSArray<SGKaraokeLine *> *lines = SGKaraokeLinesForTrack(trackID);
    // A source whose terms require attribution and links is not shown on this surface, which has
    // room only for the lyric line (SpicyLyrics.m).
    if (lines && SGLyricsCreditRequired(SGLyricsCreditFor(trackID))) return nil;
    if (!lines) {
        SGKaraokeRequestLyrics(trackID);
        return nil;
    }
    // Plain text has no line being sung to show.
    if (SGKaraokeLinesTiming(lines) == SGKaraokeTimingNone) return nil;
    NSInteger position = (NSInteger)(elapsed * 1000) - SGKaraokeDelayMs();
    NSInteger index = SGKaraokeLeadLine(lines, position);
    if (index < 0) return nil;
    BOOL nextFarOff = index + 1 == (NSInteger)lines.count || lines[index + 1].start - position > breakMs();
    if (position > SGKaraokeSungEnd(lines[index]) + breakMs() && nextFarOff) return nil;
    NSString *shown = nil;
    for (NSArray<SGKaraokeWord *> *piece in piecesOf(lines[index])) {
        if (!shown || piece.firstObject.start <= position) shown = textOf(piece);
    }
    return shown;
}

static NSDictionary *withLine(NSDictionary *info, NSString *line, double elapsed) {
    NSMutableDictionary *shown = [info mutableCopy];
    shown[MPMediaItemPropertyArtist] = line;
    shown[MPNowPlayingInfoPropertyElapsedPlaybackTime] = @(elapsed);
    return shown;
}

// Spotify's own info with the playback clock brought up to the moment it goes back out.
static NSDictionary *withElapsed(NSDictionary *info, double elapsed) {
    NSMutableDictionary *shown = [info mutableCopy];
    shown[MPNowPlayingInfoPropertyElapsedPlaybackTime] = @(elapsed);
    return shown;
}

// Main thread. Returns Spotify's info ready for the system: the line being sung in place of the
// artist, or Spotify's own info with the clock brought forward when no line shows. Updates
// sg_shownLine and says in `changed` whether tick or a settings change must send the result again.
static NSDictionary *displayInfo(NSDictionary *info, CFAbsoluteTime reportedAt, BOOL *changed) {
    double elapsed = elapsedAt(info, reportedAt, CFAbsoluteTimeGetCurrent());
    NSString *line = lineFor(info, elapsed);
    BOOL differs = !sameLine(line, sg_shownLine);
    sg_shownLine = line;
    if (changed) *changed = differs;
    return line ? withLine(info, line, elapsed) : withElapsed(info, elapsed);
}

// Puts Spotify's own artist back if a lyric line is what the system is showing now.
static void restoreOriginalNowPlaying(void) {
    if (!sg_shownLine) return;
    NSDictionary *info;
    CFAbsoluteTime reportedAt;
    @synchronized (sg_lock) {
        info = sg_spotifyInfo;
        reportedAt = sg_spotifyInfoAt;
    }
    sg_shownLine = nil;
    if (!info[MPNowPlayingInfoPropertyElapsedPlaybackTime]) return;
    double elapsed = elapsedAt(info, reportedAt, CFAbsoluteTimeGetCurrent());
    sg_resending = YES;
    MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo = withElapsed(info, elapsed);
    sg_resending = NO;
}

static void tick(void) {
    if (!SGFlag(SGKeyLockScreenLyrics, NO)) {
        setTicking(NO);
        restoreOriginalNowPlaying();
        return;
    }
    NSDictionary *info;
    CFAbsoluteTime reportedAt;
    @synchronized (sg_lock) {
        info = sg_spotifyInfo;
        reportedAt = sg_spotifyInfoAt;
    }
    if (!info[MPNowPlayingInfoPropertyElapsedPlaybackTime]) return;
    BOOL changed = NO;
    NSDictionary *shown = displayInfo(info, reportedAt, &changed);
    if (!changed) return;
    sg_resending = YES;
    MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo = shown;
    sg_resending = NO;
}

// Main thread, as everything the timer touches is.
static void setTicking(BOOL on) {
    if (on == (sg_timer != nil)) return;
    if (!on) {
        [sg_timer invalidate];
        sg_timer = nil;
        return;
    }
    sg_timer = [NSTimer timerWithTimeInterval:kTick repeats:YES block:^(NSTimer *t) { tick(); }];
    [NSRunLoop.mainRunLoop addTimer:sg_timer forMode:NSRunLoopCommonModes];
}

// Whether the sound is moving. A rate Spotify did not report at all counts as moving: the line would
// stand still either way, and a missing key is no reason to leave the feature switched off for good.
static BOOL playingBy(NSDictionary *info) {
    NSNumber *rate = info[MPNowPlayingInfoPropertyPlaybackRate];
    return !rate || rate.doubleValue > 0;
}

// The settings switch, split toggle and line gap call this when they change: the next line is worked
// out from the info already reported, and turning the switch off puts Spotify's own artist back.
void SGLockScreenLyricsSettingsChanged(void) {
    if (SGDesignedForIPadOnMac()) return;
    void (^apply)(void) = ^{
        if (!SGFlag(SGKeyLockScreenLyrics, NO)) {
            setTicking(NO);
            restoreOriginalNowPlaying();
            return;
        }
        NSDictionary *info;
        CFAbsoluteTime reportedAt;
        @synchronized (sg_lock) {
            info = sg_spotifyInfo;
            reportedAt = sg_spotifyInfoAt;
        }
        if (!info[MPNowPlayingInfoPropertyElapsedPlaybackTime]) return;
        setTicking(playingBy(info));
        BOOL changed = NO;
        NSDictionary *shown = displayInfo(info, reportedAt, &changed);
        if (!changed) return;
        sg_resending = YES;
        MPNowPlayingInfoCenter.defaultCenter.nowPlayingInfo = shown;
        sg_resending = NO;
    };
    if (NSThread.isMainThread) apply();
    else dispatch_async(dispatch_get_main_queue(), apply);
}

%hook MPNowPlayingInfoCenter
- (void)setNowPlayingInfo:(NSDictionary *)info {
    if (sg_resending) {
        %orig;
        return;
    }
    CFAbsoluteTime now = CFAbsoluteTimeGetCurrent();
    @synchronized (sg_lock) {
        sg_spotifyInfo = info;
        sg_spotifyInfoAt = now;
    }
    if (!SGFlag(SGKeyLockScreenLyrics, NO)) {
        // Settings changes stop the timer and restore the artist themselves; if Spotify turns the
        // feature off elsewhere, the next tick sees the switch and does the same.
        if (NSThread.isMainThread) {
            setTicking(NO);
            sg_shownLine = nil;
        }
        %orig;
        return;
    }
    BOOL playing = playingBy(info) && info[MPNowPlayingInfoPropertyElapsedPlaybackTime] != nil;
    // Karaoke's lyrics are main-thread state; off it the info goes out as it is and the next tick adds the line.
    if (!NSThread.isMainThread || !info[MPNowPlayingInfoPropertyElapsedPlaybackTime]) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (!SGFlag(SGKeyLockScreenLyrics, NO)) {
                setTicking(NO);
                sg_shownLine = nil;
                return;
            }
            sg_shownLine = nil;
            setTicking(playing);
        });
        %orig;
        return;
    }
    setTicking(playing);
    %orig(displayInfo(info, now, NULL));
}

- (NSDictionary *)nowPlayingInfo {
    if (!SGFlag(SGKeyLockScreenLyrics, NO)) return %orig;
    NSDictionary *info;
    @synchronized (sg_lock) {
        info = sg_spotifyInfo;
    }
    return info ?: %orig;
}
%end

%ctor {
    if (SGDesignedForIPadOnMac()) {
        SGLog(@"lock screen lyrics: unavailable on Mac");
        return;
    }
    sg_lock = [NSObject new];
    %init;
    // The timer waits for Spotify to report a playing track; nothing before that has a line to show.
    SGLog(@"lock screen lyrics: hooks in place, %@", SGFlag(SGKeyLockScreenLyrics, NO) ? @"on" : @"off");
}
