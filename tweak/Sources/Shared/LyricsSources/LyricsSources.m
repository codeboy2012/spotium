// The chain: every source in the order the Lyrics page puts them in, asked one after another, the
// first with timed lyrics answering for the track.
//
// Stopping at the first answer is what makes the lyrics card under the player appear at all. For a
// track Spotify has no lyrics of its own for, the card is only offered when the answer to Spotify's
// lyrics request arrives within about a second of the player building its list of cards; a walk that
// went on through every source for word timing took three seconds and more, and the card never came.
// So the order is the priority, as it reads on the Lyrics page: a source further down is only asked
// when those above it had nothing timed, and then only for what they lacked.
#import "Core/SGCore.h"
#import "LyricsSources.h"
#import "LocalLyrics.h"
#import "Shared/Lyrics/Lyrics.h"
#import "Headers/SPTPlayer.h"
#import <os/lock.h>
#import <stdatomic.h>

static const NSTimeInterval kTimeout = 6;
static const NSUInteger kKeptTracks = 40;

// What the switches were called while Musixmatch was the only source; read once, to carry an
// existing install's settings over to the order.
static NSString *const kLegacyMusixmatch = @"spotifyglass.musixmatchLyrics";
static NSString *const kLegacyAllTracks = @"spotifyglass.musixmatchAllTracks";
static NSString *const kLegacyNetEase = @"spotifyglass.neteaseWordTiming";

@implementation SGLyricsLink
@end

@implementation SGLyricsResult
@end

void SGLyricsNormalizeTextsAndStarts(SGLyricsResult *result) {
    if (![result isKindOfClass:SGLyricsResult.class] || !result.synced) return;
    if (![result.texts isKindOfClass:NSArray.class] || ![result.starts isKindOfClass:NSArray.class]) return;
    NSUInteger count = result.texts.count;
    if (count < 2 || result.starts.count != count) return;
    NSInteger previous = NSIntegerMin;
    BOOL sorted = YES;
    for (NSUInteger i = 0; i < count; i++) {
        id value = result.starts[i];
        NSInteger start = [value isKindOfClass:NSNumber.class] ? [value integerValue] : 0;
        if (i && start < previous) { sorted = NO; break; }
        previous = start;
    }
    if (sorted) return;
    NSMutableArray<NSNumber *> *order = [NSMutableArray arrayWithCapacity:count];
    for (NSUInteger i = 0; i < count; i++) [order addObject:@(i)];
    [order sortWithOptions:NSSortStable usingComparator:^NSComparisonResult(NSNumber *a, NSNumber *b) {
        id leftValue = result.starts[a.unsignedIntegerValue], rightValue = result.starts[b.unsignedIntegerValue];
        NSInteger left = [leftValue isKindOfClass:NSNumber.class] ? [leftValue integerValue] : 0;
        NSInteger right = [rightValue isKindOfClass:NSNumber.class] ? [rightValue integerValue] : 0;
        return left < right ? NSOrderedAscending : left > right ? NSOrderedDescending : NSOrderedSame;
    }];
    NSMutableArray<NSNumber *> *starts = [NSMutableArray arrayWithCapacity:count];
    NSMutableArray<NSString *> *texts = [NSMutableArray arrayWithCapacity:count];
    for (NSNumber *index in order) {
        NSUInteger i = index.unsignedIntegerValue;
        [starts addObject:[result.starts[i] isKindOfClass:NSNumber.class] ? result.starts[i] : @0];
        [texts addObject:[result.texts[i] isKindOfClass:NSString.class] ? result.texts[i] : @""];
    }
    result.starts = starts;
    result.texts = texts;
    if (result.karaokeLines.count) result.karaokeLines = SGKaraokeChronologicalLines(result.karaokeLines);
}

@implementation SGLyricsQuery
@end

@implementation SGLyricsProvider
@end

#pragma mark - the requests the sources share

// Every request any source has lost to the network or to a server too busy to answer, counted so a
// walk can tell "no source has lyrics" from "a source could not say". Only the first is kept.
static _Atomic NSUInteger sg_failures;
// Names noted from outside the player (Pixie's downloaded catalog), for sources that search by name.
static NSMutableDictionary<NSString *, NSDictionary *> *sg_notedNames;

BOOL SGLyricsReplyFailed(NSURLResponse *response, NSError *error) {
    NSInteger status = [response isKindOfClass:NSHTTPURLResponse.class] ? ((NSHTTPURLResponse *)response).statusCode : 0;
    return error || status == 401 || status == 403 || status == 429 || status >= 500;
}

void SGLyricsNoteReply(NSURLResponse *response, NSError *error) {
    if (SGLyricsReplyFailed(response, error)) atomic_fetch_add(&sg_failures, 1);
}

NSURL *SGLyricsURL(NSString *base, NSDictionary<NSString *, NSString *> *query) {
    NSURLComponents *url = [NSURLComponents componentsWithString:base];
    NSMutableArray<NSURLQueryItem *> *items = [NSMutableArray array];
    [query enumerateKeysAndObjectsUsingBlock:^(NSString *name, NSString *value, BOOL *stop) {
        [items addObject:[NSURLQueryItem queryItemWithName:name value:value]];
    }];
    url.queryItems = items;
    return url.URL;
}

static NSMutableURLRequest *requestFor(NSURL *url, NSDictionary<NSString *, NSString *> *headers) {
    if (!url) return nil;
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:url cachePolicy:NSURLRequestReloadIgnoringLocalCacheData timeoutInterval:kTimeout];
    [headers enumerateKeysAndObjectsUsingBlock:^(NSString *name, NSString *value, BOOL *stop) {
        [request setValue:value forHTTPHeaderField:name];
    }];
    return request;
}

static void sendForReply(NSURLRequest *request, void (^done)(NSData *body, NSHTTPURLResponse *response)) {
    if (!request) {
        dispatch_async(dispatch_get_main_queue(), ^{ done(nil, nil); });
        return;
    }
    NSURL *url = request.URL;
    [[NSURLSession.sharedSession dataTaskWithRequest:request completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        NSHTTPURLResponse *reply = [response isKindOfClass:NSHTTPURLResponse.class] ? (NSHTTPURLResponse *)response : nil;
        NSInteger status = reply ? reply.statusCode : 0;
        SGLyricsNoteReply(response, error);
        if (error || status >= 400) SGLog(@"lyrics: %@ answered %ld, error %@", url.host, (long)status, error.localizedDescription);
        NSData *body = error ? nil : data;
        dispatch_async(dispatch_get_main_queue(), ^{ done(body, reply); });
    }] resume];
}

static void send(NSURLRequest *request, void (^done)(NSData *body)) {
    sendForReply(request, ^(NSData *body, NSHTTPURLResponse *response) {
        done(response.statusCode >= 400 ? nil : body);
    });
}

static id jsonIn(NSData *body) {
    return body.length ? [NSJSONSerialization JSONObjectWithData:body options:0 error:nil] : nil;
}

void SGLyricsGetJSON(NSURL *url, NSDictionary<NSString *, NSString *> *headers, void (^done)(id root)) {
    send(requestFor(url, headers), ^(NSData *body) {
        done(jsonIn(body));
    });
}

void SGLyricsGetJSONReply(NSURL *url, NSDictionary<NSString *, NSString *> *headers,
                          void (^done)(id root, NSHTTPURLResponse *reply)) {
    sendForReply(requestFor(url, headers), ^(NSData *body, NSHTTPURLResponse *response) {
        done(jsonIn(body), response);
    });
}

void SGLyricsGetTextReply(NSURL *url, NSDictionary<NSString *, NSString *> *headers,
                          void (^done)(NSString *text, NSHTTPURLResponse *reply)) {
    sendForReply(requestFor(url, headers), ^(NSData *body, NSHTTPURLResponse *response) {
        NSString *text = body.length ? [[NSString alloc] initWithData:body encoding:NSUTF8StringEncoding] : nil;
        done(text, response);
    });
}

void SGLyricsGetText(NSURL *url, void (^done)(NSString *text)) {
    SGLyricsGetTextReply(url, nil, ^(NSString *text, NSHTTPURLResponse *reply) {
        done(reply.statusCode >= 400 ? nil : text);
    });
}

void SGLyricsPostJSON(NSURL *url, NSDictionary<NSString *, NSString *> *headers, id body, void (^done)(id root)) {
    NSData *written = [NSJSONSerialization isValidJSONObject:body]
        ? [NSJSONSerialization dataWithJSONObject:body options:0 error:nil] : nil;
    NSMutableURLRequest *request = written ? requestFor(url, headers) : nil;
    request.HTTPMethod = @"POST";
    request.HTTPBody = written;
    [request setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
    send(request, ^(NSData *answer) {
        done(jsonIn(answer));
    });
}

// A pause this long between two lines gets a ♪, so Spotify's page does not hold the last one.
static const NSInteger kBreakMs = 3000;

void SGLyricsPageLines(NSArray<SGKaraokeLine *> *lines, NSArray<NSNumber *> **starts, NSArray<NSString *> **texts) {
    NSMutableArray<NSNumber *> *at = [NSMutableArray array];
    NSMutableArray<NSString *> *said = [NSMutableArray array];
    // A source may hand its lines over out of time order; Spotify's page expects starts that never go
    // backwards, so sort stably first and keep every emitted time monotonic even with overlaps.
    NSArray<SGKaraokeLine *> *ordered = SGKaraokeChronologicalLines(lines);
    SGKaraokeLine *last = nil;
    NSInteger lastEnd = 0, lastTime = 0, finalEnd = 0;
    for (SGKaraokeLine *line in ordered) {
        if (![line isKindOfClass:SGKaraokeLine.class]) continue;
        NSInteger start = MAX(0, line.start);
        NSInteger end = MAX(start, MAX(0, line.end));
        if (last && start - lastEnd >= kBreakMs) {
            NSInteger breakAt = MAX(lastTime, lastEnd);
            [at addObject:@(breakAt)];
            [said addObject:@"♪"];
            lastTime = breakAt;
        }
        NSString *text = SGKaraokeLineText(line);
        // The backing vocals read on the same line on Spotify's own page, which has one row a line.
        if (line.backing) text = [text stringByAppendingFormat:@" %@", SGKaraokeLineText(line.backing)];
        NSInteger lineStart = MAX(lastTime, start);
        [at addObject:@(lineStart)];
        [said addObject:text];
        last = line;
        lastEnd = end;
        lastTime = lineStart;
        finalEnd = MAX(finalEnd, MAX(end, lineStart));
    }
    if (last) {
        [at addObject:@(MAX(lastTime, finalEnd))];
        [said addObject:@""];
    }
    *starts = at;
    *texts = said;
}

#pragma mark - which sources there are, and in what order

NSArray<SGLyricsProvider *> *SGLyricsAllProviders(void) {
    static NSArray<SGLyricsProvider *> *all;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        SGLyricsProvider *(^make)(NSString *, NSString *, NSString *, SGLyricsAsk) =
        ^(NSString *key, NSString *name, NSString *detail, SGLyricsAsk ask) {
            SGLyricsProvider *provider = [SGLyricsProvider new];
            provider.key = key;
            provider.name = name;
            provider.detail = detail;
            // A source that matches by Spotify's own track id has everything it needs from the
            // start; the imported files match by a link or by local file names too. The rest wait
            // for the player to name the track before they can search.
            provider.needsName = !([key isEqualToString:@"musixmatch"] || [key isEqualToString:@"amll"]
                                   || [key isEqualToString:SGSpicyLyricsKey] || [key isEqualToString:SGImportedLRCKey]);
            provider.ask = ask;
            return provider;
        };
        all = @[
            make(SGImportedLRCKey, @"Imported LRC", @"Your own .lrc files", SGImportedLRCAsk),
            make(SGSpicyLyricsKey, @"Spicy Lyrics", @"Community word syncs, with your own key", SGSpicyLyricsAsk),
            make(@"binilyrics", @"BiniLyrics", @"Apple Music word timing", SGBiniLyricsAsk),
            make(@"amll", @"AMLL", @"Community word timing", SGAMLLAsk),
            make(@"musixmatch", @"Musixmatch", @"Spotify's licensed catalogue", SGMusixmatchAsk),
            make(@"unison", @"Unison", @"Hand-timed, few tracks", SGUnisonAsk),
            make(@"netease", @"NetEase", @"Word timing, censored", SGNetEaseAsk),
            make(@"lrclib", @"LRCLIB", @"Line timing, open fallback", SGLrcLibAsk),
            make(@"petitlyrics", @"PetitLyrics", @"Japanese catalogue, line timing", SGPetitLyricsAsk),
            make(@"qqmusic", @"QQ Music", @"Chinese catalogue, line timing fallback", SGQQMusicAsk),
            make(@"kugou", @"KuGou", @"Chinese catalogue, word timing fallback", SGKuGouAsk),
            make(@"genius", @"Genius", @"Untimed fallback, annotations", SGGeniusAsk),
        ];
    });
    return all;
}

SGLyricsProvider *SGLyricsProviderFor(NSString *key) {
    for (SGLyricsProvider *provider in SGLyricsAllProviders()) {
        if ([provider.key isEqualToString:key]) return provider;
    }
    return nil;
}

// An install from before the order existed keeps what it had: the sources it was using, in the only
// order there was. Nothing is switched on for it that it had not already asked for.
static NSArray<NSString *> *fromLegacyKeys(void) {
    if (!SGFlag(kLegacyMusixmatch, NO)) return @[];
    NSMutableArray<NSString *> *order = [NSMutableArray arrayWithObject:@"musixmatch"];
    if (SGFlag(kLegacyNetEase, NO)) [order addObject:@"netease"];
    return order;
}

// With nothing stored and nothing carried over, every source is on in table order: imported files
// first, then word timing ahead of line timing, and the Chinese catalogs near the fallback end.
static NSArray<NSString *> *defaultOrder(void) {
    NSMutableArray<NSString *> *order = [NSMutableArray array];
    for (SGLyricsProvider *provider in SGLyricsAllProviders()) [order addObject:provider.key];
    return order;
}

NSArray<NSString *> *SGLyricsOrder(void) {
    id stored = [NSUserDefaults.standardUserDefaults arrayForKey:SGKeyLyricsProviders];
    NSArray *legacy = fromLegacyKeys();
    NSArray *keys = [stored isKindOfClass:NSArray.class] ? stored : legacy.count ? legacy : defaultOrder();
    NSMutableArray<NSString *> *order = [NSMutableArray array];
    for (id key in keys) {
        if ([key isKindOfClass:NSString.class] && SGLyricsProviderFor(key) && ![order containsObject:key]) [order addObject:key];
    }
    return order;
}

NSNotificationName const SGLyricsOrderDidChangeNotification = @"spotifyglass.lyricsOrderDidChange";
static _Atomic int sg_orderEnabled = -1;   // -1 unknown, 0 every source off, 1 at least one on
// Serialises the first read of the defaults with a write of the order, so a launch-time read cannot
// store an old answer over the new order.
static os_unfair_lock sg_orderLock = OS_UNFAIR_LOCK_INIT;

void SGLyricsSetOrder(NSArray<NSString *> *keys) {
    os_unfair_lock_lock(&sg_orderLock);
    [NSUserDefaults.standardUserDefaults setObject:keys ?: @[] forKey:SGKeyLyricsProviders];
    atomic_store(&sg_orderEnabled, SGLyricsOrder().count > 0 ? 1 : 0);
    os_unfair_lock_unlock(&sg_orderLock);
    SGLyricsForgetAll();
    void (^post)(void) = ^{
        [NSNotificationCenter.defaultCenter postNotificationName:SGLyricsOrderDidChangeNotification object:nil];
    };
    if (NSThread.isMainThread) post();
    else dispatch_async(dispatch_get_main_queue(), post);
}

BOOL SGLyricsEnabled(void) {
    int known = atomic_load(&sg_orderEnabled);
    if (known >= 0) return known == 1;
    os_unfair_lock_lock(&sg_orderLock);
    known = atomic_load(&sg_orderEnabled);
    if (known < 0) {
        known = SGLyricsOrder().count > 0 ? 1 : 0;
        atomic_store(&sg_orderEnabled, known);
    }
    os_unfair_lock_unlock(&sg_orderLock);
    return known == 1;
}

#pragma mark - what is known about the track

// The player knows every track it has played by name, which is what every source but Musixmatch
// searches by. The track is looked up by id rather than compared with the one playing now: a lyrics
// request often lands a beat before the player moves on to its track, and comparing then left the
// query nameless. A track the player has not reported starts with nothing, and the first source
// that matches by id fills the rest in.
static SGLyricsQuery *queryFor(NSString *trackID) {
    SGLyricsQuery *query = [SGLyricsQuery new];
    query.trackID = trackID;
    SPTPlayerTrack *track = SGKaraokeTrackFor(trackID);
    if (track) {
        query.title = track.trackTitle;
        query.artist = track.artistName;
        NSDictionary<NSString *, NSString *> *metadata = track.metadata;
        id album = metadata[@"album_title"];
        id length = metadata[@"duration"];
        if ([album isKindOfClass:NSString.class]) query.album = album;
        if ([length respondsToSelector:@selector(integerValue)]) query.seconds = [length integerValue] / 1000;
    }
    if (!query.title.length || !query.artist.length) {
        NSDictionary *noted = nil;
        @synchronized (sg_notedNames) { noted = sg_notedNames[trackID]; }
        if (!query.title.length && [noted[@"title"] isKindOfClass:NSString.class]) query.title = noted[@"title"];
        if (!query.artist.length && [noted[@"artist"] isKindOfClass:NSString.class]) query.artist = noted[@"artist"];
    }
    return query;
}

static void learnFrom(SGLyricsQuery *query, SGLyricsResult *result) {
    if (!query.title.length && result.title.length) query.title = result.title;
    if (!query.artist.length && result.artist.length) query.artist = result.artist;
    if (!query.album.length && result.album.length) query.album = result.album;
    if (query.seconds <= 0 && result.seconds > 0) query.seconds = result.seconds;
}

#pragma mark - the walk

@class SGLyricsWalk;
// Main queue only, except sg_missing and sg_credits.
static NSMutableDictionary<NSString *, id> *sg_kept;
static NSMutableDictionary<NSString *, SGLyricsWalk *> *sg_walks;
// One counter per track, bumped when that track's answers are forgotten, so its in-flight walk is stale.
static NSMutableDictionary<NSString *, NSNumber *> *sg_trackEpochs;
static NSMutableSet<NSString *> *sg_missing;
static NSMutableDictionary<NSString *, NSString *> *sg_credits;
// Credits that carry links or must show, by their text, as their sources answered. Main queue.
static NSMutableDictionary<NSString *, SGLyricsResult *> *sg_noted;
static const NSUInteger kNotedCredits = 100;
// Spotify's own has_lyrics per track, as its metadata said. The player's metadata is read many
// times a second while a list scrolls, so a value already noted costs one lookup and no write.
static NSMutableDictionary<NSString *, NSNumber *> *sg_spotifyHas;
static const NSUInteger kNotedTracks = 200;

// Bumped whenever every kept answer is dropped, so a walk already in flight cannot put its old
// answer back into the cache after a source order or key change.
static _Atomic NSUInteger sg_generation;

static void setUp(void) {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        sg_kept = [NSMutableDictionary dictionary];
        sg_walks = [NSMutableDictionary dictionary];
        sg_trackEpochs = [NSMutableDictionary dictionary];
        sg_missing = [NSMutableSet set];
        sg_credits = [NSMutableDictionary dictionary];
        sg_noted = [NSMutableDictionary dictionary];
        sg_spotifyHas = [NSMutableDictionary dictionary];
        sg_notedNames = [NSMutableDictionary dictionary];
    });
}

static void noteCredit(SGLyricsResult *result) {
    if (!result.provider.length || !(result.creditRequired || result.creditLinks.count)) return;
    setUp();
    @synchronized (sg_noted) {
        if (sg_noted.count >= kNotedCredits) [sg_noted removeAllObjects];
        sg_noted[result.provider] = result;
    }
}

// Whether the source's lines are better than what the walk already has: any lines beat none, and
// finer timing beats coarser — words timed beat a line's start, which beats plain text. Read off the
// lines themselves, which say how they were really timed, rather than off what the source claimed.
static BOOL betterLines(SGLyricsResult *merged, SGLyricsResult *fresh) {
    if (!fresh.karaokeLines.count) return NO;
    return !merged.karaokeLines.count || SGKaraokeLinesTiming(fresh.karaokeLines) < SGKaraokeLinesTiming(merged.karaokeLines);
}

static NSString *timingName(NSArray<SGKaraokeLine *> *lines) {
    switch (SGKaraokeLinesTiming(lines)) {
        case SGKaraokeTimingWords: return @"word timed";
        case SGKaraokeTimingLine: return @"line timed";
        default: return @"untimed";
    }
}

// The same for the text Spotify's own page shows: any text beats none, timed beats untimed.
static BOOL betterTexts(SGLyricsResult *merged, SGLyricsResult *fresh) {
    if (!fresh.texts.count) return NO;
    return !merged.texts.count || (fresh.synced && !merged.synced);
}

// How long a lyrics request waits for the player to name its track before the walk starts without a
// name. The request routinely lands a few hundred milliseconds before the player reports the track
// it belongs to, and a walk started in that gap passes over every source that searches by name.
static const NSTimeInterval kNameWait = 1.5, kNamePoll = 0.1;

static BOOL named(SGLyricsQuery *query) {
    return query.title.length && query.artist.length;
}

// One walk down the order for one track.
@interface SGLyricsWalk : NSObject
@property (nonatomic, copy) NSArray<NSString *> *order;
@property (nonatomic) NSUInteger generation, trackGeneration;
@property (nonatomic) NSUInteger index;
@property (nonatomic, strong) SGLyricsQuery *query;
@property (nonatomic, strong) SGLyricsResult *merged;
// Sources that needed a name the query did not have when their turn came.
@property (nonatomic, strong) NSMutableArray<NSString *> *passedOver;
// Callers waiting for this walk; owned by the walk so a forgotten one can finish without touching a new walk.
@property (nonatomic, strong) NSMutableArray *waiting;
// sg_failures when the walk started. Another walk's failure counts too, which at worst asks again.
@property (nonatomic) NSUInteger failuresAtStart;
@end

@implementation SGLyricsWalk
@end

// Main queue. A walk is stale after any ForgetAll, or after its own track was forgotten.
static BOOL walkIsStale(SGLyricsWalk *walk) {
    if (walk.generation != atomic_load(&sg_generation)) return YES;
    return walk.trackGeneration != sg_trackEpochs[walk.query.trackID].unsignedIntegerValue;
}

// A walk that ends with nothing is only an answer when every source got to search. One that passed a
// source over for want of a name asked it nothing, and keeping that as "no lyrics" would stick to the
// track: every later request would get the kept nil, and the lyrics card would be taken off the track
// for the rest of the session. The same goes for a walk during which a request failed: a busy
// server's 503 read as "no lyrics" hid a track's lyrics until Spotify was restarted.
static void finish(SGLyricsWalk *walk) {
    SGLyricsQuery *query = walk.query;
    SGLyricsResult *merged = walk.merged;
    NSString *trackID = query.trackID;
    SGLyricsResult *lyrics = merged.karaokeLines.count || merged.texts.count ? merged : nil;
    BOOL everyoneAsked = !walk.passedOver.count;
    BOOL failed = atomic_load(&sg_failures) != walk.failuresAtStart;
    BOOL stale = walkIsStale(walk);
    // A walk whose sources or track were changed has no answer for its callers: handing them the old
    // lines would let a caller apply lyrics or required credit that the change just dropped.
    SGLyricsResult *answer = stale ? nil : lyrics;
    if (!stale) {
        if (lyrics) noteCredit(lyrics);
        if (lyrics || (everyoneAsked && !failed) || merged.instrumental) {
            if (sg_kept.count >= kKeptTracks) [sg_kept removeAllObjects];
            sg_kept[trackID] = lyrics ?: NSNull.null;
            if (!lyrics) {
                @synchronized (sg_missing) { [sg_missing addObject:trackID]; }
            }
        }
    }
    SGLog(@"lyrics: walk ends with %@", stale ? @"nothing, the walk was superseded; not kept" : lyrics
          ? [NSString stringWithFormat:@"%lu %@ lines from %@, %lu page lines",
             (unsigned long)lyrics.karaokeLines.count, timingName(lyrics.karaokeLines),
             lyrics.provider, (unsigned long)lyrics.texts.count]
          : everyoneAsked && failed ? @"nothing, a request failed on the way; not kept, so the next request asks again"
          : everyoneAsked ? @"nothing"
          : [NSString stringWithFormat:@"nothing, %@ never knowing its name; not kept, so the next request asks again",
             [walk.passedOver componentsJoinedByString:@", "]]);
    SGLyricsWalk *active = sg_walks[trackID];
    if (active == walk) [sg_walks removeObjectForKey:trackID];
    NSArray *waiting = walk.waiting;
    walk.waiting = nil;
    for (void (^done)(SGLyricsResult *) in waiting) done(answer);
}

static void step(SGLyricsWalk *walk) {
    // Stop before asking another source once a source or track change superseded the walk.
    if (walkIsStale(walk)) {
        finish(walk);
        return;
    }
    SGLyricsQuery *query = walk.query;
    SGLyricsResult *merged = walk.merged;
    // A source higher in the order has answered with timed lyrics: that is the answer.
    if (merged.synced && merged.texts.count && merged.karaokeLines.count) {
        finish(walk);
        return;
    }
    if (walk.index >= walk.order.count) {
        // A source that matches by id named the track partway down: the ones passed over ask now,
        // in the order they came in. Once, since they cannot be passed over again with a name.
        if (walk.passedOver.count && named(query)) {
            SGLog(@"lyrics: track named partway, asking %@ after all", [walk.passedOver componentsJoinedByString:@", "]);
            walk.order = walk.passedOver;
            walk.index = 0;
            walk.passedOver = [NSMutableArray array];
            step(walk);
            return;
        }
        finish(walk);
        return;
    }
    SGLyricsProvider *provider = SGLyricsProviderFor(walk.order[walk.index++]);
    if (provider.needsName && !named(query)) {
        [walk.passedOver addObject:provider.key];
        step(walk);
        return;
    }
    provider.ask(query, ^(SGLyricsResult *fresh) {
        if (walkIsStale(walk)) {
            finish(walk);
            return;
        }
        learnFrom(query, fresh);
        if (fresh.instrumental) {
            SGLog(@"lyrics: instrumental, by %@", provider.key);
            merged.instrumental = YES;
            finish(walk);
            return;
        }
        if (betterLines(merged, fresh)) {
            merged.karaokeLines = fresh.karaokeLines;
            merged.wordTimed = fresh.wordTimed;
            merged.provider = fresh.provider.length ? fresh.provider : provider.name;
            merged.creditLinks = fresh.creditLinks;
            merged.creditRequired = fresh.creditRequired;
        }
        if (betterTexts(merged, fresh)) {
            merged.starts = fresh.starts;
            merged.texts = fresh.texts;
            merged.synced = fresh.synced;
            if (!merged.provider) {
                merged.provider = fresh.provider.length ? fresh.provider : provider.name;
                merged.creditLinks = fresh.creditLinks;
                merged.creditRequired = fresh.creditRequired;
            }
            SGLyricsNormalizeTextsAndStarts(merged);
        }
        step(walk);
    });
}

static void startWalk(SGLyricsWalk *walk) {
    SGLyricsQuery *query = walk.query;
    SGLog(@"lyrics: asking %@ for a %lds track", [SGLyricsOrder() componentsJoinedByString:@", "], (long)query.seconds);
    walk.order = SGLyricsOrder();
    step(walk);
}

// Starts the walk as soon as the player has named the track, or once it has waited long enough
// that it is not going to: a track opened for something other than what is playing is never named.
static void whenNamed(SGLyricsWalk *walk, NSTimeInterval waited) {
    SGLyricsQuery *query = queryFor(walk.query.trackID);
    walk.query = query;
    if (walkIsStale(walk)) {
        finish(walk);
        return;
    }
    if (named(query) || waited >= kNameWait) {
        if (!named(query)) SGLog(@"lyrics: the player did not name the track in %.1fs", waited);
        startWalk(walk);
        return;
    }
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(kNamePoll * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        whenNamed(walk, waited + kNamePoll);
    });
}

void SGLyricsForgetAll(void) {
    void (^clear)(void) = ^{
        setUp();
        atomic_fetch_add(&sg_generation, 1);
        [sg_kept removeAllObjects];
        [sg_walks removeAllObjects];
        [sg_trackEpochs removeAllObjects];
        @synchronized (sg_missing) { [sg_missing removeAllObjects]; }
        @synchronized (sg_credits) { [sg_credits removeAllObjects]; }
        @synchronized (sg_noted) { [sg_noted removeAllObjects]; }
        SGAMLLForget(nil);
        SGSpicyLyricsForget(nil);
    };
    if (NSThread.isMainThread) clear();
    else dispatch_async(dispatch_get_main_queue(), clear);
}

void SGLyricsForgetTrack(NSString *trackID) {
    if (![trackID isKindOfClass:NSString.class] || !trackID.length) return;
    void (^clear)(void) = ^{
        setUp();
        sg_trackEpochs[trackID] = @(sg_trackEpochs[trackID].unsignedIntegerValue + 1);
        SGLyricsWalk *walk = sg_walks[trackID];
        if (walk) [sg_walks removeObjectForKey:trackID];
        [sg_kept removeObjectForKey:trackID];
        @synchronized (sg_missing) { [sg_missing removeObject:trackID]; }
        @synchronized (sg_credits) { [sg_credits removeObjectForKey:trackID]; }
        SGAMLLForget(trackID);
        SGSpicyLyricsForget(trackID);
    };
    if (NSThread.isMainThread) clear();
    else dispatch_async(dispatch_get_main_queue(), clear);
}

void SGLyricsNoteTrackNames(NSString *trackID, NSString *title, NSString *artist) {
    // Metadata can come from outside Spotify (Pixie's downloaded catalog): check the types before
    // asking for length, or a number or dictionary would raise an unrecognized selector.
    if (![trackID isKindOfClass:NSString.class] || !trackID.length) return;
    NSString *cleanTitle = [title isKindOfClass:NSString.class] && title.length ? [title copy] : nil;
    NSString *cleanArtist = [artist isKindOfClass:NSString.class] && artist.length ? [artist copy] : nil;
    if (!cleanTitle && !cleanArtist) return;
    setUp();
    @synchronized (sg_notedNames) {
        if (sg_notedNames.count >= kNotedTracks && !sg_notedNames[trackID]) [sg_notedNames removeAllObjects];
        NSMutableDictionary *names = [NSMutableDictionary dictionary];
        if (cleanTitle.length) names[@"title"] = cleanTitle;
        if (cleanArtist.length) names[@"artist"] = cleanArtist;
        if (names.count) sg_notedNames[trackID] = names;
    }
}

void SGLyricsFetch(NSString *trackID, void (^done)(SGLyricsResult *result)) {
    setUp();
    dispatch_async(dispatch_get_main_queue(), ^{
        if (!trackID.length) {
            done(nil);
            return;
        }
        id kept = sg_kept[trackID];
        if (kept) {
            done(kept == NSNull.null ? nil : kept);
            return;
        }
        SGLyricsWalk *walk = sg_walks[trackID];
        if (walk && !walkIsStale(walk)) {
            [walk.waiting addObject:[done copy]];
            return;
        }
        walk = [SGLyricsWalk new];
        walk.generation = atomic_load(&sg_generation);
        walk.trackGeneration = sg_trackEpochs[trackID].unsignedIntegerValue;
        walk.query = queryFor(trackID);
        walk.merged = [SGLyricsResult new];
        walk.passedOver = [NSMutableArray array];
        walk.waiting = [NSMutableArray arrayWithObject:[done copy]];
        walk.failuresAtStart = atomic_load(&sg_failures);
        sg_walks[trackID] = walk;
        whenNamed(walk, 0);
    });
}

BOOL SGLyricsMayHave(NSString *trackID) {
    setUp();
    @synchronized (sg_missing) { return ![sg_missing containsObject:trackID]; }
}

void SGLyricsPrefetch(NSString *trackID) {
    if (!trackID.length) return;
    SGLyricsFetch(trackID, ^(SGLyricsResult *result) {});
}

NSInteger SGLyricsSpotifyHas(NSString *trackID) {
    setUp();
    if (!trackID) return -1;
    @synchronized (sg_spotifyHas) {
        NSNumber *has = sg_spotifyHas[trackID];
        return has ? has.integerValue : -1;
    }
}

void SGLyricsNoteSpotifyHas(NSString *trackID, BOOL has) {
    setUp();
    if (!trackID.length) return;
    @synchronized (sg_spotifyHas) {
        NSNumber *noted = sg_spotifyHas[trackID];
        if (noted && noted.boolValue == has) return;
        if (sg_spotifyHas.count >= kNotedTracks) [sg_spotifyHas removeAllObjects];
        sg_spotifyHas[trackID] = @(has);
    }
}

NSString *const SGLyricsOwnRequestKey = @"spotifyglass.ownRequest";

// The cards under the player load together, and the list is shown without any card still loading
// once this many milliseconds have passed (NowPlaying_ScrollImpl's scrollCardsAsyncLoadingTimeoutMs,
// 2 s unless the server says otherwise, 1 s at the least). The lyrics card is one of them and waits
// for the color-lyrics reply, which with a source of the mod's on comes after the chain has answered;
// so the wait is set to the most the flag allows.
id SGLyricsForcedFlag(NSString *key) {
    if (!SGLyricsEnabled()) return nil;
    if ([key isEqualToString:@"ios-nowplaying-scroll-impl.scroll_cards_async_loading_timeout_ms"]) return @5000;
    return nil;
}

// After an override; no row shows the timeout, so nothing is locked.
__attribute__((constructor)) static void registerForcer(void) {
    SGRegisterFlagForcer(NO, ^id(NSString *key) { return SGLyricsForcedFlag(key); }, nil);
}

#pragma mark - the language of translations

NSArray<NSString *> *SGLyricsTranslationLanguages(void) {
    return @[@"", @"ar", @"zh-Hans", @"zh-Hant", @"cs", @"da", @"nl", @"en", @"fi", @"fr", @"de", @"el", @"he",
             @"hi", @"hu", @"id", @"it", @"ja", @"ko", @"nb", @"pl", @"pt", @"ro", @"ru", @"sk", @"es", @"sv",
             @"th", @"tr", @"uk", @"vi"];
}

NSArray<NSString *> *SGLyricsTranslationLanguageNames(void) {
    NSLocale *english = [NSLocale localeWithLocaleIdentifier:@"en"];
    NSMutableArray<NSString *> *names = [NSMutableArray array];
    for (NSString *tag in SGLyricsTranslationLanguages()) {
        [names addObject:tag.length ? [english localizedStringForLocaleIdentifier:tag] ?: tag : @"Any"];
    }
    return names;
}

NSString *SGLyricsTranslationLanguage(void) {
    NSArray<NSString *> *tags = SGLyricsTranslationLanguages();
    NSInteger index = SGInt(SGKeyLyricsTranslationLanguage, 0);
    return index > 0 && index < (NSInteger)tags.count ? tags[(NSUInteger)index] : nil;
}

NSString *SGLyricsCreditFor(NSString *trackID) {
    setUp();
    @synchronized (sg_credits) { return trackID ? sg_credits[trackID] : nil; }
}

void SGLyricsSetCredit(NSString *trackID, NSString *name) {
    setUp();
    if (!trackID.length) return;
    @synchronized (sg_credits) {
        if (sg_credits.count >= kKeptTracks) [sg_credits removeAllObjects];
        sg_credits[trackID] = name ?: @"Spotify";
    }
}

BOOL SGLyricsCreditRequired(NSString *credit) {
    if (!credit.length) return NO;
    setUp();
    @synchronized (sg_noted) { return sg_noted[credit].creditRequired; }
}

NSArray<SGLyricsLink *> *SGLyricsCreditLinks(NSString *text) {
    if (!text.length) return nil;
    setUp();
    @synchronized (sg_noted) {
        SGLyricsResult *exact = sg_noted[text];
        if (exact) return exact.creditLinks;
        // The longest credit the text holds, so "Spicy Lyrics, synced by a" is not read as a shorter one.
        SGLyricsResult *found = nil;
        for (NSString *credit in sg_noted) {
            if ([text containsString:credit] && credit.length > found.provider.length) found = sg_noted[credit];
        }
        return found.creditLinks;
    }
}


// Once, at launch: the keys Musixmatch owned alone become an order, so the Lyrics page opens on what
// the install was already doing rather than on nothing.
void SGLyricsMigrateLegacyKeys(void) {
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    if ([defaults objectForKey:SGKeyLyricsProviders]) return;
    NSArray<NSString *> *order = fromLegacyKeys();
    if (!order.count) return;
    SGLyricsSetOrder(order);
    SGSetEnabled(SGKeyLyricsAllTracks, SGFlag(kLegacyAllTracks, NO));
    SGLog(@"lyrics: carried the Musixmatch switches over as %@", [order componentsJoinedByString:@", "]);
}
