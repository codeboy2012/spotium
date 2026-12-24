// Adapted for Spotium from Vitrine's Shared/Pixie/OfflineLyrics.x (GPL-3.0; see
// vendor/vitrine-pixie/SPOTIUM-INTEGRATION.md). Spotium's lyrics sources, cache and settings replace Vitrine's.
// Lyrics for Pixie's downloads, offline. When Spotify is asked to download a track, album or playlist, Pixie names its
// tracks (vendor/vitrine-pixie/NativeDownloads/src/Spotify/OfflineLyrics.m); the sources are asked for each one in
// turn, and the lines go into Spotify's own offline lyrics table (OfflineLyricsStore.swift). A removed download puts
// back what was there. Only in builds where Pixie patched Spotify to read that table (SAPOfflineLyricsPatched), and
// only while a lyrics source is on: with none, the mod leaves Spotify's lyrics alone.
//
// Pixie's Lyrics page (Pixie Download Manager > Lyrics) drives the same queue through SGPixieLyricsBridge: it shows
// what is saved, turns saving off and on, asks for the lyrics of every song already downloaded and deletes them all.
// Without Pixie in the IPA nothing here runs: the notifications never come, nothing calls the bridge, and nothing is
// read or written at launch.
#import <stdatomic.h>
#import "Core/SGCore.h"
#import "Shared/LyricsSources/LyricsSources.h"
#import "Shared/LyricsSources/LocalLyrics.h"
#import "PixieDownloads.h"

@interface SGOfflineLyricsStore : NSObject
+ (void)save:(NSString *)trackID texts:(NSArray<NSString *> *)texts starts:(NSArray<NSNumber *> *)starts synced:(BOOL)synced
    provider:(NSString *)provider done:(void (^)(NSString *error))done;
+ (void)remove:(NSArray<NSString *> *)trackIDs done:(void (^)(NSString *error))done;
+ (void)lines:(NSString *)trackID done:(void (^)(NSArray<NSString *> *texts, NSArray<NSNumber *> *starts, BOOL synced,
                                                  NSString *provider))done;
+ (void)statistics:(void (^)(NSArray<NSString *> *trackIDs, int64_t bytes))done;
@end

static NSString *const kTrackPrefix = @"spotify:track:";
// Off only when the user turned it off on Pixie's Lyrics page.
static NSString *const kSavingKey = @"spotifyglass.pixieOfflineLyrics";
// Pixie's Lyrics page refreshes on this (the name its Eevee counterpart posts).
static NSString *const kChangedNotification = @"EeveeOfflineLyricsSettingsChanged";
// Pixie's exports are looked up on first use through PixieDownloads' restricted probe (only the
// mapped SpotifyAudioProbe.dylib image): Pixie's dylib may load after this one.
static BOOL patched(void) {
    static BOOL patched;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        patched = SGPixieLoaded() && SGPixieOfflineLyricsPatched();
    });
    return patched;
}
BOOL SGPixieOfflineLyricsOn(void) {
    return patched();
}
// The player's lines for a song with saved lyrics when the sources answered nothing (offline): read back from our own
// row and made into lines as a source's page lines are (♪ and an empty line are breaks; untimed text stays untimed).
BOOL SGPixieSavedLines(NSString *trackID, void (^done)(NSArray<SGKaraokeLine *> *lines, NSString *provider)) {
    if (![trackID isKindOfClass:NSString.class] || !trackID.length || !done || !patched()) return NO;
    [SGOfflineLyricsStore lines:trackID done:^(NSArray<NSString *> *texts, NSArray<NSNumber *> *starts, BOOL synced,
                                               NSString *provider) {
        dispatch_async(dispatch_get_main_queue(), ^{
            NSArray<SGKaraokeLine *> *lines = !texts.count ? nil
                : synced ? SGKaraokeEstimatedLines(starts, texts) : SGKaraokeStaticLines(texts);
            if (lines.count) SGLog(@"offline lyrics: %@ shown from the saved lyrics (%@), %lu lines", trackID,
                                   provider ?: @"Spotium", (unsigned long)lines.count);
            done(lines.count ? lines : nil, provider.length ? provider : @"Spotium");
        });
    }];
    return YES;
}
static BOOL savingOn(void) {
    id value = [NSUserDefaults.standardUserDefaults objectForKey:kSavingKey];
    return value ? [value boolValue] : YES;
}
// Main queue: the tracks still to ask for, in order, and whether one is being asked for now.
static NSMutableOrderedSet<NSString *> *sg_pending;
static NSString *sg_asking;
// Bumped when the user cancels downloads: callbacks from an earlier ask are ignored and not saved.
static NSUInteger sg_askGeneration;
// The download of the track being asked for was removed meanwhile: its answer is not saved.
static BOOL sg_askingRemoved;
// Names from Pixie's catalog, so a song asked for from the Lyrics page needs no metadata request.
static NSMutableDictionary<NSString *, NSDictionary *> *sg_names;
// The Lyrics page's batch: the tracks it asked for and how each ended.
static NSMutableSet<NSString *> *sg_batch;
static NSUInteger sg_batchTotal, sg_batchDone, sg_batchSaved, sg_batchFailed, sg_batchNotFound, sg_batchSkipped;
// The catalog read Pixie runs before a batch, and the songs it found.
static BOOL sg_scanning;
static NSInteger sg_scanDone, sg_scanTotal;
static NSArray<NSString *> *sg_library;
// What the store holds, read when the page asks and after each change.
static NSSet<NSString *> *sg_saved;
static int64_t sg_savedBytes;
static BOOL sg_statsLoaded, sg_statsLoading;
// The sources the saved lyrics were made under. When they change (another source picked, the order or word timing
// changed, Spicy Lyrics got its key, an imported LRC file added or deleted), every saved song is asked for again with
// the new ones, as Eevee does after a provider switch, one at a time with a pause between them (askNext). The old lines
// stay until the new ones are saved, and stay for good where the new sources have none.
static NSString *const kSourcesKey = @"spotifyglass.pixieOfflineLyricsSources";
// Saved songs still to ask the current sources for, kept across launches so a refresh cut short goes on.
static NSString *const kRefreshKey = @"spotifyglass.pixieOfflineLyricsRefresh";
static NSMutableOrderedSet<NSString *> *sg_refresh;

// Runs `block` on the main queue (at once when already there): the queue state below is main-queue owned,
// and a notification delivered on another thread must not touch it there.
static void onMain(dispatch_block_t block) {
    if (NSThread.isMainThread) block();
    else dispatch_async(dispatch_get_main_queue(), block);
}
// Posted on the main queue: the Pixie page observes on the main queue, and a post from another thread would wait
// for it, hanging the app if the main queue waits for that thread.
static void changed(void) {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ changed(); });
        return;
    }
    [NSNotificationCenter.defaultCenter postNotificationName:kChangedNotification object:nil];
}
static void setup(void) {
    if (sg_pending) return;
    sg_pending = [NSMutableOrderedSet orderedSet];
    sg_names = [NSMutableDictionary dictionary];
    sg_batch = [NSMutableSet set];
    sg_refresh = [NSMutableOrderedSet orderedSet];
}
static void askNext(void);

// The user's imported LRC files, by name, read once and again after each import or delete. A file that matches a
// Spotify track wins over every source, so its lines are saved like a source's answer; a change to the files asks
// the saved songs again (sourcesSignature).
static NSString *sg_importedFiles;
static NSString *importedFiles(void) {
    if (!sg_importedFiles) sg_importedFiles = [SGImportedLRCFiles() componentsJoinedByString:@"/"];
    return sg_importedFiles;
}

// As Vitrine's own lyrics cache names what its files were made under (LyricsSources.m, cacheOrder): the order, the
// timing asked for and whether Spicy Lyrics has its key; and, while the imported files are a source, which files
// there are. Read on the main queue at each settings change, so nothing here touches the disk or the Keychain
// more than once.
static NSString *sourcesSignature(void) {
    NSMutableArray<NSString *> *order = [SGLyricsOrder() mutableCopy];
    BOOL imported = [order containsObject:SGImportedLRCKey];
    [order removeObject:SGImportedLRCKey];
    NSString *files = imported && importedFiles().length ? [@"+lrc:" stringByAppendingString:importedFiles()] : @"";
    return [NSString stringWithFormat:@"%@%@%@%@", [order componentsJoinedByString:@","],
            SGFlag(SGKeyLyricsSimulateWords, NO) ? @"+words" : @"", @"", files];
}
static void saveRefresh(void) {
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    if (sg_refresh.count) {
        NSArray *items = sg_refresh.array;
        [defaults setObject:items forKey:kRefreshKey];
    } else if ([defaults objectForKey:kRefreshKey] != nil) {
        [defaults removeObjectForKey:kRefreshKey];
    }
}
// Asks the current sources again for these saved songs, shown on the Lyrics page as a batch.
static void queueRefresh(NSArray<NSString *> *ids) {
    if (!ids.count) return;
    if (!sg_batch.count) sg_batchTotal = sg_batchDone = sg_batchSaved = sg_batchFailed = sg_batchNotFound = sg_batchSkipped = 0;
    for (NSString *trackID in ids) {
        [sg_refresh addObject:trackID];
        if (![sg_batch containsObject:trackID]) { [sg_batch addObject:trackID]; sg_batchTotal++; }
        [sg_pending addObject:trackID];
    }
    saveRefresh();
    askNext();
    changed();
}
// Once what is saved is known: goes on with a refresh cut short, and starts one when the sources changed. The first
// time (no sources recorded yet, as after updating to this build) saved songs are asked for again too, since what
// they were made under is not known.
static void checkSources(void) {
    if (!sg_statsLoaded || !patched() || !SGLyricsEnabled() || !savingOn()) return;
    setup();
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    static BOOL resumed;
    if (!resumed) {
        resumed = YES;
        NSMutableArray<NSString *> *left = [NSMutableArray array];
        for (id trackID in [defaults arrayForKey:kRefreshKey])
            if ([trackID isKindOfClass:NSString.class] && [sg_saved containsObject:trackID]) [left addObject:trackID];
        if (left.count) SGLog(@"offline lyrics: going on with %lu songs to ask the current sources for", (unsigned long)left.count);
        queueRefresh(left);
    }
    NSString *now = sourcesSignature(), *before = [defaults stringForKey:kSourcesKey];
    if ([now isEqualToString:before]) return;
    [defaults setObject:now forKey:kSourcesKey];
    if (!sg_saved.count) return;
    SGLog(@"offline lyrics: sources changed (%@ -> %@), asking again for %lu saved songs", before ?: @"not recorded", now,
          (unsigned long)sg_saved.count);
    NSArray<NSString *> *order = sg_library ?: @[];
    NSMutableOrderedSet<NSString *> *ids = [NSMutableOrderedSet orderedSetWithCapacity:sg_saved.count];
    for (NSString *trackID in order) if ([sg_saved containsObject:trackID]) [ids addObject:trackID];
    [ids unionSet:sg_saved];
    queueRefresh(ids.array);
}
// Asked again while a read is out: read once more when it is back, so the page never keeps an old size.
static BOOL sg_statsAgain;
static void readStatistics(void) {
    if (sg_statsLoading) { sg_statsAgain = YES; return; }
    sg_statsLoading = YES;
    [SGOfflineLyricsStore statistics:^(NSArray<NSString *> *ids, int64_t bytes) {
        dispatch_async(dispatch_get_main_queue(), ^{
            sg_saved = [NSSet setWithArray:ids];
            sg_savedBytes = bytes;
            sg_statsLoaded = YES;
            sg_statsLoading = NO;
            changed();
            checkSources();
            if (sg_statsAgain) { sg_statsAgain = NO; readStatistics(); }
        });
    }];
}

// Track ids from a notification's or catalog's URI values. Malformed input (not an array, a non-string
// value, a bare `spotify:track:` with no id, an id that is not 22 base62 characters) is dropped, using
// the engine's own URI rule, so nothing malformed reaches the store or a source query.
static NSArray<NSString *> *trackIDs(id uris) {
    if (![uris isKindOfClass:NSArray.class]) return @[];
    NSMutableOrderedSet<NSString *> *ids = [NSMutableOrderedSet orderedSet];
    for (id uri in (NSArray *)uris) {
        NSString *trackID = SGPixieTrackIDFromURI(uri);
        if (trackID) [ids addObject:trackID];
    }
    return ids.array;
}

// A batch track has ended one way or another.
static void batchNote(NSString *trackID, NSUInteger *counter) {
    if (![sg_batch containsObject:trackID]) return;
    [sg_batch removeObject:trackID];
    sg_batchDone++;
    if (counter) (*counter)++;
    changed();
}

// The pause after each song, so each site gets at least this long between two requests.
static const NSTimeInterval kPause = 1;
// Main queue: the pause after a song is running.
static BOOL sg_resting;

// One track at a time, so a playlist does not ask every source for every song at once; the playing song goes first.
static void askNext(void) {
    if (sg_asking || sg_resting || !sg_pending.count) return;
    NSString *playing = SGKaraokePlayingTrack();
    NSString *trackID = playing && [sg_pending containsObject:playing] ? playing : sg_pending.firstObject;
    [sg_pending removeObject:trackID];
    sg_asking = trackID;
    sg_askingRemoved = NO;
    NSUInteger generation = ++sg_askGeneration;
    // A refresh asks the current sources, not the answer Vitrine kept in memory under the old ones.
    BOOL refreshing = [sg_refresh containsObject:trackID];
    if (refreshing) SGLyricsForgetTrack(trackID);
    void (^next)(void) = ^{
        if (generation != sg_askGeneration) return;
        if (refreshing && [sg_refresh containsObject:trackID]) {
            [sg_refresh removeObject:trackID];
            saveRefresh();
        }
        sg_asking = nil;
        sg_resting = YES;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(kPause * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            sg_resting = NO;
            askNext();
        });
    };
    void (^fetch)(NSDictionary *) = ^(NSDictionary *metadata) {
        if (generation != sg_askGeneration) return;
        // Most sources search by name, and the player names only what it plays. Only strings are passed
        // on: malformed engine metadata (or the `unavailable` marker) leaves the names as they were.
        NSDictionary *info = [metadata isKindOfClass:NSDictionary.class] ? metadata : nil;
        id name = info[@"name"], artist = info[@"artist_name"];
        SGLyricsNoteTrackNames(trackID, [name isKindOfClass:NSString.class] ? name : nil,
                               [artist isKindOfClass:NSString.class] ? artist : nil);
        SGLyricsFetch(trackID, ^(SGLyricsResult *result) {
            // Cancelled or superseded while the sources were answering: do not save.
            if (generation != sg_askGeneration) return;
            if (!result.texts.count || sg_askingRemoved) {
                if (!sg_askingRemoved) SGLog(@"offline lyrics: no lyrics for %@", trackID);
                batchNote(trackID, sg_askingRemoved ? NULL : &sg_batchNotFound);
                next();
                return;
            }
            // The source's parallel arrays may have arrived out of time order; normalize before
            // writing Spotify's offline table as well as relying on the merge step.
            SGLyricsNormalizeTextsAndStarts(result);
            [SGOfflineLyricsStore save:trackID texts:result.texts starts:result.starts synced:result.synced
                              provider:result.provider ?: @"Spotium" done:^(NSString *error) {
                if (error) SGLog(@"offline lyrics: %@ not saved: %@", trackID, error);
                else SGLog(@"offline lyrics: %@ saved, %lu lines from %@", trackID, (unsigned long)result.texts.count, result.provider);
                dispatch_async(dispatch_get_main_queue(), ^{
                    if (generation != sg_askGeneration) return;
                    if (!error) {
                        sg_saved = [(sg_saved ?: [NSSet set]) setByAddingObject:trackID];
                        // The page's count and size: songs are saved one at a time, and a read asked for while
                        // one is out is made once when it is back.
                        readStatistics();
                    }
                    batchNote(trackID, error ? &sg_batchFailed : &sg_batchSaved);
                    next();
                });
            }];
        });
    };
    NSDictionary *known = sg_names[trackID];
    if (known) fetch(known);
    else SGPixieFetchOfflineLyricsMetadata([kTrackPrefix stringByAppendingString:trackID], fetch);
}

// The bridge Pixie's Lyrics page talks to. Class methods only, on the main queue. Only Pixie's page calls it.
@interface SGPixieLyricsBridge : NSObject
@end
@implementation SGPixieLyricsBridge
+ (NSDictionary *)settingsSnapshot {
    setup();
    // Without the patch nothing is read: a read would create our table in Spotify's lyrics_offline.sqlite3.
    if (!sg_statsLoaded && patched()) readStatistics();
    NSArray<NSString *> *order = SGLyricsOrder();
    NSString *source = order.count ? (SGLyricsProviderFor(order.firstObject).name ?: order.firstObject) : nil;
    NSUInteger missing = 0;
    for (NSString *trackID in sg_library) if (![sg_saved containsObject:trackID]) missing++;
    BOOL known = sg_library != nil && sg_statsLoaded;
    // Why nothing can be saved, shown under the page's download row.
    NSString *reason = !patched() ? @"This Spotify version cannot show saved lyrics offline yet"
        : !SGLyricsEnabled() ? @"Turn on a lyrics source in the Lyrics settings first" : nil;
    return @{
        @"unavailable_reason": reason ?: @"",
        @"enabled": @(savingOn()),
        @"available": @(patched() && SGLyricsEnabled()),
        @"source": source ?: @"—",
        @"tracks": @(sg_saved.count),
        @"bytes": @(sg_savedBytes),
        @"genius_tracks": @0,
        @"library_known": @(known),
        @"library_total": @(sg_library.count),
        @"library_missing": @(missing),
        @"all_saved": @(known && missing == 0),
        @"statistics_loading": @(patched() && !sg_statsLoaded),
        @"scan_active": @(sg_scanning),
        @"scan_completed": @(sg_scanDone),
        @"scan_total": @(sg_scanTotal),
        @"batch": @{@"active": @(sg_batch.count > 0), @"kind": @"download",
                    @"total": @(sg_batchTotal), @"completed": @(sg_batchDone), @"saved": @(sg_batchSaved),
                    @"skipped": @(sg_batchSkipped), @"failed": @(sg_batchFailed), @"not_found": @(sg_batchNotFound)},
    };
}
+ (void)cancelDownloads {
    setup();
    // Detach the in-flight ask and bump the generation so its source callback cannot save it.
    if (sg_asking) {
        sg_askGeneration++;
        sg_asking = nil;
        sg_askingRemoved = NO;
    }
    [sg_pending removeObjectsInArray:sg_batch.allObjects];
    [sg_batch removeAllObjects];
    // Stopped by the user: a refresh of saved songs stops too (they keep the lines they have).
    [sg_refresh removeAllObjects];
    saveRefresh();
    sg_scanning = NO;
    changed();
}
+ (void)setDownloadsEnabled:(BOOL)enabled {
    setup();
    [NSUserDefaults.standardUserDefaults setBool:enabled forKey:kSavingKey];
    if (!enabled) [self cancelDownloads];
    // Turning it back on catches up with the saved songs and the current sources even when it was off at
    // launch (the source observers are installed either way).
    else if (patched()) {
        if (sg_statsLoaded) checkSources();
        else readStatistics();
    }
    changed();
}
+ (void)beginLibraryScan {
    sg_scanning = YES;
    sg_scanDone = sg_scanTotal = 0;
    changed();
}
+ (void)libraryScanProgress:(NSInteger)done total:(NSInteger)total {
    sg_scanDone = done;
    sg_scanTotal = total;
    changed();
}
+ (void)endLibraryScan {
    sg_scanning = NO;
    changed();
}
// Pixie's catalog of downloaded songs: asks for the lyrics of each one with no saved lyrics of ours.
+ (void)downloadForTracks:(NSArray<NSDictionary *> *)tracks {
    setup();
    sg_scanning = NO;
    // One entry per track id: the catalog can list a track twice, and the library counts must not.
    NSMutableOrderedSet<NSString *> *unique = [NSMutableOrderedSet orderedSet];
    if ([tracks isKindOfClass:NSArray.class]) {
        for (id item in tracks) {
            if (![item isKindOfClass:NSDictionary.class]) continue;
            NSDictionary *track = item;
            NSString *trackID = SGPixieTrackIDFromURI(track[@"uri"]);
            if (!trackID) continue;
            [unique addObject:trackID];
            NSMutableDictionary *names = [NSMutableDictionary dictionary];
            if ([track[@"name"] isKindOfClass:NSString.class]) names[@"name"] = track[@"name"];
            if ([track[@"artist_name"] isKindOfClass:NSString.class]) names[@"artist_name"] = track[@"artist_name"];
            sg_names[trackID] = names;
        }
    }
    NSArray<NSString *> *library = unique.array;
    sg_library = library;
    sg_batchTotal = sg_batchDone = sg_batchSaved = sg_batchFailed = sg_batchNotFound = sg_batchSkipped = 0;
    [sg_batch removeAllObjects];
    if (patched() && SGLyricsEnabled() && savingOn()) {
        for (NSString *trackID in library) {
            if ([sg_saved containsObject:trackID] || [sg_batch containsObject:trackID]) continue;
            [sg_batch addObject:trackID];
            [sg_pending addObject:trackID];
        }
        sg_batchTotal = sg_batch.count;
        askNext();
    }
    changed();
}
+ (void)deleteSavedLyricsWithCompletion:(void (^)(NSString *error))completion {
    setup();
    [self cancelDownloads];
    if (!patched()) {
        if (completion) completion(nil);
        return;
    }
    [SGOfflineLyricsStore remove:nil done:^(NSString *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (error) SGLog(@"offline lyrics: removing every row failed: %@", error);
            sg_statsLoaded = NO;
            readStatistics();
            if (completion) completion(error);
            changed();
        });
    }];
}
@end

%ctor {
    // Observers are installed even if no lyrics source is on yet: the user can turn one on later
    // without relaunching Spotify, and every handler checks SGLyricsEnabled before it asks for lyrics.
    setup();
    // Pixie posts these on the main queue, but queue:nil runs a block on whichever thread posts it. The ids are
    // read from the immutable notification there and all queue state changes are moved to the main queue,
    // so a notification posted elsewhere cannot race the queue.
    [NSNotificationCenter.defaultCenter addObserverForName:@"SAPOfflineLyricsRequested" object:nil queue:nil
                                                usingBlock:^(NSNotification *note) {
        NSDictionary *info = [note.userInfo isKindOfClass:NSDictionary.class] ? note.userInfo : nil;
        NSArray<NSString *> *ids = trackIDs(info[@"tracks"]);
        if (!ids.count) return;
        onMain(^{
            if (!patched() || !savingOn() || !SGLyricsEnabled()) return;
            [sg_pending addObjectsFromArray:ids];
            askNext();
        });
    }];
    [NSNotificationCenter.defaultCenter addObserverForName:@"SAPOfflineLyricsRemoved" object:nil queue:nil
                                                usingBlock:^(NSNotification *note) {
        NSDictionary *info = [note.userInfo isKindOfClass:NSDictionary.class] ? note.userInfo : nil;
        BOOL all = [info[@"all"] boolValue];
        NSArray<NSString *> *ids = all ? @[] : trackIDs(info[@"tracks"]);
        if (!all && !ids.count) return;
        onMain(^{
            if (!patched()) return;
            if (all) [sg_pending removeAllObjects];
            else [sg_pending removeObjectsInArray:ids];
            if (all) [sg_refresh removeAllObjects];
            else [sg_refresh removeObjectsInArray:ids];
            saveRefresh();
            // A removed song leaves the Lyrics page's batch too, except the one being asked for: its answer ends it.
            for (NSString *trackID in (all ? sg_batch.allObjects : ids))
                if (![trackID isEqual:sg_asking]) batchNote(trackID, NULL);
            if (sg_asking && (all || [ids containsObject:sg_asking])) sg_askingRemoved = YES;
            // nil removes every row of ours; an empty list of ids was filtered out above.
            [SGOfflineLyricsStore remove:all ? nil : ids done:^(NSString *error) {
                if (error) SGLog(@"offline lyrics: removing %@ failed: %@", all ? @"every download" : ids, error);
                dispatch_async(dispatch_get_main_queue(), ^{ sg_statsLoaded = NO; changed(); });
            }];
        });
    }];
    // Pixie's dylib loads with the app's other libraries, all before the main queue first runs (under LiveContainer
    // too: one dlopen loads them all), though its constructor may run after this one. So whether it patched Spotify
    // is asked on the main queue's first turn. Without Pixie patched() is NO and nothing is read. Then: a refresh cut
    // short goes on, and changed sources start one.
    dispatch_async(dispatch_get_main_queue(), ^{
        if (!patched()) return;
        if (savingOn()) {
            if (SGLyricsEnabled()) {
                if (sg_statsLoaded) checkSources();
                else readStatistics();
            }
        }
        // The Lyrics settings live in the standard defaults. The change is posted on the thread that wrote the
        // default, often one of Spotify's own: queue:nil takes the block there, never waiting on the main queue,
        // since a writer that waits for the main queue while the main queue waits for it hangs the app (seen at an
        // offline launch). All queue state is read on the main queue; changes made together are checked once,
        // on the main queue's next turn. Observers are installed even while saving is off, so turning saving
        // back on later still follows source and imported-file changes.
        // An imported LRC file added or deleted can change what a saved song should have.
        [NSNotificationCenter.defaultCenter addObserverForName:SGImportedLRCDidChangeNotification object:nil
                                                         queue:nil usingBlock:^(__unused NSNotification *note) {
            onMain(^{
                if (!savingOn() || !SGLyricsEnabled()) return;
                sg_importedFiles = nil;
                if (sg_statsLoaded) checkSources();
                else readStatistics();
            });
        }];
        static atomic_bool scheduled;
        [NSNotificationCenter.defaultCenter addObserverForName:NSUserDefaultsDidChangeNotification object:nil
                                                         queue:nil usingBlock:^(__unused NSNotification *note) {
            if (atomic_exchange(&scheduled, true)) return;
            dispatch_async(dispatch_get_main_queue(), ^{
                atomic_store(&scheduled, false);
                if (!savingOn() || !SGLyricsEnabled()) return;
                if (sg_statsLoaded) checkSources();
                else readStatistics();
            });
        }];
    });
}
