// Simulator checks for out-of-order synced lyrics and the failed-source-walk cache rule. The real
// KaraokeTiming.m, Protobuf.m and LyricsSources.m are compiled; only Spotify/player/network stand-ins
// come from harness/lyrics/stubs.m.
#import <Foundation/Foundation.h>
#import "Shared/Lyrics/Lyrics.h"
#import "Shared/LyricsSources/LyricsSources.h"

static int failures = 0;
static int checks = 0;
#define CHECK(cond, ...) do { checks++; NSString *message = [NSString stringWithFormat:__VA_ARGS__]; \
    if (!(cond)) { failures++; NSLog(@"FAIL: %@", message); } else { NSLog(@"ok: %@", message); } } while (0)

static SGKaraokeLine *line(NSString *text, NSInteger start, NSInteger end, SGKaraokeTiming timing) {
    SGKaraokeWord *word = [SGKaraokeWord new];
    word.text = text;
    word.start = start;
    word.end = end;
    SGKaraokeLine *line = [SGKaraokeLine new];
    line.words = @[word];
    line.start = start;
    line.end = end;
    line.timing = timing;
    return line;
}

static BOOL pumpUntil(BOOL (^ready)(void), NSTimeInterval timeout) {
    NSDate *limit = [NSDate dateWithTimeIntervalSinceNow:timeout];
    while (!ready() && limit.timeIntervalSinceNow > 0) {
        [[NSRunLoop mainRunLoop] runMode:NSDefaultRunLoopMode beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.02]];
    }
    return ready();
}

int main(void) {
    @autoreleasepool {
        // Stable sort by start; equal starts keep source order.
        SGKaraokeLine *a = line(@"second at 2000", 2000, 3000, SGKaraokeTimingLine);
        SGKaraokeLine *b = line(@"first at 1000", 1000, 1500, SGKaraokeTimingLine);
        SGKaraokeLine *c = line(@"third at 2000", 2000, 2600, SGKaraokeTimingLine);
        SGKaraokeLine *d = line(@"zeroth at 500", 500, 800, SGKaraokeTimingLine);
        NSArray<SGKaraokeLine *> *sorted = SGKaraokeChronologicalLines(@[a, b, c, d]);
        CHECK(sorted.count == 4, @"chronological sort keeps every line");
        CHECK(([sorted isEqualToArray:@[d, b, a, c]]), @"out-of-order lines sort by start, stably (%@)",
              [sorted valueForKey:@"start"]);
        NSArray<SGKaraokeLine *> *already = @[d, b, a, c];
        CHECK(SGKaraokeChronologicalLines(already) == already, @"already-sorted timed lines are not re-copied");
        NSArray<SGKaraokeLine *> *untimed = @[line(@"one", 0, 0, SGKaraokeTimingNone), line(@"two", 0, 0, SGKaraokeTimingNone)];
        NSArray<SGKaraokeLine *> *keptUntimed = SGKaraokeChronologicalLines(untimed);
        CHECK([keptUntimed isEqualToArray:untimed], @"untimed lines keep their source order");
        CHECK(SGKaraokeChronologicalLines(nil) == nil, @"nil input stays nil");
        CHECK(SGKaraokeChronologicalLines(@[]).count == 0, @"empty input stays empty");
        SGKaraokeLine *mixedLate = line(@"mixed late", 3000, 3600, SGKaraokeTimingLine);
        SGKaraokeLine *mixedEarly = line(@"mixed early", 1000, 1500, SGKaraokeTimingLine);
        NSArray *mixedInput = @[mixedLate, @"not a line", mixedEarly];
        NSArray<SGKaraokeLine *> *mixedSorted = SGKaraokeChronologicalLines((id)mixedInput);
        CHECK(mixedSorted.count == 2 && mixedSorted[0] == mixedEarly && mixedSorted[1] == mixedLate,
              @"non-line entries are skipped safely and the real lines still sort");
        CHECK(SGKaraokeLinesTiming((id)@[@"not a line", mixedLate]) == SGKaraokeTimingLine,
              @"timing lookup skips non-line entries");
        CHECK(SGKaraokeLeadLine((id)@[mixedLate, @"not a line", mixedEarly], 1500) == 2,
              @"lead-line lookup skips non-line entries and keeps original indices");

        // Lead-line lookup works on unsorted input and returns an index into the caller's array.
        SGKaraokeLine *late = line(@"late", 5000, 9000, SGKaraokeTimingLine);
        SGKaraokeLine *earlyLong = line(@"early long", 1000, 6000, SGKaraokeTimingLine);
        SGKaraokeLine *middle = line(@"middle", 2000, 3000, SGKaraokeTimingLine);
        NSArray<SGKaraokeLine *> *scrambled = @[late, earlyLong, middle];
        CHECK(SGKaraokeLeadLine(scrambled, 1500) == 1, @"unsorted input returns the original index of the lead line");
        CHECK(SGKaraokeLeadLine(scrambled, 2500) == 1, @"overlapping line still sung wins over a later line");
        CHECK(SGKaraokeLeadLine(scrambled, 7000) == 0, @"later line already begun is chosen after earlier ones end");
        CHECK(SGKaraokeLeadLine(scrambled, 9500) == 0, @"last started line is chosen after all end");
        CHECK(SGKaraokeLeadLine(scrambled, 500) == -1, @"before the first start returns -1");
        NSArray<SGKaraokeLine *> *ordered = @[earlyLong, middle, late];
        CHECK(SGKaraokeLeadLine(ordered, 9500) == 2, @"sorted input returns the same index");
        CHECK(SGKaraokeLeadLine(@[], 100) == -1, @"empty lead-line lookup returns -1");
        CHECK(SGKaraokeLeadLine(nil, 100) == -1, @"nil lead-line lookup returns -1");

        // SGLyricsPageLines sorts, inserts breaks over long gaps and keeps every emitted time monotonic.
        SGKaraokeLine *x = line(@"X", 10000, 11000, SGKaraokeTimingLine);
        SGKaraokeLine *y = line(@"Y", 1000, 2000, SGKaraokeTimingLine);
        SGKaraokeLine *z = line(@"Z", 6000, 7000, SGKaraokeTimingLine);
        NSArray<NSNumber *> *starts = nil;
        NSArray<NSString *> *texts = nil;
        SGLyricsPageLines(@[x, y, z], &starts, &texts);
        CHECK(starts.count == 6 && texts.count == 6, @"page lines include breaks and the final empty line (%lu/%lu)",
              (unsigned long)starts.count, (unsigned long)texts.count);
        NSArray<NSNumber *> *wantStarts = @[@1000, @2000, @6000, @7000, @10000, @11000];
        CHECK([starts isEqualToArray:wantStarts], @"page starts are sorted and include break times (%@)", starts);
        NSArray<NSString *> *wantTexts = @[@"Y", @"♪", @"Z", @"♪", @"X", @""];
        CHECK(([texts isEqualToArray:wantTexts]), @"page texts follow the sorted order (%@)", texts);
        BOOL monotonic = YES;
        for (NSUInteger i = 1; i < starts.count; i++) if (starts[i].integerValue < starts[i - 1].integerValue) monotonic = NO;
        CHECK(monotonic, @"page start times never move backwards");

        SGKaraokeLine *overlapA = line(@"A", 1000, 9000, SGKaraokeTimingLine);
        SGKaraokeLine *overlapB = line(@"B", 2000, 2500, SGKaraokeTimingLine);
        SGLyricsPageLines(@[overlapB, overlapA], &starts, &texts);
        CHECK(starts.count == 3 && texts.count == 3, @"overlapping lines produce two rows and an end row");
        CHECK(([starts isEqualToArray:@[@1000, @2000, @9000]]), @"final end covers the longest overlapping line (%@)", starts);
        CHECK(([texts isEqualToArray:@[@"A", @"B", @""]]), @"overlapping lines stay in start order (%@)", texts);

        SGKaraokeLine *negative = line(@"neg", -500, -100, SGKaraokeTimingLine);
        SGLyricsPageLines(@[negative], &starts, &texts);
        CHECK(starts.count == 2 && starts[0].integerValue == 0 && starts[1].integerValue == 0,
              @"negative times clamp to zero and stay monotonic (%@)", starts);
        SGLyricsPageLines(@[], &starts, &texts);
        CHECK(starts.count == 0 && texts.count == 0, @"empty page lines produce empty arrays");
        SGLyricsPageLines(nil, &starts, &texts);
        CHECK(starts.count == 0 && texts.count == 0, @"nil page lines produce empty arrays");

        // Synced parallel starts/texts arrive sorted from the merge and the offline cache helper.
        SGLyricsResult *untimedPayload = [SGLyricsResult new];
        untimedPayload.synced = NO;
        untimedPayload.starts = @[@5, @1];
        untimedPayload.texts = @[@"first", @"second"];
        SGLyricsNormalizeTextsAndStarts(untimedPayload);
        CHECK(([untimedPayload.starts isEqualToArray:@[@5, @1]]), @"untimed result order is left alone");
        SGLyricsNormalizeTextsAndStarts(nil);
        CHECK(YES, @"normalizer accepts nil safely");
        NSString *normalizeTrack = @"phase21normalizetexts";
        [NSUserDefaults.standardUserDefaults setObject:@"Phase 21 Test Song" forKey:@"title"];
        [NSUserDefaults.standardUserDefaults setObject:@"Phase 21 Test Artist" forKey:@"artist"];
        SGLyricsForgetAll();
        SGLyricsSetOrder(@[@"lrclib"]);
        SGLyricsProvider *normalizeProvider = SGLyricsProviderFor(@"lrclib");
        SGLyricsAsk normalizeOriginalAsk = normalizeProvider.ask;
        NSString *normalizeProviderName = normalizeProvider.name;
        normalizeProvider.ask = ^(SGLyricsQuery *query, void (^done)(SGLyricsResult *result)) {
            SGLyricsResult *answer = [SGLyricsResult new];
            answer.provider = normalizeProviderName;
            answer.synced = YES;
            answer.starts = @[@3000, @1000, @1000];
            answer.texts = @[@"late", @"early A", @"early B"];
            done(answer);
        };
        __block SGLyricsResult *normalizedResult = nil;
        __block BOOL normalizeDone = NO;
        SGLyricsFetch(normalizeTrack, ^(SGLyricsResult *result) {
            normalizedResult = result;
            normalizeDone = YES;
        });
        CHECK(pumpUntil(^BOOL{ return normalizeDone; }, 3.0) && normalizedResult != nil,
              @"synced fetch with unsorted source payload completes");
        CHECK(([normalizedResult.starts isEqualToArray:@[@1000, @1000, @3000]]),
              @"merged synced starts are sorted chronologically (%@)", normalizedResult.starts);
        CHECK(([normalizedResult.texts isEqualToArray:@[@"early A", @"early B", @"late"]]),
              @"merged texts stay paired and stable for equal starts (%@)", normalizedResult.texts);
        normalizeProvider.ask = normalizeOriginalAsk;

        // Failed-source walk must not be cached as "no lyrics"; a later request can ask again.
        NSString *track = @"phase21failedwalk";
        NSUserDefaults *store = NSUserDefaults.standardUserDefaults;
        [store setObject:@"Phase 21 Test Song" forKey:@"title"];
        [store setObject:@"Phase 21 Test Artist" forKey:@"artist"];
        SGLyricsForgetAll();
        SGLyricsSetOrder(@[@"lrclib"]);
        SGLyricsProvider *provider = SGLyricsProviderFor(@"lrclib");
        SGLyricsAsk originalAsk = provider.ask;
        NSString *providerName = provider.name;
        __block int calls = 0;
        __block BOOL sawNilFirst = NO, gotLinesSecond = NO;
        provider.ask = ^(SGLyricsQuery *query, void (^done)(SGLyricsResult *result)) {
            calls++;
            if (calls == 1) {
                // A 503/timeout counts as a lost request, not as "this track has no lyrics".
                SGLyricsNoteReply(nil, [NSError errorWithDomain:NSURLErrorDomain code:NSURLErrorTimedOut userInfo:nil]);
                done(nil);
                return;
            }
            SGLyricsResult *answer = [SGLyricsResult new];
            answer.provider = providerName;
            answer.synced = YES;
            answer.karaokeLines = SGKaraokeEstimatedLines(@[@1000], @[@"Recovered line"]);
            NSArray<NSNumber *> *pageStarts = nil;
            NSArray<NSString *> *pageTexts = nil;
            SGLyricsPageLines(answer.karaokeLines, &pageStarts, &pageTexts);
            answer.starts = pageStarts;
            answer.texts = pageTexts;
            done(answer);
        };

        __block BOOL firstDone = NO;
        SGLyricsFetch(track, ^(SGLyricsResult *result) {
            sawNilFirst = result == nil;
            firstDone = YES;
        });
        CHECK(pumpUntil(^BOOL{ return firstDone; }, 3.0), @"first lyrics walk finishes");
        CHECK(calls == 1, @"first walk asked the single source once (%d)", calls);
        CHECK(sawNilFirst, @"first walk returns nil when the only source fails");
        CHECK(SGLyricsMayHave(track), @"failed walk does not mark the track as having no lyrics");

        __block BOOL secondDone = NO;
        SGLyricsFetch(track, ^(SGLyricsResult *result) {
            gotLinesSecond = result != nil && result.karaokeLines.count == 1;
            secondDone = YES;
        });
        CHECK(pumpUntil(^BOOL{ return secondDone; }, 3.0), @"second lyrics walk finishes");
        CHECK(calls == 2, @"second request asks the source again after a failed walk (%d)", calls);
        CHECK(gotLinesSecond, @"second request gets the recovered timed lines");

        // A completed "no lyrics" walk is cached; a later request does not ask again.
        NSString *emptyTrack = @"phase21emptywalk";
        SGLyricsForgetAll();
        calls = 0;
        provider.ask = ^(SGLyricsQuery *query, void (^done)(SGLyricsResult *result)) {
            calls++;
            done(nil);   // no failure noted: the source answered "nothing"
        };
        __block BOOL emptyDone = NO;
        SGLyricsFetch(emptyTrack, ^(SGLyricsResult *result) {
            CHECK(result == nil, @"cached empty walk returns nil");
            emptyDone = YES;
        });
        CHECK(pumpUntil(^BOOL{ return emptyDone; }, 3.0), @"empty lyrics walk finishes");
        CHECK(calls == 1, @"empty walk asked once (%d)", calls);
        CHECK(!SGLyricsMayHave(emptyTrack), @"completed empty walk marks the track as having no lyrics");
        __block BOOL emptyAgainDone = NO;
        SGLyricsFetch(emptyTrack, ^(SGLyricsResult *result) {
            CHECK(result == nil, @"second empty request still returns nil");
            emptyAgainDone = YES;
        });
        CHECK(pumpUntil(^BOOL{ return emptyAgainDone; }, 2.0), @"cached empty request returns at once");
        CHECK(calls == 1, @"cached empty walk is not asked again (%d)", calls);

        provider.ask = originalAsk;
        SGLyricsForgetAll();
        [store removeObjectForKey:@"title"];
        [store removeObjectForKey:@"artist"];

        NSLog(@"lyrics tests: %d/%d checks passed, %d failures", checks - failures, checks, failures);
        return failures ? 1 : 0;
    }
}
