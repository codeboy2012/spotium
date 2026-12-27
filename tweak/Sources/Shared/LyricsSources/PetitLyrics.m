// PetitLyrics (プチリリ), a Japanese lyrics catalogue with line timing. Its search accepts a
// romanized artist and matches the Japanese name, so the artist is sent with the title first and
// the search is retried by title alone only when nothing fits. Text is lyricsType 1 and the line
// starts are lyricsType 2 (a MHDROBJT/MLRCOBJT sheet whose starts are XORed with a header key).
// Independently implemented for Spotium from the public protocol fields and sheet layout documented
// by the MIT-licensed Lyra PetitLyrics decoder; no Lyra or Vitrine code is copied.
#import "Core/SGCore.h"
#import "LyricsSources.h"
#import "LyricsExtraParsers.h"

static NSString *const kPetitAPI = @"https://p1.petitlyrics.com/api/GetPetitLyricsData.php";
static const NSInteger kPetitLengthSlackMs = 8000;
static const NSUInteger kPetitMostBytes = 1 << 20;

static NSString *petitFormBody(NSDictionary<NSString *, NSString *> *fields) {
    NSCharacterSet *allowed = [NSCharacterSet characterSetWithCharactersInString:
        @"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~"];
    NSMutableArray<NSString *> *pairs = [NSMutableArray array];
    for (NSString *key in fields) {
        NSString *escapedKey = [key stringByAddingPercentEncodingWithAllowedCharacters:allowed] ?: key;
        NSString *escapedValue = [fields[key] stringByAddingPercentEncodingWithAllowedCharacters:allowed] ?: @"";
        [pairs addObject:[NSString stringWithFormat:@"%@=%@", escapedKey, escapedValue]];
    }
    return [pairs componentsJoinedByString:@"&"];
}

static void petitPost(NSDictionary<NSString *, NSString *> *fields, void (^done)(NSData *body)) {
    NSMutableDictionary<NSString *, NSString *> *form = [fields mutableCopy];
    form[@"clientAppId"] = @"p1110417";
    form[@"terminalType"] = @"10";
    NSString *body = petitFormBody(form);
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:kPetitAPI]
                                                           cachePolicy:NSURLRequestReloadIgnoringLocalCacheData
                                                       timeoutInterval:8];
    request.HTTPMethod = @"POST";
    request.HTTPBody = [body dataUsingEncoding:NSUTF8StringEncoding];
    [request setValue:@"application/x-www-form-urlencoded" forHTTPHeaderField:@"Content-Type"];
    [[NSURLSession.sharedSession dataTaskWithRequest:request
                                   completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        SGLyricsNoteReply(response, error);
        NSInteger status = [response isKindOfClass:NSHTTPURLResponse.class] ? ((NSHTTPURLResponse *)response).statusCode : 0;
        NSData *answer = (error || status >= 400) ? nil : data;
        dispatch_async(dispatch_get_main_queue(), ^{ done(answer); });
    }] resume];
}

static SGLyricsResult *petitPlainResult(NSArray<NSString *> *rows) {
    NSMutableArray<NSString *> *texts = [NSMutableArray array];
    for (NSString *row in rows) [texts addObject:row.length ? row : @"♪"];
    NSMutableArray<NSNumber *> *starts = [NSMutableArray array];
    for (NSUInteger i = 0; i < texts.count; i++) [starts addObject:@0];
    SGLyricsResult *result = [SGLyricsResult new];
    result.starts = starts;
    result.texts = texts;
    result.karaokeLines = SGKaraokeStaticLines(texts);
    return result;
}

static NSArray<NSString *> *petitRows(NSString *text) {
    NSString *normalized = [text stringByReplacingOccurrencesOfString:@"\r\n" withString:@"\n"];
    normalized = [normalized stringByReplacingOccurrencesOfString:@"\r" withString:@"\n"];
    return [normalized componentsSeparatedByString:@"\n"];
}

static SGLyricsResult *petitResultFor(NSString *text, NSArray<NSNumber *> *starts) {
    NSMutableArray<NSString *> *rows = [petitRows(text) mutableCopy];
    while (rows.count > starts.count && !rows.lastObject.length) [rows removeLastObject];
    NSArray<SGKaraokeLine *> *lines = starts && rows.count == starts.count ? SGKaraokeEstimatedLines(starts, rows) : nil;
    if (!lines.count) return petitPlainResult(rows);
    SGLyricsResult *result = [SGLyricsResult new];
    result.synced = YES;
    result.karaokeLines = lines;
    NSArray<NSNumber *> *pageStarts;
    NSArray<NSString *> *pageTexts;
    SGLyricsPageLines(lines, &pageStarts, &pageTexts);
    result.starts = pageStarts;
    result.texts = pageTexts;
    return result;
}

static BOOL petitFits(NSDictionary<NSString *, NSString *> *song, SGLyricsQuery *query) {
    NSInteger ms = song[@"duration"].integerValue, wanted = query.seconds * 1000;
    if (ms > 0 && wanted > 0 && labs(ms - wanted) > kPetitLengthSlackMs) return NO;
    NSString *wantedTitle = SGLyricsMatchText(query.title), *candidateTitle = SGLyricsMatchText(song[@"title"]);
    if (!wantedTitle.length || !candidateTitle.length) return NO;
    BOOL titleMatches = [candidateTitle isEqualToString:wantedTitle] ||
                        [candidateTitle containsString:wantedTitle] || [wantedTitle containsString:candidateTitle];
    if (!titleMatches) return NO;
    NSString *wantedArtist = SGLyricsMatchText(query.artist), *candidateArtist = SGLyricsMatchText(song[@"artist"]);
    if (!wantedArtist.length || !candidateArtist.length) return YES;
    if ([candidateArtist isEqualToString:wantedArtist] ||
        [candidateArtist containsString:wantedArtist] || [wantedArtist containsString:candidateArtist]) return YES;
    // Different scripts (romanized artist vs Japanese name): keep only an exact title and a matched length.
    return [candidateTitle isEqualToString:wantedTitle] && ms > 0 && wanted > 0;
}

static NSDictionary<NSString *, NSString *> *petitBestSong(NSArray<NSDictionary<NSString *, NSString *> *> *songs,
                                                           SGLyricsQuery *query) {
    NSInteger wanted = query.seconds * 1000;
    NSDictionary<NSString *, NSString *> *found = nil;
    for (NSDictionary<NSString *, NSString *> *song in songs) {
        if (!song[@"lyricsId"].length || !petitFits(song, query)) continue;
        BOOL official = [song[@"isOfficial"] isEqualToString:@"1"];
        BOOL foundOfficial = [found[@"isOfficial"] isEqualToString:@"1"];
        NSInteger off = labs(song[@"duration"].integerValue - wanted);
        NSInteger foundOff = labs(found[@"duration"].integerValue - wanted);
        if (!found || official > foundOfficial || (official == foundOfficial && off < foundOff)) found = song;
    }
    return found;
}

static void petitFindSong(SGLyricsQuery *query, BOOL withArtist, void (^then)(NSDictionary<NSString *, NSString *> *song)) {
    NSMutableDictionary<NSString *, NSString *> *search = [@{@"key_title": query.title ?: @"", @"maxCount": @"20"} mutableCopy];
    if (withArtist) search[@"key_artist"] = query.artist ?: @"";
    if (query.seconds > 0) search[@"key_duration"] = @(query.seconds * 1000).stringValue;
    petitPost(search, ^(NSData *body) {
        NSArray<NSDictionary<NSString *, NSString *> *> *songs = body.length ? SGPetitLyricsSongs(body) : nil;
        NSDictionary<NSString *, NSString *> *found = songs ? petitBestSong(songs, query) : nil;
        if (!found && songs && withArtist) {
            petitFindSong(query, NO, then);
            return;
        }
        if (!found) SGLog(@"petitlyrics: no matching song");
        then(found);
    });
}

static NSData *petitFirstData(NSData *body) {
    NSArray<NSDictionary<NSString *, NSString *> *> *songs = body.length ? SGPetitLyricsSongs(body) : nil;
    NSString *packed = songs.firstObject[@"lyricsData"];
    if (![packed isKindOfClass:NSString.class] || !packed.length) return nil;
    return [[NSData alloc] initWithBase64EncodedString:packed options:NSDataBase64DecodingIgnoreUnknownCharacters];
}

SGLyricsAsk SGPetitLyricsAsk = ^(SGLyricsQuery *query, void (^done)(SGLyricsResult *result)) {
    if (!query.title.length || !query.artist.length) {
        SGLog(@"petitlyrics: nothing to search with");
        done(nil);
        return;
    }
    petitFindSong(query, YES, ^(NSDictionary<NSString *, NSString *> *found) {
        if (!found) {
            done(nil);
            return;
        }
        NSString *lyricsID = found[@"lyricsId"];
        void (^withStarts)(NSArray<NSNumber *> *) = ^(NSArray<NSNumber *> *starts) {
            petitPost(@{@"key_lyricsId": lyricsID, @"lyricsType": @"1"}, ^(NSData *body) {
                NSData *data = petitFirstData(body);
                if (data.length > kPetitMostBytes) data = nil;
                NSString *text = data.length ? [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] : nil;
                if (!text.length) {
                    done(nil);
                    return;
                }
                SGLyricsResult *answer = petitResultFor(text, starts);
                SGLog(@"petitlyrics: a copy has %lu %@ lines",
                      (unsigned long)answer.karaokeLines.count, answer.synced ? @"line timed" : @"untimed");
                done(answer);
            });
        };
        if ([found[@"availableLyricsType"] isEqualToString:@"1"]) {
            withStarts(nil);
            return;
        }
        petitPost(@{@"key_lyricsId": lyricsID, @"lyricsType": @"2"}, ^(NSData *body) {
            NSData *sheet = petitFirstData(body);
            if (sheet.length > kPetitMostBytes) sheet = nil;
            NSArray<NSNumber *> *starts = sheet.length ? SGPetitLyricsLineStarts(sheet) : nil;
            withStarts(starts);
        });
    });
};
