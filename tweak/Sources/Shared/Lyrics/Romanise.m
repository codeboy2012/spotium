// Offline romanisation for the redesigned lyrics view: lines in a non-Latin script are shown again
// in Latin letters under the original. Japanese goes through CFStringTokenizer's Japanese reading
// first, so kanji are read the Japanese way instead of as Chinese; other scripts use Foundation's
// ICU transliteration. The result is cached, and a line with no non-Latin letters returns nil.
#import "Lyrics.h"
#import <CoreFoundation/CoreFoundation.h>

NSNotificationName const SGLyricsRomanisedDidChangeNotification = @"spotifyglass.lyricsRomanisedDidChange";

static NSCache<NSString *, NSString *> *romanisedCache(void) {
    static NSCache<NSString *, NSString *> *cache;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ cache = [NSCache new]; });
    return cache;
}

// A code point in one of the Latin blocks that write Latin letters (also accented ones).
static BOOL isLatinLetter(uint32_t c) {
    return (c >= 0x0041 && c <= 0x005A) || (c >= 0x0061 && c <= 0x007A) ||
           (c >= 0x00C0 && c <= 0x024F) || (c >= 0x1E00 && c <= 0x1EFF) ||
           (c >= 0x2C60 && c <= 0x2C7F) || (c >= 0xA720 && c <= 0xA7FF) ||
           (c >= 0xAB30 && c <= 0xAB6F) || (c >= 0xFB00 && c <= 0xFB06) ||
           (c >= 0xFF21 && c <= 0xFF3A) || (c >= 0xFF41 && c <= 0xFF5A);
}

static BOOL hasOtherLetter(NSString *text) {
    for (NSUInteger i = 0; i < text.length; ) {
        uint32_t c = [text characterAtIndex:i];
        if (CFStringIsSurrogateHighCharacter(c) && i + 1 < text.length) {
            c = CFStringGetLongCharacterForSurrogatePair(c, [text characterAtIndex:i + 1]);
            i += 2;
        } else {
            if (c >= 0xD800 && c <= 0xDFFF) { i++; continue; }
            i++;
        }
        // Letter, but not a Latin letter: punctuation and digits do not count as another script.
        if ([[NSCharacterSet letterCharacterSet] longCharacterIsMember:c] && !isLatinLetter(c)) return YES;
    }
    return NO;
}

static BOOL isKana(uint32_t c) {
    return (c >= 0x3040 && c <= 0x30FF) || (c >= 0x31F0 && c <= 0x31FF) || (c >= 0xFF66 && c <= 0xFF9F);
}

static BOOL hasKana(NSString *text) {
    for (NSUInteger i = 0; i < text.length; i++) {
        unichar c = [text characterAtIndex:i];
        if (isKana(c)) return YES;
    }
    return NO;
}

static BOOL hasHan(NSString *text) {
    for (NSUInteger i = 0; i < text.length; i++) {
        uint32_t c = [text characterAtIndex:i];
        if ((c >= 0x3400 && c <= 0x4DBF) || (c >= 0x4E00 && c <= 0x9FFF) ||
            (c >= 0xF900 && c <= 0xFAFF) || (c >= 0x20000 && c <= 0x2FA1F)) return YES;
    }
    return NO;
}

BOOL SGLyricsLooksJapanese(NSArray<SGKaraokeLine *> *lines) {
    for (SGKaraokeLine *line in lines) {
        if (hasKana(SGKaraokeLineText(line))) return YES;
    }
    return NO;
}

// The Japanese tokenizer's Latin reading of each word, with the original spacing and punctuation
// around it. Adjacent words get a space between them so the reading can be sung.
static NSString *japaneseReading(NSString *text) {
    CFLocaleRef locale = CFLocaleCreate(kCFAllocatorDefault, CFSTR("ja_JP"));
    CFStringTokenizerRef tokenizer = CFStringTokenizerCreate(kCFAllocatorDefault, (__bridge CFStringRef)text,
                                                              CFRangeMake(0, (CFIndex)text.length),
                                                              kCFStringTokenizerUnitWord, locale);
    NSMutableString *out = [NSMutableString string];
    NSUInteger cursor = 0;
    while (CFStringTokenizerAdvanceToNextToken(tokenizer) != kCFStringTokenizerTokenNone) {
        CFRange range = CFStringTokenizerGetCurrentTokenRange(tokenizer);
        if (range.location < 0 || range.length < 0) continue;
        NSUInteger start = MIN((NSUInteger)range.location, text.length);
        NSUInteger end = MIN(start + (NSUInteger)range.length, text.length);
        if (start > cursor) [out appendString:[text substringWithRange:NSMakeRange(cursor, start - cursor)]];
        NSString *latin = CFBridgingRelease(CFStringTokenizerCopyCurrentTokenAttribute(tokenizer, kCFStringTokenizerAttributeLatinTranscription));
        BOOL word = latin.length > 0;
        if (word && out.length && ![out hasSuffix:@" "] && ![out hasSuffix:@"\n"] && cursor == start) [out appendString:@" "];
        if (word) [out appendString:latin];
        else if (end > start) [out appendString:[text substringWithRange:NSMakeRange(start, end - start)]];
        cursor = end;
    }
    if (cursor < text.length) [out appendString:[text substringFromIndex:cursor]];
    CFRelease(tokenizer);
    CFRelease(locale);
    return out;
}

static NSString *latinReading(NSString *text, BOOL japanese) {
    if (![text isKindOfClass:NSString.class] || !text.length || !hasOtherLetter(text)) return nil;
    NSCache<NSString *, NSString *> *cache = romanisedCache();
    // Fixed-length script and language tags keep a line that starts with "ja:" or "ko:" from colliding.
    NSString *key = [NSString stringWithFormat:@"L%c%@", japanese ? 'J' : 'N', text];
    NSString *cached = [cache objectForKey:key];
    if (cached) return cached.length ? cached : nil;

    BOOL kana = japanese || hasKana(text);
    NSString *source = kana ? japaneseReading(text) : text;
    // Han without kana is Chinese: keep the tone marks on the pinyin, make only punctuation ASCII.
    BOOL hanOnly = !kana && hasHan(text);
    NSString *transform = hanOnly ? @"Any-Latin; [[:P:][:Zs:]] Latin-ASCII" : @"Any-Latin; Latin-ASCII";
    NSString *result = [[source stringByApplyingTransform:transform reverse:NO]
                        stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceCharacterSet] ?: @"";
    // A line already in Latin letters, or a transform that changed nothing, is not shown twice.
    if (!result.length || [result caseInsensitiveCompare:text] == NSOrderedSame) result = @"";
    [cache setObject:result forKey:key];
    return result.length ? result : nil;
}

NSString *SGLyricsRomanised(NSString *text, BOOL japanese) {
    return latinReading(text, japanese);
}

SGLyricsAlphabet SGLyricsAlphabetShown(void) {
    NSInteger value = [[NSUserDefaults standardUserDefaults] integerForKey:SGKeyLyricsAlphabet];
    return value == SGLyricsAlphabetHangul ? SGLyricsAlphabetHangul : SGLyricsAlphabetLatin;
}

static BOOL hasHangul(NSString *text) {
    for (NSUInteger i = 0; i < text.length; i++) {
        unichar c = [text characterAtIndex:i];
        if ((c >= 0xAC00 && c <= 0xD7A3) || (c >= 0x1100 && c <= 0x11FF) || (c >= 0x3130 && c <= 0x318F)) return YES;
    }
    return NO;
}

static BOOL hasKanaOrHan(NSString *text) {
    return hasKana(text) || hasHan(text);
}

// Hangul readings (CH-LS-04): Japanese lines take their Japanese reading first, everything else its
// Latin reading, and that reading is then transliterated into Hangul with ICU. A line already in
// Hangul has nothing more to read; a transform that yields no Hangul is not shown.
NSString *SGLyricsReading(NSString *text, BOOL japanese, SGLyricsAlphabet alphabet) {
    if (alphabet != SGLyricsAlphabetHangul) return SGLyricsRomanised(text, japanese);
    if (![text isKindOfClass:NSString.class] || !text.length || !hasOtherLetter(text)) return nil;
    if (!japanese && hasHangul(text) && !hasKanaOrHan(text)) return nil;
    NSString *latin = SGLyricsRomanised(text, japanese);
    if (!latin.length) return nil;
    NSCache<NSString *, NSString *> *cache = romanisedCache();
    NSString *key = [NSString stringWithFormat:@"K%c%@", japanese ? 'J' : 'N', text];
    NSString *cached = [cache objectForKey:key];
    if (cached) return cached.length ? cached : nil;
    NSString *hangul = [[latin stringByApplyingTransform:@"Latin-Hangul" reverse:NO]
                        stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceCharacterSet] ?: @"";
    BOOL useful = hangul.length > 0 && hasHangul(hangul) && [hangul caseInsensitiveCompare:text] != NSOrderedSame;
    if (!useful) hangul = @"";
    [cache setObject:hangul forKey:key];
    return hangul.length ? hangul : nil;
}
