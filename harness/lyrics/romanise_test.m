#import <Foundation/Foundation.h>
#import "Shared/Lyrics/Lyrics.h"

@implementation SGKaraokeLine
@end
NSString *SGKaraokeLineText(SGKaraokeLine *line) { return line.romanised; }

static int failures = 0;
#define CHECK(cond, ...) do { if (!(cond)) { failures++; NSLog(@"FAIL: " __VA_ARGS__); } else { NSLog(@"ok: " __VA_ARGS__); } } while (0)

static SGKaraokeLine *lineWith(NSString *text) {
    SGKaraokeLine *line = [SGKaraokeLine new];
    line.romanised = text;
    return line;
}

int main(void) {
    @autoreleasepool {
        NSString *ja = SGLyricsRomanised(@"君の名前", YES);
        CHECK(ja.length > 0, @"Japanese kanji has a reading: %@", ja);
        CHECK([ja rangeOfCharacterFromSet:[NSCharacterSet characterSetWithRange:NSMakeRange(0x3040, 0x100)]].location == NSNotFound, @"Japanese reading has no kana");
        CHECK([ja.lowercaseString containsString:@"kimi"] && [ja.lowercaseString containsString:@"namae"], @"kanji reads the Japanese way: %@", ja);

        NSString *kana = SGLyricsRomanised(@"こんにちは", NO);
        CHECK(kana.length > 0 && [kana.lowercaseString containsString:@"kon"], @"kana is romanised: %@", kana);

        NSString *zh = SGLyricsRomanised(@"你好", NO);
        CHECK(zh.length > 0 && [zh rangeOfString:@"n"].location != NSNotFound, @"Chinese has pinyin: %@", zh);

        NSString *el = SGLyricsRomanised(@"Καλημέρα", NO);
        CHECK(el.length > 0 && [el.lowercaseString containsString:@"kal"], @"Greek is romanised: %@", el);
        CHECK([el canBeConvertedToEncoding:NSASCIIStringEncoding], @"Greek result is ASCII: %@", el);

        NSString *ko = SGLyricsRomanised(@"안녕", NO);
        CHECK(ko.length > 0 && [ko canBeConvertedToEncoding:NSASCIIStringEncoding], @"Korean is romanised: %@", ko);

        NSString *jpHangul = SGLyricsReading(@"天井で光る", YES, SGLyricsAlphabetHangul);
        CHECK(jpHangul.length > 0, @"Japanese lyrics can read in Hangul: %@", jpHangul);
        CHECK([jpHangul rangeOfCharacterFromSet:[NSCharacterSet characterSetWithRange:NSMakeRange(0xAC00, 0x2BA4)]].location != NSNotFound,
              @"Hangul alphabet produces Hangul syllables: %@", jpHangul);
        CHECK([jpHangul rangeOfCharacterFromSet:[NSCharacterSet characterSetWithRange:NSMakeRange(0x0041, 52)]].location == NSNotFound,
              @"Hangul alphabet contains no Latin letters: %@", jpHangul);
        CHECK(SGLyricsReading(@"Hello world", NO, SGLyricsAlphabetHangul) == nil, @"Latin text has no Hangul reading");
        CHECK(SGLyricsReading(@"안녕", NO, SGLyricsAlphabetHangul) == nil, @"Hangul lyrics are not read back as Hangul");
        CHECK([SGLyricsReading(@"君の名前", YES, SGLyricsAlphabetLatin) isEqualToString:ja], @"Latin alphabet matches the existing reading");

        NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
        [defaults removeObjectForKey:SGKeyLyricsAlphabet];
        CHECK(SGLyricsAlphabetShown() == SGLyricsAlphabetLatin, @"Latin is the default alphabet");
        [defaults setInteger:SGLyricsAlphabetHangul forKey:SGKeyLyricsAlphabet];
        CHECK(SGLyricsAlphabetShown() == SGLyricsAlphabetHangul, @"Hangul preference is read");
        [defaults setInteger:42 forKey:SGKeyLyricsAlphabet];
        CHECK(SGLyricsAlphabetShown() == SGLyricsAlphabetLatin, @"an unknown alphabet value falls back to Latin");
        CHECK(![SGLyricsReading(@"ja:天井で光る", NO, SGLyricsAlphabetLatin) isEqualToString:SGLyricsReading(@"天井で光る", YES, SGLyricsAlphabetLatin)],
              @"a prefix-like line does not share the Japanese reading cache");
        [defaults removeObjectForKey:SGKeyLyricsAlphabet];

        CHECK(SGLyricsRomanised(@"Hello world", NO) == nil, @"Latin text is not duplicated");
        CHECK(SGLyricsRomanised(@"Café déjà vu", NO) == nil, @"accented Latin is left alone");
        CHECK(SGLyricsRomanised(@"", NO) == nil, @"empty text has no reading");

        NSArray<SGKaraokeLine *> *jaLines = @[lineWith(@"Hello"), lineWith(@"君の名前")];
        NSArray<SGKaraokeLine *> *enLines = @[lineWith(@"Hello"), lineWith(@"你好")];
        CHECK(SGLyricsLooksJapanese(jaLines), @"kana makes a song Japanese");
        CHECK(!SGLyricsLooksJapanese(enLines), @"Han-only lines are not Japanese");

        CHECK([SGLyricsRomanised(@"君の名前", YES) isEqualToString:ja], @"repeated reads use the cache");

        NSLog(@"Romanise tests: %d failures", failures);
        return failures ? 1 : 0;
    }
}
