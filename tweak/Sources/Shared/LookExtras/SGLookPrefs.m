#import "SGLookPrefs.h"

NSInteger SGLookNormalizedWordTiming(NSInteger value) {
    return value >= SGLookWordTimingWords && value <= SGLookWordTimingLines ? value : SGLookWordTimingWords;
}

BOOL SGLookSimulatesWords(NSInteger timing, BOOL legacySimulate) {
    timing = SGLookNormalizedWordTiming(timing);
    if (timing == SGLookWordTimingEstimate) return YES;
    if (timing == SGLookWordTimingLines) return NO;
    return legacySimulate;
}

BOOL SGLookSweepsWords(NSInteger timing) {
    return SGLookNormalizedWordTiming(timing) != SGLookWordTimingLines;
}

NSArray<NSNumber *> *SGLookOrderWithLargest(NSArray<NSNumber *> *order, NSInteger largestLine,
                                              NSInteger lyricsValue, NSInteger translationValue, NSInteger pronunciationValue) {
    NSInteger wanted = largestLine == 1 ? translationValue : largestLine == 2 ? pronunciationValue : lyricsValue;
    if (largestLine < 0 || largestLine > 2 || order.count < 2) return order;
    NSNumber *item = @(wanted);
    if (![order containsObject:item] || [order.firstObject isEqual:item]) return order;
    NSMutableArray<NSNumber *> *moved = [order mutableCopy];
    [moved removeObject:item];
    [moved insertObject:item atIndex:0];
    return moved;
}

NSString *SGLookStatsPeriodName(SGLookStatsPeriod period) {
    switch (period) {
        case SGLookStatsWeek: return @"Week";
        case SGLookStatsMonth: return @"Month";
        case SGLookStatsYear: return @"Year";
        default: return @"All";
    }
}

int64_t SGLookStatsPeriodStart(SGLookStatsPeriod period, int64_t now) {
    if (period == SGLookStatsAll) return 0;
    NSCalendar *calendar = NSCalendar.currentCalendar;
    NSDate *date = [NSDate dateWithTimeIntervalSince1970:(NSTimeInterval)now];
    NSDateComponents *parts = nil;
    if (period == SGLookStatsMonth) parts = [calendar components:NSCalendarUnitYear | NSCalendarUnitMonth fromDate:date];
    else if (period == SGLookStatsYear) parts = [calendar components:NSCalendarUnitYear fromDate:date];
    else {
        NSDate *weekStart = nil;
        if ([calendar rangeOfUnit:NSCalendarUnitWeekOfYear startDate:&weekStart interval:NULL forDate:date]) {
            return (int64_t)weekStart.timeIntervalSince1970;
        }
        parts = [calendar components:NSCalendarUnitYear | NSCalendarUnitMonth | NSCalendarUnitDay fromDate:date];
    }
    parts.hour = 0;
    parts.minute = 0;
    parts.second = 0;
    NSDate *start = [calendar dateFromComponents:parts];
    return start ? (int64_t)start.timeIntervalSince1970 : 0;
}

NSString *SGLookStatsPeriodHeading(SGLookStatsPeriod period) {
    switch (period) {
        case SGLookStatsWeek: return @"This week so far";
        case SGLookStatsMonth: return @"This month so far";
        case SGLookStatsYear: return @"This year so far";
        default: return @"All time";
    }
}

NSString *SGLookDurationText(int64_t ms) {
    int64_t minutes = ms / 60000;
    if (minutes < 60) return [NSString stringWithFormat:@"%lld min", minutes];
    return [NSString stringWithFormat:@"%lld h %lld min", minutes / 60, minutes % 60];
}

NSString *SGLookPlaysText(NSUInteger plays) {
    return [NSString stringWithFormat:plays == 1 ? @"%lu play" : @"%lu plays", (unsigned long)plays];
}

NSArray<NSNumber *> *SGLookSleepPresetMinutes(void) {
    return @[@15, @30, @60];
}

NSArray<NSString *> *SGLookSleepPresetNames(void) {
    return @[@"15 min", @"30 min", @"60 min"];
}

NSInteger SGLookSleepPresetMinutesFor(NSInteger index) {
    NSArray<NSNumber *> *presets = SGLookSleepPresetMinutes();
    if (index < 0 || index >= (NSInteger)presets.count) return 30;
    return presets[(NSUInteger)index].integerValue;
}

NSString *SGLookSleepTimerSummary(NSInteger mode, NSTimeInterval secondsLeft) {
    if (mode == 1) {
        if (secondsLeft <= 0) return @"Ending now";
        NSInteger minutes = (NSInteger)ceil(secondsLeft / 60.0);
        return [NSString stringWithFormat:@"%ld min left", (long)minutes];
    }
    if (mode == 2) return @"End of track";
    if (mode == 3) return @"End of album";
    return @"Off";
}
