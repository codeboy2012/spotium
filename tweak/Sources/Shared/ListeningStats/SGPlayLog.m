// Adapted for Spotium from Vitrine's Shared/ListeningStats/SGPlayLog.m (GPL-3.0; Vitrine
// contributors; audited at commit 25deb9a6c40ed23696f982c8744a3b7daf0757a8; see
// docs/research/vitrine/vitrine-porting-status.md).
#include <errno.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
#import "SGPlayLog.h"

@implementation SGPlay
@end

@implementation SGStatEntry
@end

@implementation SGStats
@end

BOOL SGPlayCounts(double listened, double duration) {
    return listened * 1000 >= SGPlayMinimumMs || (duration > 0 && listened >= duration / 2);
}

// On a row of the mod's own export: the recorder counted this play although it is under SGPlayMinimumMs.
// Written as spotium_counted; vitrine_counted from an earlier Vitrine export is still accepted.
static NSString *const kCountedKey = @"spotium_counted";
static NSString *const kLegacyCountedKey = @"vitrine_counted";

static NSString *stringIn(id value) {
    return [value isKindOfClass:NSString.class] && [value length] ? value : nil;
}

// Both shapes are UTC. sscanf and timegm rather than NSDateFormatter: an extended export runs to 100k
// rows and more, and the formatter costs microseconds a row. The calendar date is checked round-trip,
// so a malformed stamp (February 30th, month 13, an hour past 23) is rejected instead of being
// silently normalized to another day; a numeric offset is refused because it would be read as UTC.
static int64_t timeIn(NSString *text, BOOL seconds) {
    if (![text isKindOfClass:NSString.class] || !text.length) return 0;
    struct tm tm = {0};
    int used = 0;
    const char *c = text.UTF8String;
    // %d quietly accepts leading whitespace and a sign; a timestamp starts with a digit.
    if (!c || *c < '0' || *c > '9') return 0;
    int n = seconds
        ? sscanf(c, "%d-%d-%dT%d:%d:%d%n", &tm.tm_year, &tm.tm_mon, &tm.tm_mday, &tm.tm_hour, &tm.tm_min, &tm.tm_sec, &used)
        : sscanf(c, "%d-%d-%d %d:%d%n", &tm.tm_year, &tm.tm_mon, &tm.tm_mday, &tm.tm_hour, &tm.tm_min, &used);
    if (n < (seconds ? 6 : 5)) return 0;
    const char *rest = c + used;
    if (seconds && *rest == '.') {
        rest++;
        // A decimal point needs at least one fractional digit: "10:20:30.Z" is malformed.
        if (*rest < '0' || *rest > '9') return 0;
        while (*rest >= '0' && *rest <= '9') rest++;
    }
    while (*rest == ' ' || *rest == '\t') rest++;
    if (seconds && (*rest == 'Z' || *rest == 'z')) rest++;
    if (*rest != '\0') return 0;
    if (tm.tm_mon < 1 || tm.tm_mon > 12 || tm.tm_mday < 1 || tm.tm_mday > 31 || tm.tm_hour < 0 || tm.tm_hour > 23 ||
        tm.tm_min < 0 || tm.tm_min > 59 || tm.tm_sec < 0 || tm.tm_sec > 59) return 0;
    int year = tm.tm_year, month = tm.tm_mon, day = tm.tm_mday, hour = tm.tm_hour, minute = tm.tm_min, second = tm.tm_sec;
    tm.tm_year -= 1900;
    tm.tm_mon -= 1;
    time_t t = timegm(&tm);
    if (t <= 0) return 0;
    struct tm back;
    if (!gmtime_r(&t, &back)) return 0;
    if (back.tm_year != year - 1900 || back.tm_mon != month - 1 || back.tm_mday != day || back.tm_hour != hour ||
        back.tm_min != minute || back.tm_sec != second) return 0;
    return (int64_t)t;
}

// A listened length outside this range is a malformed row, not a play: one week is far longer
// than any music play, while an overflowing JSON number would saturate longLongValue.
static const int64_t kMaxPlayMs = 7LL * 24 * 3600 * 1000;

static int64_t msIn(id value) {
    if (![value isKindOfClass:NSNumber.class]) return 0;
    double ms = [value doubleValue];
    if (!(ms >= 1 && ms <= (double)kMaxPlayMs)) return 0;
    return (int64_t)ms;
}

// ponytail: the export has no track lengths, so an imported play counts from 30 s only; a full play of
// a track under 30 s is left out. The extended rows' reason_end could tell a finished track apart.
static SGPlay *playFrom(NSDictionary *row) {
    NSString *title, *artist, *album = @"", *uri = @"";
    int64_t end = 0, ms = 0;
    if (row[@"ts"]) {
        title = stringIn(row[@"master_metadata_track_name"]);
        artist = stringIn(row[@"master_metadata_album_artist_name"]);
        album = stringIn(row[@"master_metadata_album_album_name"]) ?: @"";
        uri = stringIn(row[@"spotify_track_uri"]) ?: @"";
        end = timeIn(stringIn(row[@"ts"]) ?: @"", YES);
        ms = msIn(row[@"ms_played"]);
    } else {
        title = stringIn(row[@"trackName"]);
        artist = stringIn(row[@"artistName"]);
        end = timeIn(stringIn(row[@"endTime"]) ?: @"", NO);
        ms = msIn(row[@"msPlayed"]);
    }
    // A play the recorder counted under SGPlayMinimumMs (half of a short track) is marked in the mod's own
    // export, and is kept; Spotify's rows that short are skips.
    BOOL counted = ([row[kCountedKey] isKindOfClass:NSNumber.class] && [row[kCountedKey] boolValue]) ||
                   ([row[kLegacyCountedKey] isKindOfClass:NSNumber.class] && [row[kLegacyCountedKey] boolValue]);
    if (!title || !artist || end <= 0 || ms <= 0 || (ms < SGPlayMinimumMs && !counted)) return nil;
    SGPlay *play = [SGPlay new];
    play.end = end;
    play.ms = ms;
    play.uri = uri;
    play.title = title;
    play.artist = artist;
    play.album = album;
    return play;
}

NSArray<SGPlay *> *SGPlaysFromExport(NSData *json) {
    id rows = json ? [NSJSONSerialization JSONObjectWithData:json options:0 error:nil] : nil;
    if (![rows isKindOfClass:NSArray.class]) return nil;
    NSMutableArray<SGPlay *> *plays = [NSMutableArray array];
    BOOL known = NO;
    for (NSDictionary *row in rows) {
        if (![row isKindOfClass:NSDictionary.class]) continue;
        // Podcast files of either shape have their own keys, and the extended one's music rows have
        // ts and ms_played, so the keys say what a file is whatever it was renamed to.
        if (!(row[@"ts"] && row[@"ms_played"]) && !(row[@"endTime"] && row[@"msPlayed"])) continue;
        known = YES;
        SGPlay *play = playFrom(row);
        if (play) [plays addObject:play];
    }
    return known || [rows count] == 0 ? plays : nil;
}

// The other way from timeIn's seconds shape, with the Z Spotify writes.
static NSString *stampOf(int64_t seconds) {
    time_t t = (time_t)seconds;
    struct tm tm;
    char text[32];
    if (!gmtime_r(&t, &tm) || !strftime(text, sizeof text, "%Y-%m-%dT%H:%M:%SZ", &tm)) return nil;
    return [NSString stringWithUTF8String:text];
}

NSData *SGExtendedHistoryJSON(NSArray<SGPlay *> *plays) {
    NSArray<SGPlay *> *ordered = [plays sortedArrayUsingComparator:^NSComparisonResult(SGPlay *a, SGPlay *b) {
        return a.end < b.end ? NSOrderedAscending : a.end > b.end ? NSOrderedDescending : NSOrderedSame;
    }];
    NSMutableArray<NSDictionary *> *rows = [NSMutableArray arrayWithCapacity:ordered.count];
    for (SGPlay *play in ordered) {
        NSString *ts = stampOf(play.end);
        if (!ts || !play.title.length || !play.artist.length) continue;
        NSMutableDictionary *row = [@{
            @"ts": ts,
            @"ms_played": @(play.ms),
            @"master_metadata_track_name": play.title,
            @"master_metadata_album_artist_name": play.artist,
            @"master_metadata_album_album_name": play.album.length ? play.album : (id)NSNull.null,
            @"spotify_track_uri": play.uri.length ? play.uri : (id)NSNull.null,
        } mutableCopy];
        if (play.ms < SGPlayMinimumMs) row[kCountedKey] = @YES;
        [rows addObject:row];
    }
    return [NSJSONSerialization dataWithJSONObject:rows options:0 error:nil];
}

#pragma mark - zip

static uint32_t le(const uint8_t *p, int bytes) {
    uint32_t v = 0;
    for (int i = bytes - 1; i >= 0; i--) v = v << 8 | p[i];
    return v;
}

// The central directory names each entry and where it starts; stored and deflated entries are read,
// deflate through NSDataCompressionAlgorithmZlib, which is raw DEFLATE (RFC 1951), as zip's method 8 is.
// ponytail: no ZIP64, so a zip over 4 GB or 65535 entries reads as empty; an export is far smaller.
NSArray<NSData *> *SGJSONFilesInZip(NSData *zip) {
    NSMutableArray<NSData *> *files = [NSMutableArray array];
    const uint8_t *b = zip.bytes;
    size_t size = zip.length;
    if (size < 22) return files;
    size_t eocd = SIZE_MAX;
    size_t floor = size > 22 + 0xFFFF ? size - 22 - 0xFFFF : 0;
    for (size_t i = size - 22; ; i--) {
        if (le(b + i, 4) == 0x06054b50) { eocd = i; break; }
        if (i == floor) break;
    }
    if (eocd == SIZE_MAX) return files;
    uint32_t count = le(b + eocd + 10, 2);
    size_t at = le(b + eocd + 16, 4);
    for (uint32_t n = 0; n < count; n++) {
        if (at + 46 > size || le(b + at, 4) != 0x02014b50) break;
        uint32_t method = le(b + at + 10, 2), packed = le(b + at + 20, 4), length = le(b + at + 24, 4);
        uint32_t nameLength = le(b + at + 28, 2), extra = le(b + at + 30, 2), comment = le(b + at + 32, 2);
        size_t local = le(b + at + 42, 4);
        if (at + 46 + nameLength > size) break;
        NSString *name = [[NSString alloc] initWithBytes:b + at + 46 length:nameLength encoding:NSUTF8StringEncoding];
        at += 46 + nameLength + extra + comment;

        BOOL json = [name.lowercaseString hasSuffix:@".json"] && ![name hasPrefix:@"__MACOSX/"];
        if (!json || local + 30 > size || le(b + local, 4) != 0x04034b50) continue;
        size_t data = local + 30 + le(b + local + 26, 2) + le(b + local + 28, 2);
        if (data + packed > size || length > 1u << 30) continue;
        if (method == 0 && packed == length) {
            [files addObject:[zip subdataWithRange:NSMakeRange(data, packed)]];
        } else if (method == 8 && length) {
            NSData *out = [[zip subdataWithRange:NSMakeRange(data, packed)] decompressedDataUsingAlgorithm:NSDataCompressionAlgorithmZlib error:nil];
            if (out.length == length) [files addObject:out];
        }
    }
    return files;
}

#pragma mark - the log

static NSString *field(NSString *text) {
    if (!text) return @"";
    static NSCharacterSet *tabsAndLines;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ tabsAndLines = [NSCharacterSet characterSetWithCharactersInString:@"\t\r\n"]; });
    NSArray *parts = [text componentsSeparatedByCharactersInSet:tabsAndLines];
    return [parts componentsJoinedByString:@" "];
}

static NSString *lineOf(SGPlay *play) {
    return [NSString stringWithFormat:@"%lld\t%lld\t%@\t%@\t%@\t%@\n", play.end, play.ms, field(play.uri), field(play.title),
            field(play.artist), field(play.album)];
}

static NSString *keyOf(SGPlay *play) {
    return [NSString stringWithFormat:@"%@\x1f%@", (play.title ?: @"").lowercaseString, (play.artist ?: @"").lowercaseString];
}

// A whole-number field of the log; anything else in its place is a corrupt line.
static BOOL int64Field(NSString *text, int64_t *value) {
    const char *c = text.UTF8String;
    if (!c || !*c) return NO;
    char *end = NULL;
    errno = 0;
    long long parsed = strtoll(c, &end, 10);
    if (errno || end == c || *end != '\0') return NO;
    *value = (int64_t)parsed;
    return YES;
}

@implementation SGPlayLog {
    NSString *_path;
    NSMutableArray<SGPlay *> *_plays;
    dispatch_queue_t _writeQueue;
}

- (instancetype)initWithPath:(NSString *)path {
    if ((self = [super init])) {
        _path = [path copy];
        _writeQueue = dispatch_queue_create("vitrine.listeningstats.log",
                                            dispatch_queue_attr_make_with_qos_class(DISPATCH_QUEUE_SERIAL, QOS_CLASS_UTILITY, 0));
    }
    return self;
}

- (NSArray<SGPlay *> *)plays {
    if (_plays) return _plays;
    dispatch_sync(_writeQueue, ^{});
    _plays = [NSMutableArray array];
    NSString *text = [NSString stringWithContentsOfFile:_path encoding:NSUTF8StringEncoding error:nil];
    for (NSString *line in [text componentsSeparatedByString:@"\n"]) {
        NSArray<NSString *> *f = [line componentsSeparatedByString:@"\t"];
        if (f.count < 6) continue;
        int64_t end = 0, ms = 0;
        if (!int64Field(f[0], &end) || !int64Field(f[1], &ms) || end <= 0 || ms <= 0 || !f[3].length || !f[4].length) continue;
        SGPlay *play = [SGPlay new];
        play.end = end;
        play.ms = ms;
        play.uri = f[2];
        play.title = f[3];
        play.artist = f[4];
        play.album = f[5];
        [_plays addObject:play];
    }
    return _plays;
}

- (void)appendText:(NSString *)text {
    if (!text.length) return;
    NSString *path = _path;
    dispatch_async(_writeQueue, ^{
        [NSFileManager.defaultManager createDirectoryAtPath:path.stringByDeletingLastPathComponent withIntermediateDirectories:YES attributes:nil error:nil];
        FILE *file = fopen(path.fileSystemRepresentation, "a");
        if (!file) return;
        fputs(text.UTF8String, file);
        fclose(file);
    });
}

- (void)flush {
    dispatch_sync(_writeQueue, ^{});
}

// Not loaded for it: a play ending should not read the whole log on the main thread.
- (void)record:(SGPlay *)play {
    if (!play || play.end <= 0 || play.ms <= 0 || !play.title.length || !play.artist.length) return;
    [_plays addObject:play];
    [self appendText:lineOf(play)];
}

// Ends by track and artist, bucketed by minute: a play can only match one ending within 90 s in the
// buckets its own window spans, so merging a history with many plays of one track stays linear
// instead of walking every earlier play of that track for each new one.
- (NSUInteger)merge:(NSArray<SGPlay *> *)incoming {
    NSMutableDictionary<NSString *, NSMutableDictionary<NSNumber *, NSMutableArray<NSNumber *> *> *> *ends = [NSMutableDictionary dictionary];
    for (SGPlay *play in self.plays) {
        if (!play || play.end <= 0) continue;
        NSString *key = keyOf(play);
        NSMutableDictionary<NSNumber *, NSMutableArray<NSNumber *> *> *buckets = ends[key];
        if (!buckets) ends[key] = buckets = [NSMutableDictionary dictionary];
        NSNumber *bucket = @(play.end / 60);
        NSMutableArray<NSNumber *> *list = buckets[bucket];
        if (!list) buckets[bucket] = list = [NSMutableArray array];
        [list addObject:@(play.end)];
    }
    NSMutableArray<SGPlay *> *added = [NSMutableArray array];
    for (SGPlay *play in incoming) {
        if (!play || play.end <= 0 || play.ms <= 0 || !play.title.length || !play.artist.length) continue;
        NSString *key = keyOf(play);
        NSMutableDictionary<NSNumber *, NSMutableArray<NSNumber *> *> *buckets = ends[key];
        BOOL have = NO;
        int64_t low = play.end > 90 ? (play.end - 90) / 60 : 0;
        int64_t high = (play.end + 90) / 60;
        for (int64_t bucket = low; bucket <= high && !have; bucket++) {
            for (NSNumber *end in buckets[@(bucket)]) {
                if (llabs(end.longLongValue - play.end) <= 90) { have = YES; break; }
            }
        }
        if (have) continue;
        if (!buckets) ends[key] = buckets = [NSMutableDictionary dictionary];
        NSNumber *bucket = @(play.end / 60);
        NSMutableArray<NSNumber *> *list = buckets[bucket];
        if (!list) buckets[bucket] = list = [NSMutableArray array];
        [list addObject:@(play.end)];
        [added addObject:play];
    }
    [_plays addObjectsFromArray:added];
    if (added.count) {
        NSMutableString *text = [NSMutableString string];
        for (SGPlay *play in added) [text appendString:lineOf(play)];
        [self appendText:text];
    }
    return added.count;
}

- (void)erase {
    NSString *path = _path;
    dispatch_async(_writeQueue, ^{
        [NSFileManager.defaultManager removeItemAtPath:path error:nil];
    });
    _plays = [NSMutableArray array];
}

- (void)forget {
    _plays = nil;
}

@end

#pragma mark - stats

static NSArray<SGStatEntry *> *topOf(NSDictionary<NSString *, SGStatEntry *> *entries, NSUInteger top) {
    NSArray<SGStatEntry *> *sorted = [entries.allValues sortedArrayUsingComparator:^NSComparisonResult(SGStatEntry *a, SGStatEntry *b) {
        if (a.plays != b.plays) return a.plays > b.plays ? NSOrderedAscending : NSOrderedDescending;
        if (a.ms != b.ms) return a.ms > b.ms ? NSOrderedAscending : NSOrderedDescending;
        return [a.name localizedCaseInsensitiveCompare:b.name];
    }];
    return [sorted subarrayWithRange:NSMakeRange(0, MIN(top, sorted.count))];
}

static void count(NSMutableDictionary<NSString *, SGStatEntry *> *entries, NSString *key, NSString *name, NSString *detail, SGPlay *play) {
    SGStatEntry *entry = entries[key];
    if (!entry) {
        entry = [SGStatEntry new];
        entry.name = name;
        entry.detail = detail;
        entries[key] = entry;
    }
    entry.plays++;
    entry.ms += play.ms;
}

// Tracks go by title and artist rather than URI: the basic export has no URIs, and a track's URI can
// differ between its single and its album.
SGStats *SGStatsBetween(NSArray<SGPlay *> *plays, int64_t since, int64_t until, NSUInteger top) {
    NSMutableDictionary<NSString *, SGStatEntry *> *tracks = [NSMutableDictionary dictionary], *artists = [NSMutableDictionary dictionary],
                                                   *albums = [NSMutableDictionary dictionary];
    SGStats *stats = [SGStats new];
    for (SGPlay *play in plays) {
        // Malformed entries (a clock-less row, a zero length, no track to name) are not plays.
        if (!play || play.end <= 0 || play.ms <= 0 || !play.title.length || !play.artist.length) continue;
        if (play.end < since || (until && play.end >= until)) continue;
        stats.plays++;
        stats.ms += play.ms;
        NSString *artist = play.artist.lowercaseString;
        count(tracks, keyOf(play), play.title, play.artist, play);
        count(artists, artist, play.artist, nil, play);
        if (play.album.length) count(albums, [NSString stringWithFormat:@"%@\x1f%@", play.album.lowercaseString, artist], play.album, play.artist, play);
    }
    stats.tracks = topOf(tracks, top);
    stats.artists = topOf(artists, top);
    stats.albums = topOf(albums, top);
    stats.topArtist = topOf(artists, 1).firstObject;
    return stats;
}

SGStats *SGStatsSince(NSArray<SGPlay *> *plays, int64_t since, NSUInteger top) {
    return SGStatsBetween(plays, since, 0, top);
}

#pragma mark - local calendar

// The phone's calendar and time zone, read each time so a change of either shows at once.
static NSCalendar *localCalendar(void) {
    return NSCalendar.currentCalendar;
}

static int64_t startOfUnit(int64_t when, NSCalendarUnit unit) {
    NSDate *date = [NSDate dateWithTimeIntervalSince1970:(NSTimeInterval)when];
    NSDate *start = nil;
    [localCalendar() rangeOfUnit:unit startDate:&start interval:NULL forDate:date];
    return start ? (int64_t)floor(start.timeIntervalSince1970) : when;
}

int64_t SGDayStart(int64_t when) {
    NSDate *start = [localCalendar() startOfDayForDate:[NSDate dateWithTimeIntervalSince1970:(NSTimeInterval)when]];
    return (int64_t)floor(start.timeIntervalSince1970);
}

int64_t SGWeekStart(int64_t when) {
    return startOfUnit(when, NSCalendarUnitWeekOfYear);
}

int64_t SGMonthStart(int64_t when) {
    return startOfUnit(when, NSCalendarUnitMonth);
}

int64_t SGYearStart(int64_t when) {
    return startOfUnit(when, NSCalendarUnitYear);
}

// The local day after, and before, the day that starts at `dayStart`. Calendar arithmetic keeps both
// right across daylight saving changes, where a day is 23 or 25 hours long.
static int64_t nextDayStart(int64_t dayStart) {
    NSDate *date = [NSDate dateWithTimeIntervalSince1970:(NSTimeInterval)dayStart];
    NSDate *next = [localCalendar() dateByAddingUnit:NSCalendarUnitDay value:1 toDate:date options:0];
    return next ? SGDayStart((int64_t)floor(next.timeIntervalSince1970)) : dayStart + 86400;
}

static int64_t previousDayStart(int64_t dayStart) {
    return SGDayStart(dayStart - 1);
}

NSUInteger SGPlayStreaks(NSArray<SGPlay *> *plays, int64_t now, NSUInteger *best) {
    NSMutableSet<NSNumber *> *days = [NSMutableSet set];
    for (SGPlay *play in plays) {
        if (play && play.end > 0 && play.ms > 0) [days addObject:@(SGDayStart(play.end))];
    }
    NSArray<NSNumber *> *ordered = [days.allObjects sortedArrayUsingSelector:@selector(compare:)];
    NSUInteger longest = 0, run = 0;
    int64_t previous = 0;
    for (NSNumber *number in ordered) {
        int64_t day = number.longLongValue;
        run = (run && day == nextDayStart(previous)) ? run + 1 : 1;
        previous = day;
        if (run > longest) longest = run;
    }
    if (best) *best = longest;
    int64_t day = SGDayStart(now);
    if (![days containsObject:@(day)]) day = previousDayStart(day);
    NSUInteger current = 0;
    while ([days containsObject:@(day)]) {
        current++;
        day = previousDayStart(day);
    }
    return current;
}

void SGHourCounts(NSArray<SGPlay *> *plays, int64_t since, int64_t until, int64_t counts[24]) {
    memset(counts, 0, sizeof(int64_t) * 24);
    NSCalendar *calendar = localCalendar();
    for (SGPlay *play in plays) {
        if (!play || play.end <= 0 || play.ms <= 0) continue;
        if (play.end < since || (until && play.end >= until)) continue;
        NSDate *date = [NSDate dateWithTimeIntervalSince1970:(NSTimeInterval)play.end];
        NSInteger hour = [calendar component:NSCalendarUnitHour fromDate:date];
        if (hour >= 0 && hour < 24) counts[hour] += play.ms;
    }
}

NSInteger SGBusiestHour(const int64_t counts[24]) {
    NSInteger busiest = -1;
    int64_t most = 0;
    for (NSInteger hour = 0; hour < 24; hour++) {
        if (counts[hour] > most) {
            most = counts[hour];
            busiest = hour;
        }
    }
    return busiest;
}
