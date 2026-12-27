// AMLL TTML DB (github.com/amll-dev/amll-ttml-db, CC0): a small volunteer collection of lyrics
// timed by the word, asked through its own API (amll.dev/en/reference/http-api) by Spotify's track
// id alone, so nothing but that id is sent and no name is needed. The TTML is read by SGTTML.m.
// Most tracks are not in it, so a miss is remembered.
//
// Adapted for Spotium from Vitrine (github.com/My-Name-Is-Jeff/vitrine, GPL-3.0):
// Shared/LyricsSources/AMLL.m.
#import "Core/SGCore.h"
#import "LyricsSources.h"

static NSString *const kAPI = @"https://api.amll.dev/v1/lyrics/get";
// The files name no song length, and are timed against whichever release their maker had: lines that
// run this far past the track's end are another cut.
static const NSInteger kLengthSlack = 4;
// As long as the API lets its own 404 be cached.
static const NSTimeInterval kMissKept = 3600;
static const NSUInteger kKeptMisses = 200;

// When each track was last found missing. Main queue.
static NSMutableDictionary<NSString *, NSDate *> *misses(void) {
    static NSMutableDictionary<NSString *, NSDate *> *kept;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ kept = [NSMutableDictionary dictionary]; });
    return kept;
}

void SGAMLLForget(NSString *trackID) {
    void (^clear)(void) = ^{
        if (trackID.length) [misses() removeObjectForKey:trackID];
        else [misses() removeAllObjects];
    };
    if (NSThread.isMainThread) clear();
    else dispatch_async(dispatch_get_main_queue(), clear);
}

// The reply as a result, nil when it holds no lines the page can show or they do not fit the track.
static SGLyricsResult *resultFor(id root, NSInteger seconds) {
    id data = [root isKindOfClass:NSDictionary.class] ? root[@"data"] : nil;
    NSArray<SGKaraokeLine *> *lines = SGTTMLLines([data isKindOfClass:NSDictionary.class] ? data[@"lyrics"] : nil);
    if (!lines) return nil;
    NSInteger end = [[lines valueForKeyPath:@"@max.end"] integerValue];
    if (seconds > 0 && end > (seconds + kLengthSlack) * 1000) {
        SGLog(@"amll: lines run to %lds, the track is %lds", (long)(end / 1000), (long)seconds);
        return nil;
    }
    SGLyricsResult *result = [SGLyricsResult new];
    result.synced = YES;
    result.wordTimed = SGKaraokeLinesTiming(lines) == SGKaraokeTimingWords;
    result.karaokeLines = lines;
    NSArray<NSNumber *> *starts;
    NSArray<NSString *> *texts;
    SGLyricsPageLines(lines, &starts, &texts);
    result.starts = starts;
    result.texts = texts;
    return result;
}

SGLyricsAsk SGAMLLAsk = ^(SGLyricsQuery *query, void (^done)(SGLyricsResult *result)) {
    NSString *trackID = query.trackID;
    NSDate *missed = [misses() objectForKey:trackID];
    if (!SGLyricsIsSpotifyID(trackID) || (missed && -missed.timeIntervalSinceNow < kMissKept)) {
        done(nil);
        return;
    }
    NSInteger seconds = query.seconds;
    SGLyricsGetJSONReply(SGLyricsURL(kAPI, @{@"spotifyId": trackID}), nil, ^(id root, NSHTTPURLResponse *reply) {
        // The TTML is read off the main queue, as the other sources' is.
        dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
            SGLyricsResult *result = reply.statusCode == 200 ? resultFor(root, seconds) : nil;
            dispatch_async(dispatch_get_main_queue(), ^{
                // Only an answer is kept as a miss: a request lost or refused is asked again.
                if (!result && (reply.statusCode == 404 || (reply.statusCode == 200 && root))) {
                    if (misses().count >= kKeptMisses) [misses() removeAllObjects];
                    [misses() setObject:NSDate.date forKey:trackID];
                }
                SGLog(@"amll: %@", result ? [NSString stringWithFormat:@"has %lu lines", (unsigned long)result.karaokeLines.count]
                      : [NSString stringWithFormat:@"gave nothing (%ld)", (long)reply.statusCode]);
                done(result);
            });
        });
    });
};
