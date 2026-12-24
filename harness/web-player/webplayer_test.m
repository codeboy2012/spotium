// Runs the Web Player second-screen model, HTTP server, lyrics payload and player control tests on
// the booted iOS simulator. Real loopback HTTP requests exercise the page, state, artwork and
// control routes plus security headers; the model is driven with synthetic lyrics/artwork; the
// transport controls talk to a fake player.
#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <math.h>
#import <string.h>
#import "Shared/WebPlayer/WebPlayerInternal.h"
#import "Shared/Player/PlayerControl.h"
#import "Shared/Player/PlayerState.h"
#import "Core/SGPrefs.h"
#import "Headers/SPTPlayer.h"
#import "SpotiumCloudflareTunnel.h"

#pragma mark - fake tunnel engine

// The ObjC tunnel state machine runs against this fake C engine. The real Rust engine is linked
// and run in the separate tunnel_sim_test on the simulator and in the host tunnel_cli test.
static struct {
    SGCloudflareTunnelCallback callback;
    void *context;
    uint16_t port;
    BOOL stopped, released, terminal;
} sg_fake[8];
static int sg_fakeCount = 0;

static void fakeReset(void) {
    memset(sg_fake, 0, sizeof sg_fake);
    sg_fakeCount = 0;
}
static SGCloudflareTunnelHandle *fakeHandle(int index) { return (SGCloudflareTunnelHandle *)(intptr_t)(index + 1); }
static int fakeIndex(SGCloudflareTunnelHandle *handle) { return (int)(intptr_t)handle - 1; }

SGCloudflareTunnelHandle *SGCloudflareTunnelStart(uint16_t port, SGCloudflareTunnelCallback callback, void *context) {
    if (sg_fakeCount >= 8 || !callback) return NULL;
    int index = sg_fakeCount++;
    sg_fake[index].callback = callback;
    sg_fake[index].context = context;
    sg_fake[index].port = port;
    return fakeHandle(index);
}

void SGCloudflareTunnelStop(SGCloudflareTunnelHandle *handle) {
    int index = fakeIndex(handle);
    if (index >= 0 && index < sg_fakeCount) sg_fake[index].stopped = YES;
}

void SGCloudflareTunnelRelease(SGCloudflareTunnelHandle *handle) {
    int index = fakeIndex(handle);
    if (index >= 0 && index < sg_fakeCount) sg_fake[index].released = YES;
}

static void fakeEmit(int index, int event, NSString *url, NSString *detail) {
    if (index < 0 || index >= sg_fakeCount || !sg_fake[index].callback || sg_fake[index].terminal) return;
    SGCloudflareTunnelCallback callback = sg_fake[index].callback;
    void *context = sg_fake[index].context;
    if (event == SGCloudflareTunnelEventFailed || event == SGCloudflareTunnelEventStopped) {
        sg_fake[index].terminal = YES;
        sg_fake[index].callback = NULL;
    }
    callback(context, event, url.UTF8String, detail.UTF8String);
}

static int failures = 0;
static int checks = 0;

#define CHECK(condition, ...) do { \
    checks++; \
    if (!(condition)) { failures++; NSLog(@"FAIL: " __VA_ARGS__); } \
} while (0)

static BOOL pumpUntil(BOOL (^condition)(void), NSTimeInterval timeout) {
    NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:timeout];
    while (!condition() && deadline.timeIntervalSinceNow > 0) {
        [[NSRunLoop currentRunLoop] runMode:NSDefaultRunLoopMode beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.01]];
    }
    return condition();
}

static NSDictionary *httpRequest(NSString *method, NSString *urlString, NSDictionary<NSString *, NSString *> *headers, NSData *body) {
    NSURL *url = [NSURL URLWithString:urlString];
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:url cachePolicy:NSURLRequestReloadIgnoringLocalCacheData timeoutInterval:6];
    request.HTTPMethod = method;
    for (NSString *key in headers) [request setValue:headers[key] forHTTPHeaderField:key];
    request.HTTPBody = body;
    __block NSData *responseData = nil;
    __block NSHTTPURLResponse *response = nil;
    __block NSError *responseError = nil;
    __block BOOL finished = NO;
    NSURLSessionDataTask *task = [NSURLSession.sharedSession dataTaskWithRequest:request completionHandler:^(NSData *data, NSURLResponse *resp, NSError *error) {
        responseData = data;
        response = (NSHTTPURLResponse *)resp;
        responseError = error;
        finished = YES;
    }];
    [task resume];
    NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:8];
    while (!finished && deadline.timeIntervalSinceNow > 0) {
        [[NSRunLoop currentRunLoop] runMode:NSDefaultRunLoopMode beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.01]];
    }
    if (!finished) {
        [task cancel];
        return @{@"status": @0, @"error": @"timeout"};
    }
    if (responseError || !response) return @{@"status": @0, @"error": responseError.localizedDescription ?: @"no response"};
    return @{@"status": @(response.statusCode), @"headers": response.allHeaderFields ?: @{}, @"body": responseData ?: [NSData data]};
}

static id jsonBody(NSDictionary *response) {
    NSData *data = response[@"body"];
    if (![data isKindOfClass:NSData.class] || !data.length) return nil;
    return [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
}

#pragma mark - fake player

@interface SGTestState : NSObject
@property (nonatomic) BOOL isPaused, isPlaying;
@end
@implementation SGTestState
@end

@interface SGTestPlayer : NSObject {
@public
    BOOL repeatContextFlag;
    BOOL repeatTrackFlag;
}
@property (nonatomic, strong) SGTestState *playerState;
@property (nonatomic, copy) NSString *lastCommand;
@property (nonatomic, copy) NSString *playedURI;
@property (nonatomic) double lastSeek;
@property (nonatomic) BOOL shuffling;
@end
@implementation SGTestPlayer
- (id)state { return self.playerState; }
- (id)pause:(id)options { self.lastCommand = @"pause"; self.playerState.isPaused = YES; self.playerState.isPlaying = NO; return nil; }
- (id)resume:(id)options { self.lastCommand = @"resume"; self.playerState.isPaused = NO; self.playerState.isPlaying = YES; return nil; }
- (id)skipToNextTrackWithOptions:(id)options { self.lastCommand = @"next"; return nil; }
- (id)skipToPreviousTrackWithOptions:(id)options { self.lastCommand = @"previous"; return nil; }
- (void)seekTo:(double)seconds { self.lastCommand = @"seek"; self.lastSeek = seconds; }
- (id)setShufflingContext:(BOOL)on { self.lastCommand = @"shuffle"; self.shuffling = on; return nil; }
- (id)setRepeatingContext:(BOOL)on { repeatContextFlag = on; return nil; }
- (id)setRepeatingTrack:(BOOL)on { repeatTrackFlag = on; return nil; }
- (id)playContext:(id)context options:(id)options loggingParams:(id)params origin:(id)origin {
    self.lastCommand = @"play";
    self.playedURI = [context respondsToSelector:@selector(uri)] ? [context valueForKey:@"uri"] : nil;
    return nil;
}
@end

@interface SGTestLimitedPlayer : NSObject
@end
@implementation SGTestLimitedPlayer
@end

@interface ESPContext : NSObject
@property (nonatomic, copy) NSString *uri;
@end
@implementation ESPContext
@end

#pragma mark - runtime fake player state

@interface SGTestOptions : NSObject
@property (nonatomic) BOOL shufflingValue, repeatingContextValue, repeatingTrackValue;
@end
@implementation SGTestOptions
- (BOOL)shufflingContext { return self.shufflingValue; }
- (BOOL)repeatingContext { return self.repeatingContextValue; }
- (BOOL)repeatingTrack { return self.repeatingTrackValue; }
@end

@interface SGTestTrack : NSObject
@property (nonatomic, strong) id testURI;
@property (nonatomic, copy) NSString *testTitle, *testArtist;
@property (nonatomic, strong) NSDictionary *testMetadata;
@end
@implementation SGTestTrack
- (id)URI { return self.testURI; }
- (NSString *)trackTitle { return self.testTitle; }
- (NSString *)artistName { return self.testArtist; }
- (NSDictionary<NSString *, NSString *> *)metadata { return self.testMetadata; }
@end

@interface SGTestPlayerState : NSObject
@property (nonatomic, strong) SGTestTrack *testTrack;
@property (nonatomic, strong) SGTestOptions *testOptions;
@property (nonatomic) BOOL testPaused, testPlaying;
@property (nonatomic) double testPosition, testDuration;
@end
@implementation SGTestPlayerState
- (SPTPlayerTrack *)track { return self.testTrack; }
- (SPTPlayerOptions *)options { return self.testOptions; }
- (BOOL)isPaused { return self.testPaused; }
- (BOOL)isPlaying { return self.testPlaying; }
- (double)position { return self.testPosition; }
- (double)duration { return self.testDuration; }
@end

#pragma mark - runtime stubs

static BOOL sg_testPref = NO;
static BOOL sg_testTunnelPref = NO;
BOOL SGHidden(NSString *key) {
    if ([key isEqualToString:SGKeyWebPlayerTunnel]) return sg_testTunnelPref;
    return sg_testPref;
}
void SGSetEnabled(NSString *key, BOOL on) {
    if ([key isEqualToString:SGKeyWebPlayerTunnel]) sg_testTunnelPref = on;
    else if ([key isEqualToString:SGKeyWebPlayer]) sg_testPref = on;
}
void SGAddPlayerStateObserver(id<SGPlayerStateObserver> observer) {}
NSString *SGURIString(id uri) {
    if ([uri isKindOfClass:NSString.class]) return uri;
    if ([uri isKindOfClass:NSURL.class]) return ((NSURL *)uri).absoluteString;
    return nil;
}

static NSArray<SGKaraokeLine *> *sg_stubLyricsLines;
static NSString *sg_stubCredit;
static BOOL sg_stubMayHave = YES;
static NSInteger sg_stubDelay = 0;
static NSInteger sg_stubRemember = 0, sg_stubRequests = 0;
void SGKaraokeRememberTrack(SPTPlayerTrack *track) { sg_stubRemember++; }
void SGKaraokeRequestLyrics(NSString *trackID) { sg_stubRequests++; }
NSArray<SGKaraokeLine *> *SGKaraokeLinesForTrack(NSString *trackID) { return sg_stubLyricsLines; }
NSInteger SGKaraokeDelayMs(void) { return sg_stubDelay; }
BOOL SGLyricsMayHave(NSString *trackID) { return sg_stubMayHave; }
NSString *SGLyricsCreditFor(NSString *trackID) { return sg_stubCredit; }

static id sg_testPlayer = nil;
static id sg_testState = nil;

id SGPlayerInstance(void) { return sg_testPlayer; }
SPTPlayerState *SGPlayerState(void) { return (SPTPlayerState *)sg_testState; }

static void usePlayer(id player, id state) {
    sg_testPlayer = player;
    sg_testState = state;
}

static void testControls(void) {
    SGTestPlayer *player = [SGTestPlayer new];
    SGTestState *state = [SGTestState new];
    state.isPlaying = YES;
    player.playerState = state;
    usePlayer(player, state);

    CHECK(SGPlayerTogglePlayPause(), @"toggle sends pause");
    CHECK([player.lastCommand isEqualToString:@"pause"] && state.isPaused && !state.isPlaying, @"pause state applied");
    CHECK(SGPlayerTogglePlayPause(), @"toggle sends resume");
    CHECK([player.lastCommand isEqualToString:@"resume"] && !state.isPaused && state.isPlaying, @"resume state applied");
    CHECK(SGPlayerSkipToNext() && [player.lastCommand isEqualToString:@"next"], @"next command sent");
    CHECK(SGPlayerSkipToPrevious() && [player.lastCommand isEqualToString:@"previous"], @"previous command sent");
    CHECK(SGPlayerSeekTo(42.5) && [player.lastCommand isEqualToString:@"seek"] && player.lastSeek == 42.5, @"seek command sent");
    CHECK(!SGPlayerSeekTo(-1) && !SGPlayerSeekTo(NAN) && !SGPlayerSeekTo(INFINITY), @"bad seek values refused");
    CHECK(SGPlayerSetShuffle(YES) && player.shuffling, @"shuffle on");
    CHECK(SGPlayerSetShuffle(NO) && !player.shuffling, @"shuffle off");
    CHECK(SGPlayerSetRepeatMode(@"context") && player->repeatContextFlag && !player->repeatTrackFlag, @"repeat context");
    CHECK(SGPlayerSetRepeatMode(@"track") && player->repeatTrackFlag && !player->repeatContextFlag, @"repeat track");
    CHECK(SGPlayerSetRepeatMode(@"off") && !player->repeatContextFlag && !player->repeatTrackFlag, @"repeat off");
    CHECK(!SGPlayerSetRepeatMode(@"bogus"), @"unknown repeat mode refused");
    NSDictionary *caps = SGPlayerControlCapabilities();
    CHECK([caps[@"supported"] boolValue] && [caps[@"toggle"] boolValue] && [caps[@"previous"] boolValue] && [caps[@"next"] boolValue], @"full player advertises transport controls");
    CHECK([caps[@"seek"] boolValue] && [caps[@"shuffle"] boolValue] && [caps[@"repeat"] boolValue], @"full player advertises option controls");

    CHECK(SGPlayerPlayURI(@"spotify:track:4cOdK2wGLETKBW3PvgPWqT"), @"play URI sent");
    CHECK([player.lastCommand isEqualToString:@"play"] && [player.playedURI isEqualToString:@"spotify:track:4cOdK2wGLETKBW3PvgPWqT"], @"play context carries URI");
    CHECK(!SGPlayerPlayURI(@""), @"empty play URI refused");

    SGTestLimitedPlayer *limited = [SGTestLimitedPlayer new];
    usePlayer(limited, nil);
    caps = SGPlayerControlCapabilities();
    CHECK(![caps[@"supported"] boolValue] && ![caps[@"toggle"] boolValue] && ![caps[@"previous"] boolValue] && ![caps[@"next"] boolValue], @"limited player advertises no transport controls");
    CHECK(![caps[@"seek"] boolValue] && ![caps[@"shuffle"] boolValue] && ![caps[@"repeat"] boolValue], @"limited player advertises no option controls");
    CHECK(!SGPlayerTogglePlayPause() && !SGPlayerSkipToNext() && !SGPlayerSkipToPrevious(), @"missing controls fail quietly");
    CHECK(!SGPlayerSeekTo(1) && !SGPlayerSetShuffle(YES) && !SGPlayerSetRepeatMode(@"track"), @"missing options fail quietly");
    usePlayer(nil, nil);
    CHECK(!SGPlayerTogglePlayPause() && !SGPlayerSkipToNext() && !SGPlayerPlayURI(@"spotify:track:x"), @"no player fails quietly");
}

#pragma mark - model builders

static SGKaraokeLine *lineWithWords(NSArray<NSString *> *texts, NSArray<NSNumber *> *starts, NSArray<NSNumber *> *ends, NSInteger lineStart, NSInteger lineEnd) {
    SGKaraokeLine *line = [SGKaraokeLine new];
    NSMutableArray<SGKaraokeWord *> *words = [NSMutableArray array];
    for (NSUInteger i = 0; i < texts.count; i++) {
        SGKaraokeWord *word = [SGKaraokeWord new];
        word.text = texts[i];
        word.start = i < starts.count ? starts[i].integerValue : 0;
        word.end = i < ends.count ? ends[i].integerValue : word.start;
        [words addObject:word];
    }
    line.words = words;
    line.start = lineStart;
    line.end = lineEnd;
    line.timing = SGKaraokeTimingWords;
    return line;
}

static void testLyricsPayload(void) {
    SGKaraokeLine *first = lineWithWords(@[@"If", @"you"], @[@1000, @1250], @[@1200, @1600], 1000, 3000);
    SGKaraokeLine *backing = lineWithWords(@[@"(oh)"], @[@2200], @[@2600], 2200, 2600);
    first.backing = backing;
    SGKaraokeLine *second = lineWithWords(@[@"See me"], @[@3100], @[@3700], 3100, 3800);
    second.timing = SGKaraokeTimingLine;
    NSDictionary *payload = [SGWebPlayerModel lyricsJSONForLines:@[first, second] timing:SGKaraokeTimingWords status:@"synced" source:@"Spotify" delayMs:120];
    CHECK([NSJSONSerialization isValidJSONObject:payload], @"lyrics payload is valid JSON");
    CHECK([payload[@"status"] isEqualToString:@"synced"] && [payload[@"timing"] isEqualToString:@"words"] && [payload[@"synced"] boolValue], @"lyrics status and timing");
    CHECK([payload[@"source"] isEqualToString:@"Spotify"] && [payload[@"delayMs"] integerValue] == 120, @"lyrics source and delay");
    NSArray<NSDictionary *> *rows = payload[@"lines"];
    CHECK(rows.count == 2, @"two lyric rows");
    CHECK([rows[0][@"text"] isEqualToString:@"If you"] && [rows[0][@"backing"] isEqualToString:@"(oh)"], @"line text and backing");
    CHECK([rows[0][@"start"] integerValue] == 1000 && [rows[0][@"end"] integerValue] == 3000, @"line times kept");
    CHECK([rows[0][@"timing"] isEqualToString:@"words"] && [rows[1][@"timing"] isEqualToString:@"line"], @"per-line timing kept");
    NSArray<NSDictionary *> *words = rows[0][@"words"];
    CHECK(words.count == 2 && [words[0][@"text"] isEqualToString:@"If"] && [words[0][@"start"] integerValue] == 1000 && [words[1][@"start"] integerValue] == 1250, @"word times kept");
    CHECK([words[0][@"joined"] boolValue] == NO && [words[1][@"joined"] boolValue] == NO, @"word spacing kept");

    SGKaraokeLine *odd = lineWithWords(@[@"Late"], @[@-40], @[@-10], -100, -20);
    NSDictionary *clamped = [SGWebPlayerModel lyricsJSONForLines:@[odd] timing:SGKaraokeTimingWords status:@"synced" source:nil delayMs:0];
    NSDictionary *row = clamped[@"lines"][0];
    CHECK([row[@"start"] integerValue] == 0 && [row[@"end"] integerValue] == 0, @"negative times clamp to zero");
    CHECK([row[@"words"][0][@"start"] integerValue] == 0 && [row[@"words"][0][@"end"] integerValue] == 0, @"negative word times clamp to zero");

    NSDictionary *plain = [SGWebPlayerModel lyricsJSONForLines:@[first] timing:SGKaraokeTimingNone status:@"plain" source:@"" delayMs:0];
    CHECK(![plain[@"synced"] boolValue] && [plain[@"timing"] isEqualToString:@"none"], @"plain lyrics are not marked synced");
    CHECK([plain[@"lines"][0][@"start"] integerValue] == 0 && [plain[@"lines"][0][@"words"][0][@"start"] integerValue] == 0, @"plain lyric times are zero");
    CHECK([plain[@"lines"][0][@"text"] isEqualToString:@"If you"] && [plain[@"lines"][0][@"backing"] isEqualToString:@"(oh)"], @"plain lyrics keep text");
    CHECK([plain[@"lines"][0][@"timing"] isEqualToString:@"none"], @"plain lines carry no timing");

    NSDictionary *empty = [SGWebPlayerModel lyricsJSONForLines:@[] timing:SGKaraokeTimingNone status:@"none" source:@"" delayMs:0];
    CHECK([empty[@"lines"] isKindOfClass:NSArray.class] && [empty[@"lines"] count] == 0 && ![empty[@"synced"] boolValue], @"empty lyrics stay empty");
}

static void testSnapshots(void) {
    NSDictionary *track = [SGWebPlayerModel trackJSONWithTitle:@"Song" artist:@"Artist" album:@"Album" uri:@"spotify:track:4cOdK2wGLETKBW3PvgPWqT" artworkToken:@"abc123"];
    CHECK([track[@"title"] isEqualToString:@"Song"] && [track[@"artist"] isEqualToString:@"Artist"] && [track[@"album"] isEqualToString:@"Album"], @"track fields");
    CHECK([track[@"art"] isEqualToString:@"abc123"] && ![track[@"local"] boolValue] && [track[@"uri"] isEqualToString:@"spotify:track:4cOdK2wGLETKBW3PvgPWqT"], @"track art and URI");
    NSDictionary *local = [SGWebPlayerModel trackJSONWithTitle:nil artist:nil album:nil uri:@"spotify:local:Artist:Album:Title:180" artworkToken:nil];
    CHECK([local[@"title"] isEqualToString:@""] && [local[@"artist"] isEqualToString:@""] && [local[@"local"] boolValue], @"local track and empty strings");

    NSDictionary *lyrics = @{@"status": @"synced", @"lines": @[], @"synced": @YES};
    NSDictionary *controls = @{@"supported": @YES, @"toggle": @YES, @"seek": @YES};
    NSDictionary *snapshot = [SGWebPlayerModel snapshotWithNow:track playing:YES position:12.5 duration:200 shuffle:YES repeat:@"context" controls:controls lyrics:lyrics];
    CHECK([NSJSONSerialization isValidJSONObject:snapshot], @"snapshot is valid JSON");
    NSArray<NSString *> *keys = @[@"waiting", @"playing", @"position", @"duration", @"shuffle", @"repeat", @"controls", @"now", @"lyrics"];
    BOOL hasKeys = YES;
    for (NSString *key in keys) if (!snapshot[key]) hasKeys = NO;
    CHECK(hasKeys, @"snapshot has every second-screen key");
    for (NSString *old in @[@"audio", @"queue", @"requests", @"guests", @"recent", @"speed", @"status"]) {
        CHECK(snapshot[old] == nil, @"snapshot has no old %@ field", old);
    }
    CHECK([snapshot[@"waiting"] boolValue] == NO && [snapshot[@"playing"] boolValue] && [snapshot[@"position"] doubleValue] == 12.5 && [snapshot[@"duration"] doubleValue] == 200, @"snapshot playback fields");
    CHECK([snapshot[@"shuffle"] boolValue] && [snapshot[@"repeat"] isEqualToString:@"context"], @"snapshot options");

    NSDictionary *waiting = [SGWebPlayerModel snapshotWithNow:[SGWebPlayerModel trackJSONWithTitle:nil artist:nil album:nil uri:nil artworkToken:nil]
        playing:YES position:NAN duration:-5 shuffle:YES repeat:@"bogus" controls:nil lyrics:nil];
    CHECK([waiting[@"waiting"] boolValue] && ![waiting[@"playing"] boolValue], @"waiting state has no playing flag");
    CHECK([waiting[@"position"] doubleValue] == 0 && [waiting[@"duration"] doubleValue] == 0 && [waiting[@"repeat"] isEqualToString:@"off"], @"bad numbers and repeat sanitized");
}

static void testArtworkCache(void) {
    SGWebPlayerModel *model = [SGWebPlayerModel new];
    NSString *url = @"https://i.scdn.co/image/abcdef0123456789";
    NSString *token = [SGWebPlayerModel artworkTokenForURL:url];
    CHECK(token.length == 16, @"artwork token is 16 hex characters");
    CHECK([token isEqualToString:[SGWebPlayerModel artworkTokenForURL:url]], @"artwork token is stable");
    CHECK(![token isEqualToString:[SGWebPlayerModel artworkTokenForURL:@"https://i.scdn.co/image/other"]], @"different URLs get different tokens");
    CHECK([[SGWebPlayerModel artworkTokenForURL:nil] isEqualToString:@""] && [[SGWebPlayerModel artworkTokenForURL:@""] isEqualToString:@""], @"empty artwork URL has no token");

    NSData *bytes = [@"fake-image-bytes" dataUsingEncoding:NSUTF8StringEncoding];
    NSString *stored = [model storeArtworkData:bytes contentType:@"IMAGE/PNG" forURL:url];
    CHECK([stored isEqualToString:token], @"stored artwork uses its URL token");
    NSDictionary *entry = [model artworkForToken:token];
    CHECK([entry[@"data"] isEqual:bytes] && [entry[@"contentType"] isEqualToString:@"image/png"], @"artwork bytes and type kept");
    NSString *emptyStore = [model storeArtworkData:[NSData data] contentType:@"image/png" forURL:url];
    CHECK(!emptyStore.length, @"empty artwork is refused");
    NSString *fallback = [model storeArtworkData:bytes contentType:@"text/plain" forURL:@"https://i.scdn.co/image/fallback"];
    NSDictionary *fallbackEntry = [model artworkForToken:fallback];
    CHECK([fallbackEntry[@"contentType"] isEqualToString:@"image/jpeg"], @"non-image type falls back to JPEG");
    CHECK([model artworkForToken:@"../etc/passwd"] == nil && [model artworkForToken:@""] == nil, @"bad tokens return nil");

    NSMutableArray<NSString *> *tokens = [NSMutableArray array];
    for (NSUInteger i = 0; i < 9; i++) {
        NSString *address = [NSString stringWithFormat:@"https://i.scdn.co/image/cache%lu", (unsigned long)i];
        [tokens addObject:[model storeArtworkData:bytes contentType:@"image/jpeg" forURL:address]];
    }
    CHECK([model artworkForToken:tokens.firstObject] == nil, @"oldest artwork evicted past the cache limit");
    CHECK([model artworkForToken:tokens.lastObject] != nil, @"newest artwork kept");
    [model reset];
    CHECK([model artworkForToken:tokens.lastObject] == nil, @"reset clears artwork");

    NSData *large = [NSMutableData dataWithLength:6 * 1024 * 1024];
    NSMutableArray<NSString *> *bigTokens = [NSMutableArray array];
    for (NSUInteger i = 0; i < 3; i++) {
        NSString *address = [NSString stringWithFormat:@"https://i.scdn.co/image/big%lu", (unsigned long)i];
        [bigTokens addObject:[model storeArtworkData:large contentType:@"image/jpeg" forURL:address]];
    }
    CHECK([model artworkForToken:bigTokens[0]] == nil, @"total-byte limit evicts the oldest artwork");
    CHECK([model artworkForToken:bigTokens[1]] != nil && [model artworkForToken:bigTokens[2]] != nil, @"total-byte limit keeps the newest artwork");
    CHECK([[model storeArtworkData:[NSMutableData dataWithLength:17 * 1024 * 1024] contentType:@"image/jpeg" forURL:@"https://i.scdn.co/image/huge"] isEqualToString:@""], @"artwork over the total limit is refused");
    [model reset];
    CHECK([model artworkForToken:bigTokens.lastObject] == nil, @"reset clears oversized cache");
}

static void testHTTPServer(void) {
    SGWebPlayerModel *model = [SGWebPlayerModel new];
    SGWebPlayerHTTPServer *server = [[SGWebPlayerHTTPServer alloc] initWithPort:0];
    server.pageHandler = ^NSString *{ return SGWebPlayerHTMLPage(); };
    __block NSData *imageData = nil;
    __block NSString *artToken = @"";
    __block NSString *lastAction = nil;
    __block id lastValue = nil;
    server.stateHandler = ^NSData *{
        SGKaraokeLine *line = lineWithWords(@[@"Hello", @"world"], @[@500, @900], @[@850, @1500], 500, 1600);
        NSDictionary *lyrics = [SGWebPlayerModel lyricsJSONForLines:@[line] timing:SGKaraokeTimingWords status:@"synced" source:@"Spotify" delayMs:0];
        NSDictionary *now = [SGWebPlayerModel trackJSONWithTitle:@"Host song" artist:@"Host artist" album:@"Host album" uri:@"spotify:track:hosthosthosthosthost" artworkToken:artToken];
        NSDictionary *controls = @{@"supported": @YES, @"toggle": @YES, @"previous": @YES, @"next": @YES, @"seek": @YES, @"shuffle": @YES, @"repeat": @YES};
        NSDictionary *snapshot = [SGWebPlayerModel snapshotWithNow:now playing:YES position:12 duration:200 shuffle:NO repeat:@"off" controls:controls lyrics:lyrics];
        return [NSJSONSerialization dataWithJSONObject:snapshot options:0 error:nil];
    };
    server.artworkHandler = ^NSDictionary *(NSString *token) {
        if (![token isEqualToString:artToken] || !imageData.length) return nil;
        return @{@"data": imageData, @"contentType": @"image/png"};
    };
    server.controlHandler = ^NSDictionary *(NSString *action, id value) {
        lastAction = action;
        lastValue = value;
        if ([action isEqualToString:@"unavailable"]) return @{@"ok": @NO, @"error": @"Player is busy.", @"status": @503};
        if ([action isEqualToString:@"reject"]) return @{@"ok": @NO, @"error": @"Unknown control action.", @"status": @400};
        return @{@"ok": @YES};
    };
    __block BOOL changedCount = NO;
    server.stateChanged = ^{ changedCount = YES; };

    CHECK([server start], @"HTTP server start creates a listener");
    CHECK(pumpUntil(^BOOL{ return server.isListening; }, 4.0), @"HTTP server begins listening");
    uint16_t port = server.port;
    CHECK(port != 0, @"ephemeral port assigned (%u)", (unsigned)port);
    NSString *base = [NSString stringWithFormat:@"http://127.0.0.1:%u", (unsigned)port];

    // GET /
    NSDictionary *page = httpRequest(@"GET", [base stringByAppendingString:@"/"], nil, nil);
    CHECK([page[@"status"] integerValue] == 200, @"GET / is 200 (%@)", page[@"error"] ?: page[@"status"]);
    NSDictionary *headers = page[@"headers"];
    CHECK([headers[@"X-Content-Type-Options"] isEqualToString:@"nosniff"], @"nosniff header");
    CHECK([headers[@"Referrer-Policy"] isEqualToString:@"no-referrer"], @"referrer policy header");
    CHECK([headers[@"X-Frame-Options"] isEqualToString:@"DENY"], @"frame denial header");
    CHECK([headers[@"Cross-Origin-Resource-Policy"] isEqualToString:@"same-origin"], @"cross-origin resource policy");
    CHECK([headers[@"Cache-Control"] isEqualToString:@"no-store"], @"page cache control header");
    NSString *csp = headers[@"Content-Security-Policy"];
    CHECK([csp rangeOfString:@"default-src 'none'"].location != NSNotFound, @"CSP default-src");
    CHECK([csp rangeOfString:@"img-src 'self' data: blob:"].location != NSNotFound && [csp rangeOfString:@"i.scdn.co"].location == NSNotFound, @"CSP allows local and blob artwork only");
    CHECK([csp rangeOfString:@"media-src 'none'"].location != NSNotFound && [csp rangeOfString:@"connect-src 'self'"].location != NSNotFound, @"CSP blocks remote media");
    NSString *html = [[NSString alloc] initWithData:page[@"body"] encoding:NSUTF8StringEncoding];
    CHECK([html isEqualToString:SGWebPlayerHTMLPage()], @"GET / serves the compiled page");
    CHECK([html rangeOfString:@"<title>Spotium Web Player</title>"].location != NSNotFound, @"page has title");
    CHECK([html rangeOfString:@"id=\"nowTitle\""].location != NSNotFound && [html rangeOfString:@"id=\"lyricsTrack\""].location != NSNotFound, @"page has now playing and lyrics");
    CHECK([html rangeOfString:@"id=\"artwork\""].location != NSNotFound && [html rangeOfString:@"id=\"progress\""].location != NSNotFound && [html rangeOfString:@"id=\"playBtn\""].location != NSNotFound, @"page has artwork, progress and controls");
    CHECK([html rangeOfString:@"/audio"].location == NSNotFound && [html rangeOfString:@"requestForm"].location == NSNotFound && [html rangeOfString:@"AudioContext"].location == NSNotFound, @"page has no audio or request form");
    CHECK([[html lowercaseString] rangeOfString:@"web jam"].location == NSNotFound, @"page is not Web Jam");

    // GET /state
    NSDictionary *state = httpRequest(@"GET", [base stringByAppendingString:@"/state"], nil, nil);
    CHECK([state[@"status"] integerValue] == 200, @"GET /state is 200");
    CHECK([[state[@"headers"][@"Content-Type"] lowercaseString] hasPrefix:@"application/json"], @"state content type is JSON");
    NSDictionary *stateJSON = jsonBody(state);
    CHECK([stateJSON[@"now"][@"title"] isEqualToString:@"Host song"] && [stateJSON[@"now"][@"artist"] isEqualToString:@"Host artist"], @"state carries now playing");
    CHECK([stateJSON[@"playing"] boolValue] && [stateJSON[@"position"] doubleValue] == 12 && [stateJSON[@"duration"] doubleValue] == 200, @"state carries progress");
    CHECK([stateJSON[@"lyrics"][@"status"] isEqualToString:@"synced"] && [stateJSON[@"lyrics"][@"lines"] count] == 1, @"state carries synced lyrics");
    CHECK([stateJSON[@"lyrics"][@"lines"][0][@"words"] count] == 2 && [stateJSON[@"lyrics"][@"lines"][0][@"words"][0][@"text"] isEqualToString:@"Hello"], @"state carries word timing");
    CHECK([stateJSON[@"controls"][@"toggle"] boolValue] && [stateJSON[@"controls"][@"seek"] boolValue], @"state carries control capabilities");

    // GET /artwork
    NSData *bytes = [@"png-bytes" dataUsingEncoding:NSUTF8StringEncoding];
    imageData = bytes;
    artToken = [model storeArtworkData:bytes contentType:@"image/png" forURL:@"https://i.scdn.co/image/serve"];
    NSDictionary *art = httpRequest(@"GET", [base stringByAppendingString:[@"/artwork?v=" stringByAppendingString:artToken]], nil, nil);
    CHECK([art[@"status"] integerValue] == 200 && [art[@"body"] isEqual:bytes], @"GET /artwork serves cached bytes");
    CHECK([[art[@"headers"][@"Content-Type"] lowercaseString] isEqualToString:@"image/png"], @"artwork content type");
    CHECK([art[@"headers"][@"Cache-Control"] rangeOfString:@"private"].location != NSNotFound, @"artwork is privately cacheable");
    CHECK([httpRequest(@"GET", [base stringByAppendingString:@"/artwork"], nil, nil)[@"status"] integerValue] == 404, @"artwork without token is 404");
    CHECK([httpRequest(@"GET", [base stringByAppendingString:@"/artwork?v=../secret"], nil, nil)[@"status"] integerValue] == 404, @"bad artwork token is 404");
    CHECK([httpRequest(@"GET", [base stringByAppendingString:@"/artwork?v=0000000000000000"], nil, nil)[@"status"] integerValue] == 404, @"missing artwork is 404");

    // POST /control
    NSData *nextBody = [NSJSONSerialization dataWithJSONObject:@{@"action": @"next"} options:0 error:nil];
    NSDictionary *next = httpRequest(@"POST", [base stringByAppendingString:@"/control"], @{@"Content-Type": @"application/json"}, nextBody);
    NSDictionary *nextJSON = jsonBody(next);
    CHECK([next[@"status"] integerValue] == 200 && [nextJSON[@"ok"] boolValue], @"POST /control next is 200 (status %@, body %@, error %@)", next[@"status"], nextJSON, next[@"error"]);
    CHECK([lastAction isEqualToString:@"next"] && lastValue == nil, @"control handler got action");
    NSData *seekBody = [NSJSONSerialization dataWithJSONObject:@{@"action": @"seek", @"value": @(75.5)} options:0 error:nil];
    NSDictionary *seek = httpRequest(@"POST", [base stringByAppendingString:@"/control"], @{@"Content-Type": @"application/json", @"Origin": base}, seekBody);
    CHECK([seek[@"status"] integerValue] == 200 && [lastAction isEqualToString:@"seek"] && [lastValue doubleValue] == 75.5, @"same-origin seek value passed (status %@, body %@, action %@, value %@, error %@)", seek[@"status"], jsonBody(seek), lastAction, lastValue, seek[@"error"]);
    NSDictionary *foreign = httpRequest(@"POST", [base stringByAppendingString:@"/control"], @{@"Content-Type": @"application/json", @"Origin": @"http://evil.example"}, nextBody);
    CHECK([foreign[@"status"] integerValue] == 403 && [jsonBody(foreign)[@"error"] rangeOfString:@"Web Player page"].location != NSNotFound, @"foreign origin control is 403");
    NSDictionary *plainType = httpRequest(@"POST", [base stringByAppendingString:@"/control"], @{@"Content-Type": @"text/plain"}, nextBody);
    CHECK([plainType[@"status"] integerValue] == 415, @"non-JSON control is 415");
    NSDictionary *badJSON = httpRequest(@"POST", [base stringByAppendingString:@"/control"], @{@"Content-Type": @"application/json"}, [@"not json" dataUsingEncoding:NSUTF8StringEncoding]);
    CHECK([badJSON[@"status"] integerValue] == 400 && [jsonBody(badJSON)[@"ok"] boolValue] == NO, @"malformed control JSON is 400");
    NSDictionary *noAction = httpRequest(@"POST", [base stringByAppendingString:@"/control"], @{@"Content-Type": @"application/json"}, [NSJSONSerialization dataWithJSONObject:@{} options:0 error:nil]);
    CHECK([noAction[@"status"] integerValue] == 400 && [jsonBody(noAction)[@"error"] length] > 0, @"missing action is 400");
    NSData *busyBody = [NSJSONSerialization dataWithJSONObject:@{@"action": @"unavailable"} options:0 error:nil];
    NSDictionary *busy = httpRequest(@"POST", [base stringByAppendingString:@"/control"], @{@"Content-Type": @"application/json"}, busyBody);
    CHECK([busy[@"status"] integerValue] == 503 && [jsonBody(busy)[@"error"] isEqualToString:@"Player is busy."], @"handler failure status is kept");

    // Removed Web Jam routes and method errors.
    CHECK([httpRequest(@"GET", [base stringByAppendingString:@"/audio"], nil, nil)[@"status"] integerValue] == 404, @"old audio route is gone");
    CHECK([httpRequest(@"GET", [base stringByAppendingString:@"/add"], nil, nil)[@"status"] integerValue] == 404, @"old add route is gone");
    CHECK([httpRequest(@"GET", [base stringByAppendingString:@"/missing"], nil, nil)[@"status"] integerValue] == 404, @"unknown route is 404");
    CHECK([httpRequest(@"POST", [base stringByAppendingString:@"/state"], @{@"Content-Type": @"application/json"}, [NSData data])[@"status"] integerValue] == 405, @"POST /state is 405");
    CHECK([httpRequest(@"GET", [base stringByAppendingString:@"/control"], nil, nil)[@"status"] integerValue] == 405, @"GET /control is 405");

    // While a tunnel is active, loopback requests (the tunnel proxy) need the per-session key on
    // sensitive routes. The page shell stays readable so its script can send the key from the hash.
    server.accessKey = @"test-key_123";
    CHECK([httpRequest(@"GET", [base stringByAppendingString:@"/"], nil, nil)[@"status"] integerValue] == 200, @"page shell loads without the key");
    CHECK([httpRequest(@"GET", [base stringByAppendingString:@"/state"], nil, nil)[@"status"] integerValue] == 403, @"state without key is 403");
    CHECK([httpRequest(@"GET", [base stringByAppendingString:@"/state"], @{@"X-Spotium-Key": @"wrong"}, nil)[@"status"] integerValue] == 403, @"state with wrong key is 403");
    CHECK([httpRequest(@"GET", [base stringByAppendingString:@"/state"], @{@"X-Spotium-Key": @"test-key_123"}, nil)[@"status"] integerValue] == 200, @"state with key is 200");
    NSDictionary *lockedArt = httpRequest(@"GET", [base stringByAppendingString:[@"/artwork?v=" stringByAppendingString:artToken]], nil, nil);
    CHECK([lockedArt[@"status"] integerValue] == 403, @"artwork without key is 403");
    CHECK([httpRequest(@"GET", [base stringByAppendingString:[@"/artwork?v=" stringByAppendingString:artToken]], @{@"X-Spotium-Key": @"test-key_123"}, nil)[@"status"] integerValue] == 200, @"artwork with key is 200");
    NSDictionary *lockedControl = httpRequest(@"POST", [base stringByAppendingString:@"/control"], @{@"Content-Type": @"application/json"}, nextBody);
    CHECK([lockedControl[@"status"] integerValue] == 403, @"control without key is 403");
    CHECK([httpRequest(@"GET", [base stringByAppendingString:@"/control"], @{@"X-Spotium-Key": @"test-key_123"}, nil)[@"status"] integerValue] == 405, @"authenticated control GET is still 405");
    CHECK([httpRequest(@"POST", [base stringByAppendingString:@"/state"], @{@"X-Spotium-Key": @"test-key_123", @"Content-Type": @"application/json"}, [NSData data])[@"status"] integerValue] == 405, @"authenticated POST /state is still 405");
    CHECK([httpRequest(@"GET", [base stringByAppendingString:@"/missing"], @{@"X-Spotium-Key": @"test-key_123"}, nil)[@"status"] integerValue] == 404, @"authenticated unknown route is still 404");
    server.accessKey = nil;
    CHECK([httpRequest(@"GET", [base stringByAppendingString:@"/state"], nil, nil)[@"status"] integerValue] == 200, @"state without key returns once the tunnel ends");

    // A quiet restart replaces the listener without reporting a user stop.
    changedCount = NO;
    CHECK([server restart], @"HTTP server restart returns YES");
    CHECK(!server.isStoppedByUser, @"quiet restart does not report a user stop");
    CHECK(pumpUntil(^BOOL{ return server.isListening; }, 4.0), @"quiet restart listens again");
    CHECK(changedCount, @"quiet restart notifies when the new listener is ready");

    [server stop];
    CHECK(pumpUntil(^BOOL{ return !server.isListening; }, 2.0), @"server stops listening");
    CHECK(changedCount && server.isStoppedByUser, @"stateChanged callback ran and manual stop is flagged");
}

static void testTunnel(void) {
    fakeReset();
    SGWebPlayerTunnel *tunnel = [[SGWebPlayerTunnel alloc] initWithPort:8787];
    tunnel.healthAttempts = 1;
    tunnel.healthRetryDelay = 0;
    tunnel.resumeAttempts = 1;
    tunnel.resumeRetryDelay = 0;
    __block int changes = 0;
    NSMutableArray<NSString *> *keys = [NSMutableArray array];
    tunnel.onChange = ^{ changes++; };
    tunnel.onAccessKeyChanged = ^(NSString *key) { [keys addObject:key ?: @""]; };
    __block int healthCalls = 0;
    __block NSString *nextHealthError = nil;
    tunnel.healthCheck = ^(NSString *base, NSString *accessKey, void (^done)(NSString *error)) {
        healthCalls++;
        done(nextHealthError);
    };

    CHECK(tunnel.state == SGWebPlayerTunnelStateOff && [tunnel.publicURL length] == 0 && [tunnel.statusText isEqualToString:@"Off"], @"tunnel starts off");
    CHECK(changes == 0 && keys.count == 0, @"off tunnel has no callbacks yet");
    CHECK([tunnel start], @"tunnel start returns YES");
    CHECK(sg_fakeCount == 1 && sg_fake[0].port == 8787, @"engine started on the Web Player port");
    CHECK(tunnel.state == SGWebPlayerTunnelStateStarting && [tunnel.publicURL length] == 0 && tunnel.accessKey.length == 32, @"tunnel is starting with a 32 character key (%@)", tunnel.accessKey);
    NSString *key1 = tunnel.accessKey;
    CHECK(keys.count == 1 && [keys.lastObject isEqualToString:key1] && changes >= 1, @"key reaches the server before exposure");

    // The Active event must pass the public URL health check before the state becomes Active.
    fakeEmit(0, SGCloudflareTunnelEventActive, @"https://unit-test.trycloudflare.com", nil);
    CHECK(pumpUntil(^BOOL{ return tunnel.state == SGWebPlayerTunnelStateActive; }, 1.0), @"tunnel becomes Active after health check (state %ld)", (long)tunnel.state);
    CHECK(healthCalls == 1 && [tunnel.baseURL isEqualToString:@"https://unit-test.trycloudflare.com"], @"health check used the generated base URL");
    NSString *expectedURL = [NSString stringWithFormat:@"https://unit-test.trycloudflare.com/#k=%@", key1];
    CHECK([tunnel.publicURL isEqualToString:expectedURL], @"public URL keeps the key in the fragment (%@)", tunnel.publicURL);
    CHECK([tunnel.statusText isEqualToString:@"Active"], @"active status text");

    fakeEmit(0, SGCloudflareTunnelEventReconnecting, nil, nil);
    CHECK(pumpUntil(^BOOL{ return tunnel.state == SGWebPlayerTunnelStateReconnecting; }, 1.0) && [tunnel.statusText isEqualToString:@"Reconnecting…"], @"reconnecting state shown");
    CHECK([tunnel.publicURL length] == 0, @"reconnecting hides the assigned URL while not active");
    fakeEmit(0, SGCloudflareTunnelEventActive, @"https://unit-test.trycloudflare.com", nil);
    CHECK(pumpUntil(^BOOL{ return tunnel.state == SGWebPlayerTunnelStateActive && healthCalls == 2; }, 1.0), @"reconnect validates before Active again");

    [tunnel stop];
    CHECK(tunnel.state == SGWebPlayerTunnelStateStopping && [tunnel.publicURL length] == 0 && tunnel.accessKey.length == 32, @"stopping hides the URL but keeps the server key until terminal");
    CHECK(sg_fake[0].stopped && !sg_fake[0].released, @"stop asks the engine to stop and keeps its handle until terminal");
    fakeEmit(0, SGCloudflareTunnelEventStopped, nil, nil);
    CHECK(pumpUntil(^BOOL{ return tunnel.state == SGWebPlayerTunnelStateOff; }, 1.0), @"stopped event turns the tunnel Off");
    CHECK(sg_fake[0].released && tunnel.accessKey.length == 0 && [keys.lastObject isEqualToString:@""], @"stopped releases the handle and clears the key on the server");

    // An address outside trycloudflare.com is refused before it can be shown.
    fakeReset();
    [tunnel start];
    fakeEmit(0, SGCloudflareTunnelEventActive, @"https://evil.example", nil);
    CHECK(pumpUntil(^BOOL{ return tunnel.state == SGWebPlayerTunnelStateUnavailable; }, 1.0), @"non-trycloudflare URL is refused");
    CHECK([tunnel.errorMessage rangeOfString:@"invalid public address"].location != NSNotFound && [tunnel.publicURL length] == 0, @"invalid URL error shown without a URL");
    CHECK(sg_fake[0].stopped && !sg_fake[0].released && tunnel.accessKey.length == 32, @"invalid URL stops the engine and keeps the key until terminal");
    fakeEmit(0, SGCloudflareTunnelEventStopped, nil, nil);
    CHECK(pumpUntil(^BOOL{ return tunnel.accessKey.length == 0; }, 1.0) && tunnel.state == SGWebPlayerTunnelStateUnavailable && sg_fake[0].released, @"abort terminal releases the handle, clears the key and keeps Unavailable");

    // A public URL that never validates aborts the tunnel and shows the error.
    fakeReset();
    nextHealthError = @"The public URL did not answer.";
    [tunnel start];
    fakeEmit(0, SGCloudflareTunnelEventActive, @"https://slow-test.trycloudflare.com", nil);
    CHECK(pumpUntil(^BOOL{ return tunnel.state == SGWebPlayerTunnelStateUnavailable; }, 1.5), @"health failure ends in Unavailable");
    CHECK([tunnel.errorMessage isEqualToString:@"The public URL did not answer."] && [tunnel.publicURL length] == 0, @"health error kept and URL cleared");
    CHECK(tunnel.accessKey.length == 32 && sg_fake[0].stopped, @"health abort keeps the key while the engine stops");
    fakeEmit(0, SGCloudflareTunnelEventStopped, nil, nil);
    CHECK(pumpUntil(^BOOL{ return tunnel.accessKey.length == 0; }, 1.0), @"health abort terminal clears the key");

    // An engine startup failure reports the reason and clears everything.
    fakeReset();
    [tunnel start];
    fakeEmit(0, SGCloudflareTunnelEventFailed, nil, @"No connection.");
    CHECK(pumpUntil(^BOOL{ return tunnel.state == SGWebPlayerTunnelStateUnavailable; }, 1.0), @"engine failure is Unavailable");
    CHECK([tunnel.errorMessage isEqualToString:@"No connection."] && tunnel.accessKey.length == 0 && sg_fake[0].released, @"engine failure message shown, key cleared and handle released");

    // Returning to the foreground hides the URL, validates an Active tunnel, and keeps the same
    // URL and key when the route is healthy.
    fakeReset();
    nextHealthError = nil;
    [tunnel start];
    fakeEmit(0, SGCloudflareTunnelEventActive, @"https://resume-old.trycloudflare.com", nil);
    CHECK(pumpUntil(^BOOL{ return tunnel.state == SGWebPlayerTunnelStateActive; }, 1.0), @"resume starts Active");
    NSString *oldKey = [tunnel.accessKey copy];
    NSString *oldURL = [tunnel.publicURL copy];
    int healthBefore = healthCalls;
    [tunnel handleForeground];
    CHECK(tunnel.state == SGWebPlayerTunnelStateReconnecting && [tunnel.publicURL length] == 0, @"foreground check hides URL before it is verified");
    CHECK(pumpUntil(^BOOL{ return tunnel.state == SGWebPlayerTunnelStateActive; }, 1.0), @"healthy foreground route returns Active");
    CHECK(healthCalls == healthBefore + 1 && sg_fakeCount == 1, @"healthy foreground route is checked without a new engine");
    CHECK([tunnel.accessKey isEqualToString:oldKey] && [tunnel.publicURL isEqualToString:oldURL], @"healthy foreground route keeps the same key and URL");

    // A failed foreground check stops the old engine and waits for its terminal event before the
    // replacement starts. There are never two live engines, and the old key is cleared first.
    [keys removeAllObjects];
    nextHealthError = @"The public URL did not answer.";
    [tunnel handleForeground];
    CHECK(tunnel.state == SGWebPlayerTunnelStateReconnecting && [tunnel.publicURL length] == 0, @"failed foreground check hides URL immediately");
    CHECK(pumpUntil(^BOOL{ return sg_fake[0].stopped; }, 1.0), @"failed foreground check asks the old engine to stop");
    CHECK(sg_fakeCount == 1 && !sg_fake[0].released && tunnel.accessKey.length == 32, @"replacement waits for old terminal and keeps key until then");
    fakeEmit(0, SGCloudflareTunnelEventActive, @"https://resume-old.trycloudflare.com", nil);
    CHECK(tunnel.state == SGWebPlayerTunnelStateReconnecting && sg_fakeCount == 1, @"stale old-engine event is ignored during replacement");
    fakeEmit(0, SGCloudflareTunnelEventStopped, nil, nil);
    CHECK(pumpUntil(^BOOL{ return sg_fakeCount == 2 && tunnel.state == SGWebPlayerTunnelStateStarting; }, 1.0), @"old terminal starts one fresh tunnel (engines %d, state %ld)", sg_fakeCount, (long)tunnel.state);
    CHECK(sg_fake[0].released && sg_fake[1].callback != NULL && sg_fake[1].port == 8787, @"old engine released before the replacement engine starts");
    CHECK(tunnel.accessKey.length == 32 && ![tunnel.accessKey isEqualToString:oldKey], @"replacement uses a new key");
    CHECK(keys.count == 2 && [keys[0] isEqualToString:@""] && [keys[1] isEqualToString:tunnel.accessKey], @"old key cleared before the new key reaches the server");
    CHECK([tunnel.publicURL length] == 0, @"replacement URL is hidden until verified");
    nextHealthError = nil;
    fakeEmit(1, SGCloudflareTunnelEventActive, @"https://resume-new.trycloudflare.com", nil);
    CHECK(pumpUntil(^BOOL{ return tunnel.state == SGWebPlayerTunnelStateActive; }, 1.0), @"fresh tunnel becomes Active");
    CHECK([tunnel.publicURL rangeOfString:@"resume-new.trycloudflare.com/#k="].location != NSNotFound && ![tunnel.publicURL isEqualToString:oldURL], @"fresh URL is shown and differs from the old URL");
    [tunnel stop];
    fakeEmit(1, SGCloudflareTunnelEventStopped, nil, nil);
    CHECK(pumpUntil(^BOOL{ return tunnel.state == SGWebPlayerTunnelStateOff; }, 1.0), @"final stop turns off");

    // A local server shutdown aborts the tunnel and keeps the key until the engine has ended.
    fakeReset();
    [tunnel start];
    fakeEmit(0, SGCloudflareTunnelEventActive, @"https://abort-test.trycloudflare.com", nil);
    CHECK(pumpUntil(^BOOL{ return tunnel.state == SGWebPlayerTunnelStateActive; }, 1.0), @"active before server shutdown");
    [tunnel abortWithMessage:@"The local Web Player server stopped."];
    CHECK(tunnel.state == SGWebPlayerTunnelStateUnavailable && [tunnel.errorMessage isEqualToString:@"The local Web Player server stopped."] && [tunnel.publicURL length] == 0 && tunnel.accessKey.length == 32, @"server shutdown aborts the tunnel and keeps the key until the engine ends");
    fakeEmit(0, SGCloudflareTunnelEventStopped, nil, nil);
    CHECK(pumpUntil(^BOOL{ return tunnel.accessKey.length == 0; }, 1.0), @"abort clears the key after the engine ends");

    // Cancelling while Starting stops the engine and becomes Off.
    fakeReset();
    [tunnel start];
    [tunnel stop];
    CHECK(tunnel.state == SGWebPlayerTunnelStateStopping && sg_fake[0].stopped && !sg_fake[0].released, @"cancel during Starting asks the engine to stop");
    fakeEmit(0, SGCloudflareTunnelEventStopped, nil, nil);
    CHECK(pumpUntil(^BOOL{ return tunnel.state == SGWebPlayerTunnelStateOff; }, 1.0) && sg_fake[0].released, @"cancel during Starting becomes Off and releases the handle");

    // A second start after a stop gets a different key.
    fakeReset();
    nextHealthError = nil;
    [tunnel start];
    fakeEmit(0, SGCloudflareTunnelEventActive, @"https://second-test.trycloudflare.com", nil);
    CHECK(pumpUntil(^BOOL{ return tunnel.state == SGWebPlayerTunnelStateActive; }, 1.0), @"second start becomes Active");
    CHECK(![tunnel.accessKey isEqualToString:key1], @"each tunnel session gets a fresh key");
    [tunnel stop];
    fakeEmit(0, SGCloudflareTunnelEventStopped, nil, nil);
    CHECK(pumpUntil(^BOOL{ return tunnel.state == SGWebPlayerTunnelStateOff; }, 1.0), @"second start stops cleanly");
}

static void testRuntime(void) {
    SGWebPlayerRuntime *runtime = [[SGWebPlayerRuntime alloc] init];
    SGTestPlayer *player = [SGTestPlayer new];
    SGTestOptions *options = [SGTestOptions new];
    options.shufflingValue = YES;
    options.repeatingTrackValue = YES;
    SGTestTrack *track = [SGTestTrack new];
    track.testURI = @"spotify:track:4cOdK2wGLETKBW3PvgPWqT";
    track.testTitle = @"Runtime Song";
    track.testArtist = @"Runtime Artist";
    track.testMetadata = @{@"album_title": @"Runtime Album", @"image_xlarge_url": @"https://evil.example/cover.jpg"};
    SGTestPlayerState *state = [SGTestPlayerState new];
    state.testTrack = track;
    state.testOptions = options;
    state.testPlaying = YES;
    state.testPaused = NO;
    state.testPosition = 33.5;
    state.testDuration = 210;
    usePlayer(player, state);
    sg_stubLyricsLines = nil;
    sg_stubCredit = @"Test Source";
    sg_stubMayHave = YES;
    sg_stubDelay = 120;
    sg_stubRemember = 0;
    sg_stubRequests = 0;
    sg_testPref = NO;

    [runtime applyEnabled:YES];
    CHECK(sg_testPref && [SGWebPlayerSummary() isEqualToString:@"On"], @"runtime turns on and summary is On");
    sg_stubRemember = 0;
    sg_stubRequests = 0;

    NSData *data = [runtime stateData];
    NSDictionary *snap = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
    CHECK([snap isKindOfClass:NSDictionary.class], @"runtime state is valid JSON");
    CHECK(![snap[@"waiting"] boolValue] && [snap[@"playing"] boolValue] && [snap[@"position"] doubleValue] == 33.5 && [snap[@"duration"] doubleValue] == 210, @"runtime maps playback state");
    CHECK([snap[@"shuffle"] boolValue] && [snap[@"repeat"] isEqualToString:@"track"], @"runtime maps shuffle and repeat");
    CHECK([snap[@"now"][@"title"] isEqualToString:@"Runtime Song"] && [snap[@"now"][@"artist"] isEqualToString:@"Runtime Artist"] && [snap[@"now"][@"album"] isEqualToString:@"Runtime Album"], @"runtime maps title, artist and album");
    CHECK([snap[@"now"][@"uri"] isEqualToString:@"spotify:track:4cOdK2wGLETKBW3PvgPWqT"] && [snap[@"now"][@"art"] isEqualToString:@""], @"runtime keeps URI and rejects a non-Spotify artwork host");
    CHECK([snap[@"controls"][@"supported"] boolValue] && [snap[@"controls"][@"toggle"] boolValue] && [snap[@"controls"][@"repeat"] boolValue], @"runtime uses the shared control capabilities");
    CHECK([snap[@"lyrics"][@"status"] isEqualToString:@"loading"] && [snap[@"lyrics"][@"source"] isEqualToString:@"Test Source"] && [snap[@"lyrics"][@"delayMs"] integerValue] == 120, @"runtime reports lyrics loading, source and delay");
    CHECK(sg_stubRemember == 1 && sg_stubRequests == 1, @"runtime remembers the track and asks for lyrics once (remember %ld request %ld)", (long)sg_stubRemember, (long)sg_stubRequests);

    SGKaraokeLine *line = lineWithWords(@[@"Runtime", @"words"], @[@1000, @1500], @[@1400, @2300], 1000, 2500);
    sg_stubLyricsLines = @[line];
    sg_stubCredit = @"Spotify";
    snap = [NSJSONSerialization JSONObjectWithData:[runtime stateData] options:0 error:nil];
    CHECK([snap[@"lyrics"][@"status"] isEqualToString:@"synced"] && [snap[@"lyrics"][@"timing"] isEqualToString:@"words"] && [snap[@"lyrics"][@"synced"] boolValue], @"runtime reports synced word lyrics");
    CHECK([snap[@"lyrics"][@"lines"] count] == 1 && [snap[@"lyrics"][@"lines"][0][@"words"] count] == 2, @"runtime includes timed words");
    CHECK(sg_stubRequests == 1, @"runtime does not ask again when lines exist");

    SGKaraokeLine *plain = lineWithWords(@[@"Plain", @"line"], @[], @[], 0, 0);
    plain.timing = SGKaraokeTimingNone;
    plain.start = 0;
    plain.end = 0;
    sg_stubLyricsLines = @[plain];
    snap = [NSJSONSerialization JSONObjectWithData:[runtime stateData] options:0 error:nil];
    CHECK([snap[@"lyrics"][@"status"] isEqualToString:@"plain"] && ![snap[@"lyrics"][@"synced"] boolValue] && [snap[@"lyrics"][@"lines"][0][@"timing"] isEqualToString:@"none"], @"runtime reports plain lyrics");

    state.testTrack = [SGTestTrack new];
    snap = [NSJSONSerialization JSONObjectWithData:[runtime stateData] options:0 error:nil];
    CHECK([snap[@"waiting"] boolValue] && ![snap[@"playing"] boolValue], @"runtime reports waiting with no track");
    CHECK([snap[@"now"][@"title"] isEqualToString:@""] && [snap[@"lyrics"][@"status"] isEqualToString:@"none"], @"waiting state has empty track and no lyrics");

    state.testTrack = track;
    sg_stubLyricsLines = nil;
    sg_stubMayHave = NO;
    snap = [NSJSONSerialization JSONObjectWithData:[runtime stateData] options:0 error:nil];
    CHECK([snap[@"lyrics"][@"status"] isEqualToString:@"none"], @"runtime reports no lyrics when none may exist");

    player.lastCommand = nil;
    NSDictionary *result = [runtime performControl:@"toggle" value:nil];
    CHECK([result[@"ok"] boolValue] && [player.lastCommand isEqualToString:@"pause"], @"runtime dispatches pause");
    result = [runtime performControl:@"seek" value:@"bad"];
    CHECK(![result[@"ok"] boolValue] && [result[@"status"] integerValue] == 400, @"runtime rejects string seek");
    result = [runtime performControl:@"seek" value:@(42.5)];
    CHECK([result[@"ok"] boolValue] && player.lastSeek == 42.5, @"runtime dispatches seek");
    result = [runtime performControl:@"seek" value:@(-1)];
    CHECK(![result[@"ok"] boolValue] && [result[@"status"] integerValue] == 400, @"runtime rejects negative seek");
    result = [runtime performControl:@"shuffle" value:@"yes"];
    CHECK(![result[@"ok"] boolValue] && [result[@"status"] integerValue] == 400, @"runtime rejects non-number shuffle");
    result = [runtime performControl:@"shuffle" value:@YES];
    CHECK([result[@"ok"] boolValue] && player.shuffling, @"runtime dispatches shuffle");
    result = [runtime performControl:@"repeat" value:@"context"];
    CHECK([result[@"ok"] boolValue] && player->repeatContextFlag && !player->repeatTrackFlag, @"runtime dispatches repeat context");
    result = [runtime performControl:@"repeat" value:@"bogus"];
    CHECK(![result[@"ok"] boolValue] && [result[@"status"] integerValue] == 503, @"runtime surfaces an unsupported repeat mode");
    result = [runtime performControl:@"bogus" value:nil];
    CHECK(![result[@"ok"] boolValue] && [result[@"status"] integerValue] == 400, @"runtime rejects an unknown action");

    SGTestLimitedPlayer *limited = [SGTestLimitedPlayer new];
    usePlayer(limited, state);
    result = [runtime performControl:@"toggle" value:nil];
    CHECK(![result[@"ok"] boolValue] && [result[@"status"] integerValue] == 503, @"runtime reports unavailable player controls");
    snap = [NSJSONSerialization JSONObjectWithData:[runtime stateData] options:0 error:nil];
    CHECK(![snap[@"controls"][@"supported"] boolValue], @"runtime advertises no controls for a limited player");

    usePlayer(player, state);
    [runtime applyEnabled:NO];
    CHECK(!sg_testPref && [[runtime statusText] isEqualToString:@"Off"], @"runtime turns off");
    result = [runtime performControl:@"toggle" value:nil];
    CHECK(![result[@"ok"] boolValue] && [result[@"status"] integerValue] == 503 && [result[@"error"] isEqualToString:@"Web Player is off."], @"runtime refuses controls when off");
    CHECK([SGWebPlayerSummary() isEqualToString:@"Off"], @"summary is Off after disable");
}

static void pumpFor(NSTimeInterval seconds) {
    NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:seconds];
    while (deadline.timeIntervalSinceNow > 0) {
        [[NSRunLoop currentRunLoop] runMode:NSDefaultRunLoopMode beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.01]];
    }
}

static void testTunnelBackgroundAndRecovery(void) {
    fakeReset();
    SGWebPlayerTunnel *tunnel = [[SGWebPlayerTunnel alloc] initWithPort:8787];
    tunnel.healthAttempts = 1;
    tunnel.healthRetryDelay = 0;
    tunnel.resumeAttempts = 1;
    tunnel.resumeRetryDelay = 0;
    NSMutableArray<NSString *> *keys = [NSMutableArray array];
    tunnel.onAccessKeyChanged = ^(NSString *key) { [keys addObject:key ?: @""]; };
    __block int healthCalls = 0;
    __block NSString *nextHealthError = nil;
    tunnel.healthCheck = ^(NSString *base, NSString *accessKey, void (^done)(NSString *error)) {
        healthCalls++;
        done(nextHealthError);
    };

    // Background hides the URL but keeps the engine and key. Engine events while backgrounded
    // remain Backgrounded. Returning to the foreground checks the same route and keeps it.
    [tunnel start];
    fakeEmit(0, SGCloudflareTunnelEventActive, @"https://bg-old.trycloudflare.com", nil);
    CHECK(pumpUntil(^BOOL{ return tunnel.state == SGWebPlayerTunnelStateActive; }, 1.0), @"background test starts Active");
    NSString *oldKey = [tunnel.accessKey copy];
    NSString *oldURL = [tunnel.publicURL copy];
    int before = healthCalls;
    [tunnel handleBackground];
    CHECK(tunnel.state == SGWebPlayerTunnelStateBackgrounded && [tunnel.statusText isEqualToString:@"Backgrounded"], @"background enters Backgrounded state");
    CHECK([tunnel.publicURL length] == 0 && !sg_fake[0].stopped && [tunnel.accessKey isEqualToString:oldKey], @"background hides URL and keeps engine and key");
    fakeEmit(0, SGCloudflareTunnelEventReconnecting, nil, nil);
    pumpFor(0.05);
    CHECK(tunnel.state == SGWebPlayerTunnelStateBackgrounded, @"engine Reconnecting while backgrounded stays Backgrounded");
    fakeEmit(0, SGCloudflareTunnelEventActive, @"https://bg-old.trycloudflare.com", nil);
    pumpFor(0.05);
    CHECK(tunnel.state == SGWebPlayerTunnelStateBackgrounded && [tunnel.publicURL length] == 0 && healthCalls == before, @"engine Active while backgrounded stays Backgrounded without exposing URL");
    [tunnel handleBackgroundExpired];
    CHECK(tunnel.state == SGWebPlayerTunnelStateBackgrounded && !sg_fake[0].stopped, @"background expiration is recorded without killing the engine");
    [tunnel handleForeground];
    CHECK(tunnel.state == SGWebPlayerTunnelStateReconnecting && [tunnel.publicURL length] == 0, @"foreground hides URL while verifying");
    CHECK(pumpUntil(^BOOL{ return tunnel.state == SGWebPlayerTunnelStateActive; }, 1.0), @"healthy background route returns Active");
    CHECK(healthCalls == before + 1 && sg_fakeCount == 1 && [tunnel.accessKey isEqualToString:oldKey] && [tunnel.publicURL isEqualToString:oldURL], @"healthy background route keeps engine, key and URL");
    [tunnel stop];
    fakeEmit(0, SGCloudflareTunnelEventStopped, nil, nil);
    CHECK(pumpUntil(^BOOL{ return tunnel.state == SGWebPlayerTunnelStateOff; }, 1.0), @"background test stop turns off");

    // Returning from background with a dead route stops the old engine, waits for terminal,
    // clears the old key, and starts one replacement with a new key and URL.
    fakeReset();
    nextHealthError = nil;
    [tunnel start];
    fakeEmit(0, SGCloudflareTunnelEventActive, @"https://bg-dead.trycloudflare.com", nil);
    CHECK(pumpUntil(^BOOL{ return tunnel.state == SGWebPlayerTunnelStateActive; }, 1.0), @"dead background test starts Active");
    oldKey = [tunnel.accessKey copy];
    [tunnel handleBackground];
    CHECK(tunnel.state == SGWebPlayerTunnelStateBackgrounded, @"dead background test enters Backgrounded");
    nextHealthError = @"The public URL did not answer.";
    [tunnel handleForeground];
    CHECK(tunnel.state == SGWebPlayerTunnelStateReconnecting && [tunnel.publicURL length] == 0, @"dead foreground route hides URL");
    CHECK(pumpUntil(^BOOL{ return sg_fake[0].stopped; }, 1.0) && sg_fakeCount == 1 && !sg_fake[0].released && [tunnel.accessKey isEqualToString:oldKey], @"dead foreground route waits for old terminal and keeps key until then");
    fakeEmit(0, SGCloudflareTunnelEventStopped, nil, nil);
    CHECK(pumpUntil(^BOOL{ return sg_fakeCount == 2 && tunnel.state == SGWebPlayerTunnelStateStarting; }, 1.0), @"old terminal starts one replacement tunnel");
    CHECK(sg_fake[0].released && tunnel.accessKey.length == 32 && ![tunnel.accessKey isEqualToString:oldKey] && [tunnel.publicURL length] == 0, @"replacement uses a new key and hides URL");
    nextHealthError = nil;
    fakeEmit(1, SGCloudflareTunnelEventActive, @"https://bg-dead-new.trycloudflare.com", nil);
    CHECK(pumpUntil(^BOOL{ return tunnel.state == SGWebPlayerTunnelStateActive; }, 1.0), @"replacement after background becomes Active");
    CHECK([tunnel.publicURL rangeOfString:@"bg-dead-new.trycloudflare.com/#k="].location != NSNotFound && ![tunnel.publicURL isEqualToString:oldURL], @"replacement after background shows the new URL");
    [tunnel stop];
    fakeEmit(1, SGCloudflareTunnelEventStopped, nil, nil);
    CHECK(pumpUntil(^BOOL{ return tunnel.state == SGWebPlayerTunnelStateOff; }, 1.0), @"dead background replacement stops cleanly");

    // Engine failure while backgrounded records no new error or URL, clears the key, does not
    // auto-replace, and lets the next foreground start a fresh tunnel.
    fakeReset();
    nextHealthError = nil;
    [tunnel start];
    fakeEmit(0, SGCloudflareTunnelEventActive, @"https://bg-fail-old.trycloudflare.com", nil);
    CHECK(pumpUntil(^BOOL{ return tunnel.state == SGWebPlayerTunnelStateActive; }, 1.0), @"background failure test starts Active");
    oldKey = [tunnel.accessKey copy];
    [tunnel handleBackground];
    fakeEmit(0, SGCloudflareTunnelEventFailed, nil, @"No connection.");
    CHECK(pumpUntil(^BOOL{ return tunnel.accessKey.length == 0; }, 1.0) && tunnel.state == SGWebPlayerTunnelStateBackgrounded, @"background engine failure clears key and stays Backgrounded");
    pumpFor(0.05);
    CHECK(sg_fakeCount == 1 && sg_fake[0].released && [tunnel.publicURL length] == 0, @"background engine failure does not start a replacement engine");
    [tunnel handleForeground];
    CHECK(pumpUntil(^BOOL{ return sg_fakeCount == 2 && tunnel.state == SGWebPlayerTunnelStateStarting; }, 1.0), @"foreground after background failure starts a fresh engine");
    CHECK(tunnel.accessKey.length == 32 && ![tunnel.accessKey isEqualToString:oldKey], @"foreground after background failure gets a new key");
    nextHealthError = nil;
    fakeEmit(1, SGCloudflareTunnelEventActive, @"https://bg-fail-new.trycloudflare.com", nil);
    CHECK(pumpUntil(^BOOL{ return tunnel.state == SGWebPlayerTunnelStateActive; }, 1.0) && [tunnel.publicURL rangeOfString:@"bg-fail-new.trycloudflare.com/#k="].location != NSNotFound, @"foreground after background failure shows a new URL");
    [tunnel stop];
    fakeEmit(1, SGCloudflareTunnelEventStopped, nil, nil);
    CHECK(pumpUntil(^BOOL{ return tunnel.state == SGWebPlayerTunnelStateOff; }, 1.0), @"background failure tunnel stops cleanly");

    // An engine failure after a verified Active route replaces the tunnel automatically and
    // gives up after three replacements instead of looping forever.
    fakeReset();
    nextHealthError = nil;
    [tunnel start];
    fakeEmit(0, SGCloudflareTunnelEventActive, @"https://auto-old.trycloudflare.com", nil);
    CHECK(pumpUntil(^BOOL{ return tunnel.state == SGWebPlayerTunnelStateActive; }, 1.0), @"auto recovery test starts Active");
    oldKey = [tunnel.accessKey copy];
    fakeEmit(0, SGCloudflareTunnelEventFailed, nil, @"The Cloudflare tunnel stopped unexpectedly.");
    CHECK(pumpUntil(^BOOL{ return sg_fakeCount == 2 && tunnel.state == SGWebPlayerTunnelStateStarting; }, 1.0), @"engine failure after Active starts replacement 1");
    CHECK(tunnel.accessKey.length == 32 && ![tunnel.accessKey isEqualToString:oldKey] && [tunnel.publicURL length] == 0, @"replacement 1 uses a new key and hides URL");
    fakeEmit(1, SGCloudflareTunnelEventFailed, nil, @"network down");
    CHECK(pumpUntil(^BOOL{ return sg_fakeCount == 3; }, 1.0), @"replacement failure starts replacement 2");
    fakeEmit(2, SGCloudflareTunnelEventFailed, nil, @"network down");
    CHECK(pumpUntil(^BOOL{ return sg_fakeCount == 4; }, 1.0), @"replacement failure starts replacement 3");
    fakeEmit(3, SGCloudflareTunnelEventFailed, nil, @"network down");
    CHECK(pumpUntil(^BOOL{ return tunnel.state == SGWebPlayerTunnelStateUnavailable; }, 1.0), @"fourth failure gives up in Unavailable");
    pumpFor(0.05);
    CHECK([tunnel.errorMessage rangeOfString:@"could not recover"].location != NSNotFound && tunnel.accessKey.length == 0 && [tunnel.publicURL length] == 0 && sg_fakeCount == 4, @"recovery cap stops retries, clears key and hides URL");

    // Losing the network path hides the URL; regaining it verifies the same route and keeps it.
    fakeReset();
    nextHealthError = nil;
    [tunnel start];
    fakeEmit(0, SGCloudflareTunnelEventActive, @"https://path-old.trycloudflare.com", nil);
    CHECK(pumpUntil(^BOOL{ return tunnel.state == SGWebPlayerTunnelStateActive; }, 1.0), @"path test starts Active");
    oldKey = [tunnel.accessKey copy];
    oldURL = [tunnel.publicURL copy];
    before = healthCalls;
    [tunnel handlePathUnavailable];
    CHECK(tunnel.state == SGWebPlayerTunnelStateReconnecting && [tunnel.publicURL length] == 0 && [tunnel.accessKey isEqualToString:oldKey], @"path loss hides URL and goes Reconnecting");
    [tunnel handlePathChange];
    CHECK(pumpUntil(^BOOL{ return healthCalls == before + 1 && tunnel.state == SGWebPlayerTunnelStateActive; }, 4.0), @"usable path after 2 seconds revalidates the route");
    CHECK([tunnel.accessKey isEqualToString:oldKey] && [tunnel.publicURL isEqualToString:oldURL] && sg_fakeCount == 1, @"usable path keeps engine, key and URL");
    nextHealthError = @"The public URL returned HTTP 530.";
    [keys removeAllObjects];
    [tunnel handlePathChange];
    CHECK(pumpUntil(^BOOL{ return sg_fake[0].stopped; }, 4.0) && tunnel.state == SGWebPlayerTunnelStateReconnecting && [tunnel.publicURL length] == 0 && sg_fakeCount == 1 && !sg_fake[0].released, @"failed path check stops old engine before replacement");
    fakeEmit(0, SGCloudflareTunnelEventStopped, nil, nil);
    CHECK(pumpUntil(^BOOL{ return sg_fakeCount == 2 && tunnel.state == SGWebPlayerTunnelStateStarting; }, 1.0), @"path failure starts one replacement");
    CHECK(sg_fake[0].released && tunnel.accessKey.length == 32 && ![tunnel.accessKey isEqualToString:oldKey] && keys.count == 2 && [keys[0] isEqualToString:@""] && [keys[1] isEqualToString:tunnel.accessKey], @"path replacement clears old key before new key");
    nextHealthError = nil;
    fakeEmit(1, SGCloudflareTunnelEventActive, @"https://path-new.trycloudflare.com", nil);
    CHECK(pumpUntil(^BOOL{ return tunnel.state == SGWebPlayerTunnelStateActive; }, 1.0) && [tunnel.publicURL rangeOfString:@"path-new.trycloudflare.com/#k="].location != NSNotFound, @"path replacement shows new URL");
    [tunnel stop];
    fakeEmit(1, SGCloudflareTunnelEventStopped, nil, nil);
    CHECK(pumpUntil(^BOOL{ return tunnel.state == SGWebPlayerTunnelStateOff; }, 1.0), @"path replacement stops cleanly");

    // Starting while the old engine is still stopping queues exactly one replacement.
    fakeReset();
    [tunnel start];
    fakeEmit(0, SGCloudflareTunnelEventActive, @"https://rapid-old.trycloudflare.com", nil);
    CHECK(pumpUntil(^BOOL{ return tunnel.state == SGWebPlayerTunnelStateActive; }, 1.0), @"rapid test starts Active");
    oldKey = [tunnel.accessKey copy];
    [tunnel stop];
    CHECK(tunnel.state == SGWebPlayerTunnelStateStopping && sg_fake[0].stopped && !sg_fake[0].released, @"rapid stop waits for terminal");
    [tunnel start];
    CHECK(tunnel.state == SGWebPlayerTunnelStateStarting && sg_fakeCount == 1 && [tunnel.publicURL length] == 0, @"start during stop queues replacement without overlap");
    fakeEmit(0, SGCloudflareTunnelEventStopped, nil, nil);
    CHECK(pumpUntil(^BOOL{ return sg_fakeCount == 2 && tunnel.state == SGWebPlayerTunnelStateStarting; }, 1.0) && sg_fake[0].released, @"old terminal starts queued replacement once old handle is released");
    CHECK(tunnel.accessKey.length == 32 && ![tunnel.accessKey isEqualToString:oldKey], @"queued replacement has a new key");
    fakeEmit(1, SGCloudflareTunnelEventActive, @"https://rapid-new.trycloudflare.com", nil);
    CHECK(pumpUntil(^BOOL{ return tunnel.state == SGWebPlayerTunnelStateActive; }, 1.0) && [tunnel.publicURL rangeOfString:@"rapid-new.trycloudflare.com/#k="].location != NSNotFound, @"queued replacement becomes Active");
    [tunnel stop];
    fakeEmit(1, SGCloudflareTunnelEventStopped, nil, nil);
    CHECK(pumpUntil(^BOOL{ return tunnel.state == SGWebPlayerTunnelStateOff; }, 1.0), @"rapid test stops cleanly");
}

static void testRuntimeTunnel(void) {
    fakeReset();
    sg_testPref = NO;
    SGWebPlayerRuntime *runtime = [[SGWebPlayerRuntime alloc] init];
    runtime.tunnel.healthAttempts = 1;
    runtime.tunnel.healthRetryDelay = 0;
    runtime.tunnel.resumeAttempts = 1;
    runtime.tunnel.healthCheck = ^(NSString *base, NSString *accessKey, void (^done)(NSString *error)) { done(nil); };
    CHECK(runtime.tunnel.state == SGWebPlayerTunnelStateOff && !runtime.tunnelStatusVisible, @"runtime tunnel starts off");

    // Enabling the tunnel turns on Web Player and starts the local server first.
    [runtime applyTunnelEnabled:YES];
    CHECK(SGWebPlayerIsEnabled(), @"enabling the tunnel turns Web Player on");
    CHECK(pumpUntil(^BOOL{ return runtime.server.isListening && sg_fakeCount == 1; }, 4.0), @"local server starts before the tunnel (listening %d, engines %d)", runtime.server.isListening, sg_fakeCount);
    CHECK(sg_fake[0].port == 8787 && runtime.tunnel.state == SGWebPlayerTunnelStateStarting, @"tunnel starts on port 8787");
    CHECK([runtime.publicURLString length] == 0 && runtime.tunnelStatusVisible && [[runtime tunnelStatusText] isEqualToString:@"Starting…"], @"starting tunnel shows no URL yet");
    fakeEmit(0, SGCloudflareTunnelEventActive, @"https://runtime-test.trycloudflare.com", nil);
    CHECK(pumpUntil(^BOOL{ return runtime.tunnelIsActive; }, 1.5), @"runtime tunnel becomes Active after health check");
    NSString *url = runtime.publicURLString;
    CHECK([url hasPrefix:@"https://runtime-test.trycloudflare.com/#k="] && [runtime.tunnelStatusText isEqualToString:@"Active"], @"runtime shows the generated public URL (%@)", url);
    NSString *key = runtime.tunnel.accessKey;
    CHECK(key.length == 32 && [runtime.server.accessKey isEqualToString:key], @"server requires the tunnel key");
    uint16_t port = runtime.server.port;
    NSString *base = [NSString stringWithFormat:@"http://127.0.0.1:%u", (unsigned)port];
    CHECK([httpRequest(@"GET", [base stringByAppendingString:@"/"], nil, nil)[@"status"] integerValue] == 200, @"page shell loads without the key");
    NSDictionary *deniedState = httpRequest(@"GET", [base stringByAppendingString:@"/state"], nil, nil);
    NSDictionary *allowedState = httpRequest(@"GET", [base stringByAppendingString:@"/state"], @{@"X-Spotium-Key": key}, nil);
    CHECK([deniedState[@"status"] integerValue] == 403, @"loopback state without key is 403 (status %@, body %@, err %@)", deniedState[@"status"], jsonBody(deniedState), deniedState[@"error"]);
    CHECK([allowedState[@"status"] integerValue] == 200, @"loopback state with key is 200 (status %@, body %@, err %@)", allowedState[@"status"], jsonBody(allowedState), allowedState[@"error"]);
    NSData *body = [NSJSONSerialization dataWithJSONObject:@{@"action": @"next"} options:0 error:nil];
    NSDictionary *deniedControl = httpRequest(@"POST", [base stringByAppendingString:@"/control"], @{@"Content-Type": @"application/json"}, body);
    NSDictionary *allowedControl = httpRequest(@"POST", [base stringByAppendingString:@"/control"], @{@"Content-Type": @"application/json", @"X-Spotium-Key": key}, body);
    CHECK([deniedControl[@"status"] integerValue] == 403, @"loopback control without key is 403 (status %@, body %@, err %@)", deniedControl[@"status"], jsonBody(deniedControl), deniedControl[@"error"]);
    CHECK([allowedControl[@"status"] integerValue] == 200, @"loopback control with key is 200 (status %@, body %@, err %@)", allowedControl[@"status"], jsonBody(allowedControl), allowedControl[@"error"]);

    // Turning the tunnel off keeps Web Player and its local server on.
    [runtime applyTunnelEnabled:NO];
    CHECK(runtime.tunnel.state == SGWebPlayerTunnelStateStopping && runtime.server.isListening && runtime.server.accessKey.length == 32, @"stopping the tunnel keeps the local server and key until the engine ends");
    CHECK(!SGHidden(SGKeyWebPlayerTunnel), @"tunnel toggle is off while stopping");
    fakeEmit(0, SGCloudflareTunnelEventStopped, nil, nil);
    CHECK(pumpUntil(^BOOL{ return runtime.tunnel.state == SGWebPlayerTunnelStateOff; }, 1.0), @"tunnel turns off");
    CHECK(SGWebPlayerIsEnabled() && runtime.server.isListening && [runtime.publicURLString length] == 0 && runtime.server.accessKey.length == 0, @"local Web Player stays available after the tunnel stops");
    CHECK([httpRequest(@"GET", [base stringByAppendingString:@"/state"], nil, nil)[@"status"] integerValue] == 200, @"loopback state is open again without the key after tunnel stop");

    // A local server shutdown aborts an active tunnel with a useful error.
    fakeReset();
    [runtime applyTunnelEnabled:YES];
    CHECK(pumpUntil(^BOOL{ return sg_fakeCount == 1; }, 2.0), @"tunnel restarts for shutdown test");
    fakeEmit(0, SGCloudflareTunnelEventActive, @"https://shutdown-test.trycloudflare.com", nil);
    CHECK(pumpUntil(^BOOL{ return runtime.tunnelIsActive; }, 1.5), @"tunnel Active before local shutdown");
    [runtime.server stop];
    CHECK(pumpUntil(^BOOL{ return runtime.tunnel.state == SGWebPlayerTunnelStateUnavailable; }, 1.0), @"server shutdown aborts the tunnel");
    CHECK([runtime.tunnelStatusText rangeOfString:@"local Web Player server stopped"].location != NSNotFound && [runtime.publicURLString length] == 0, @"server shutdown error shown and URL cleared");
    CHECK(sg_fake[0].stopped && !sg_fake[0].released && runtime.tunnel.accessKey.length == 32, @"aborted tunnel engine stopped and key kept until terminal");
    fakeEmit(0, SGCloudflareTunnelEventStopped, nil, nil);
    CHECK(pumpUntil(^BOOL{ return runtime.tunnel.accessKey.length == 0; }, 1.0) && sg_fake[0].released, @"aborted tunnel clears the key and releases the engine after terminal");
    CHECK(!SGHidden(SGKeyWebPlayerTunnel), @"tunnel toggle is off after failure");
    [runtime applyEnabled:NO];
    CHECK(runtime.tunnel.state == SGWebPlayerTunnelStateUnavailable && [[runtime tunnelStatusText] rangeOfString:@"local Web Player server stopped"].location != NSNotFound, @"failure stays visible until the next attempt");
}

static void testRuntimeLifecycle(void) {
    fakeReset();
    sg_testPref = NO;
    sg_testTunnelPref = NO;
    SGWebPlayerRuntime *runtime = [[SGWebPlayerRuntime alloc] init];
    runtime.tunnel.healthAttempts = 1;
    runtime.tunnel.healthRetryDelay = 0;
    runtime.tunnel.resumeAttempts = 1;
    runtime.tunnel.resumeRetryDelay = 0;
    __block NSString *healthError = nil;
    runtime.tunnel.healthCheck = ^(NSString *base, NSString *accessKey, void (^done)(NSString *error)) { done(healthError); };
    __block NSInteger backgroundBegan = 0, backgroundEnded = 0;
    __block void (^backgroundExpire)(void) = nil;
    runtime.backgroundTaskBegin = ^UIBackgroundTaskIdentifier(NSString *name, void (^expiration)(void)) {
        backgroundBegan++;
        backgroundExpire = [expiration copy];
        return 4242;
    };
    runtime.backgroundTaskEnd = ^(UIBackgroundTaskIdentifier task) {
        if (task == 4242) backgroundEnded++;
    };
    __block NSInteger urlChanges = 0;
    id observer = [NSNotificationCenter.defaultCenter addObserverForName:SGWebPlayerPublicURLDidChangeNotification object:nil queue:nil usingBlock:^(NSNotification *note) {
        urlChanges++;
    }];

    [runtime applyTunnelEnabled:YES];
    CHECK(pumpUntil(^BOOL{ return runtime.server.isListening && sg_fakeCount == 1; }, 4.0), @"runtime lifecycle tunnel starts");
    fakeEmit(0, SGCloudflareTunnelEventActive, @"https://runtime-bg-old.trycloudflare.com", nil);
    CHECK(pumpUntil(^BOOL{ return runtime.tunnelIsActive; }, 1.5), @"runtime lifecycle tunnel Active");
    NSString *oldKey = [runtime.tunnel.accessKey copy];
    NSString *oldURL = [runtime.publicURLString copy];
    CHECK(oldKey.length == 32 && oldURL.length > 0, @"runtime lifecycle has key and URL");

    // Foreground recovery uses a quiet listener restart. It must not look like a user stop and
    // abort the active tunnel while the probe retries.
    [runtime.server restart];
    CHECK(pumpUntil(^BOOL{ return runtime.server.isListening; }, 4.0), @"quiet listener restart listens again");
    CHECK(runtime.tunnel.state == SGWebPlayerTunnelStateActive && !runtime.server.isStoppedByUser && [runtime.publicURLString isEqualToString:oldURL], @"quiet listener restart does not abort or hide the active tunnel");

    // Background event: begin one bounded background task, hide the URL, keep the preference on.
    [NSNotificationCenter.defaultCenter postNotificationName:UIApplicationDidEnterBackgroundNotification object:nil];
    CHECK(pumpUntil(^BOOL{ return runtime.tunnel.state == SGWebPlayerTunnelStateBackgrounded; }, 1.0), @"runtime background event enters Backgrounded");
    CHECK(runtime.tunnelStatusVisible && [[runtime tunnelStatusText] isEqualToString:@"Backgrounded"] && [runtime.publicURLString length] == 0, @"background hides URL and reports Backgrounded");
    CHECK(backgroundBegan == 1 && backgroundEnded == 0 && SGHidden(SGKeyWebPlayerTunnel), @"background asserts one task and leaves tunnel preference on");
    CHECK(backgroundExpire != nil, @"background expiration handler was registered");
    if (backgroundExpire) backgroundExpire();
    CHECK(runtime.tunnel.state == SGWebPlayerTunnelStateBackgrounded && backgroundEnded == 0, @"expiration keeps Backgrounded and does not end an already expired task");

    // Foreground event: local server probe passes, tunnel verifies the same route and keeps it.
    [NSNotificationCenter.defaultCenter postNotificationName:UIApplicationWillEnterForegroundNotification object:nil];
    CHECK(pumpUntil(^BOOL{ return runtime.tunnelIsActive; }, 3.0), @"runtime foreground probe restores Active");
    CHECK([runtime.tunnel.accessKey isEqualToString:oldKey] && [runtime.publicURLString isEqualToString:oldURL] && sg_fakeCount == 1 && urlChanges == 0, @"foreground with healthy route keeps key, URL and engine without URL-change alert");

    // Background again, then return to a dead route: replacement produces a URL-change notification.
    healthError = @"The public URL did not answer.";
    [NSNotificationCenter.defaultCenter postNotificationName:UIApplicationDidEnterBackgroundNotification object:nil];
    CHECK(pumpUntil(^BOOL{ return runtime.tunnel.state == SGWebPlayerTunnelStateBackgrounded; }, 1.0) && backgroundBegan == 2, @"second background asserts another task");
    [NSNotificationCenter.defaultCenter postNotificationName:UIApplicationWillEnterForegroundNotification object:nil];
    CHECK(pumpUntil(^BOOL{ return sg_fake[0].stopped; }, 4.0) && runtime.tunnel.state == SGWebPlayerTunnelStateReconnecting && [runtime.publicURLString length] == 0, @"foreground dead route stops old engine and hides URL");
    CHECK(backgroundEnded == 1, @"foreground ends the active background task");
    fakeEmit(0, SGCloudflareTunnelEventStopped, nil, nil);
    CHECK(pumpUntil(^BOOL{ return sg_fakeCount == 2 && runtime.tunnel.state == SGWebPlayerTunnelStateStarting; }, 2.0), @"foreground dead route starts replacement");
    CHECK(![runtime.tunnel.accessKey isEqualToString:oldKey] && runtime.tunnel.accessKey.length == 32, @"foreground replacement rotates the key");
    healthError = nil;
    fakeEmit(1, SGCloudflareTunnelEventActive, @"https://runtime-bg-new.trycloudflare.com", nil);
    CHECK(pumpUntil(^BOOL{ return runtime.tunnelIsActive; }, 2.0), @"foreground replacement becomes Active");
    CHECK(urlChanges == 1, @"new verified URL posts one URL-change notification");
    NSString *newURL = runtime.publicURLString;
    NSString *newKey = runtime.tunnel.accessKey;
    CHECK([newURL rangeOfString:@"runtime-bg-new.trycloudflare.com/#k="].location != NSNotFound && ![newURL isEqualToString:oldURL], @"runtime exposes the new URL after replacement");
    uint16_t port = runtime.server.port;
    NSString *base = [NSString stringWithFormat:@"http://127.0.0.1:%u", (unsigned)port];
    CHECK([httpRequest(@"GET", [base stringByAppendingString:@"/state"], @{@"X-Spotium-Key": oldKey}, nil)[@"status"] integerValue] == 403, @"old key is rejected after replacement");
    CHECK([httpRequest(@"GET", [base stringByAppendingString:@"/state"], @{@"X-Spotium-Key": newKey}, nil)[@"status"] integerValue] == 200, @"new key is accepted after replacement");

    [NSNotificationCenter.defaultCenter removeObserver:observer];
    [runtime applyTunnelEnabled:NO];
    fakeEmit(1, SGCloudflareTunnelEventStopped, nil, nil);
    CHECK(pumpUntil(^BOOL{ return runtime.tunnel.state == SGWebPlayerTunnelStateOff; }, 1.0), @"runtime lifecycle tunnel stops");
    [runtime applyEnabled:NO];
}


int main(int argc, const char *argv[]) {
    @autoreleasepool {
        testControls();
        testLyricsPayload();
        testSnapshots();
        testArtworkCache();
        testRuntime();
        testHTTPServer();
        testTunnel();
        testTunnelBackgroundAndRecovery();
        testRuntimeTunnel();
        testRuntimeLifecycle();
        printf("Web Player tests: %d checks, %d failures\n", checks, failures);
    }
    return failures ? 1 : 0;
}
