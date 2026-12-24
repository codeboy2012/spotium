// Host test for Spotium's Shared/ListeningStats/SGPlayLog.m on the Mac, against synthetic export
// files and a temporary log. Adapted for Spotium from Vitrine's harness/listening-stats/main.m
// (GPL-3.0; Vitrine contributors; audited at commit 25deb9a6c40ed23696f982c8744a3b7daf0757a8).
// Exits non-zero when a check fails.
#import <Foundation/Foundation.h>
#import "Shared/ListeningStats/SGPlayLog.h"

static int failures = 0;
#define CHECK(cond, ...) do { if (cond) printf("ok    "); else { printf("FAIL  "); failures++; } printf(__VA_ARGS__); printf("\n"); } while (0)

static NSData *json(id object) {
    return [NSJSONSerialization dataWithJSONObject:object options:0 error:nil];
}

static NSString *stamp(int64_t t, BOOL extended) {
    NSDateFormatter *f = [NSDateFormatter new];
    f.timeZone = [NSTimeZone timeZoneWithAbbreviation:@"UTC"];
    f.locale = [NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"];
    f.dateFormat = extended ? @"yyyy-MM-dd'T'HH:mm:ss'Z'" : @"yyyy-MM-dd HH:mm";
    return [f stringFromDate:[NSDate dateWithTimeIntervalSince1970:t]];
}

static NSDictionary *extendedRow(int64_t end, int64_t ms, NSString *title, NSString *artist, NSString *album) {
    return @{@"ts": stamp(end, YES), @"platform": @"ios", @"ms_played": @(ms), @"conn_country": @"CZ",
             @"master_metadata_track_name": title ?: (id)NSNull.null,
             @"master_metadata_album_artist_name": artist ?: (id)NSNull.null,
             @"master_metadata_album_album_name": album ?: (id)NSNull.null,
             @"spotify_track_uri": title ? [@"spotify:track:" stringByAppendingString:title] : (id)NSNull.null,
             @"episode_name": NSNull.null, @"spotify_episode_uri": NSNull.null, @"reason_end": @"trackdone"};
}

static SGPlay *play(int64_t end, int64_t ms, NSString *title, NSString *artist, NSString *album) {
    SGPlay *p = [SGPlay new];
    p.end = end; p.ms = ms; p.title = title; p.artist = artist; p.album = album ?: @""; p.uri = @"";
    return p;
}

int main(void) {
    @autoreleasepool {
        NSString *dir = [NSTemporaryDirectory() stringByAppendingPathComponent:@"spotium-listening-phase7"];
        [NSFileManager.defaultManager removeItemAtPath:dir error:nil];
        [NSFileManager.defaultManager createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil];
        int64_t now = 1790000000 - 1790000000 % 60, day = 86400;

        // Extended export: two plays of Song A, Song B, a short play counted by Spotium, one counted
        // by an earlier Vitrine export, a plain short skip, a podcast row and a row without ts.
        NSMutableArray *rows = [NSMutableArray arrayWithObjects:
            extendedRow(now - 3 * day, 200000, @"Song A", @"Artist 1", @"Album X"),
            extendedRow(now - 3 * day + 300, 180000, @"Song A", @"Artist 1", @"Album X"),
            extendedRow(now - 3 * day + 600, 60000, @"Song B", @"Artist 2", @"Album Y"),
            nil];
        NSMutableDictionary *shortSpotium = [extendedRow(now - 2 * day, 10000, @"Short S", @"Artist 1", @"Album X") mutableCopy];
        shortSpotium[@"spotium_counted"] = @YES;
        [rows addObject:shortSpotium];
        NSMutableDictionary *shortLegacy = [extendedRow(now - 2 * day + 100, 12000, @"Short L", @"Artist 1", @"Album X") mutableCopy];
        shortLegacy[@"vitrine_counted"] = @YES;
        [rows addObject:shortLegacy];
        [rows addObject:extendedRow(now - 2 * day + 200, 10000, @"Skip", @"Artist 3", @"Album Z")];
        [rows addObject:extendedRow(now - day, 1800000, nil, nil, nil)];
        NSMutableDictionary *noStamp = [extendedRow(now - day, 120000, @"No Stamp", @"Artist 4", @"Album W") mutableCopy];
        [noStamp removeObjectForKey:@"ts"];
        [rows addObject:noStamp];

        NSArray *plays = SGPlaysFromExport(json(rows));
        CHECK(plays.count == 5, "extended export: 5 counted plays");
        NSUInteger spotiumShort = 0, legacyShort = 0;
        for (SGPlay *p in plays) {
            if ([p.title isEqualToString:@"Short S"]) spotiumShort++;
            if ([p.title isEqualToString:@"Short L"]) legacyShort++;
        }
        CHECK(spotiumShort == 1, "spotium_counted short play kept");
        CHECK(legacyShort == 1, "legacy vitrine_counted short play kept");
        CHECK(![[plays valueForKey:@"title"] containsObject:@"Skip"] &&
              ![[plays valueForKey:@"title"] containsObject:@"No Stamp"], "plain short skip and row without ts dropped");

        // Basic export: whole-minute end time, no URIs, and the short rows dropped.
        NSArray *basic = @[
            @{@"endTime": stamp(now - day, NO), @"artistName": @"Artist 1", @"trackName": @"Basic A", @"msPlayed": @200000},
            @{@"endTime": stamp(now - day, NO), @"artistName": @"Artist 2", @"trackName": @"Basic Skip", @"msPlayed": @10000},
        ];
        NSArray<SGPlay *> *basicPlays = SGPlaysFromExport(json(basic));
        CHECK(basicPlays.count == 1 && [basicPlays.firstObject.title isEqualToString:@"Basic A"], "basic export: 1 play");
        CHECK(SGPlaysFromExport(json(@{@"not": @"an export"})) == nil, "non-export JSON is rejected");
        CHECK(SGPlaysFromExport(json(@[@{@"foo": @"bar"}])) == nil, "unknown rows are not an export");
        CHECK(SGPlaysFromExport(json(@[])).count == 0, "an empty export parses to no plays");

        // A short play counted on the phone exports with the marker and imports back.
        NSData *export = SGExtendedHistoryJSON(@[play(now - 10, 12000, @"Short", @"Artist", @"Album"),
                                                play(now - 20, 120000, @"Long", @"Artist", @"Album")]);
        NSArray *exportRows = [NSJSONSerialization JSONObjectWithData:export options:0 error:nil];
        CHECK(exportRows.count == 2, "export: 2 rows");
        // Oldest first: Long (now - 20) comes before Short (now - 10).
        CHECK([exportRows[0][@"master_metadata_track_name"] isEqualToString:@"Long"] && exportRows[0][@"spotium_counted"] == nil,
              "normal play has no marker");
        CHECK([exportRows[1][@"master_metadata_track_name"] isEqualToString:@"Short"] &&
              [exportRows[1][@"spotium_counted"] isKindOfClass:NSNumber.class] && [exportRows[1][@"spotium_counted"] boolValue],
              "export marks the short play with spotium_counted");
        CHECK(SGPlaysFromExport(export).count == 2, "export imports back as 2 plays");

        // The log records, merges without duplicates, persists and reloads.
        NSString *path = [dir stringByAppendingPathComponent:@"Spotium/Listening.tsv"];
        SGPlayLog *log = [[SGPlayLog alloc] initWithPath:path];
        NSArray *incoming = @[play(now - 300, 200000, @"Song A", @"Artist 1", @"Album X"),
                              play(now - 290, 200000, @"Song A", @"Artist 1", @"Album X"),
                              play(now - 200, 180000, @"Song B", @"Artist 2", @"Album Y")];
        NSUInteger added = [log merge:incoming];
        CHECK(added == 2, "merge: same track and artist within 90 s counted once");
        CHECK([log merge:incoming] == 0, "merge again adds nothing");
        [log record:play(now - 100, 190000, @"Song A", @"Artist 1", @"Album X")];
        [log flush];
        SGPlayLog *reread = [[SGPlayLog alloc] initWithPath:path];
        CHECK(reread.plays.count == 3, "recorded and merged plays survive a reload");
        [reread erase];
        [reread flush];

        // Stats: most played first, then most listened to; top list capped.
        NSArray *statsPlays = @[play(now - 100, 100000, @"A", @"Artist 1", @"Album X"),
                                play(now - 200, 100000, @"A", @"Artist 1", @"Album X"),
                                play(now - 300, 100000, @"A", @"Artist 1", @"Album X"),
                                play(now - 400, 400000, @"B", @"Artist 2", @"Album Y")];
        SGStats *all = SGStatsSince(statsPlays, 0, 10);
        CHECK(all.plays == 4 && all.ms == 700000, "stats add up plays and time");
        CHECK(all.tracks.count == 2 && [all.tracks.firstObject.name isEqualToString:@"A"] && all.tracks.firstObject.plays == 3,
              "all time: A first with 3 plays");
        CHECK(all.artists.count == 2 && [all.artists.firstObject.name isEqualToString:@"Artist 1"], "all time: Artist 1 first");
        CHECK(all.albums.count == 2, "all time: 2 albums");
        CHECK(SGStatsSince(statsPlays, 0, 1).tracks.count == 1, "top list is capped");
        CHECK(SGStatsSince(statsPlays, now - 300, 10).plays == 3, "since keeps plays at or after the cutoff");

        CHECK(SGPlayCounts(30, 300) && !SGPlayCounts(29, 300) && SGPlayCounts(20, 40) && !SGPlayCounts(19, 40) &&
              !SGPlayCounts(10, 0), "a play counts past 30 s or half the track");

        [NSFileManager.defaultManager removeItemAtPath:dir error:nil];
        printf(failures ? "\n%d FAILED\n" : "\nall passed\n", failures);
        return failures ? 1 : 0;
    }
}
