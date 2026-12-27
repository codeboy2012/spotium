// WebPlayerModel.h says what is kept. Everything here is plain Foundation so the harness can run
// the lyrics, artwork and snapshot rules on the simulator without Spotify.
#import "WebPlayerModel.h"

static const NSUInteger kSGWebPlayerArtworkLimit = 8;
static const NSUInteger kSGWebPlayerArtworkBytes = 16 * 1024 * 1024;

NSString *SGWebPlayerImageType(NSString *contentType) {
    NSString *type = [contentType isKindOfClass:NSString.class] ? contentType.lowercaseString : nil;
    static NSSet<NSString *> *allowed;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        allowed = [NSSet setWithObjects:@"image/jpeg", @"image/png", @"image/gif", @"image/webp",
                                           @"image/avif", @"image/heic", @"image/heif", @"image/bmp", nil];
    });
    return [allowed containsObject:type] ? type : @"image/jpeg";
}

static NSString *stringOrEmpty(id value) {
    return [value isKindOfClass:NSString.class] ? value : @"";
}

static NSString *timingName(SGKaraokeTiming timing) {
    switch (timing) {
        case SGKaraokeTimingWords: return @"words";
        case SGKaraokeTimingLine: return @"line";
        default: return @"none";
    }
}

@implementation SGWebPlayerModel {
    NSMutableDictionary<NSString *, NSMutableDictionary *> *_artwork;
    NSMutableArray<NSString *> *_artworkOrder;
    NSUInteger _artworkBytes;
}

- (instancetype)init {
    if (!(self = [super init])) return nil;
    _artwork = [NSMutableDictionary dictionary];
    _artworkOrder = [NSMutableArray array];
    return self;
}

- (void)reset {
    [_artwork removeAllObjects];
    [_artworkOrder removeAllObjects];
    _artworkBytes = 0;
}

+ (NSString *)artworkTokenForURL:(NSString *)url {
    if (![url isKindOfClass:NSString.class] || !url.length) return @"";
    const uint8_t *bytes = (const uint8_t *)url.UTF8String;
    if (!bytes) return @"";
    uint64_t hash = 1469598103934665603ULL;
    size_t length = strlen((const char *)bytes);
    for (size_t i = 0; i < length; i++) {
        hash ^= bytes[i];
        hash *= 1099511628211ULL;
    }
    return [NSString stringWithFormat:@"%016llx", (unsigned long long)hash];
}

- (NSString *)storeArtworkData:(NSData *)data contentType:(NSString *)contentType forURL:(NSString *)url {
    if (![data isKindOfClass:NSData.class] || !data.length || data.length > kSGWebPlayerArtworkBytes) return @"";
    NSString *token = [SGWebPlayerModel artworkTokenForURL:url];
    if (!token.length) return @"";
    NSString *type = SGWebPlayerImageType(contentType);
    NSDictionary *previous = _artwork[token];
    if (previous) _artworkBytes -= [previous[@"data"] length];
    [_artworkOrder removeObject:token];
    [_artworkOrder addObject:token];
    NSData *copy = [data copy];
    _artwork[token] = [@{@"data": copy, @"contentType": type} mutableCopy];
    _artworkBytes += copy.length;
    while (_artworkOrder.count > kSGWebPlayerArtworkLimit || _artworkBytes > kSGWebPlayerArtworkBytes) {
        NSString *oldest = _artworkOrder.firstObject;
        [_artworkOrder removeObjectAtIndex:0];
        NSDictionary *gone = _artwork[oldest];
        if (gone) _artworkBytes -= [gone[@"data"] length];
        [_artwork removeObjectForKey:oldest];
    }
    return token;
}

- (NSDictionary *)artworkForToken:(NSString *)token {
    if (![token isKindOfClass:NSString.class] || !token.length) return nil;
    NSDictionary *entry = _artwork[token];
    return entry ? [entry copy] : nil;
}

+ (NSDictionary *)trackJSONWithTitle:(NSString *)title artist:(NSString *)artist album:(NSString *)album
                                 uri:(NSString *)uri artworkToken:(NSString *)token {
    NSString *address = stringOrEmpty(uri);
    return @{
        @"title": stringOrEmpty(title),
        @"artist": stringOrEmpty(artist),
        @"album": stringOrEmpty(album),
        @"uri": address,
        @"art": stringOrEmpty(token),
        @"local": @([address hasPrefix:@"spotify:local:"]),
    };
}

+ (NSDictionary *)lyricsJSONForLines:(NSArray<SGKaraokeLine *> *)lines timing:(SGKaraokeTiming)timing
                              status:(NSString *)status source:(NSString *)source delayMs:(NSInteger)delayMs {
    BOOL synced = timing != SGKaraokeTimingNone;
    NSMutableArray<NSDictionary *> *rows = [NSMutableArray array];
    for (SGKaraokeLine *line in lines) {
        if (![line isKindOfClass:SGKaraokeLine.class]) continue;
        NSString *text = SGKaraokeLineText(line) ?: @"";
        NSString *backing = line.backing ? (SGKaraokeLineText(line.backing) ?: @"") : @"";
        if (!text.length && !backing.length) continue;
        NSInteger start = synced ? MAX(0, line.start) : 0;
        NSInteger end = synced ? MAX(start, SGKaraokeSungEnd(line)) : 0;

        NSMutableArray<NSDictionary *> *words = [NSMutableArray array];
        NSArray<SGKaraokeWord *> *sourceWords = line.words;
        if (sourceWords.count) {
            for (SGKaraokeWord *word in sourceWords) {
                if (![word isKindOfClass:SGKaraokeWord.class]) continue;
                NSString *wordText = stringOrEmpty(word.text);
                if (!wordText.length) continue;
                NSInteger wordStart = synced ? MAX(0, word.start) : 0;
                NSInteger wordEnd = synced ? MAX(wordStart, word.end) : 0;
                if (synced && wordStart == 0 && line.start > 0) wordStart = MAX(0, line.start);
                if (synced && wordEnd <= wordStart && line.end > wordStart) wordEnd = line.end;
                [words addObject:@{
                    @"text": wordText,
                    @"start": @(wordStart),
                    @"end": @(wordEnd),
                    @"joined": @(word.joined),
                }];
            }
        }
        if (!words.count && text.length) {
            [words addObject:@{
                @"text": text,
                @"start": @(start),
                @"end": @(end),
                @"joined": @NO,
            }];
        }
        [rows addObject:@{
            @"text": text,
            @"backing": backing,
            @"start": @(start),
            @"end": @(end),
            @"timing": synced && line.timing != SGKaraokeTimingNone ? timingName(line.timing) : @"none",
            @"words": words,
        }];
    }
    BOOL hasLines = rows.count > 0;
    return @{
        @"status": stringOrEmpty(status).length ? status : @"none",
        @"timing": timingName(timing),
        @"synced": @(synced && hasLines),
        @"source": stringOrEmpty(source),
        @"delayMs": @(delayMs),
        @"lines": rows,
    };
}

+ (NSDictionary *)snapshotWithNow:(NSDictionary *)now playing:(BOOL)playing position:(double)position
                         duration:(double)duration shuffle:(BOOL)shuffle repeat:(NSString *)repeat
                         controls:(NSDictionary *)controls lyrics:(NSDictionary *)lyrics {
    double safePosition = isfinite(position) && position > 0 ? position : 0;
    double safeDuration = isfinite(duration) && duration > 0 ? duration : 0;
    NSString *repeatMode = [repeat isKindOfClass:NSString.class] && ([repeat isEqualToString:@"context"] || [repeat isEqualToString:@"track"]) ? repeat : @"off";
    NSDictionary *nowDict = [now isKindOfClass:NSDictionary.class] ? now : @{};
    BOOL hasTrack = [nowDict[@"uri"] isKindOfClass:NSString.class] && [nowDict[@"uri"] length] > 0;
    if (!hasTrack) hasTrack = [nowDict[@"title"] isKindOfClass:NSString.class] && [nowDict[@"title"] length] > 0;
    NSDictionary *controlDict = [controls isKindOfClass:NSDictionary.class] ? controls : @{@"supported": @NO};
    NSDictionary *lyricsDict = [lyrics isKindOfClass:NSDictionary.class] ? lyrics : @{};
    return @{
        @"waiting": @(!hasTrack),
        @"playing": @(playing && hasTrack),
        @"position": @(safePosition),
        @"duration": @(safeDuration),
        @"shuffle": @(shuffle),
        @"repeat": repeatMode,
        @"controls": controlDict,
        @"now": nowDict,
        @"lyrics": lyricsDict,
    };
}

@end
