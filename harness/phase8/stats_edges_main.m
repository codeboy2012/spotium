// Phase 9 host test for Listening stats edge cases: malformed export rows, clock and length
// validation, log loading/dedup/erase, the import zip reader, period boundaries, local-calendar
// DST/week handling and streaks. Deterministic under TZ=America/New_York (and also run with
// TZ=Asia/Tokyo and -AppleLocale en_GB in harness/phase8/test.sh). Optional argv[1] is a zip
// fixture built by test.sh. Exits non-zero when a check fails.
#import <Foundation/Foundation.h>
#import <math.h>
#import "Shared/ListeningStats/SGPlayLog.h"

static int failures = 0;
#define CHECK(cond, ...) do { if (cond) printf("ok    "); else { printf("FAIL  "); failures++; } printf(__VA_ARGS__); printf("\n"); } while (0)

static NSData *json(id object) {
    return [NSJSONSerialization dataWithJSONObject:object options:0 error:nil];
}

static int64_t localTime(NSInteger year, NSInteger month, NSInteger day, NSInteger hour, NSInteger minute, NSInteger second) {
    NSDateComponents *parts = [NSDateComponents new];
    parts.year = year; parts.month = month; parts.day = day; parts.hour = hour; parts.minute = minute; parts.second = second;
    NSDate *date = [NSCalendar.currentCalendar dateFromComponents:parts];
    return (int64_t)floor(date.timeIntervalSince1970);
}

static int64_t addDays(int64_t when, NSInteger days) {
    NSDate *date = [NSDate dateWithTimeIntervalSince1970:(NSTimeInterval)when];
    NSDate *next = [NSCalendar.currentCalendar dateByAddingUnit:NSCalendarUnitDay value:days toDate:date options:0];
    return next ? (int64_t)floor(next.timeIntervalSince1970) : when;
}

static int64_t utc(NSString *text) {
    NSDateFormatter *formatter = [NSDateFormatter new];
    formatter.locale = [NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"];
    formatter.timeZone = [NSTimeZone timeZoneWithAbbreviation:@"UTC"];
    formatter.dateFormat = @"yyyy-MM-dd'T'HH:mm:ss'Z'";
    NSDate *date = [formatter dateFromString:text];
    return date ? (int64_t)floor(date.timeIntervalSince1970) : -1;
}

static SGPlay *play(int64_t end, int64_t ms, NSString *title, NSString *artist, NSString *album) {
    SGPlay *p = [SGPlay new];
    p.end = end; p.ms = ms; p.title = title; p.artist = artist; p.album = album ?: @""; p.uri = @"";
    return p;
}

static NSDictionary *extendedRow(id stamp, id ms, NSString *title, NSString *artist, NSString *album) {
    return @{@"ts": stamp ?: (id)NSNull.null, @"ms_played": ms ?: (id)NSNull.null,
             @"master_metadata_track_name": title ?: (id)NSNull.null,
             @"master_metadata_album_artist_name": artist ?: (id)NSNull.null,
             @"master_metadata_album_album_name": album ?: (id)NSNull.null,
             @"spotify_track_uri": title ? [@"spotify:track:" stringByAppendingString:title] : (id)NSNull.null};
}

static NSDictionary *basicRow(id stamp, id ms, NSString *title, NSString *artist) {
    return @{@"endTime": stamp ?: (id)NSNull.null, @"msPlayed": ms ?: (id)NSNull.null,
             @"trackName": title ?: (id)NSNull.null, @"artistName": artist ?: (id)NSNull.null};
}

static int64_t expectedWeekStart(int64_t when) {
    NSCalendar *calendar = NSCalendar.currentCalendar;
    int64_t day = SGDayStart(when);
    NSInteger weekday = [calendar component:NSCalendarUnitWeekday fromDate:[NSDate dateWithTimeIntervalSince1970:(NSTimeInterval)day]];
    NSInteger delta = (weekday - calendar.firstWeekday + 7) % 7;
    return addDays(day, -delta);
}

static void checkExportParsing(void) {
    const int64_t kMax = 7LL * 24 * 3600 * 1000;
    NSArray<SGPlay *> *plays = SGPlaysFromExport(json(@[extendedRow(@"2026-01-15T10:20:30Z", @200000, @"Good", @"Artist", @"Album")]));
    CHECK(plays.count == 1 && plays.firstObject.end == utc(@"2026-01-15T10:20:30Z"),
          "valid extended timestamp parses as UTC");
    plays = SGPlaysFromExport(json(@[extendedRow(@"2026-01-15T10:20:30.250Z", @200000, @"Frac", @"Artist", @"Album")]));
    CHECK(plays.count == 1 && plays.firstObject.end == utc(@"2026-01-15T10:20:30Z"),
          "fractional seconds are accepted and truncated to the second");
    plays = SGPlaysFromExport(json(@[basicRow(@"2026-01-15 10:20", @200000, @"Basic", @"Artist")]));
    CHECK(plays.count == 1 && plays.firstObject.end == utc(@"2026-01-15T10:20:00Z"),
          "valid basic timestamp parses as UTC");

    NSArray<NSString *> *badExtended = @[@"2026-02-30T10:00:00Z", @"2026-13-01T00:00:00Z", @"2026-01-01T24:00:00Z",
                                         @"2026-01-01T10:60:00Z", @"2026-01-01T10:00:00+02:00", @"2026-01-01T10:00:00Zjunk",
                                         @"2026-01-01 10:00:00Z", @"2026-01-01T10:00:00.Z", @"2026-01-01T10:00:00. Z",
                                         @"2026-01-01T10:00:00.Zjunk", @" 2026-01-01T10:00:00Z", @"+2026-01-01T10:00:00Z",
                                         @"garbage", @""];
    for (NSString *stamp in badExtended) {
        NSArray<SGPlay *> *parsed = SGPlaysFromExport(json(@[extendedRow(stamp, @200000, @"Bad", @"Artist", @"Album")]));
        CHECK(parsed.count == 0, "extended row rejected for malformed ts \"%s\"", stamp.UTF8String);
    }
    NSArray<NSString *> *badBasic = @[@"2026-02-29 10:20", @"2026-01-15 24:00", @"2026-01-15 10:60",
                                      @"2026-01-15T10:20", @"2026-01-15 10:20 extra", @"2026-00-10 10:00"];
    for (NSString *stamp in badBasic) {
        NSArray<SGPlay *> *parsed = SGPlaysFromExport(json(@[basicRow(stamp, @200000, @"Bad", @"Artist")]));
        CHECK(parsed.count == 0, "basic row rejected for malformed endTime \"%s\"", stamp.UTF8String);
    }
    NSArray<SGPlay *> *leap = SGPlaysFromExport(json(@[basicRow(@"2024-02-29 10:20", @200000, @"Leap", @"Artist")]));
    CHECK(leap.count == 1, "February 29th of a leap year parses");
    plays = SGPlaysFromExport(json(@[extendedRow(@"2026-01-15T10:20:30.5Z", @200000, @"One Digit", @"Artist", @"Album")]));
    CHECK(plays.count == 1 && plays.firstObject.end == utc(@"2026-01-15T10:20:30Z"),
          "a fractional second with one digit parses");
    NSArray<NSString *> *badBasicPrefix = @[@" 2026-01-15 10:20", @"+2026-01-15 10:20"];
    for (NSString *stamp in badBasicPrefix) {
        NSArray<SGPlay *> *parsed = SGPlaysFromExport(json(@[basicRow(stamp, @200000, @"BadPrefix", @"Artist")]));
        CHECK(parsed.count == 0, "basic row rejected for prefixed timestamp \"%s\"", stamp.UTF8String);
    }

    // Lengths: non-positive, strings, booleans, non-finite and overflowing numbers are malformed.
    CHECK(SGPlaysFromExport(json(@[extendedRow(@"2026-01-15T10:00:00Z", @(kMax), @"Max", @"Artist", @"Album")])).count == 1,
          "a play of the maximum accepted length is kept");
    CHECK(SGPlaysFromExport(json(@[extendedRow(@"2026-01-15T10:00:00Z", @(kMax + 1), @"Huge", @"Artist", @"Album")])).count == 0,
          "a play longer than seven days is rejected");
    CHECK(SGPlaysFromExport(json(@[extendedRow(@"2026-01-15T10:00:00Z", @(1e20), @"Overflow", @"Artist", @"Album")])).count == 0,
          "an overflowing ms_played is rejected");
    CHECK(SGPlaysFromExport(json(@[extendedRow(@"2026-01-15T10:00:00Z", @0, @"Zero", @"Artist", @"Album")])).count == 0,
          "zero ms_played is rejected");
    CHECK(SGPlaysFromExport(json(@[extendedRow(@"2026-01-15T10:00:00Z", @(-5), @"Negative", @"Artist", @"Album")])).count == 0,
          "negative ms_played is rejected");
    CHECK(SGPlaysFromExport(json(@[extendedRow(@"2026-01-15T10:00:00Z", @"120000", @"String", @"Artist", @"Album")])).count == 0,
          "a string ms_played is rejected");
    CHECK(SGPlaysFromExport(json(@[basicRow(@"2026-01-15 10:20", @(1e20), @"Overflow", @"Artist")])).count == 0,
          "an overflowing msPlayed is rejected");

    // The counted marker only lets a short play through; it does not make a malformed row valid.
    NSMutableDictionary *shortRow = [extendedRow(@"2026-01-15T10:00:00Z", @12000, @"Short", @"Artist", @"Album") mutableCopy];
    CHECK(SGPlaysFromExport(json(@[shortRow])).count == 0, "a plain short row is a skip");
    shortRow[@"spotium_counted"] = @YES;
    CHECK(SGPlaysFromExport(json(@[shortRow])).count == 1, "a marked short play is kept");
    shortRow[@"spotium_counted"] = @"YES";
    CHECK(SGPlaysFromExport(json(@[shortRow])).count == 0, "a non-boolean counted marker does not count");
    shortRow[@"spotium_counted"] = @YES;
    shortRow[@"ts"] = @"2026-02-30T10:00:00Z";
    CHECK(SGPlaysFromExport(json(@[shortRow])).count == 0, "a marked short play with a malformed stamp is rejected");
    NSDictionary *podcast = @{@"ts": @"2026-01-15T10:00:00Z", @"ms_played": @200000,
                              @"master_metadata_track_name": NSNull.null,
                              @"master_metadata_album_artist_name": NSNull.null,
                              @"episode_name": @"Episode", @"spotify_episode_uri": @"spotify:episode:x"};
    CHECK(SGPlaysFromExport(json(@[podcast])).count == 0, "a podcast row is not a music play");
}

static void checkLogAndMerge(NSString *dir) {
    NSString *path = [dir stringByAppendingPathComponent:@"edges/Listening.tsv"];
    SGPlayLog *log = [[SGPlayLog alloc] initWithPath:path];
    int64_t t = 1800000000;

    CHECK([log merge:@[play(t, 60000, @"Same", @"Artist", @"A")]] == 1, "merge adds a new play");
    CHECK([log merge:@[play(t + 90, 60000, @"same", @"artist", @"B")]] == 0, "play 90 s later on the same track and artist is a duplicate");
    CHECK([log merge:@[play(t + 91, 60000, @"Same", @"Artist", @"B")]] == 1, "play 91 s later is not a duplicate");
    CHECK([log merge:@[play(t - 90, 60000, @"Same", @"Artist", @"B")]] == 0, "play 90 s earlier is a duplicate");
    CHECK([log merge:@[play(t + 1000, 60000, @"Other", @"Artist", @"A")]] == 1, "a different title within 90 s is another play");
    NSArray *invalid = @[play(0, 60000, @"Zero End", @"Artist", @"A"), play(t + 2000, 0, @"Zero Ms", @"Artist", @"A"),
                         play(t + 2000, -1, @"Negative Ms", @"Artist", @"A"), play(t + 2000, 60000, @"", @"Artist", @"A"),
                         play(t + 2000, 60000, @"No Artist", @"", @"A")];
    CHECK([log merge:invalid] == 0, "merge drops malformed incoming plays");
    CHECK(log.plays.count == 3, "only the three valid plays were kept");

    // Many plays of one track merge in linear time and still dedup on a second pass.
    NSMutableArray<SGPlay *> *many = [NSMutableArray array];
    for (int i = 0; i < 2000; i++) [many addObject:play(t + 10000 + i * 120, 60000, @"Many", @"Artist", @"A")];
    CHECK([log merge:many] == 2000, "2000 plays of one track, 120 s apart, all add");
    CHECK([log merge:many] == 0, "merging the same 2000 plays again adds nothing");

    // Record, flush and reload.
    [log record:play(t + 500000, 70000, @"Recorded", @"Artist", @"R")];
    [log record:play(0, 70000, @"Bad End", @"Artist", @"R")];
    [log flush];
    SGPlayLog *reread = [[SGPlayLog alloc] initWithPath:path];
    CHECK(reread.plays.count == 2004, "recorded play survives a reload; invalid record is ignored");
    BOOL found = NO;
    for (SGPlay *p in reread.plays) if ([p.title isEqualToString:@"Recorded"] && p.end == t + 500000 && p.ms == 70000) found = YES;
    CHECK(found, "reloaded play keeps its end, length and metadata");

    // A corrupt line is skipped without losing the good lines around it.
    NSString *corruptPath = [dir stringByAppendingPathComponent:@"edges/Corrupt.tsv"];
    NSString *good = [NSString stringWithFormat:@"%lld\t60000\tu\tGood\tArtist\tAlbum\n", (long long)t];
    NSString *bad = [good stringByAppendingString:
        @"garbage\n0\t60000\tu\tZero\tArtist\tAlbum\n-5\t60000\tu\tNegative\tArtist\tAlbum\n"
        @"1700000000x\t60000\tu\tJunk\tArtist\tAlbum\n1700000000\t0\tu\tZeroMs\tArtist\tAlbum\n"
        @"1700000000\t60000\tu\t\t\tAlbum\n1700000000\t60000\tu\tNoArtist\t\tAlbum\n"
        @"1700000000\t60000\tu\tTrailing\tArtist\tAlbum\textra\n"];
    [bad writeToFile:corruptPath atomically:YES encoding:NSUTF8StringEncoding error:nil];
    SGPlayLog *corrupt = [[SGPlayLog alloc] initWithPath:corruptPath];
    BOOL goodFound = NO, trailing = NO;
    for (SGPlay *p in corrupt.plays) {
        if ([p.title isEqualToString:@"Good"]) goodFound = YES;
        if ([p.title isEqualToString:@"Trailing"] && [p.album isEqualToString:@"Album"]) trailing = YES;
    }
    CHECK(corrupt.plays.count == 2 && goodFound && trailing, "corrupt log lines are skipped, valid lines kept");

    // Erase clears memory and the file; new records after it start a new file.
    [reread erase];
    [reread flush];
    CHECK(![NSFileManager.defaultManager fileExistsAtPath:path] && reread.plays.count == 0, "erase removes the file and the plays");
    [reread record:play(t + 600000, 80000, @"After Erase", @"Artist", @"E")];
    [reread flush];
    [reread forget];
    CHECK(reread.plays.count == 1 && [reread.plays.firstObject.title isEqualToString:@"After Erase"],
          "forget reloads only the play recorded after the erase");
}

static void checkExportAndZip(NSString *dir, NSString *zipPath) {
    int64_t t = 1800000000;
    SGPlay *shortPlay = play(t - 10, 12000, @"Short", @"Artist", @"Album");
    SGPlay *longPlay = play(t - 20, 120000, @"Long", @"Artist", @"Album");
    NSData *data = SGExtendedHistoryJSON(@[shortPlay, longPlay]);
    NSArray *rows = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
    CHECK(rows.count == 2 && [rows[0][@"master_metadata_track_name"] isEqualToString:@"Long"],
          "export writes the plays oldest first");
    CHECK(SGPlaysFromExport(data).count == 2, "export imports back as two plays");
    NSString *path = [dir stringByAppendingPathComponent:@"edges/ExportRoundtrip.tsv"];
    SGPlayLog *log = [[SGPlayLog alloc] initWithPath:path];
    CHECK([log merge:SGPlaysFromExport(data)] == 2, "a fresh log imports the export");
    CHECK([log merge:SGPlaysFromExport(data)] == 0, "the same export merged again adds nothing");
    [log erase];
    [log flush];

    if (zipPath) {
        NSData *zip = [NSData dataWithContentsOfFile:zipPath];
        NSArray<NSData *> *files = SGJSONFilesInZip(zip);
        CHECK(files.count == 3, "zip reader returns the three JSON members (got %lu)", (unsigned long)files.count);
        NSUInteger total = 0, histories = 0;
        for (NSData *file in files) {
            NSArray<SGPlay *> *found = SGPlaysFromExport(file);
            if (!found) continue;
            histories++;
            total += found.count;
        }
        CHECK(histories == 2 && total == 3, "two history files in the zip parse to three plays; other JSON is ignored");
    } else {
        printf("skip  zip fixture not given\n");
    }
    NSData *garbage = [NSData dataWithBytes:"PK\3\4 not really a zip" length:20];
    CHECK(SGJSONFilesInZip([NSData data]).count == 0, "empty data has no zip members");
    CHECK(SGJSONFilesInZip(garbage).count == 0, "a truncated zip yields no members");
}

static void checkStatsRanges(void) {
    int64_t base = localTime(2026, 6, 15, 12, 0, 0);
    int64_t day = SGDayStart(base);
    int64_t week = SGWeekStart(base), month = SGMonthStart(base), year = SGYearStart(base);
    NSArray<SGPlay *> *plays = @[
        play(day - 1, 100000, @"Before Day", @"Artist A", @"Album X"),
        play(day, 200000, @"At Day Start", @"Artist B", @"Album X"),
        play(day + 1, 300000, @"After Day Start", @"Artist C", @"Album Y"),
    ];
    CHECK(SGStatsBetween(plays, day, 0, 10).plays == 2, "since is inclusive and 0 has no upper bound");
    CHECK(SGStatsBetween(plays, day, day + 1, 10).plays == 1, "until is exclusive at the exact boundary");
    CHECK(SGStatsBetween(plays, 0, day, 10).plays == 1, "before the day start only the earlier play counts");
    CHECK(SGStatsBetween(plays, day + 10, day, 10).plays == 0, "an inverted range has no plays");
    for (NSNumber *start in @[@(day), @(week), @(month), @(year)]) {
        NSArray<SGPlay *> *pair = @[play(start.longLongValue - 1, 60000, @"Before", @"Artist", @""),
                                    play(start.longLongValue, 60000, @"At", @"Artist", @"")];
        CHECK(SGStatsBetween(pair, start.longLongValue, 0, 10).plays == 1 &&
              SGStatsBetween(pair, 0, start.longLongValue, 10).plays == 1,
              "day/week/month/year start: the play at the boundary is in the period, one second before is not");
    }

    NSArray<SGPlay *> *bad = @[play(0, 60000, @"Zero End", @"A", @""), play(day, 0, @"Zero Ms", @"A", @""),
                               play(day, 60000, @"", @"A", @""), play(day, 60000, @"No Artist", @"", @""),
                               play(day, 60000, @"Neg", @"A", @""), play(day, -60000, @"Neg Ms", @"A", @"")];
    CHECK(SGStatsBetween(bad, 0, 0, 10).plays == 1, "stats skip malformed plays");

    NSArray<SGPlay *> *twice = @[play(base, 100000, @"Twice", @"Artist", @"Album"), play(base, 100000, @"Twice", @"Artist", @"Album")];
    SGStats *dup = SGStatsBetween(twice, 0, 0, 10);
    CHECK(dup.plays == 2 && dup.ms == 200000, "two separate plays of the same track both count");
}

static void checkTops(void) {
    int64_t t = localTime(2026, 6, 15, 12, 0, 0);
    NSArray<SGPlay *> *plays = @[
        play(t, 100000, @"Alpha", @"Artist One", @"Album A"),
        play(t + 1000, 100000, @"Alpha", @"artist one", @"Album A"),
        play(t + 2000, 400000, @"Beta", @"Artist Two", @"Album B"),
        play(t + 3000, 50000, @"Gamma", @"Artist Three", @""),
        play(t + 4000, 410000, @"Delta", @"Artist Two", @"Album B"),
    ];
    SGStats *stats = SGStatsBetween(plays, 0, 0, 10);
    CHECK(stats.tracks.count == 4 && [stats.tracks[0].name isEqualToString:@"Alpha"] && stats.tracks[0].plays == 2,
          "tracks are ordered by plays first, comparing title and artist case-insensitively");
    CHECK([stats.tracks[1].name isEqualToString:@"Delta"] && [stats.tracks[2].name isEqualToString:@"Beta"],
          "equal plays are ordered by listening time");
    CHECK(stats.artists.count == 3 && [stats.artists[0].name isEqualToString:@"Artist Two"] && stats.artists[0].plays == 2,
          "artists compare case-insensitively and tie on plays by listening time");
    CHECK(stats.albums.count == 2, "plays without an album do not make an empty album entry");
    CHECK(stats.topArtist == stats.artists.firstObject, "Mostly is the first artist");
    CHECK(SGStatsBetween(plays, 0, 0, 0).tracks.count == 0, "a top list of zero is empty");
    CHECK(SGStatsBetween(@[], 0, 0, 10).topArtist == nil, "empty history has no Mostly");

    NSArray<SGPlay *> *tie = @[play(t, 5000, @"b", @"X", @""), play(t + 1, 5000, @"A", @"X", @"")];
    SGStats *tied = SGStatsBetween(tie, 0, 0, 10);
    CHECK([tied.tracks[0].name isEqualToString:@"A"], "equal plays and time tie alphabetically");

    NSArray<SGPlay *> *byMs = @[play(t, 5000, @"Short", @"X", @""), play(t + 1, 9000, @"Long", @"Y", @"")];
    SGStats *longer = SGStatsBetween(byMs, 0, 0, 10);
    CHECK([longer.tracks[0].name isEqualToString:@"Long"], "equal plays tie on listening time");
}

static void checkCalendar(NSTimeZone *zone) {
    BOOL newYork = [zone.name isEqualToString:@"America/New_York"];
    int64_t now = localTime(2026, 12, 21, 15, 0, 0);
    CHECK(SGDayStart(now) == localTime(2026, 12, 21, 0, 0, 0), "day start is local midnight");
    CHECK(SGMonthStart(now) == localTime(2026, 12, 1, 0, 0, 0), "month start is the first local day");
    CHECK(SGYearStart(now) == localTime(2026, 1, 1, 0, 0, 0), "year start is January 1 local");

    // Week start against calendar arithmetic on year boundaries, leap days and a locale's first weekday.
    NSArray<NSNumber *> *dates = @[@(localTime(2025, 12, 28, 12, 0, 0)), @(localTime(2025, 12, 29, 12, 0, 0)),
                                   @(localTime(2025, 12, 31, 12, 0, 0)), @(localTime(2026, 1, 1, 12, 0, 0)),
                                   @(localTime(2026, 1, 3, 12, 0, 0)), @(localTime(2024, 3, 1, 12, 0, 0)),
                                   @(localTime(2026, 12, 31, 12, 0, 0))];
    BOOL weeksOk = YES;
    for (NSNumber *date in dates) if (SGWeekStart(date.longLongValue) != expectedWeekStart(date.longLongValue)) weeksOk = NO;
    CHECK(weeksOk, "week start matches calendar arithmetic across year ends (firstWeekday %ld)",
          (long)NSCalendar.currentCalendar.firstWeekday);
    int64_t newYearWeek = SGWeekStart(localTime(2026, 1, 1, 12, 0, 0));
    CHECK((NSInteger)[NSCalendar.currentCalendar component:NSCalendarUnitWeekday fromDate:[NSDate dateWithTimeIntervalSince1970:(NSTimeInterval)newYearWeek]] == (NSInteger)NSCalendar.currentCalendar.firstWeekday,
          "week start falls on the calendar's first weekday");
    if (NSCalendar.currentCalendar.firstWeekday == 1) {
        CHECK(newYearWeek == localTime(2025, 12, 28, 0, 0, 0),
              "January 1 2026 belongs to the week starting December 28 with Sunday first");
    } else if (NSCalendar.currentCalendar.firstWeekday == 2) {
        CHECK(newYearWeek == localTime(2025, 12, 29, 0, 0, 0),
              "January 1 2026 belongs to the week starting December 29 with Monday first");
    }

    // Period boundary: a play one second before the year start is outside it.
    int64_t year = SGYearStart(now);
    NSArray *boundary = @[play(year - 1, 60000, @"Old", @"Artist", @""), play(year, 60000, @"New", @"Artist", @"")];
    CHECK(SGStatsBetween(boundary, year, 0, 10).plays == 1 && SGStatsBetween(boundary, 0, year, 10).plays == 1,
          "plays one second either side of the year boundary land in one period only");

    if (newYork) {
        int64_t mar7 = SGDayStart(localTime(2026, 3, 7, 12, 0, 0));
        int64_t mar8 = SGDayStart(localTime(2026, 3, 8, 12, 0, 0));
        int64_t mar9 = SGDayStart(localTime(2026, 3, 9, 12, 0, 0));
        int64_t oct31 = SGDayStart(localTime(2026, 10, 31, 12, 0, 0));
        int64_t nov1 = SGDayStart(localTime(2026, 11, 1, 12, 0, 0));
        int64_t nov2 = SGDayStart(localTime(2026, 11, 2, 12, 0, 0));
        CHECK(mar8 - mar7 == 86400 && mar9 - mar8 == 82800, "spring-forward day is 23 hours long");
        CHECK(nov1 - oct31 == 86400 && nov2 - nov1 == 90000, "fall-back day is 25 hours long");
        CHECK(mar8 == localTime(2026, 3, 8, 0, 0, 0) && nov1 == localTime(2026, 11, 1, 0, 0, 0),
              "day start is local midnight on DST days");
        CHECK(SGDayStart(mar8 + 23 * 3600 - 1) == mar8 && SGDayStart(mar8 + 23 * 3600) == mar9,
              "the 23-hour day ends at the next local midnight");
        CHECK(expectedWeekStart(mar8) == SGWeekStart(mar8), "week start across the DST change is a local midnight");

        // Plays at local noon on three consecutive days across spring forward keep a 3-day streak.
        NSArray *spring = @[play(localTime(2026, 3, 7, 12, 0, 0), 60000, @"S", @"Artist", @""),
                            play(localTime(2026, 3, 8, 12, 0, 0), 60000, @"S", @"Artist", @""),
                            play(localTime(2026, 3, 9, 12, 0, 0), 60000, @"S", @"Artist", @"")];
        NSUInteger best = 0, current = SGPlayStreaks(spring, localTime(2026, 3, 9, 15, 0, 0), &best);
        CHECK(current == 3 && best == 3, "streak counts consecutive local days across spring forward");
        // Late plays across fall back are in the right local hours and still consecutive days.
        NSArray *fall = @[play(localTime(2026, 10, 31, 23, 30, 0), 60000, @"F", @"Artist", @""),
                          play(localTime(2026, 11, 1, 1, 30, 0), 60000, @"F", @"Artist", @""),
                          play(localTime(2026, 11, 2, 0, 30, 0), 60000, @"F", @"Artist", @"")];
        best = 0; current = SGPlayStreaks(fall, localTime(2026, 11, 2, 12, 0, 0), &best);
        CHECK(current == 3 && best == 3, "streak counts consecutive local days across fall back");
        int64_t counts[24];
        SGHourCounts(fall, 0, 0, counts);
        CHECK(counts[23] == 60000 && counts[1] == 60000 && counts[0] == 60000, "hour buckets follow local time across fall back");
    } else {
        CHECK(addDays(SGDayStart(localTime(2026, 3, 8, 12, 0, 0)), 1) == SGDayStart(localTime(2026, 3, 9, 12, 0, 0)),
              "consecutive day arithmetic matches calendar addition");
    }

    // Day-to-day streak arithmetic follows calendar days, not fixed 86400-second steps when DST applies.
    int64_t day = SGDayStart(now);
    NSArray *streak = @[play(localTime(2026, 12, 21, 0, 0, 1), 60000, @"T", @"Artist", @""),
                        play(localTime(2026, 12, 21, 23, 59, 59), 60000, @"T", @"Artist", @""),
                        play(localTime(2026, 12, 20, 12, 0, 0), 60000, @"T", @"Artist", @""),
                        play(localTime(2026, 12, 18, 12, 0, 0), 60000, @"T", @"Artist", @""),
                        play(SGDayStart(localTime(2026, 12, 17, 12, 0, 0)) - 2, 60000, @"Old", @"Artist", @"")];
    NSUInteger best = 0, current = SGPlayStreaks(streak, now, &best);
    CHECK(current == 2 && best == 2, "plays on the same day count once; a one-day gap breaks the run");
    CHECK(SGPlayStreaks(@[play(0, 60000, @"Zero", @"Artist", @""), play(day + 100, 0, @"Zero Ms", @"Artist", @"")], now, &best) == 0 && best == 0,
          "malformed plays make no streak");
}

static void checkHours(void) {
    int64_t day = SGDayStart(localTime(2026, 6, 15, 12, 0, 0));
    int64_t next = addDays(day, 1);
    NSArray *plays = @[play(localTime(2026, 6, 15, 0, 0, 0), 10000, @"Midnight", @"Artist", @""),
                       play(localTime(2026, 6, 15, 23, 59, 59), 20000, @"Last", @"Artist", @""),
                       play(next, 30000, @"Next Day", @"Artist", @""),
                       play(day - 1, 40000, @"Day Before", @"Artist", @""),
                       play(0, 50000, @"Zero", @"Artist", @""), play(day + 10, 0, @"Zero Ms", @"Artist", @"")];
    int64_t counts[24];
    SGHourCounts(plays, day, next, counts);
    CHECK(counts[0] == 10000 && counts[23] == 20000, "hour buckets cover local midnight and 23:59");
    int64_t total = 0;
    for (int hour = 0; hour < 24; hour++) total += counts[hour];
    CHECK(total == 30000, "hour buckets keep only [since, until) and skip malformed plays");
    int64_t negative[24] = {0};
    negative[4] = -5; negative[9] = 0;
    CHECK(SGBusiestHour(negative) == -1, "negative or empty buckets have no busiest hour");
}

int main(int argc, char **argv) {
    @autoreleasepool {
        NSString *dir = [NSTemporaryDirectory() stringByAppendingPathComponent:
                         [NSString stringWithFormat:@"spotium-stats-edges-%d", getpid()]];
        [NSFileManager.defaultManager removeItemAtPath:dir error:nil];
        [NSFileManager.defaultManager createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil];
        printf("TZ=%s firstWeekday=%ld\n", NSTimeZone.localTimeZone.name.UTF8String, (long)NSCalendar.currentCalendar.firstWeekday);
        checkExportParsing();
        checkLogAndMerge(dir);
        checkExportAndZip(dir, argc > 1 ? @(argv[1]) : nil);
        checkStatsRanges();
        checkTops();
        checkCalendar(NSTimeZone.localTimeZone);
        checkHours();
        [NSFileManager.defaultManager removeItemAtPath:dir error:nil];
        printf(failures ? "\n%d FAILED\n" : "\nall passed\n", failures);
        return failures ? 1 : 0;
    }
}
