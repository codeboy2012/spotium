// Adapted for Spotium from Glassify (GPL-3.0; MVTTSUN/glassify contributors),
// tweak/Sources/Shared/LyricsSources/KuGou.m at commit 9b72b51 (2026-10-11).
// The packed-KRC unpacking and YRC/KRC parser live in LyricsExtraParsers.m for host checks; the
// network shape and provider behavior follow the GPL-licensed Glassify implementation. Taurus-3
// has the same provider, but its code is not safely reusable, so none of it is used here.
//
// KuGou, word timing for the Mandarin, Cantonese and other Asian songs the rest only time by the line
// or not at all. Its KRC is NetEase's yrc in all but brackets and clock (SGLyricsPieceLines), packed:
// base64 of "krc1", then the zlib of the text XORed with a key KuGou's clients all carry. Searched by
// artist, title and length; the user uploads are left out, and a recording is only taken when its
// title, singer and length agree with the track's.
#import "Core/SGCore.h"
#import "LyricsSources.h"

static NSString *const kSearch = @"https://krcs.kugou.com/search";
static NSString *const kDownload = @"https://lyrics.kugou.com/download";
static const NSInteger kLengthSlackMs = 8000;
static const NSUInteger kTriedSongs = 3;

// KuGou writes its ids as strings and its lengths as numbers, but either may come as the other.
static NSString *stringIn(id value) {
    return [value isKindOfClass:NSString.class] ? value : [value isKindOfClass:NSNumber.class] ? [value stringValue] : nil;
}

static NSInteger msIn(NSDictionary *candidate) {
    id duration = candidate[@"duration"];
    return [duration respondsToSelector:@selector(integerValue)] ? [duration integerValue] : 0;
}

static NSDictionary<NSString *, NSString *> *headers(void) {
    return @{@"User-Agent": SGLyricsBrowserAgent};
}

static void tryLyrics(NSArray<NSDictionary *> *candidates, NSUInteger index, void (^done)(NSArray<SGKaraokeLine *> *)) {
    if (index >= candidates.count || index >= kTriedSongs) {
        done(nil);
        return;
    }
    NSDictionary *candidate = candidates[index];
    NSURL *url = SGLyricsURL(kDownload, @{@"ver": @"1", @"client": @"pc", @"id": stringIn(candidate[@"id"]),
                                          @"accesskey": stringIn(candidate[@"accesskey"]), @"fmt": @"krc", @"charset": @"utf8"});
    SGLyricsGetJSON(url, headers(), ^(id root) {
        id status = [root isKindOfClass:NSDictionary.class] ? root[@"status"] : nil;
        NSArray<SGKaraokeLine *> *lines = [status respondsToSelector:@selector(integerValue)] && [status integerValue] == 200
            ? SGKuGouLines(root[@"content"]) : nil;
        if (lines) {
            SGLog(@"kugou: lyrics have %lu word timed lines", (unsigned long)lines.count);
            done(lines);
        } else {
            tryLyrics(candidates, index + 1, done);
        }
    });
}

SGLyricsAsk SGKuGouAsk = ^(SGLyricsQuery *query, void (^done)(SGLyricsResult *result)) {
    NSString *title = SGLyricsMatchKey(query.title), *lead = SGLyricsLeadArtist(query.artist);
    if (!title.length || !SGLyricsMatchKey(lead).length) {
        done(nil);
        return;
    }
    NSInteger ms = query.seconds * 1000;
    NSMutableDictionary<NSString *, NSString *> *search = [@{@"ver": @"1", @"man": @"yes", @"client": @"mobi", @"hash": @"",
        @"album_audio_id": @"", @"keyword": [NSString stringWithFormat:@"%@ - %@", lead, query.title]} mutableCopy];
    if (ms > 0) search[@"duration"] = @(ms).stringValue;
    SGLyricsGetJSON(SGLyricsURL(kSearch, search), headers(), ^(id root) {
        id candidates = [root isKindOfClass:NSDictionary.class] ? root[@"candidates"] : nil;
        NSMutableArray<NSDictionary *> *fitting = [NSMutableArray array];
        for (NSDictionary *candidate in [candidates isKindOfClass:NSArray.class] ? candidates : @[]) {
            if (![candidate isKindOfClass:NSDictionary.class]) continue;
            if (!stringIn(candidate[@"id"]).length || !stringIn(candidate[@"accesskey"]).length) continue;
            if ([candidate[@"product_from"] isEqual:@"ugc"]) continue;
            if (![SGLyricsMatchKey(candidate[@"song"]) isEqualToString:title]) continue;
            if (!SGLyricsSameArtist(candidate[@"singer"], lead)) continue;
            if (ms > 0 && msIn(candidate) > 0 && labs(msIn(candidate) - ms) > kLengthSlackMs) continue;
            [fitting addObject:candidate];
        }
        [fitting sortWithOptions:NSSortStable usingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
            return [@(labs(msIn(a) - ms)) compare:@(labs(msIn(b) - ms))];
        }];
        if (!fitting.count) SGLog(@"kugou: no recording near %lds", (long)query.seconds);
        tryLyrics(fitting, 0, ^(NSArray<SGKaraokeLine *> *lines) {
            if (!lines.count) {
                done(nil);
                return;
            }
            SGLyricsResult *result = [SGLyricsResult new];
            result.wordTimed = result.synced = YES;
            result.karaokeLines = lines;
            NSArray<NSNumber *> *starts;
            NSArray<NSString *> *texts;
            SGLyricsPageLines(lines, &starts, &texts);
            result.starts = starts;
            result.texts = texts;
            done(result);
        });
    });
};
