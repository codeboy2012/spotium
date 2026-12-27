// Where the karaoke page gets its lines and its clock. The color-lyrics body is copied as it passes
// Spotify's URLSession delegates, untouched, and kept per track, since the
// page may open long after the request finished. The clock is SPTEsperantoPlayer's state, asked for on
// every frame: the player is caught the first time the app asks it, and its position runs on by itself.
// With a source of the mod's on, the color-lyrics body is Shared/LyricsSources' to answer and it
// hands the lines over.
#import "Core/SGCore.h"
#import "Lyrics.h"
#import "LyricsDelayCore.h"
#import "Shared/AudioEffects/AudioEffectsPresets.h"
#import "Shared/LockScreenLyrics/LockScreenLyrics.h"
#import "Shared/LyricsSources/LyricsSources.h"
#import "Shared/LyricsSources/LocalLyrics.h"
#import "Headers/SPTPlayer.h"

static const NSUInteger kKeptTracks = 40;
static const NSUInteger kSeenTracks = 200;
// A track whose request was lost may be asked for again after this long, twice as long after each loss
// in a row up to the most: soon enough for the song still playing, not so soon that a busy server is pressed.
static const NSTimeInterval kRetryPause = 10, kRetryPauseMost = 60;
// What spclient needs from a request to answer it as the signed-in app.
static NSString *const kSpclientHeaders[] = {@"authorization", @"client-token", @"app-platform", @"spotify-app-version", @"user-agent", @"accept-language"};

static NSMutableDictionary<NSString *, NSArray<SGKaraokeLine *> *> *sg_lyrics;
static NSMutableSet<NSString *> *sg_requested;
// Of those, the ones with a request still out or waiting out its pause. A full cache spares their lines
// and leaves them asked for, so no second request runs beside the first.
static NSMutableSet<NSString *> *sg_asking;
static NSMutableDictionary<NSString *, NSNumber *> *sg_losses;   // requests lost in a row, by track
static NSMutableDictionary<NSString *, NSNumber *> *sg_askAfter; // uptime before which a track is not asked again
static NSMutableSet<NSString *> *sg_spotifySettled;              // tracks whose Spotify reply was handled
// Bumped when source settings change, so an answer requested under the old selection is dropped.
static NSUInteger sg_generation;
static NSDictionary<NSString *, NSString *> *sg_spclientHeaders;
static __weak id sg_player;
// Every track the player has reported, by id, so a source can name a track that is not the one
// playing at the moment it is asked: a lyrics request routinely lands a beat before the player
// moves on to its track. The last object seen is kept by pointer so the check on each call is free,
// and its id behind it, since the player hands out a fresh object with every state it reports.
static NSMutableDictionary<NSString *, SPTPlayerTrack *> *sg_seenTracks;
static __weak SPTPlayerTrack *sg_lastSeen;
static NSString *sg_lastSeenID;   // the player makes a new track object on every state it reports, so the id is what tells a change
// Written on the main queue, read on URL session threads: 1 when a source of the mod's answers the
// color-lyrics request instead of Spotify. Accessed only through __atomic builtins.
static int sg_ownSources;
static char kBodyKey;

static NSString *trackInURL(NSURL *url) {
    NSString *path = url.path;
    NSRange marker = [path rangeOfString:@"/color-lyrics/v2/track/"];
    if (marker.location == NSNotFound) return nil;
    NSString *track = [[path substringFromIndex:NSMaxRange(marker)] componentsSeparatedByString:@"/"].firstObject;
    return track.length ? track : nil;
}

static void rememberHeaders(NSURLSession *session, NSURLRequest *request) {
    if (![request.URL.host containsString:@"spclient"]) return;
    NSMutableDictionary<NSString *, NSString *> *all = [NSMutableDictionary dictionary];
    [session.configuration.HTTPAdditionalHeaders enumerateKeysAndObjectsUsingBlock:^(id key, id value, BOOL *stop) {
        if ([key isKindOfClass:NSString.class] && [value isKindOfClass:NSString.class]) all[[key lowercaseString]] = value;
    }];
    [request.allHTTPHeaderFields enumerateKeysAndObjectsUsingBlock:^(NSString *key, NSString *value, BOOL *stop) {
        all[key.lowercaseString] = value;
    }];
    if (!all[@"authorization"]) return;
    NSMutableDictionary<NSString *, NSString *> *headers = [NSMutableDictionary dictionary];
    for (NSUInteger i = 0; i < sizeof(kSpclientHeaders) / sizeof(*kSpclientHeaders); i++) {
        NSString *name = kSpclientHeaders[i];
        if (all[name]) headers[name] = all[name];
    }
    dispatch_async(dispatch_get_main_queue(), ^{ sg_spclientHeaders = headers; });
}

static SPTPlayerState *playerState(void);
static NSString *idOf(SPTPlayerTrack *track);

// The track after this one, when the player knows it.
static SPTPlayerTrack *upNextIn(SPTPlayerState *state) {
    id future = [state respondsToSelector:@selector(future)] ? state.future : nil;
    id next = [future isKindOfClass:NSArray.class] ? [(NSArray *)future firstObject] : nil;
    return [next isKindOfClass:objc_getClass("SPTPlayerTrack")] ? next : nil;
}

// Main queue only. A full cache is emptied but for the track playing, the one up next and those still
// being asked for; what goes can be asked for again.
static void keep(NSString *track, NSArray<SGKaraokeLine *> *lines) {
    // Every path into the cache passes here, so out-of-order source lines are put in time order once.
    lines = SGKaraokeChronologicalLines(lines);
    if (sg_lyrics.count >= kKeptTracks && !sg_lyrics[track]) {
        NSMutableSet<NSString *> *spared = [sg_asking mutableCopy];
        SPTPlayerState *state = playerState();
        NSString *playing = idOf(state.track), *next = idOf(upNextIn(state));
        if (playing) [spared addObject:playing];
        if (next) [spared addObject:next];
        for (NSString *kept in sg_lyrics.allKeys) {
            if ([spared containsObject:kept]) continue;
            [sg_lyrics removeObjectForKey:kept];
            [sg_requested removeObject:kept];
            [sg_askAfter removeObjectForKey:kept];
            [sg_spotifySettled removeObject:kept];
        }
    }
    sg_lyrics[track] = lines;
}

void SGKaraokeKeepLines(NSString *track, NSArray<SGKaraokeLine *> *lines) {
    dispatch_async(dispatch_get_main_queue(), ^{ keep(track, lines); });
}

static void received(NSURLSession *session, NSURLSessionTask *task, NSData *data) {
    rememberHeaders(session, task.currentRequest);
    if (__atomic_load_n(&sg_ownSources, __ATOMIC_RELAXED) || !trackInURL(task.currentRequest.URL)) return;
    NSMutableData *body = objc_getAssociatedObject(task, &kBodyKey);
    if (!body) objc_setAssociatedObject(task, &kBodyKey, (body = [NSMutableData data]), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [body appendData:data];
}

static void completed(NSURLSessionTask *task, NSError *error) {
    NSMutableData *body = objc_getAssociatedObject(task, &kBodyKey);
    if (!body) {
        NSString *path = task.currentRequest.URL.path;
        if (!__atomic_load_n(&sg_ownSources, __ATOMIC_RELAXED) && [path.lowercaseString containsString:@"lyrics"]) SGLog(@"karaoke: lyrics request not read (%@)", error.localizedDescription);
        return;
    }
    objc_setAssociatedObject(task, &kBodyKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    NSString *track = trackInURL(task.currentRequest.URL);
    if (error || !track) return;
    NSArray<SGKaraokeLine *> *lines = SGKaraokeLinesFromBody(body);
    SGLog(@"karaoke: lyrics read, %lu bytes, %lu synced lines", (unsigned long)body.length, (unsigned long)lines.count);
    if (lines) SGKaraokeKeepLines(track, lines);
}

NSArray<SGKaraokeLine *> *SGKaraokeLinesForTrack(NSString *trackID) {
    return trackID ? sg_lyrics[trackID] : nil;
}

// Main queue only. A track that just answered with nothing is not asked again on every reader tick.
static void pauseRequests(NSString *trackID) {
    if (!trackID.length) return;
    if (!sg_askAfter) sg_askAfter = [NSMutableDictionary dictionary];
    if (sg_askAfter.count >= kSeenTracks) [sg_askAfter removeAllObjects];
    sg_askAfter[trackID] = @(NSProcessInfo.processInfo.systemUptime + kRetryPause);
}

static BOOL requestsPaused(NSString *trackID) {
    NSNumber *until = sg_askAfter[trackID];
    return until && NSProcessInfo.processInfo.systemUptime < until.doubleValue;
}

// Main queue only. The track stays asked for through the pause, so the readers asking on every tick
// send nothing until it is over.
static void askAgainLater(NSString *trackID, NSUInteger generation) {
    NSUInteger losses = sg_losses[trackID].unsignedIntegerValue;
    sg_losses[trackID] = @(losses + 1);
    NSTimeInterval pause = MIN(kRetryPause * pow(2, losses), kRetryPauseMost);
    SGLog(@"karaoke: lyrics not answered, may ask again in %.0fs", pause);
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(pause * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (generation != sg_generation) return;
        [sg_asking removeObject:trackID];
        [sg_requested removeObject:trackID];
    });
}

NSString *SGKaraokeSpotifyAuthorization(void) {
    return sg_spclientHeaders[@"authorization"];
}

static void requestFromSpotify(NSString *trackID) {
    // A local file has no Spotify catalogue entry to ask about; only an imported LRC can time it.
    if (!trackID.length || [trackID hasPrefix:@"spotify:"]) return;
    if ([sg_spotifySettled containsObject:trackID]) {
        pauseRequests(trackID);
        return;
    }
    NSUInteger generation = sg_generation;
    NSDictionary<NSString *, NSString *> *headers = sg_spclientHeaders;
    if (!headers) {
        // No captured authorization yet: spare the readers from retrying until one arrives.
        pauseRequests(trackID);
        return;
    }
    [sg_requested addObject:trackID];
    [sg_asking addObject:trackID];
    NSString *address = [NSString stringWithFormat:@"https://spclient.wg.spotify.com/color-lyrics/v2/track/%@?format=json&vocalRemoval=false&market=from_token", trackID];
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:address]];
    [headers enumerateKeysAndObjectsUsingBlock:^(NSString *name, NSString *value, BOOL *stop) {
        [request setValue:value forHTTPHeaderField:name];
    }];
    [request setValue:@"application/json" forHTTPHeaderField:@"Accept"];
    // The mod's own, so LyricsHook's request hook does not send it to the donor.
    [NSURLProtocol setProperty:@YES forKey:SGLyricsOwnRequestKey inRequest:request];
    [[NSURLSession.sharedSession dataTaskWithRequest:request completionHandler:^(NSData *body, NSURLResponse *response, NSError *error) {
        NSArray<SGKaraokeLine *> *lines = SGKaraokeLinesFromBody(body);
        NSInteger status = [response isKindOfClass:NSHTTPURLResponse.class] ? ((NSHTTPURLResponse *)response).statusCode : 0;
        SGLog(@"karaoke: fetched Spotify lyrics: status %ld, %lu lines (%@), error %@",
              (long)status, (unsigned long)lines.count,
              SGKaraokeLinesTiming(lines) == SGKaraokeTimingNone ? @"untimed" : @"line timed", error.localizedDescription);
        // A refused authorization is lost too: the captured one may have expired, and Spotify's next
        // spclient request brings a fresh one.
        BOOL lost = SGLyricsReplyFailed(response, error) || status == 401 || status == 403;
        dispatch_async(dispatch_get_main_queue(), ^{
            if (generation != sg_generation) return;
            if (lost) {
                askAgainLater(trackID, generation);
                return;
            }
            [sg_asking removeObject:trackID];
            [sg_losses removeObjectForKey:trackID];
            if (!sg_spotifySettled) sg_spotifySettled = [NSMutableSet set];
            if (sg_spotifySettled.count >= kSeenTracks) [sg_spotifySettled removeAllObjects];
            [sg_spotifySettled addObject:trackID];
            if (!lines) {
                pauseRequests(trackID);
                return;
            }
            // Asked after the chain found plain text only: Spotify's replace it only when they are timed.
            NSArray<SGKaraokeLine *> *kept = sg_lyrics[trackID];
            if (kept && SGKaraokeLinesTiming(kept) <= SGKaraokeLinesTiming(lines)) return;
            keep(trackID, lines);
            SGLyricsSetCredit(trackID, @"Spotify");
        });
    }] resume];
}

void SGKaraokeAskSpotifyForTiming(NSString *trackID) {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (!trackID || [sg_requested containsObject:trackID]) return;
        requestFromSpotify(trackID);
    });
}

void SGKaraokeRequestLyrics(NSString *trackID) {
    if (!trackID || sg_lyrics[trackID] || [sg_requested containsObject:trackID]) return;
    // A definitive empty chain answer plus a handled Spotify reply leaves nothing more to ask.
    if ([sg_spotifySettled containsObject:trackID] && (!__atomic_load_n(&sg_ownSources, __ATOMIC_RELAXED) || !SGLyricsMayHave(trackID))) return;
    if (requestsPaused(trackID)) return;
    if (!__atomic_load_n(&sg_ownSources, __ATOMIC_RELAXED)) {
        requestFromSpotify(trackID);
        return;
    }
    NSUInteger generation = sg_generation;
    [sg_requested addObject:trackID];
    [sg_asking addObject:trackID];
    SGLyricsFetch(trackID, ^(SGLyricsResult *lyrics) {
        if (generation != sg_generation) return;
        [sg_asking removeObject:trackID];
        if (lyrics.karaokeLines) {
            keep(trackID, lyrics.karaokeLines);   // on the main queue, where the fetch answers
            SGLyricsSetCredit(trackID, lyrics.provider);
            // Plain text is shown while Spotify is asked whether it has the song timed.
            if (SGKaraokeLinesTiming(lyrics.karaokeLines) != SGKaraokeTimingNone) return;
        }
        // No source answered, as offline: a song Pixie downloaded has the lines saved for it. Then
        // Spotify is asked as below (for timing, when the saved lines have none).
        if (!lyrics.karaokeLines && SGPixieSavedLines(trackID, ^(NSArray<SGKaraokeLine *> *saved, NSString *provider) {
                if (generation != sg_generation) return;
                BOOL kept = saved.count && !sg_lyrics[trackID];
                if (kept) {
                    keep(trackID, saved);
                    SGLyricsSetCredit(trackID, provider);
                }
                [sg_requested removeObject:trackID];
                [sg_asking removeObject:trackID];
                if (saved.count && SGKaraokeLinesTiming(saved) != SGKaraokeTimingNone) return;
                if ([trackID hasPrefix:@"spotify:local:"]) {
                    pauseRequests(trackID);
                    return;
                }
                requestFromSpotify(trackID);
            })) return;
        [sg_requested removeObject:trackID];
        if ([trackID hasPrefix:@"spotify:local:"]) {
            [sg_asking removeObject:trackID];
            pauseRequests(trackID);
            return;
        }
        requestFromSpotify(trackID);
    });
}

id SGKaraokePlayer(void) {
    return sg_player;
}

static SPTPlayerState *playerState(void) {
    id player = sg_player;
    return [player respondsToSelector:@selector(state)] ? [(id<SPTPlayer>)player state] : nil;
}

NSString *SGKaraokePlayingTrack(void) {
    id uri = playerState().track.URI;
    NSString *text = [uri isKindOfClass:NSURL.class] ? ((NSURL *)uri).absoluteString : [uri description];
    if ([text hasPrefix:@"spotify:track:"]) return [text substringFromIndex:@"spotify:track:".length];
    // A local file has no Spotify id, but its URI names it for an imported LRC file.
    return [text hasPrefix:@"spotify:local:"] ? text : nil;
}

NSInteger SGKaraokePositionMs(void) {
    SPTPlayerState *state = playerState();
    if (!state) return -1;
    return (NSInteger)((state.isPaused ? state.positionAsOfTimestamp : state.position) * 1000);
}

double SGKaraokePlaybackSpeed(void) {
    SPTPlayerState *state = playerState();
    if (!state || ![state respondsToSelector:@selector(playbackSpeed)]) return 1;
    double speed = state.playbackSpeed;
    return isfinite(speed) && speed > 0 ? speed : 1;
}

static NSDictionary *lyricsDelayMap(void) {
    id value = [NSUserDefaults.standardUserDefaults objectForKey:SGKeyLyricsDelayByOutput];
    return [value isKindOfClass:NSDictionary.class] ? value : nil;
}

NSInteger SGKaraokeDelayMs(void) {
    return SGLyricsDelayForOutput(SGHidden(SGKeyLyricsDelayPerOutput), SGAutoEqOutputUID(), lyricsDelayMap(), SGInt(SGKeyLyricsDelay, 0));
}

void SGKaraokeSetDelayMs(NSInteger ms) {
    if (SGHidden(SGKeyLyricsDelayPerOutput) && SGAutoEqOutputUID().length) {
        NSDictionary *updated = SGLyricsDelaysSetting(lyricsDelayMap(), SGAutoEqOutputUID(), ms);
        [NSUserDefaults.standardUserDefaults setObject:updated forKey:SGKeyLyricsDelayByOutput];
        return;
    }
    SGSetInt(SGKeyLyricsDelay, MIN(MAX(ms, 0), 1000));
}

void SGKaraokeSeek(NSInteger ms) {
    id player = sg_player;
    if (![player respondsToSelector:@selector(seekTo:)]) return;
    [(id<SPTPlayer>)player seekTo:ms / 1000.0];
}

static NSString *idOf(SPTPlayerTrack *track) {
    id uri = track.URI;
    NSString *text = [uri isKindOfClass:NSURL.class] ? ((NSURL *)uri).absoluteString : [uri description];
    if ([text hasPrefix:@"spotify:track:"]) return [text substringFromIndex:@"spotify:track:".length];
    return [text hasPrefix:@"spotify:local:"] ? text : nil;
}

// Tracks come in from the player and from every list that reads their metadata, so when the table
// is full it is emptied, all but the track playing, whose name the next lyrics request needs.
static void remember(SPTPlayerTrack *track, NSString *trackID) {
    @synchronized (sg_seenTracks) {
        if (sg_seenTracks.count >= kSeenTracks) {
            [sg_seenTracks removeAllObjects];
            SPTPlayerTrack *playing = sg_lastSeen;
            NSString *playingID = playing ? idOf(playing) : nil;
            if (playingID) sg_seenTracks[playingID] = playing;
        }
        sg_seenTracks[trackID] = track;
    }
}

SPTPlayerTrack *SGKaraokeTrackFor(NSString *trackID) {
    if (!trackID) return nil;
    @synchronized (sg_seenTracks) { return sg_seenTracks[trackID]; }
}

void SGKaraokeRememberTrack(SPTPlayerTrack *track) {
    if (!sg_seenTracks) return;
    NSString *trackID = idOf(track);
    if (trackID) remember(track, trackID);
}

// With a source of the mod's on, the walk for a track starts the moment the player moves to it and,
// for the track after it, while this one still plays: Spotify asks for a track's lyrics within a
// beat of starting it and gives its card list about a second to load, so an answer that is already
// in is what puts the card there. The track is named here, so no walk waits for a name.
static void prefetch(SPTPlayerTrack *track, NSString *trackID, SPTPlayerState *state) {
    if (!__atomic_load_n(&sg_ownSources, __ATOMIC_RELAXED)) return;
    // Spotify asks for lyrics only online: offline it reads a downloaded song's from its own table and
    // sends nothing for the page to answer, so the lines never came. With Pixie's offline lyrics, ask
    // for the song playing here so the saved lines (or the sources) can answer.
    if (SGPixieOfflineLyricsOn()) dispatch_async(dispatch_get_main_queue(), ^{
        if (sg_lyrics[trackID] || [sg_requested containsObject:trackID]) return;
        SGKaraokeRequestLyrics(trackID);
    });
    SGLyricsPrefetch(trackID);
    SPTPlayerTrack *next = upNextIn(state);
    NSString *nextID = idOf(next);
    if (!nextID || [nextID isEqualToString:trackID]) return;
    remember(next, nextID);
    SGLyricsPrefetch(nextID);
}

%hook SPTEsperantoPlayer
- (id)state {
    if (!sg_player) sg_player = self;
    SPTPlayerState *state = %orig;
    SPTPlayerTrack *track = state.track;
    if (track && track != sg_lastSeen) {
        sg_lastSeen = track;
        NSString *trackID = idOf(track);
        if (trackID && ![trackID isEqualToString:sg_lastSeenID]) {
            sg_lastSeenID = trackID;
            remember(track, trackID);
            prefetch(track, trackID, state);
        }
    }
    return state;
}
%end

// Drops every kept answer and asks again for the playing track after the source selection or an
// imported file changes. With every source off, Spotify's own lyrics are asked for so the view does
// not keep showing a source the user just switched off.
static void sourcesChanged(BOOL restoreSpotifyWhenOff) {
    if (!sg_lyrics) return;
    sg_generation++;
    // The poster cleared the shared lyrics chain before sending the note: SGLyricsSetOrder for an
    // order change, LocalLyrics' notifyChange for an imported file. Clearing it again here would
    // bump the chain generation a second time and start overlapping refresh work.
    __atomic_store_n(&sg_ownSources, SGLyricsEnabled() ? 1 : 0, __ATOMIC_RELAXED);
    [sg_lyrics removeAllObjects];
    [sg_requested removeAllObjects];
    [sg_asking removeAllObjects];
    [sg_losses removeAllObjects];
    [sg_askAfter removeAllObjects];
    [sg_spotifySettled removeAllObjects];
    if (!__atomic_load_n(&sg_ownSources, __ATOMIC_RELAXED) && !restoreSpotifyWhenOff) return;
    NSString *playing = SGKaraokePlayingTrack();
    if (playing) SGKaraokeRequestLyrics(playing);
}

%hook SPTDataLoaderService
- (void)URLSession:(NSURLSession *)session dataTask:(NSURLSessionDataTask *)task didReceiveData:(NSData *)data {
    received(session, task, data);
    %orig;
}
- (void)URLSession:(NSURLSession *)session task:(NSURLSessionTask *)task didCompleteWithError:(NSError *)error {
    completed(task, error);
    %orig;
}
%end

%hook _TtC26Connectivity_HttpClientKit20HttpClientURLSession
- (void)URLSession:(NSURLSession *)session dataTask:(NSURLSessionDataTask *)task didReceiveData:(NSData *)data {
    received(session, task, data);
    %orig;
}
- (void)URLSession:(NSURLSession *)session task:(NSURLSessionTask *)task didCompleteWithError:(NSError *)error {
    completed(task, error);
    %orig;
}
%end

%ctor {
    // Always on: Web Player asks for the playing track's lyrics under either look, including when
    // the redesign, lock screen lyrics and custom sources are all off. Requests still start only
    // when a feature asks for a track; the hooks just keep the player and spclient headers known.
    sg_seenTracks = [NSMutableDictionary dictionary];
    sg_lyrics = [NSMutableDictionary dictionary];
    sg_requested = [NSMutableSet set];
    sg_asking = [NSMutableSet set];
    sg_losses = [NSMutableDictionary dictionary];
    sg_askAfter = [NSMutableDictionary dictionary];
    sg_spotifySettled = [NSMutableSet set];
    __atomic_store_n(&sg_ownSources, SGLyricsEnabled() ? 1 : 0, __ATOMIC_RELAXED);
    %init;
    // An imported LRC file changes the answers at once: drop every kept answer and ask again for
    // the track playing. The lyrics view listens for the same note and rebuilds its lines.
    [NSNotificationCenter.defaultCenter addObserverForName:SGImportedLRCDidChangeNotification object:nil queue:NSOperationQueue.mainQueue
        usingBlock:^(NSNotification *note) {
            sourcesChanged(NO);
        }];
    // A source order or Spicy key change applies without relaunching Spotify, including turning every
    // source off: the old answers are dropped and the playing track is asked again.
    [NSNotificationCenter.defaultCenter addObserverForName:SGLyricsOrderDidChangeNotification object:nil queue:NSOperationQueue.mainQueue
        usingBlock:^(NSNotification *note) {
            sourcesChanged(YES);
        }];
    SGLog(@"karaoke: on");
    SGRequireClasses(@[
        @"SPTEsperantoPlayer", @"SPTPlayerState",
        @"SPTDataLoaderService", @"_TtC26Connectivity_HttpClientKit20HttpClientURLSession",
    ]);
}
