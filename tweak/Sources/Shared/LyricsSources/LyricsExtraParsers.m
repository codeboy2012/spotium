#import <stdlib.h>
#import <zlib.h>
#import "LyricsExtraParsers.h"

NSString *SGLyricsMatchText(NSString *text) {
    if (![text isKindOfClass:NSString.class] || !text.length) return @"";
    NSString *folded = [text stringByFoldingWithOptions:NSDiacriticInsensitiveSearch | NSWidthInsensitiveSearch
                                                 locale:[NSLocale localeWithLocaleIdentifier:@"en_US"]];
    NSCharacterSet *letters = NSCharacterSet.alphanumericCharacterSet;
    NSMutableString *clean = [NSMutableString string];
    BOOL space = NO;
    for (NSUInteger i = 0; i < folded.length; i++) {
        unichar c = [folded characterAtIndex:i];
        if ([letters characterIsMember:c]) {
            if (space && clean.length) [clean appendString:@" "];
            space = NO;
            [clean appendFormat:@"%C", c];
        } else {
            space = YES;
        }
    }
    return clean.lowercaseString;
}

#pragma mark - Genius

static void SGCollectGeniusHits(id node, NSMutableArray *hits, NSUInteger depth) {
    if (!node || depth > 5) return;
    if ([node isKindOfClass:NSArray.class]) {
        for (id item in (NSArray *)node) SGCollectGeniusHits(item, hits, depth + 1);
        return;
    }
    if (![node isKindOfClass:NSDictionary.class]) return;
    NSDictionary *dict = (NSDictionary *)node;
    id sections = dict[@"sections"];
    if ([sections isKindOfClass:NSArray.class]) {
        for (id section in (NSArray *)sections) {
            if (![section isKindOfClass:NSDictionary.class]) continue;
            id sectionHits = ((NSDictionary *)section)[@"hits"];
            if (![sectionHits isKindOfClass:NSArray.class]) continue;
            for (id hit in (NSArray *)sectionHits) {
                if (![hit isKindOfClass:NSDictionary.class]) continue;
                id result = ((NSDictionary *)hit)[@"result"] ?: hit;
                if ([result isKindOfClass:NSDictionary.class]) [hits addObject:result];
            }
        }
        return;
    }
    id hitList = dict[@"hits"];
    if ([hitList isKindOfClass:NSArray.class]) {
        for (id hit in (NSArray *)hitList) {
            if (![hit isKindOfClass:NSDictionary.class]) continue;
            id result = ((NSDictionary *)hit)[@"result"] ?: hit;
            if ([result isKindOfClass:NSDictionary.class]) [hits addObject:result];
        }
        return;
    }
    if (dict[@"id"] && (dict[@"title"] || dict[@"primary_artist"])) [hits addObject:dict];
}

NSString *SGGeniusSongID(id root, NSString *title, NSString *artist) {
    if (![root isKindOfClass:NSDictionary.class]) return nil;
    id response = ((NSDictionary *)root)[@"response"] ?: root;
    NSMutableArray *hits = [NSMutableArray array];
    SGCollectGeniusHits(response, hits, 0);
    NSString *wantedTitle = SGLyricsMatchText(title);
    NSString *wantedArtist = SGLyricsMatchText(artist);
    if (!wantedTitle.length) return nil;
    NSInteger bestScore = 0;
    NSString *bestID = nil;
    for (NSDictionary *hit in hits) {
        id rawID = hit[@"id"];
        NSString *songID = [rawID isKindOfClass:NSNumber.class] ? ((NSNumber *)rawID).stringValue
                         : [rawID isKindOfClass:NSString.class] ? rawID : nil;
        if (!songID.length) continue;
        NSString *candidateTitle = SGLyricsMatchText(hit[@"title"]);
        if (!candidateTitle.length) continue;
        NSInteger score = 0;
        if ([candidateTitle isEqualToString:wantedTitle]) score += 100;
        else if ([candidateTitle containsString:wantedTitle] || [wantedTitle containsString:candidateTitle]) score += 50;
        else continue;
        id primaryArtist = hit[@"primary_artist"];
        NSString *artistName = [primaryArtist isKindOfClass:NSDictionary.class] ? ((NSDictionary *)primaryArtist)[@"name"] : nil;
        if (![artistName isKindOfClass:NSString.class]) artistName = hit[@"artist_names"];
        NSString *candidateArtist = SGLyricsMatchText(artistName);
        if (wantedArtist.length && candidateArtist.length) {
            if ([candidateArtist isEqualToString:wantedArtist]) score += 80;
            else if ([candidateArtist containsString:wantedArtist] || [wantedArtist containsString:candidateArtist]) score += 40;
        }
        if (score > bestScore) {
            bestScore = score;
            bestID = songID;
        }
    }
    return bestID;
}

static NSString *SGDecodeEntities(NSString *text) {
    static NSRegularExpression *entity;
    static NSDictionary<NSString *, NSString *> *named;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        entity = [NSRegularExpression regularExpressionWithPattern:@"&(#[0-9]+|#[xX][0-9a-fA-F]+|[a-z]+);" options:0 error:nil];
        named = @{@"amp": @"&", @"lt": @"<", @"gt": @">", @"quot": @"\"", @"apos": @"'", @"nbsp": @" ",
                   @"ndash": @"–", @"mdash": @"—", @"hellip": @"…", @"lsquo": @"‘", @"rsquo": @"’",
                   @"ldquo": @"“", @"rdquo": @"”", @"copy": @"©", @"reg": @"®", @"trade": @"™",
                   @"eacute": @"é", @"egrave": @"è", @"aacute": @"á", @"agrave": @"à", @"ccedil": @"ç",
                   @"uuml": @"ü", @"ouml": @"ö", @"auml": @"ä", @"ntilde": @"ñ", @"middot": @"·",
                   @"laquo": @"«", @"raquo": @"»", @"deg": @"°", @"iexcl": @"¡", @"iquest": @"¿"};
    });
    NSMutableString *out = [text mutableCopy];
    NSArray<NSTextCheckingResult *> *matches = [entity matchesInString:text options:0 range:NSMakeRange(0, text.length)];
    for (NSTextCheckingResult *match in matches.reverseObjectEnumerator) {
        NSString *name = [text substringWithRange:[match rangeAtIndex:1]];
        NSString *with = named[name];
        if ([name hasPrefix:@"#"]) {
            BOOL hex = name.length > 1 && ([name characterAtIndex:1] == 'x' || [name characterAtIndex:1] == 'X');
            UTF32Char code = (UTF32Char)strtoul([[name substringFromIndex:hex ? 2 : 1] UTF8String], NULL, hex ? 16 : 10);
            with = code ? [[NSString alloc] initWithBytes:&code length:4 encoding:NSUTF32LittleEndianStringEncoding] : nil;
        }
        if (with) [out replaceCharactersInRange:match.range withString:with];
    }
    return out;
}

static NSString *SGRemoveTags(NSString *html) {
    static NSRegularExpression *breaks, *tags;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        breaks = [NSRegularExpression regularExpressionWithPattern:@"<br\\s*/?>|</p>" options:NSRegularExpressionCaseInsensitive error:nil];
        tags = [NSRegularExpression regularExpressionWithPattern:@"<[^>]*>" options:0 error:nil];
    });
    NSString *lyrics = [[html componentsSeparatedByCharactersInSet:NSCharacterSet.newlineCharacterSet] componentsJoinedByString:@""];
    lyrics = [breaks stringByReplacingMatchesInString:lyrics options:0 range:NSMakeRange(0, lyrics.length) withTemplate:@"\n"];
    return [tags stringByReplacingMatchesInString:lyrics options:0 range:NSMakeRange(0, lyrics.length) withTemplate:@""];
}

BOOL SGGeniusChallengePage(NSString *text) {
    if (![text isKindOfClass:NSString.class] || !text.length) return NO;
    NSString *lower = text.lowercaseString;
    // Markers specific to Cloudflare's interstitial: a lyric that happens to read "Just a moment"
    // inside an embed script must not be mistaken for a challenge page.
    for (NSString *marker in @[@"<title>just a moment", @"attention required! | cloudflare",
                              @"cf-browser-verification", @"cf_chl_", @"challenge-running",
                              @"/cdn-cgi/challenge-platform/", @"window._cf_chl_opt",
                              @"enable javascript and cookies to continue"]) {
        if ([lower containsString:marker]) return YES;
    }
    return NO;
}

NSArray<NSString *> *SGGeniusEmbedRows(NSString *script) {
    if (![script isKindOfClass:NSString.class] || !script.length) return nil;
    if (SGGeniusChallengePage(script)) return nil;
    NSRange open = [script rangeOfString:@"JSON.parse('"];
    if (open.location == NSNotFound) return nil;
    NSMutableString *json = [NSMutableString string];
    NSUInteger from = NSMaxRange(open);
    BOOL closed = NO;
    for (NSUInteger i = from; i < script.length; i++) {
        unichar c = [script characterAtIndex:i];
        if (c != '\'' && c != '\\') continue;
        [json appendString:[script substringWithRange:NSMakeRange(from, i - from)]];
        if (c == '\'') {
            closed = YES;
            break;
        }
        if (++i >= script.length) break;
        unichar escaped = [script characterAtIndex:i];
        switch (escaped) {
            case '\'': case '"': case '\\': case '/': [json appendFormat:@"%C", escaped]; break;
            case 'b': [json appendString:@"\b"]; break;
            case 'f': [json appendString:@"\f"]; break;
            case 'n': [json appendString:@"\n"]; break;
            case 'r': [json appendString:@"\r"]; break;
            case 't': [json appendString:@"\t"]; break;
            case 'u': {
                if (i + 4 < script.length) {
                    unsigned code = 0;
                    NSScanner *scan = [NSScanner scannerWithString:[script substringWithRange:NSMakeRange(i + 1, 4)]];
                    if ([scan scanHexInt:&code]) { [json appendFormat:@"%C", (unichar)code]; i += 4; break; }
                }
                [json appendFormat:@"%C", escaped];
                break;
            }
            default: [json appendFormat:@"%C", escaped]; break;
        }
        from = i + 1;
    }
    if (!closed || !json.length) return nil;
    id decoded = [NSJSONSerialization JSONObjectWithData:[json dataUsingEncoding:NSUTF8StringEncoding]
                                                 options:NSJSONReadingFragmentsAllowed error:nil];
    NSString *html = [decoded isKindOfClass:NSString.class] ? (NSString *)decoded
                   : [decoded isKindOfClass:NSDictionary.class] && [((NSDictionary *)decoded)[@"html"] isKindOfClass:NSString.class]
                     ? ((NSDictionary *)decoded)[@"html"] : nil;
    if (!html.length) return nil;
    NSRange body = [html rangeOfString:@"rg_embed_body"];
    NSRange footer = [html rangeOfString:@"rg_embed_footer"];
    if (body.location == NSNotFound || footer.location == NSNotFound || footer.location < NSMaxRange(body)) return nil;
    NSRange between = NSMakeRange(NSMaxRange(body), footer.location - NSMaxRange(body));
    NSRange lastTag = [html rangeOfString:@"<" options:NSBackwardsSearch range:between];
    if (lastTag.location == NSNotFound) return nil;
    NSString *lyrics = [html substringWithRange:NSMakeRange(between.location, lastTag.location - between.location)];
    NSRange tagEnd = [lyrics rangeOfString:@">"];
    if (tagEnd.location == NSNotFound) return nil;
    lyrics = [lyrics substringFromIndex:NSMaxRange(tagEnd)];
    NSString *text = SGDecodeEntities(SGRemoveTags(lyrics));
    NSMutableArray<NSString *> *rows = [NSMutableArray array];
    for (NSString *row in [text componentsSeparatedByString:@"\n"]) {
        NSString *line = [row stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceCharacterSet];
        if ([line hasPrefix:@"["] && [line hasSuffix:@"]"]) continue;
        if (!line.length && (!rows.count || !rows.lastObject.length)) continue;
        [rows addObject:line];
    }
    if (rows.count && !rows.lastObject.length) [rows removeLastObject];
    return rows.count ? rows : nil;
}

#pragma mark - PetitLyrics

@interface SGPetitXMLDelegate : NSObject <NSXMLParserDelegate>
@property (nonatomic, strong) NSMutableArray<NSMutableDictionary<NSString *, NSString *> *> *songs;
@property (nonatomic, copy) NSString *status;
@property (nonatomic, strong) NSMutableString *text;
@property (nonatomic) BOOL inSong;
@end

@implementation SGPetitXMLDelegate
- (void)parser:(NSXMLParser *)parser didStartElement:(NSString *)name namespaceURI:(NSString *)uri qualifiedName:(NSString *)qualified attributes:(NSDictionary *)attributes {
    if ([name isEqualToString:@"song"]) {
        self.inSong = self.songs.count < 40;
        if (self.inSong) [self.songs addObject:[NSMutableDictionary dictionary]];
    }
    self.text = [NSMutableString string];
}
- (void)parser:(NSXMLParser *)parser foundCharacters:(NSString *)string {
    if (string.length) [self.text appendString:string];
}
- (void)parser:(NSXMLParser *)parser didEndElement:(NSString *)name namespaceURI:(NSString *)uri qualifiedName:(NSString *)qualified {
    NSString *value = [self.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet] ?: @"";
    if ([name isEqualToString:@"status"]) self.status = value;
    else if ([name isEqualToString:@"song"]) self.inSong = NO;
    else if (self.inSong && value.length && self.songs.lastObject) self.songs.lastObject[name] = value;
    self.text = [NSMutableString string];
}
@end

NSArray<NSDictionary<NSString *, NSString *> *> *SGPetitLyricsSongs(NSData *xml) {
    if (![xml isKindOfClass:NSData.class] || !xml.length || xml.length > (1 << 20)) return nil;
    NSString *whole = [[NSString alloc] initWithData:xml encoding:NSUTF8StringEncoding];
    if (!whole.length || [whole rangeOfString:@"<!DOCTYPE" options:NSCaseInsensitiveSearch].location != NSNotFound) return nil;
    SGPetitXMLDelegate *delegate = [SGPetitXMLDelegate new];
    delegate.songs = [NSMutableArray array];
    NSXMLParser *parser = [[NSXMLParser alloc] initWithData:xml];
    parser.shouldResolveExternalEntities = NO;
    parser.delegate = delegate;
    if (![parser parse] || ![delegate.status isEqualToString:@"00000000"]) return nil;
    return delegate.songs;
}

static uint16_t SGPetitU16(const uint8_t *bytes, NSUInteger at) {
    return (uint16_t)(bytes[at] | ((uint16_t)bytes[at + 1] << 8));
}

NSArray<NSNumber *> *SGPetitLyricsLineStarts(NSData *sheet) {
    if (![sheet isKindOfClass:NSData.class] || sheet.length < 0xCC || sheet.length > (1 << 20)) return nil;
    const uint8_t *bytes = sheet.bytes;
    const NSUInteger table = 0xCC;
    if (memcmp(bytes, "MHDROBJT", 8) != 0 || memcmp(bytes + 0x2C, "MLRCOBJT", 8) != 0) return nil;
    NSUInteger count = SGPetitU16(bytes, 0x38) | ((NSUInteger)SGPetitU16(bytes, 0x3A) << 16);
    NSUInteger slot = SGPetitU16(bytes, 0x42);
    if (!count || count > 10000 || sheet.length < table + count * 2) return nil;
    if (slot && sheet.length != table + count * 2 + slot * count) return nil;
    uint16_t ident = SGPetitU16(bytes, 0x1A);
    uint16_t key = ident;
    if (bytes[0x19]) {
        key = (uint16_t)((ident & 0x0003) | ((ident & 0x000C) << 2) | ((ident & 0x0030) >> 2) |
                         ((ident & 0x00C0) << 2) | ((ident & 0x0300) >> 2) | ((ident & 0x0C00) << 2) |
                         ((ident & 0x3000) >> 2) | (ident & 0xC000));
    }
    NSMutableArray<NSNumber *> *starts = [NSMutableArray arrayWithCapacity:count];
    NSUInteger wraps = 0, previous = 0;
    for (NSUInteger i = 0; i < count; i++) {
        NSUInteger cs = SGPetitU16(bytes, table + 2 * i) ^ key;
        if (i && cs < previous) wraps++;
        previous = cs;
        [starts addObject:@((cs + wraps * 65536) * 10)];
    }
    return starts;
}

#pragma mark - QQ Music / KuGou shared helpers (adapted from Glassify, GPL-3.0)

NSString *SGLyricsMatchKey(NSString *text) {
    static NSCharacterSet *dropped;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        NSMutableCharacterSet *building = [NSMutableCharacterSet whitespaceAndNewlineCharacterSet];
        [building formUnionWithCharacterSet:NSCharacterSet.punctuationCharacterSet];
        [building formUnionWithCharacterSet:NSCharacterSet.symbolCharacterSet];
        dropped = [building copy];
    });
    if (![text isKindOfClass:NSString.class]) return @"";
    return [[text.lowercaseString componentsSeparatedByCharactersInSet:dropped] componentsJoinedByString:@""];
}

NSString *SGLyricsLeadArtist(NSString *artist) {
    NSRange featuring = [artist rangeOfString:@" feat" options:NSCaseInsensitiveSearch];
    return featuring.location == NSNotFound ? artist : [artist substringToIndex:featuring.location];
}

BOOL SGLyricsSameArtist(NSString *credited, NSString *artist) {
    NSString *name = SGLyricsMatchKey(credited), *lead = SGLyricsMatchKey(SGLyricsLeadArtist(artist));
    return name.length && lead.length && ([name containsString:lead] || [lead containsString:name]);
}

#pragma mark - YRC and KRC word timing (adapted from Glassify, GPL-3.0)

// [43060,3600](43060,120,0)To (43180,330,0)seize (43510,420,0)everything …
// A line's start and length in ms, then each piece's start and length before its text. A piece not
// ending in a space runs on into the next one ("wanted" "…"), as in richsync. KuGou's KRC is written
// the same way, its pieces in <> and timed from the start of their line instead of the track's.
NSArray<SGKaraokeLine *> *SGLyricsPieceLines(NSString *body, BOOL krc) {
    static NSRegularExpression *header, *yrcPiece, *krcPiece;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        header = [NSRegularExpression regularExpressionWithPattern:@"^\\[(\\d+),(\\d+)\\]" options:0 error:nil];
        yrcPiece = [NSRegularExpression regularExpressionWithPattern:@"\\((\\d+),(\\d+),-?\\d+\\)" options:0 error:nil];
        krcPiece = [NSRegularExpression regularExpressionWithPattern:@"<(\\d+),(\\d+),-?\\d+>" options:0 error:nil];
    });
    NSRegularExpression *piece = krc ? krcPiece : yrcPiece;
    NSMutableArray<SGKaraokeLine *> *lines = [NSMutableArray array];
    for (NSString *row in [body componentsSeparatedByCharactersInSet:NSCharacterSet.newlineCharacterSet]) {
        NSTextCheckingResult *head = [header firstMatchInString:row options:0 range:NSMakeRange(0, row.length)];
        if (!head) continue;
        NSArray<NSTextCheckingResult *> *pieces = [piece matchesInString:row options:0 range:NSMakeRange(NSMaxRange(head.range), row.length - NSMaxRange(head.range))];
        NSInteger lineStart = [row substringWithRange:[head rangeAtIndex:1]].integerValue;
        NSMutableArray<SGKaraokeWord *> *words = [NSMutableArray array];
        SGKaraokeWord *open = nil;
        BOOL spaced = YES;   // a space has gone by, so the next word is not joined to the last
        for (NSUInteger i = 0; i < pieces.count; i++) {
            NSUInteger from = NSMaxRange(pieces[i].range), to = i + 1 < pieces.count ? pieces[i + 1].range.location : row.length;
            NSString *raw = [row substringWithRange:NSMakeRange(from, to - from)];
            NSString *text = [raw stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceCharacterSet];
            NSInteger start = [row substringWithRange:[pieces[i] rangeAtIndex:1]].integerValue + (krc ? lineStart : 0);
            // A piece of no length is still shown, for a moment.
            NSInteger end = start + MAX([row substringWithRange:[pieces[i] rangeAtIndex:2]].integerValue, 1);
            // yrc times a Chinese or Japanese syllable a piece at a time and never spaces them, so
            // each one is a word of its own; only a spaced script runs its pieces together.
            BOOL unspaced = SGKaraokeUnspacedScript(text);
            if (text.length && open && !unspaced) {
                open.text = [open.text stringByAppendingString:text];
                open.end = end;
            } else if (text.length) {
                SGKaraokeWord *word = [SGKaraokeWord new];
                word.text = text;
                word.start = start;
                word.end = end;
                word.joined = !spaced;
                [words addObject:word];
                open = unspaced ? nil : word;
                spaced = NO;
            }
            if (raw.length > text.length || !text.length) {
                open = nil;
                spaced = YES;
            }
        }
        if (!words.count) continue;
        SGKaraokeLine *line = [SGKaraokeLine new];
        line.words = words;
        line.start = lineStart;
        line.end = MAX(lineStart + [row substringWithRange:[head rangeAtIndex:2]].integerValue, words.lastObject.end);
        [lines addObject:line];
    }
    return lines.count ? lines : nil;
}

// KuGou's packed KRC: base64 of "krc1" followed by the zlib stream XORed with a fixed key its clients
// carry. Refuse payloads that unpack past 1 MiB instead of trusting the download.
#pragma mark - KuGou KRC unpacking (adapted from Glassify, GPL-3.0)

static const NSUInteger kSGKuGouMostBytes = 1 << 20;
static const uint8_t kSGKuGouKey[16] = {64, 71, 97, 119, 94, 50, 116, 71, 81, 54, 49, 45, 206, 210, 110, 105};

NSArray<SGKaraokeLine *> *SGKuGouLines(NSString *content) {
    NSData *packed = [content isKindOfClass:NSString.class]
        ? [[NSData alloc] initWithBase64EncodedString:content options:NSDataBase64DecodingIgnoreUnknownCharacters] : nil;
    if (packed.length <= 4 || packed.length > kSGKuGouMostBytes || memcmp(packed.bytes, "krc1", 4) != 0) return nil;
    NSMutableData *zipped = [[packed subdataWithRange:NSMakeRange(4, packed.length - 4)] mutableCopy];
    uint8_t *bytes = zipped.mutableBytes;
    for (NSUInteger i = 0; i < zipped.length; i++) bytes[i] ^= kSGKuGouKey[i % sizeof kSGKuGouKey];
    NSMutableData *text = [NSMutableData dataWithLength:kSGKuGouMostBytes];
    uLongf length = kSGKuGouMostBytes;
    if (uncompress(text.mutableBytes, &length, bytes, zipped.length) != Z_OK) return nil;
    text.length = length;
    NSString *krc = [[NSString alloc] initWithData:text encoding:NSUTF8StringEncoding];
    return krc ? SGLyricsPieceLines(krc, YES) : nil;
}
