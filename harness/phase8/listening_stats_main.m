// Phase 8 host test for the Listening stats enrichment in Shared/ListeningStats/SGPlayLog.m, on the Mac.
// Covers the pure local-calendar helpers added for the Chroma 1.2.0 stats screen (CH-ODS-023..038):
// period starts, streaks, the 24-hour "When you listen" buckets, "Mostly" (topArtist) and ranged totals.
// Exits non-zero when a check fails.
#import <Foundation/Foundation.h>
#import <math.h>
#import "Shared/ListeningStats/SGPlayLog.h"

static int failures = 0;
#define CHECK(cond, ...) do { if (cond) printf("ok    "); else { printf("FAIL  "); failures++; } printf(__VA_ARGS__); printf("\n"); } while (0)

static int64_t localTime(NSInteger year, NSInteger month, NSInteger day, NSInteger hour, NSInteger minute) {
    NSDateComponents *parts = [NSDateComponents new];
    parts.year = year; parts.month = month; parts.day = day; parts.hour = hour; parts.minute = minute;
    NSDate *date = [NSCalendar.currentCalendar dateFromComponents:parts];
    return (int64_t)floor(date.timeIntervalSince1970);
}

static SGPlay *play(int64_t end, int64_t ms, NSString *title, NSString *artist, NSString *album) {
    SGPlay *p = [SGPlay new];
    p.end = end; p.ms = ms; p.title = title; p.artist = artist; p.album = album ?: @""; p.uri = @"";
    return p;
}

// Noon on the local day `offset` days from the local day of `when`; calendar arithmetic, so the
// fixture stays on consecutive local days across a daylight-saving change.
static int64_t localNoon(int64_t when, NSInteger offset) {
    NSCalendar *calendar = NSCalendar.currentCalendar;
    NSDate *day = [calendar startOfDayForDate:[NSDate dateWithTimeIntervalSince1970:(NSTimeInterval)when]];
    NSDate *moved = [calendar dateByAddingUnit:NSCalendarUnitDay value:offset toDate:day options:0];
    return (int64_t)floor(moved.timeIntervalSince1970) + 12 * 3600;
}

int main(void) {
    @autoreleasepool {
        NSCalendar *calendar = NSCalendar.currentCalendar;
        int64_t now = localTime(2026, 12, 21, 15, 0);
        int64_t day = 86400;

        // Period starts are local midnights; the week starts on the calendar's first weekday.
        int64_t todayStart = SGDayStart(now);
        CHECK(todayStart == localTime(2026, 12, 21, 0, 0), "SGDayStart is local midnight of the same day");
        CHECK(SGDayStart(todayStart) == todayStart && SGDayStart(todayStart - 1) == localTime(2026, 12, 20, 0, 0),
              "SGDayStart is stable at midnight and moves back one local day");
        CHECK(SGMonthStart(now) == localTime(2026, 12, 1, 0, 0), "SGMonthStart is the first of the month");
        CHECK(SGYearStart(now) == localTime(2026, 1, 1, 0, 0), "SGYearStart is January 1");
        int64_t week = SGWeekStart(now);
        NSDate *weekDate = [NSDate dateWithTimeIntervalSince1970:(NSTimeInterval)week];
        CHECK(week <= now && SGDayStart(week) == week, "SGWeekStart is a local midnight at or before now");
        CHECK([calendar component:NSCalendarUnitWeekday fromDate:weekDate] == calendar.firstWeekday,
              "SGWeekStart falls on the calendar's first weekday");
        CHECK((now - week) / day <= 6, "SGWeekStart is within the last seven days");

        // Ranged totals and Mostly: plays in [since, until), topArtist by plays.
        NSArray *plays = @[
            play(localTime(2026, 12, 21, 10, 0), 120000, @"Today A", @"Artist One", @"Album X"),
            play(localTime(2026, 12, 21, 9, 0), 60000, @"Today A", @"Artist One", @"Album X"),
            play(localTime(2026, 12, 21, 8, 0), 90000, @"Today B", @"Artist Two", @"Album Y"),
            play(localTime(2026, 12, 20, 22, 0), 100000, @"Yesterday A", @"Artist Two", @"Album Y"),
            play(localTime(2026, 12, 19, 22, 0), 100000, @"Older A", @"Artist Two", @"Album Y"),
            play(localTime(2026, 12, 19, 23, 30), 80000, @"Late A", @"Artist Three", @"Album Z"),
            play(localTime(2026, 11, 30, 12, 0), 300000, @"Last month", @"Artist Three", @"Album X"),
        ];
        SGStats *todayStats = SGStatsBetween(plays, todayStart, 0, 10);
        CHECK(todayStats.plays == 3 && todayStats.ms == 270000, "today's totals: 3 plays, 4 min 30 s");
        CHECK([todayStats.topArtist.name isEqualToString:@"Artist One"] && todayStats.topArtist.plays == 2,
              "today's Mostly is the most played artist");
        SGStats *beforeToday = SGStatsBetween(plays, 0, todayStart, 10);
        CHECK(beforeToday.plays == 4 && beforeToday.ms == 580000, "until excludes today's plays");
        SGStats *allStats = SGStatsSince(plays, 0, 10);
        CHECK(allStats.plays == 7 && allStats.ms == 850000, "SGStatsSince adds up every play");
        CHECK([allStats.topArtist.name isEqualToString:@"Artist Two"] && allStats.topArtist.plays == 3,
              "all-time Mostly is Artist Two with 3 plays");
        SGStats *none = SGStatsBetween(plays, now + 3600, 0, 10);
        CHECK(none.plays == 0 && none.topArtist == nil, "no plays gives no Mostly");

        // Streaks: five days ending today, then a gap, then an older three-day run elsewhere.
        NSMutableArray *streakPlays = [NSMutableArray array];
        for (int back = 0; back < 5; back++) {
            [streakPlays addObject:play(localNoon(now, -back), 60000, @"S", @"Artist", @"Album")];
        }
        for (int back = 7; back <= 9; back++) {
            [streakPlays addObject:play(localNoon(now, -back), 60000, @"S", @"Artist", @"Album")];
        }
        NSUInteger best = 0, current = SGPlayStreaks(streakPlays, now, &best);
        CHECK(current == 5 && best == 5, "streak ending today: 5 in a row, best 5");

        // No play today yet: the run still counts back from yesterday.
        NSArray *yesterday = @[
            play(localNoon(now, -1), 60000, @"S", @"Artist", @"Album"),
            play(localNoon(now, -2), 60000, @"S", @"Artist", @"Album"),
        ];
        current = SGPlayStreaks(yesterday, now, &best);
        CHECK(current == 2 && best == 2, "run ending yesterday is still current");

        // A longer run in the past is the best, not the current, streak.
        NSMutableArray *pastBest = [NSMutableArray array];
        for (int back = 0; back < 3; back++) {
            [pastBest addObject:play(localNoon(now, -back), 60000, @"S", @"Artist", @"Album")];
        }
        for (int back = 8; back <= 12; back++) {
            [pastBest addObject:play(localNoon(now, -back), 60000, @"S", @"Artist", @"Album")];
        }
        current = SGPlayStreaks(pastBest, now, &best);
        CHECK(current == 3 && best == 5, "past five-day run: current 3, best 5");

        current = SGPlayStreaks(@[], now, &best);
        CHECK(current == 0 && best == 0, "no plays: no streak");
        current = SGPlayStreaks(@[play(localNoon(now, -6), 60000, @"S", @"Artist", @"Album")], now, &best);
        CHECK(current == 0 && best == 1, "old single play: no current streak, best 1");

        // When you listen: 24 local-hour buckets, range-bounded, busiest hour with earliest tie-break.
        int64_t counts[24];
        SGHourCounts(streakPlays, 0, 0, counts);
        CHECK(counts[12] == 8 * 60000, "hour buckets add the listening time of plays ending in that local hour");
        CHECK(SGBusiestHour(counts) == 12, "busiest hour is the one with the most time");

        NSArray *hourPlays = @[
            play(localTime(2026, 12, 21, 22, 5), 100000, @"N1", @"Artist", @"Album"),
            play(localTime(2026, 12, 20, 22, 40), 120000, @"N2", @"Artist", @"Album"),
            play(localTime(2026, 12, 19, 22, 15), 80000, @"N3", @"Artist", @"Album"),
            play(localTime(2026, 12, 21, 8, 10), 50000, @"M1", @"Artist", @"Album"),
            play(localTime(2026, 12, 21, 23, 30), 990000, @"Late", @"Artist", @"Album"),
        ];
        int64_t night[24];
        SGHourCounts(hourPlays, todayStart, todayStart + 23 * 3600 + 1800, night);
        CHECK(night[22] == 100000 && night[8] == 50000 && night[23] == 0, "hour buckets keep only plays in [since, until)");
        SGHourCounts(hourPlays, 0, 0, night);
        CHECK(night[22] == 300000 && night[8] == 50000 && night[23] == 990000, "all plays: 22:00 totals 5 min");
        CHECK(SGBusiestHour(night) == 23, "busiest hour picks the largest bucket");
        int64_t tie[24] = {0};
        tie[3] = 5000; tie[7] = 5000;
        CHECK(SGBusiestHour(tie) == 3, "tie goes to the earliest hour");
        int64_t empty[24] = {0};
        CHECK(SGBusiestHour(empty) == -1, "empty buckets have no busiest hour");

        printf(failures ? "\n%d FAILED\n" : "\nall passed\n", failures);
        return failures ? 1 : 0;
    }
}
