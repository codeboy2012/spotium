// Host checks for the Phase 13 pure helpers in Shared/LookExtras/SGLookPrefs.m (Foundation only).
#import <Foundation/Foundation.h>
#import "../../tweak/Sources/Shared/LookExtras/SGLookPrefs.h"

static int failures = 0;
static int checks = 0;

#define CHECK(cond, what) do { \
    checks++; \
    if (!(cond)) { failures++; fprintf(stderr, "FAIL %s:%d: %s\n", __FILE__, __LINE__, what); } \
} while (0)

static int64_t localNoon(int year, int month, int day) {
    NSDateComponents *parts = [NSDateComponents new];
    parts.year = year; parts.month = month; parts.day = day;
    parts.hour = 12; parts.minute = 0; parts.second = 0;
    NSDate *date = [NSCalendar.currentCalendar dateFromComponents:parts];
    return (int64_t)date.timeIntervalSince1970;
}

int main(void) {
    @autoreleasepool {
        // Word timing (CH-LS-01, CH-AC-13).
        CHECK(SGLookNormalizedWordTiming(0) == SGLookWordTimingWords, "timing 0 stays word by word");
        CHECK(SGLookNormalizedWordTiming(1) == SGLookWordTimingEstimate, "timing 1 stays simulate");
        CHECK(SGLookNormalizedWordTiming(2) == SGLookWordTimingLines, "timing 2 stays line by line");
        CHECK(SGLookNormalizedWordTiming(-1) == SGLookWordTimingWords, "negative timing falls back to word by word");
        CHECK(SGLookNormalizedWordTiming(99) == SGLookWordTimingWords, "out of range timing falls back to word by word");
        CHECK(SGLookSimulatesWords(SGLookWordTimingEstimate, NO), "Simulate turns sweeps on even when the legacy switch is off");
        CHECK(!SGLookSimulatesWords(SGLookWordTimingLines, YES), "Line by line turns sweeps off even when the legacy switch is on");
        CHECK(SGLookSimulatesWords(SGLookWordTimingWords, YES), "Word by word keeps the legacy simulate choice");
        CHECK(!SGLookSimulatesWords(SGLookWordTimingWords, NO), "Word by word without legacy simulate stays timed");
        CHECK(SGLookSweepsWords(SGLookWordTimingWords), "word by word sweeps");
        CHECK(SGLookSweepsWords(SGLookWordTimingEstimate), "simulate sweeps");
        CHECK(!SGLookSweepsWords(SGLookWordTimingLines), "line by line does not sweep");
        CHECK(SGLookSweepsWords(42), "invalid timing defaults to sweeping");

        // Largest line ordering (CH-LS-03, CH-LS-04).
        NSArray<NSNumber *> *order = @[@0, @1, @2];
        CHECK([SGLookOrderWithLargest(order, 0, 0, 1, 2) isEqualToArray:order], "lyrics largest keeps order");
        CHECK([SGLookOrderWithLargest(order, 1, 0, 1, 2) isEqualToArray:(@[@1, @0, @2])], "translation largest moves first");
        CHECK([SGLookOrderWithLargest(order, 2, 0, 1, 2) isEqualToArray:(@[@2, @0, @1])], "pronunciation largest moves first");
        CHECK([SGLookOrderWithLargest(@[@2, @0, @1], 2, 0, 1, 2) isEqualToArray:(@[@2, @0, @1])], "pronunciation already first stays");
        CHECK([SGLookOrderWithLargest(@[@0, @2], 1, 0, 1, 2) isEqualToArray:(@[@0, @2])], "absent translation leaves order");
        CHECK([SGLookOrderWithLargest(order, 9, 0, 1, 2) isEqualToArray:order], "unknown largest leaves order");
        CHECK([SGLookOrderWithLargest(@[@0], 1, 0, 1, 2) isEqualToArray:(@[@0])], "single item order is untouched");

        // Listening stats periods (CH-DA-04).
        CHECK([SGLookStatsPeriodName(SGLookStatsWeek) isEqualToString:@"Week"], "week name");
        CHECK([SGLookStatsPeriodName(SGLookStatsMonth) isEqualToString:@"Month"], "month name");
        CHECK([SGLookStatsPeriodName(SGLookStatsYear) isEqualToString:@"Year"], "year name");
        CHECK([SGLookStatsPeriodName(SGLookStatsAll) isEqualToString:@"All"], "all name");
        CHECK([SGLookStatsPeriodHeading(SGLookStatsWeek) isEqualToString:@"This week so far"], "week heading");
        CHECK([SGLookStatsPeriodHeading(SGLookStatsMonth) isEqualToString:@"This month so far"], "month heading");
        CHECK([SGLookStatsPeriodHeading(SGLookStatsYear) isEqualToString:@"This year so far"], "year heading");
        CHECK([SGLookStatsPeriodHeading(SGLookStatsAll) isEqualToString:@"All time"], "all heading");
        int64_t now = localNoon(2026, 12, 22);
        CHECK(SGLookStatsPeriodStart(SGLookStatsAll, now) == 0, "all time starts at 0");
        int64_t week = SGLookStatsPeriodStart(SGLookStatsWeek, now);
        int64_t month = SGLookStatsPeriodStart(SGLookStatsMonth, now);
        int64_t year = SGLookStatsPeriodStart(SGLookStatsYear, now);
        CHECK(week > 0 && week <= now && now - week < 8 * 86400, "week starts within the last week");
        CHECK(month > 0 && month <= now && now - month < 32 * 86400, "month starts within the last month");
        CHECK(year > 0 && year <= now && now - year < 367 * 86400, "year starts within the last year");
        CHECK(year <= month && month <= week && week <= now, "period starts narrow year -> month -> week -> now");
        NSDateComponents *yearParts = [NSCalendar.currentCalendar components:(NSCalendarUnitYear | NSCalendarUnitMonth | NSCalendarUnitDay | NSCalendarUnitHour)
                                                                     fromDate:[NSDate dateWithTimeIntervalSince1970:(NSTimeInterval)year]];
        CHECK(yearParts.month == 1 && yearParts.day == 1 && yearParts.hour == 0, "year starts on 1 January at midnight");
        NSDateComponents *monthParts = [NSCalendar.currentCalendar components:(NSCalendarUnitYear | NSCalendarUnitMonth | NSCalendarUnitDay | NSCalendarUnitHour)
                                                                      fromDate:[NSDate dateWithTimeIntervalSince1970:(NSTimeInterval)month]];
        CHECK(monthParts.day == 1 && monthParts.hour == 0, "month starts on day 1 at midnight");

        CHECK([SGLookDurationText(0) isEqualToString:@"0 min"], "0 ms reads 0 min");
        CHECK([SGLookDurationText(59 * 60000) isEqualToString:@"59 min"], "59 minutes");
        CHECK([SGLookDurationText(60 * 60000) isEqualToString:@"1 h 0 min"], "60 minutes");
        CHECK([SGLookDurationText(125 * 60000) isEqualToString:@"2 h 5 min"], "125 minutes");
        CHECK([SGLookPlaysText(1) isEqualToString:@"1 play"], "one play");
        CHECK([SGLookPlaysText(4) isEqualToString:@"4 plays"], "four plays");

        // Sleep timer helpers (CH-MP-13).
        CHECK([SGLookSleepPresetMinutes() isEqualToArray:(@[@15, @30, @60])], "sleep presets are 15, 30 and 60");
        CHECK([SGLookSleepPresetNames() isEqualToArray:(@[@"15 min", @"30 min", @"60 min"])], "sleep preset names");
        CHECK(SGLookSleepPresetMinutesFor(0) == 15, "preset index 0");
        CHECK(SGLookSleepPresetMinutesFor(1) == 30, "preset index 1");
        CHECK(SGLookSleepPresetMinutesFor(2) == 60, "preset index 2");
        CHECK(SGLookSleepPresetMinutesFor(-1) == 30, "negative preset falls back to 30");
        CHECK(SGLookSleepPresetMinutesFor(8) == 30, "out of range preset falls back to 30");
        CHECK([SGLookSleepTimerSummary(0, 0) isEqualToString:@"Off"], "sleep mode off");
        CHECK([SGLookSleepTimerSummary(1, 0) isEqualToString:@"Ending now"], "running timer at zero");
        CHECK([SGLookSleepTimerSummary(1, 1) isEqualToString:@"1 min left"], "one minute left rounds up");
        CHECK([SGLookSleepTimerSummary(1, 61) isEqualToString:@"2 min left"], "partial minutes round up");
        CHECK([SGLookSleepTimerSummary(2, 123) isEqualToString:@"End of track"], "end of track summary");
        CHECK([SGLookSleepTimerSummary(3, 123) isEqualToString:@"End of album"], "end of album summary");
        CHECK([SGLookSleepTimerSummary(9, 123) isEqualToString:@"Off"], "unknown mode reads off");

        // Keys: unique, all in the settings namespace swept by reset and backup.
        NSArray<NSString *> *keys = @[
            SGKeyAccentAuto, SGKeyLyricsStyle, SGKeyLyricsWordTiming, SGKeyLyricsLargestLine,
            SGKeyLyricsFurigana, SGKeyLyricsTranslationOn, SGKeyLyricsPronunciationOn,
            SGKeyLockScreenLyricsSplit, SGKeyLockScreenLyricsGap,
            SGKeyHomeShortcuts, SGKeyHomeDJ, SGKeyHomeShelves, SGKeySearchCards, SGKeySearchGlass,
            SGKeyLibraryChips, SGKeyLibraryRoundArt, SGKeyLibraryHairlines,
            SGKeyTabBarFade, SGKeyTabBarAppleIcons, SGKeyMiniArtist, SGKeyMiniSquareCover, SGKeyMiniControls,
        ];
        CHECK([NSSet setWithArray:keys].count == keys.count, "every Phase 13 preference key is unique");
        for (NSString *key in keys) {
            CHECK([key hasPrefix:@"spotifyglass."], "key uses the spotifyglass namespace");
        }
    }
    printf("phase13 pure helper checks: %d checks, %d failures\n", checks, failures);
    return failures ? 1 : 0;
}
