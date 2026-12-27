// Genius, under every other source: untimed words from its embed script for a track no timed source
// has lyrics for. Independently implemented for Spotium from the public Genius search and embed
// reply shapes (see Vitrine's Genius provider for the same approach). Genius's API returns song
// metadata but not lyrics; songs/:id/embed.js wraps the lyric HTML in a JSON.parse string.
//
// Genius sits behind Cloudflare. A challenge or HTML error page can come back with any status,
// including 200, and is a provider failure rather than "this song has no lyrics": it is counted as
// a lost request so the miss is not cached and a later request asks again. The same applies to a
// body that cannot be parsed as the expected JSON or lyric embed. After a challenge or a 403/429 a
// short cooldown keeps repeated requests from re-hitting Genius; skipped requests still count as
// failed so they are not cached. Nothing here tries to solve or bypass the challenge.
#import "Core/SGCore.h"
#import "LyricsSources.h"
#import "LyricsExtraParsers.h"
#import <os/lock.h>

static const NSTimeInterval kGeniusBlockedCooldown = 60, kGeniusThrottleCooldown = 30;
static os_unfair_lock sgGeniusLock = OS_UNFAIR_LOCK_INIT;
static NSTimeInterval sgGeniusCooldownUntil;

static BOOL geniusCoolingDown(void) {
    os_unfair_lock_lock(&sgGeniusLock);
    BOOL cooling = NSProcessInfo.processInfo.systemUptime < sgGeniusCooldownUntil;
    os_unfair_lock_unlock(&sgGeniusLock);
    return cooling;
}

static void geniusStartCooldown(NSTimeInterval seconds) {
    NSTimeInterval until = NSProcessInfo.processInfo.systemUptime + seconds;
    os_unfair_lock_lock(&sgGeniusLock);
    if (until > sgGeniusCooldownUntil) sgGeniusCooldownUntil = until;
    os_unfair_lock_unlock(&sgGeniusLock);
}

static NSDictionary<NSString *, NSString *> *geniusHeaders(NSString *accept) {
    return @{
        @"Accept": accept ?: @"*/*",
        @"Accept-Language": @"en-US,en;q=0.9",
        @"User-Agent": SGLyricsBrowserAgent,
        @"Referer": @"https://genius.com/",
    };
}

static BOOL geniusLooksLikeHTML(NSString *text) {
    if (![text isKindOfClass:NSString.class] || !text.length) return NO;
    NSString *lower = text.lowercaseString;
    return [lower containsString:@"<!doctype html"] || [lower containsString:@"<html"];
}

// A challenge page, other HTML reply or unusable body is the provider failing to answer, not the
// track having no lyrics. SGLyricsNoteReply counts a non-nil error as a lost request so the walk
// does not keep the empty answer as "no lyrics".
static void geniusNoteFailure(NSString *reason) {
    SGLog(@"genius: %@; treating it as a provider failure", reason);
    NSError *error = [NSError errorWithDomain:@"spotifyglass.lyrics" code:403
                                     userInfo:@{NSLocalizedDescriptionKey: reason ?: @"Genius reply failed"}];
    SGLyricsNoteReply(nil, error);
}

// YES when the reply cannot be used as Genius data. Status failures were already counted by the
// shared request helper; challenge, HTML and empty-body replies need counting here.
static BOOL geniusReplyRejected(NSString *text, NSHTTPURLResponse *reply, NSString *what) {
    NSInteger status = reply.statusCode;
    if (SGGeniusChallengePage(text)) {
        geniusNoteFailure([NSString stringWithFormat:@"%@ hit a browser challenge", what]);
        geniusStartCooldown(kGeniusBlockedCooldown);
        return YES;
    }
    if (status >= 400) {
        if (status == 403) geniusStartCooldown(kGeniusBlockedCooldown);
        else if (status == 429) geniusStartCooldown(kGeniusThrottleCooldown);
        SGLog(@"genius: %@ answered %ld", what, (long)status);
        return YES;
    }
    if (!text.length) {
        geniusNoteFailure([NSString stringWithFormat:@"%@ returned no body", what]);
        return YES;
    }
    if (geniusLooksLikeHTML(text)) {
        geniusNoteFailure([NSString stringWithFormat:@"%@ returned HTML instead of data", what]);
        geniusStartCooldown(kGeniusBlockedCooldown);
        return YES;
    }
    return NO;
}

static SGLyricsResult *plainResult(NSArray<NSString *> *rows) {
    NSMutableArray<NSNumber *> *starts = [NSMutableArray arrayWithCapacity:rows.count];
    NSMutableArray<NSString *> *texts = [NSMutableArray arrayWithCapacity:rows.count];
    for (NSString *row in rows) {
        [starts addObject:@0];
        [texts addObject:row.length ? row : @"♪"];
    }
    SGLyricsResult *result = [SGLyricsResult new];
    result.starts = starts;
    result.texts = texts;
    result.karaokeLines = SGKaraokeStaticLines(texts);
    return result;
}

SGLyricsAsk SGGeniusAsk = ^(SGLyricsQuery *query, void (^done)(SGLyricsResult *result)) {
    if (!query.title.length || !query.artist.length) {
        SGLog(@"genius: nothing to search with");
        done(nil);
        return;
    }
    if (geniusCoolingDown()) {
        geniusNoteFailure(@"cooling down after a blocked or throttled reply; skipping this request");
        done(nil);
        return;
    }
    NSURL *search = SGLyricsURL(@"https://genius.com/api/search/song",
                                @{@"q": [NSString stringWithFormat:@"%@ %@", query.title, query.artist],
                                  @"per_page": @"5"});
    SGLyricsGetTextReply(search, geniusHeaders(@"application/json"), ^(NSString *text, NSHTTPURLResponse *reply) {
        if (geniusReplyRejected(text, reply, @"search")) {
            done(nil);
            return;
        }
        id root = [NSJSONSerialization JSONObjectWithData:[text dataUsingEncoding:NSUTF8StringEncoding] options:0 error:nil];
        if (![root isKindOfClass:NSDictionary.class]) {
            geniusNoteFailure(@"search was not a JSON object");
            done(nil);
            return;
        }
        NSString *songID = SGGeniusSongID(root, query.title, query.artist);
        if (!songID.length) {
            SGLog(@"genius: no song for the track");
            done(nil);
            return;
        }
        NSURL *embed = [NSURL URLWithString:[NSString stringWithFormat:@"https://genius.com/songs/%@/embed.js", songID]];
        SGLyricsGetTextReply(embed, geniusHeaders(@"*/*"), ^(NSString *script, NSHTTPURLResponse *embedReply) {
            if (geniusReplyRejected(script, embedReply, @"embed")) {
                done(nil);
                return;
            }
            NSArray<NSString *> *rows = SGGeniusEmbedRows(script);
            if (!rows.count) {
                if ([script rangeOfString:@"JSON.parse('"].location == NSNotFound) {
                    geniusNoteFailure(@"embed was not a lyric embed");
                } else {
                    SGLog(@"genius: the song has no readable lines");
                }
                done(nil);
                return;
            }
            SGLyricsResult *result = plainResult(rows);
            SGLog(@"genius: matched a song, %lu untimed lines", (unsigned long)rows.count);
            done(result);
        });
    });
};
