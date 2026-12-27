// Simulator checks for out-of-order synced lyrics and the failed-source-walk cache rule. The real
// KaraokeTiming.m, Protobuf.m and LyricsSources.m are compiled; only Spotify/player/network stand-ins
// come from harness/lyrics/stubs.m.
#import <Foundation/Foundation.h>
#import "Shared/Lyrics/Lyrics.h"
#import "Shared/LyricsSources/LyricsSources.h"
#import "Shared/Player/PlayerState.h"

// Exposed by SpicyLyrics.m for the harness, not part of the shared header.
NSTimeInterval SGSpicyLyricsWait(NSHTTPURLResponse *reply, NSDate *now);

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

// Stand-ins for the Spotify state classes so the pure state-key helper runs without Spotify.
@interface SGTestTrack : NSObject
@property (nonatomic, copy) id URI;
@end
@implementation SGTestTrack
@end
@interface SGTestOptions : NSObject
@property (nonatomic) BOOL shufflingContext, repeatingContext, repeatingTrack;
@end
@implementation SGTestOptions
@end
@interface SGTestState : NSObject
@property (nonatomic, strong) SGTestTrack *track;
@property (nonatomic, copy) id contextURI;
@property (nonatomic) BOOL isPaused, isPlaying, isLoading;
@property (nonatomic, strong) SGTestOptions *options;
@end
@implementation SGTestState
@end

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

        // Rate-aware lyric clock: elapsed time is scaled by the player's playback speed; a seek snaps
        // and ordinary drift is eased toward the reported position.
        BOOL snapped = YES;
        double atDouble = SGKaraokeClockNext(1000, 1016, 0.008, 2.0, 250, 0.08, &snapped);
        CHECK(!snapped && fabs(atDouble - 1016) < 0.001, @"2x playback advances the eased clock at 2x (%f)", atDouble);
        snapped = YES;
        double atHalf = SGKaraokeClockNext(1000, 1004, 0.008, 0.5, 250, 0.08, &snapped);
        CHECK(!snapped && fabs(atHalf - 1004) < 0.001, @"0.5x playback advances the eased clock at 0.5x (%f)", atHalf);
        snapped = NO;
        double eased = SGKaraokeClockNext(1000, 1020, 0.008, 2.0, 250, 0.08, &snapped);
        CHECK(!snapped && fabs(eased - 1016.32) < 0.001, @"small drift eases toward the reported position (%f)", eased);
        snapped = YES;
        double jumped = SGKaraokeClockNext(1000, 5000, 0.008, 1.0, 250, 0.08, &snapped);
        CHECK(snapped && jumped == 5000, @"a seek jumps the eased clock to the reported position (%f)", jumped);
        snapped = YES;
        double fallback = SGKaraokeClockNext(1000, 1008, 0.008, 0.0, 250, 0.08, &snapped);
        CHECK(!snapped && fabs(fallback - 1008) < 0.001, @"invalid playback speed falls back to 1x (%f)", fallback);

        // One VoiceOver label per line carries the shown lyric extras, not one element per word.
        SGKaraokeLine *voLine = line(@"Hello world", 1000, 2000, SGKaraokeTimingLine);
        SGKaraokeLine *voBacking = line(@"echo", 1200, 1800, SGKaraokeTimingLine);
        SGKaraokeLine *voSpoken = line(@"helo world", 1000, 2000, SGKaraokeTimingWords);
        voLine.backing = voBacking;
        voLine.pronunciation = voSpoken;
        voLine.romanised = @"heh-loh world";
        voLine.translation = @"Bonjour le monde";
        NSString *voAll = SGKaraokeAccessibleLineText(voLine, YES, YES);
        CHECK([voAll containsString:@"Hello world"] && [voAll containsString:@"Backing: echo"]
              && [voAll containsString:@"Pronunciation: helo world"]
              && [voAll containsString:@"Romanization: heh-loh world"]
              && [voAll containsString:@"Translation: Bonjour le monde"],
              @"accessible line text includes lyrics, backing, pronunciation, romanisation and translation (%@)", voAll);
        NSString *voPlain = SGKaraokeAccessibleLineText(voLine, NO, NO);
        CHECK([voPlain containsString:@"Hello world"] && [voPlain containsString:@"Backing: echo"]
              && ![voPlain containsString:@"Pronunciation"] && ![voPlain containsString:@"Romanization"]
              && ![voPlain containsString:@"Translation"],
              @"hidden pronunciation and translation stay out of the VoiceOver label (%@)", voPlain);
        CHECK(SGKaraokeAccessibleLineText((id)@"not a line", YES, YES) == nil
              && SGKaraokeAccessibleLineText([SGKaraokeLine new], YES, YES) == nil,
              @"accessible line text rejects non-lines and empty lines");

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

        // AMLL-style TTML: inline x-translation/x-roman spans, untimed spans and line-only timing.
        [store removeObjectForKey:SGKeyLyricsTranslationLanguage];
        NSString *amllXML = @"<tt xmlns=\"http://www.w3.org/ns/ttml\" xmlns:ttm=\"http://www.w3.org/ns/ttml#metadata\"><body><div>"
            @"<p begin=\"1.0\" end=\"3.0\" ttm:agent=\"v1\"><span begin=\"1.0\" end=\"1.5\">Hello</span> <span begin=\"1.5\" end=\"2.0\">world</span>"
            @"<span ttm:role=\"x-translation\" xml:lang=\"zh-Hans\">你好世界</span> <span ttm:role=\"x-roman\">ni hao shi jie</span></p>"
            @"<p begin=\"4.0\" end=\"6.0\"><span>Plain line</span></p></div></body></tt>";
        NSArray<SGKaraokeLine *> *amllLines = SGTTMLLines(amllXML);
        CHECK(amllLines.count == 2, @"AMLL inline TTML parses both lines (%lu)", (unsigned long)amllLines.count);
        if (amllLines.count == 2) {
            SGKaraokeLine *timedLine = amllLines[0];
            CHECK(timedLine.start == 1000 && timedLine.end == 3000 && SGKaraokeLinesTiming(@[timedLine]) == SGKaraokeTimingWords,
                  @"AMLL word-timed line keeps word timing (%ld-%ld)", (long)timedLine.start, (long)timedLine.end);
            CHECK([timedLine.translation isEqualToString:@"你好世界"], @"AMLL x-translation becomes the line translation (%@)", timedLine.translation);
            CHECK(timedLine.pronunciation.words.count > 0, @"AMLL x-roman becomes the line pronunciation");
            CHECK([SGKaraokeLineText(amllLines[1]) isEqualToString:@"Plain line"] && SGKaraokeLinesTiming(@[amllLines[1]]) == SGKaraokeTimingLine,
                  @"AMLL untimed spans fall back to line timing (%@)", SGKaraokeLineText(amllLines[1]));
        }
        CHECK(SGLyricsIsSpotifyID(@"4cOdK2wGLETKBW3PvgPWqT") && !SGLyricsIsSpotifyID(@"short")
              && !SGLyricsIsSpotifyID(@"4cOdK2wGLETKBW3PvgPWq!"), @"Spotify track-id validation accepts base62 ids only");
        CHECK([SGLyricsBareText(@"Hello, World!") isEqualToString:@"helloworld"], @"bare text keeps letters and digits only");

        SGLyricsProvider *amllProvider = SGLyricsProviderFor(@"amll");
        SGLyricsProvider *spicyProvider = SGLyricsProviderFor(SGSpicyLyricsKey);
        CHECK(amllProvider != nil && spicyProvider != nil && !amllProvider.needsName && !spicyProvider.needsName,
              @"AMLL and Spicy Lyrics are id-only production sources");

        // Spicy Lyrics syllable sync with duet alignment, pronunciation, translation and required credit.
        NSDictionary *spicyRoot = @{@"Body": @{
            @"Type": @"Syllable", @"source": @"spicy_lyrics",
            @"UploadAttribution": @{@"Maker": @{@"username": @"MakerName", @"url": @"https://example.com/maker"},
                                     @"Uploader": @{@"username": @"UploaderName", @"url": @"https://example.com/uploader"}},
            @"Content": @[@{@"OppositeAligned": @YES, @"Lead": @{
                @"Syllables": @[@{@"Text": @"Hel", @"StartTime": @1.0, @"EndTime": @1.2, @"IsPartOfWord": @YES},
                                @{@"Text": @"lo", @"StartTime": @1.2, @"EndTime": @1.5, @"IsPartOfWord": @NO}],
                @"TransliteratedText": @"helo say", @"TranslatedText": @"bonjour"},
                @"Background": @[]}]}};
        SGLyricsResult *spicy = SGSpicyLyricsResult(spicyRoot);
        CHECK(spicy != nil && spicy.wordTimed && spicy.synced && spicy.karaokeLines.count == 1,
              @"Spicy Lyrics syllable response parses as word-timed lines");
        CHECK(spicy.creditRequired && spicy.creditLinks.count == 2
              && [spicy.provider isEqualToString:@"Spicy Lyrics, synced by MakerName, uploaded by UploaderName"],
              @"Spicy Lyrics keeps the required maker/uploader credit and links (%@)", spicy.provider);
        if (spicy.karaokeLines.count == 1) {
            SGKaraokeLine *spicyLine = spicy.karaokeLines.firstObject;
            CHECK(spicyLine.align == SGKaraokeAlignTrailing && spicyLine.words.count == 2 && spicyLine.words[1].joined,
                  @"Spicy Lyrics keeps duet alignment and syllable joining");
            CHECK([spicyLine.translation isEqualToString:@"bonjour"] && spicyLine.pronunciation != nil,
                  @"Spicy Lyrics keeps translations and pronunciations");
        }
        CHECK([SGSpicyLyricsKeyProblem(@"sl_sk_secretkeyvalue") containsString:@"secret"]
              && SGSpicyLyricsKeyProblem(@"not-a-key") != nil && SGSpicyLyricsKeyProblem(@"sl_pk_abcdefghijklmnop") == nil,
              @"Spicy Lyrics accepts only publishable sl_pk_ keys");

        NSURL *spicyProbe = [NSURL URLWithString:@"https://api.spicylyrics.org/"];
        NSDate *spicyNow = [NSDate dateWithTimeIntervalSince1970:1000000];
        NSHTTPURLResponse *spicyRetry = [[NSHTTPURLResponse alloc] initWithURL:spicyProbe statusCode:429
            HTTPVersion:@"HTTP/1.1" headerFields:@{@"Retry-After": @"120"}];
        NSHTTPURLResponse *spicyClamp = [[NSHTTPURLResponse alloc] initWithURL:spicyProbe statusCode:503
            HTTPVersion:@"HTTP/1.1" headerFields:@{@"Retry-After": @"999999"}];
        NSHTTPURLResponse *spicyReset = [[NSHTTPURLResponse alloc] initWithURL:spicyProbe statusCode:200
            HTTPVersion:@"HTTP/1.1" headerFields:@{@"RateLimit-Remaining": @"0", @"RateLimit-Reset": @"45"}];
        NSHTTPURLResponse *spicyFine = [[NSHTTPURLResponse alloc] initWithURL:spicyProbe statusCode:200
            HTTPVersion:@"HTTP/1.1" headerFields:@{}];
        CHECK(llround(SGSpicyLyricsWait(spicyRetry, spicyNow)) == 120
              && llround(SGSpicyLyricsWait(spicyClamp, spicyNow)) == 3600
              && llround(SGSpicyLyricsWait(spicyReset, spicyNow)) == 45
              && SGSpicyLyricsWait(spicyFine, spicyNow) == 0,
              @"Spicy Lyrics rate-limit waits honor Retry-After and RateLimit-Reset with an hourly cap");

        NSDictionary *spicyStaticRoot = @{@"Body": @{@"Type": @"Static", @"source": @"apple_music",
            @"Lines": @[@{@"Text": @"One"}, @{@"Text": @"♪"}, @{@"Text": @"Two"}]}};
        SGLyricsResult *spicyStatic = SGSpicyLyricsResult(spicyStaticRoot);
        CHECK(spicyStatic != nil && !spicyStatic.synced && spicyStatic.texts.count == 3
              && [spicyStatic.provider isEqualToString:@"Apple Music via Spicy Lyrics"] && spicyStatic.creditLinks == nil
              && spicyStatic.creditRequired, @"Spicy Lyrics static fallback keeps page breaks and provider credit");

        // The walk preserves a source's full credit text and remembers its required links for the view.
        SGLyricsForgetAll();
        SGLyricsSetOrder(@[SGSpicyLyricsKey]);
        SGLyricsProvider *chainSpicy = SGLyricsProviderFor(SGSpicyLyricsKey);
        SGLyricsAsk chainSpicyOriginal = chainSpicy.ask;
        chainSpicy.ask = ^(SGLyricsQuery *query, void (^done)(SGLyricsResult *result)) {
            done(SGSpicyLyricsResult(spicyRoot));
        };
        [store setObject:@"Phase 21 Test Song" forKey:@"title"];
        [store setObject:@"Phase 21 Test Artist" forKey:@"artist"];
        __block SGLyricsResult *credited = nil;
        __block BOOL creditDone = NO;
        SGLyricsFetch(@"4cOdK2wGLETKBW3PvgPWqT", ^(SGLyricsResult *result) {
            credited = result;
            creditDone = YES;
        });
        CHECK(pumpUntil(^BOOL{ return creditDone; }, 3.0) && credited != nil, @"Spicy Lyrics result completes the walk");
        CHECK(credited.wordTimed && [credited.provider isEqualToString:spicy.provider],
              @"walk keeps the provider's full credit text (%@)", credited.provider);
        CHECK(SGLyricsCreditRequired(credited.provider) && SGLyricsCreditLinks(credited.provider).count == 2,
              @"walk remembers required credit and its links");
        CHECK(SGLyricsCreditLinks([@"Lyrics from " stringByAppendingString:spicy.provider]).count == 2,
              @"credit links match a credit contained in longer text");
        chainSpicy.ask = chainSpicyOriginal;
        SGLyricsForgetAll();
        CHECK(!SGLyricsCreditRequired(spicy.provider), @"forget all clears remembered credits");

        // A walk in flight across ForgetAll must not repopulate the kept cache with its old answer.
        SGLyricsSetOrder(@[@"lrclib"]);
        SGLyricsProvider *inflightProvider = SGLyricsProviderFor(@"lrclib");
        SGLyricsAsk inflightOriginal = inflightProvider.ask;
        NSString *inflightName = inflightProvider.name;
        __block int inflightCalls = 0;
        __block BOOL inflightAsked = NO, inflightFirstDone = NO, inflightSecondDone = NO, inflightSecondLines = NO;
        __block SGLyricsResult *inflightFirstResult = nil;
        inflightProvider.ask = ^(SGLyricsQuery *query, void (^done)(SGLyricsResult *result)) {
            inflightCalls++;
            if (inflightCalls == 1) {
                inflightAsked = YES;
                dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.15 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                    SGLyricsResult *answer = [SGLyricsResult new];
                    answer.provider = inflightName;
                    answer.synced = YES;
                    answer.karaokeLines = SGKaraokeEstimatedLines(@[@1000], @[@"Inflight line"]);
                    NSArray<NSNumber *> *pageStarts = nil;
                    NSArray<NSString *> *pageTexts = nil;
                    SGLyricsPageLines(answer.karaokeLines, &pageStarts, &pageTexts);
                    answer.starts = pageStarts;
                    answer.texts = pageTexts;
                    done(answer);
                });
                return;
            }
            SGLyricsResult *answer = [SGLyricsResult new];
            answer.provider = inflightName;
            answer.synced = YES;
            answer.karaokeLines = SGKaraokeEstimatedLines(@[@1000], @[@"Fresh line"]);
            NSArray<NSNumber *> *pageStarts = nil;
            NSArray<NSString *> *pageTexts = nil;
            SGLyricsPageLines(answer.karaokeLines, &pageStarts, &pageTexts);
            answer.starts = pageStarts;
            answer.texts = pageTexts;
            done(answer);
        };
        [store setObject:@"Phase 21 Test Song" forKey:@"title"];
        [store setObject:@"Phase 21 Test Artist" forKey:@"artist"];
        NSString *inflightTrack = @"phase21inflightforget";
        SGLyricsFetch(inflightTrack, ^(SGLyricsResult *result) {
            inflightFirstResult = result;
            inflightFirstDone = YES;
        });
        CHECK(pumpUntil(^BOOL{ return inflightAsked; }, 2.0), @"in-flight lyrics walk starts");
        SGLyricsForgetAll();
        CHECK(pumpUntil(^BOOL{ return inflightFirstDone; }, 3.0), @"in-flight lyrics walk finishes after forget all");
        CHECK(inflightFirstResult == nil, @"a walk superseded by forget all hands its caller no old lines");
        SGLyricsFetch(inflightTrack, ^(SGLyricsResult *result) {
            inflightSecondLines = result.karaokeLines.count == 1;
            inflightSecondDone = YES;
        });
        CHECK(pumpUntil(^BOOL{ return inflightSecondDone; }, 3.0), @"next fetch after forget all completes");
        CHECK(inflightCalls == 2 && inflightSecondLines,
              @"stale in-flight walk does not repopulate the kept cache (%d calls)", inflightCalls);
        inflightProvider.ask = inflightOriginal;
        SGLyricsForgetAll();

        // Refused/throttled/server-error replies are lost requests, not "no lyrics"; a 404 is a real miss.
        NSURL *replyURL = [NSURL URLWithString:@"https://example.com/lyrics"];
        NSHTTPURLResponse *reply401 = [[NSHTTPURLResponse alloc] initWithURL:replyURL statusCode:401 HTTPVersion:@"HTTP/1.1" headerFields:nil];
        NSHTTPURLResponse *reply403 = [[NSHTTPURLResponse alloc] initWithURL:replyURL statusCode:403 HTTPVersion:@"HTTP/1.1" headerFields:nil];
        NSHTTPURLResponse *reply429 = [[NSHTTPURLResponse alloc] initWithURL:replyURL statusCode:429 HTTPVersion:@"HTTP/1.1" headerFields:nil];
        NSHTTPURLResponse *reply503 = [[NSHTTPURLResponse alloc] initWithURL:replyURL statusCode:503 HTTPVersion:@"HTTP/1.1" headerFields:nil];
        NSHTTPURLResponse *reply404 = [[NSHTTPURLResponse alloc] initWithURL:replyURL statusCode:404 HTTPVersion:@"HTTP/1.1" headerFields:nil];
        NSHTTPURLResponse *reply400 = [[NSHTTPURLResponse alloc] initWithURL:replyURL statusCode:400 HTTPVersion:@"HTTP/1.1" headerFields:nil];
        NSHTTPURLResponse *reply200 = [[NSHTTPURLResponse alloc] initWithURL:replyURL statusCode:200 HTTPVersion:@"HTTP/1.1" headerFields:nil];
        NSError *replyError = [NSError errorWithDomain:NSURLErrorDomain code:NSURLErrorTimedOut userInfo:nil];
        CHECK(SGLyricsReplyFailed(reply401, nil) && SGLyricsReplyFailed(reply403, nil)
              && SGLyricsReplyFailed(reply429, nil) && SGLyricsReplyFailed(reply503, nil),
              @"401, 403, 429 and 5xx replies count as lost requests");
        CHECK(!SGLyricsReplyFailed(reply404, nil) && !SGLyricsReplyFailed(reply400, nil)
              && !SGLyricsReplyFailed(reply200, nil) && !SGLyricsReplyFailed(nil, nil),
              @"404, other 4xx, 200 and no reply are not lost requests");
        CHECK(SGLyricsReplyFailed(reply404, replyError), @"a network error counts as lost even with a reply");

        // Forgetting one track invalidates its in-flight walk: a new fetch starts at once, the old
        // walk cannot overwrite the new kept answer when it finally returns, it hands its caller no
        // old lines and it does not go on to ask lower-priority sources.
        SGLyricsSetOrder(@[@"lrclib", @"musixmatch"]);
        [store setObject:@"Phase 21 Test Song" forKey:@"title"];
        [store setObject:@"Phase 21 Test Artist" forKey:@"artist"];
        SGLyricsProvider *forgetProvider = SGLyricsProviderFor(@"lrclib");
        SGLyricsAsk forgetOriginal = forgetProvider.ask;
        NSString *forgetName = forgetProvider.name;
        SGLyricsProvider *forgetSecondProvider = SGLyricsProviderFor(@"musixmatch");
        SGLyricsAsk forgetSecondOriginal = forgetSecondProvider.ask;
        __block int forgetCalls = 0, forgetSecondCalls = 0, forgetOldDone = NO, forgetNewDone = NO, forgetThirdDone = NO;
        __block SGLyricsResult *forgetOldResult = nil, *forgetNewResult = nil, *forgetThirdResult = nil;
        forgetSecondProvider.ask = ^(SGLyricsQuery *query, void (^done)(SGLyricsResult *result)) {
            forgetSecondCalls++;
            done(nil);
        };
        forgetProvider.ask = ^(SGLyricsQuery *query, void (^done)(SGLyricsResult *result)) {
            forgetCalls++;
            SGLyricsResult *answer = [SGLyricsResult new];
            answer.provider = forgetName;
            answer.synced = YES;
            answer.karaokeLines = SGKaraokeEstimatedLines(@[@1000], @[[NSString stringWithFormat:@"Forget line %d", forgetCalls]]);
            NSArray<NSNumber *> *pageStarts = nil;
            NSArray<NSString *> *pageTexts = nil;
            SGLyricsPageLines(answer.karaokeLines, &pageStarts, &pageTexts);
            answer.starts = pageStarts;
            answer.texts = pageTexts;
            if (forgetCalls == 1) {
                dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.25 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                    done(answer);
                });
                return;
            }
            done(answer);
        };
        NSString *forgetTrack = @"phase21inflightforgetone";
        SGLyricsFetch(forgetTrack, ^(SGLyricsResult *result) {
            forgetOldResult = result;
            forgetOldDone = YES;
        });
        CHECK(pumpUntil(^BOOL{ return forgetCalls == 1; }, 2.0), @"first track walk starts");
        SGLyricsForgetTrack(forgetTrack);
        SGLyricsFetch(forgetTrack, ^(SGLyricsResult *result) {
            forgetNewResult = result;
            forgetNewDone = YES;
        });
        CHECK(pumpUntil(^BOOL{ return forgetNewDone; }, 1.0) && forgetCalls == 2,
              @"fetch after ForgetTrack starts a new walk instead of joining the stale one (%d)", forgetCalls);
        CHECK(forgetNewResult && [SGKaraokeLineText(forgetNewResult.karaokeLines.firstObject) isEqualToString:@"Forget line 2"],
              @"the refreshed walk returns its own answer");
        CHECK(pumpUntil(^BOOL{ return forgetOldDone; }, 2.0), @"the stale walk still completes its old caller");
        CHECK(forgetOldResult == nil, @"the stale walk hands its old caller no old lines");
        CHECK(forgetSecondCalls == 0, @"the stale walk stops before asking lower-priority sources (%d)", forgetSecondCalls);
        SGLyricsFetch(forgetTrack, ^(SGLyricsResult *result) {
            forgetThirdResult = result;
            forgetThirdDone = YES;
        });
        CHECK(pumpUntil(^BOOL{ return forgetThirdDone; }, 2.0) && forgetCalls == 2,
              @"the stale walk did not replace the refreshed kept answer (%d)", forgetCalls);
        CHECK(forgetThirdResult && [SGKaraokeLineText(forgetThirdResult.karaokeLines.firstObject) isEqualToString:@"Forget line 2"],
              @"the next fetch serves the refreshed cached answer");
        forgetSecondProvider.ask = forgetSecondOriginal;
        forgetProvider.ask = forgetOriginal;
        SGLyricsForgetTrack(forgetTrack);
        SGLyricsForgetAll();

        // Changing the source order drops every kept answer immediately and announces the change so
        // the views ask again without relaunching Spotify.
        SGLyricsSetOrder(@[@"lrclib"]);
        SGLyricsProvider *orderProvider = SGLyricsProviderFor(@"lrclib");
        SGLyricsAsk orderOriginal = orderProvider.ask;
        NSString *orderName = orderProvider.name;
        __block int orderCalls = 0, orderNotes = 0;
        __block BOOL orderFirstDone = NO, orderSecondDone = NO;
        __block SGLyricsResult *orderSecond = nil;
        orderProvider.ask = ^(SGLyricsQuery *query, void (^done)(SGLyricsResult *result)) {
            orderCalls++;
            SGLyricsResult *answer = [SGLyricsResult new];
            answer.provider = orderName;
            answer.synced = YES;
            answer.karaokeLines = SGKaraokeEstimatedLines(@[@1000], @[[NSString stringWithFormat:@"Order line %d", orderCalls]]);
            NSArray<NSNumber *> *pageStarts = nil;
            NSArray<NSString *> *pageTexts = nil;
            SGLyricsPageLines(answer.karaokeLines, &pageStarts, &pageTexts);
            answer.starts = pageStarts;
            answer.texts = pageTexts;
            done(answer);
        };
        id orderObserver = [[NSNotificationCenter defaultCenter] addObserverForName:SGLyricsOrderDidChangeNotification
                                                                             object:nil queue:nil usingBlock:^(NSNotification *note) {
            orderNotes++;
        }];
        NSString *orderTrack = @"phase21orderchange";
        SGLyricsFetch(orderTrack, ^(SGLyricsResult *result) { orderFirstDone = result != nil; });
        CHECK(pumpUntil(^BOOL{ return orderFirstDone; }, 3.0) && orderCalls == 1,
              @"source order test primes the kept answer (%d)", orderCalls);
        CHECK(orderNotes == 0, @"no order note before the order changes");
        CHECK(SGLyricsEnabled(), @"non-empty source order reports lyrics enabled");
        SGLyricsSetOrder(@[@"lrclib"]);
        CHECK(orderNotes == 1, @"setting the source order posts one change note (%d)", orderNotes);
        SGLyricsFetch(orderTrack, ^(SGLyricsResult *result) {
            orderSecond = result;
            orderSecondDone = YES;
        });
        CHECK(pumpUntil(^BOOL{ return orderSecondDone; }, 3.0) && orderCalls == 2,
              @"setting the source order makes the next fetch ask again (%d)", orderCalls);
        CHECK(orderSecond && [SGKaraokeLineText(orderSecond.karaokeLines.firstObject) isEqualToString:@"Order line 2"],
              @"the new answer replaces the forgotten kept answer (%@)", orderSecond ? SGKaraokeLineText(orderSecond.karaokeLines.firstObject) : nil);
        [[NSNotificationCenter defaultCenter] removeObserver:orderObserver];
        SGLyricsSetOrder(@[]);
        CHECK(!SGLyricsEnabled(), @"an empty source order reports lyrics disabled");
        orderProvider.ask = orderOriginal;
        SGLyricsForgetAll();

        // Repeat-only transitions change the key observers hear about (used by the lock screen, Live
        // Activity and player presentation), while clearing repeat returns to the original key.
        SGTestTrack *keyTrack = [SGTestTrack new];
        keyTrack.URI = @"spotify:track:repeatkey";
        SGTestOptions *keyOptions = [SGTestOptions new];
        SGTestState *keyState = [SGTestState new];
        keyState.track = keyTrack;
        keyState.contextURI = @"spotify:context:repeatkey";
        keyState.options = keyOptions;
        NSString *plainKey = SGPlayerStateChangeKey((id)keyState);
        CHECK(plainKey.length > 0 && SGPlayerStateChangeKey(nil) == nil,
              @"state change key is built for a state and nil for no state");
        keyOptions.repeatingContext = YES;
        NSString *contextKey = SGPlayerStateChangeKey((id)keyState);
        CHECK(![contextKey isEqualToString:plainKey], @"enabling repeat context changes the state key");
        keyOptions.repeatingContext = NO;
        keyOptions.repeatingTrack = YES;
        NSString *trackKey = SGPlayerStateChangeKey((id)keyState);
        CHECK(![trackKey isEqualToString:plainKey] && ![trackKey isEqualToString:contextKey],
              @"switching from repeat context to repeat track changes the state key");
        keyOptions.repeatingTrack = NO;
        CHECK([SGPlayerStateChangeKey((id)keyState) isEqualToString:plainKey],
              @"clearing repeat returns to the original state key");
        keyState.isPaused = YES;
        CHECK(![SGPlayerStateChangeKey((id)keyState) isEqualToString:plainKey],
              @"pausing changes the state key");
        keyState.isPaused = NO;
        keyOptions.shufflingContext = YES;
        CHECK(![SGPlayerStateChangeKey((id)keyState) isEqualToString:plainKey],
              @"enabling shuffle changes the state key");

        [store removeObjectForKey:@"title"];
        [store removeObjectForKey:@"artist"];
        [store removeObjectForKey:SGKeyLyricsProviders];
        [store removeObjectForKey:SGKeyLyricsTranslationLanguage];

        NSLog(@"lyrics tests: %d/%d checks passed, %d failures", checks - failures, checks, failures);
        return failures ? 1 : 0;
    }
}
