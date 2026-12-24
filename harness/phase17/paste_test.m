// Phase 17 simulator harness for the real LocalLyrics.m: pasted plain and timed lyrics, LRC file
// import, validation, duplicate names, link keys, offset tags, folded title/artist matching, local
// file lyrics keys, removal and notifications. Runs on the booted iOS simulator.
#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "Shared/Lyrics/Lyrics.h"
#import "Shared/LyricsSources/LyricsSources.h"
#import "Shared/LyricsSources/LocalLyrics.h"
#import "Shared/LocalFiles/LocalFiles.h"

static int failures = 0;
#define CHECK(cond, ...) do { if (!(cond)) { failures++; NSLog(@"FAIL: " __VA_ARGS__); } else { NSLog(@"ok: " __VA_ARGS__); } } while (0)

#pragma mark - spotify-free stubs the lyric source needs

NSNotificationName const SGLocalFileEditsDidChangeNotification = @"phase17.localFileEdits";
// SGImportedLRCDidChangeNotification comes from the real LocalLyrics.m.

BOOL SGLocalFileIs(NSString *uri) { return NO; }
NSDictionary<NSString *, id> *SGLocalFileInfo(NSString *uri) { return nil; }
NSString *SGLocalFileLyricsKey(NSString *uri) { return nil; }

@implementation SGKaraokeWord
@end
@implementation SGKaraokeLine
@end
@implementation SGLyricsResult
@end

NSString *SGKaraokeLineText(SGKaraokeLine *line) {
    NSMutableString *text = [NSMutableString string];
    for (SGKaraokeWord *word in line.words) {
        if (text.length && !word.joined) [text appendString:@" "];
        [text appendString:word.text ?: @""];
    }
    return text;
}

static SGKaraokeLine *lineWithText(NSString *text, NSInteger start, NSInteger end, SGKaraokeTiming timing) {
    SGKaraokeLine *line = [SGKaraokeLine new];
    line.start = start;
    line.end = end;
    line.timing = timing;
    SGKaraokeWord *word = [SGKaraokeWord new];
    word.text = text ?: @"";
    word.start = start;
    word.end = end;
    line.words = @[word];
    return line;
}

NSArray<SGKaraokeLine *> *SGKaraokeEstimatedLines(NSArray<NSNumber *> *starts, NSArray<NSString *> *texts) {
    NSMutableArray<SGKaraokeLine *> *lines = [NSMutableArray array];
    NSUInteger count = MIN(starts.count, texts.count);
    for (NSUInteger i = 0; i < count; i++) {
        NSInteger start = starts[i].integerValue;
        NSInteger end = i + 1 < count ? starts[i + 1].integerValue : start + 500;
        [lines addObject:lineWithText(texts[i], start, end, SGKaraokeTimingLine)];
    }
    return lines;
}

NSArray<SGKaraokeLine *> *SGKaraokeStaticLines(NSArray<NSString *> *texts) {
    NSMutableArray<SGKaraokeLine *> *lines = [NSMutableArray array];
    for (NSString *text in texts) {
        if (!text.length || [text isEqualToString:@"♪"]) continue;
        [lines addObject:lineWithText(text, 0, 0, SGKaraokeTimingNone)];
    }
    return lines;
}

void SGLyricsPageLines(NSArray<SGKaraokeLine *> *lines, NSArray<NSNumber *> **starts, NSArray<NSString *> **texts) {
    NSMutableArray<NSNumber *> *outStarts = [NSMutableArray array];
    NSMutableArray<NSString *> *outTexts = [NSMutableArray array];
    for (SGKaraokeLine *line in lines) {
        [outStarts addObject:@(line.start)];
        [outTexts addObject:SGKaraokeLineText(line) ?: @""];
    }
    if (starts) *starts = [outStarts copy];
    if (texts) *texts = [outTexts copy];
}

static NSMutableArray<NSString *> *sg_order;
static NSInteger sg_forgotten = 0;

NSArray<NSString *> *SGLyricsOrder(void) {
    return sg_order ? [sg_order copy] : [NSMutableArray array];
}
void SGLyricsSetOrder(NSArray<NSString *> *keys) {
    sg_order = [NSMutableArray arrayWithArray:keys ?: @[]];
}
void SGLyricsForgetAll(void) {
    sg_forgotten++;
}

#pragma mark - test helpers

static NSString *documentsPath(void) {
    return NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject;
}

static NSString *lyricsDirectory(void) {
    return [documentsPath() stringByAppendingPathComponent:@"spoti.pw/Lyrics"];
}

static NSString *sourceFile(NSString *name) {
    return [documentsPath() stringByAppendingPathComponent:name];
}

static BOOL isOwnTestFile(NSString *name) {
    for (NSString *prefix in @[@"phase17", @"Pasted Lyrics", @"Timed Paste", @"Lyrics.hidden"]) {
        if ([name hasPrefix:prefix]) return YES;
    }
    return NO;
}

static void removeOwnTestFiles(void) {
    NSFileManager *fm = NSFileManager.defaultManager;
    NSString *dir = lyricsDirectory();
    for (NSString *name in [fm contentsOfDirectoryAtPath:dir error:nil]) {
        if (isOwnTestFile(name)) [fm removeItemAtPath:[dir stringByAppendingPathComponent:name] error:nil];
    }
    for (NSString *name in @[@"phase17-file-source.lrc", @"phase17-bad.txt"]) {
        [fm removeItemAtPath:sourceFile(name) error:nil];
    }
}

static NSArray<NSString *> *ownFiles(void) {
    NSMutableArray<NSString *> *mine = [NSMutableArray array];
    for (NSString *name in SGImportedLRCFiles()) if (isOwnTestFile(name)) [mine addObject:name];
    return mine;
}

int main(void) {
    @autoreleasepool {
        removeOwnTestFiles();
        [NSUserDefaults.standardUserDefaults removeObjectForKey:SGKeyImportedLRCLinks];
        sg_order = [NSMutableArray array];
        sg_forgotten = 0;

        __block NSInteger changes = 0;
        [NSNotificationCenter.defaultCenter addObserverForName:SGImportedLRCDidChangeNotification object:nil queue:nil usingBlock:^(NSNotification *note) {
            changes++;
        }];

        NSError *error = nil;

        CHECK(SGImportLRCText(nil, nil, nil, &error) == nil && error != nil, @"nil pasted text is refused");
        error = nil;
        CHECK(SGImportLRCText(@"", @"phase17 empty", nil, &error) == nil && error != nil, @"empty pasted text is refused");
        error = nil;
        CHECK(SGImportLRCText(@"\n \n", @"phase17 blank", nil, &error) == nil && error != nil, @"whitespace-only pasted text is refused");
        error = nil;
        NSMutableString *tagsOnly = [NSMutableString stringWithString:@"[ti:Only tags]\n[ar:Nobody]\n"];
        CHECK(SGImportLRCText(tagsOnly, @"phase17 tags", nil, &error) == nil && error != nil, @"text with tags but no lyric lines is refused");
        error = nil;
        NSMutableString *huge = [NSMutableString string];
        for (NSInteger i = 0; i < 120000; i++) [huge appendString:@"[00:01]x\n"];
        CHECK(SGImportLRCText(huge, @"phase17 huge", nil, &error) == nil && error != nil
              && [error.localizedDescription containsString:@"1 MB"], @"pasted text over 1 MB is refused");
        CHECK(ownFiles().count == 0 && changes == 0, @"rejected pastes create no files and post no change");

        // Plain untimed lyrics, linked to the playing track.
        NSString *uri = @"spotify:track:phase17";
        error = nil;
        NSString *plain = SGImportLRCText(@"First line\nSecond line", @"phase17 Paste", uri, &error);
        CHECK([plain isEqualToString:@"phase17 Paste.lrc"] && error == nil, @"plain lyrics paste keeps the suggested name (%@)", plain);
        CHECK([NSFileManager.defaultManager fileExistsAtPath:[lyricsDirectory() stringByAppendingPathComponent:plain]],
              @"the pasted file is written in Documents/spoti.pw/Lyrics");
        CHECK([SGImportedLRCLinkedTo(uri) isEqualToString:plain] && [SGImportedLRCLinkedTo(@"spotify:track:phase17#verse") isEqualToString:plain],
              @"the pasted lyric is linked to the track and its #lyrics key");
        CHECK([SGLyricsOrder().firstObject isEqualToString:SGImportedLRCKey] && changes == 1 && sg_forgotten == 1,
              @"pasting puts imported lyrics first, clears the chain cache and posts one change");
        SGLyricsResult *plainResult = SGImportedLRCFor(uri, nil, nil);
        CHECK(plainResult != nil && !plainResult.synced && plainResult.texts.count == 2
              && [plainResult.texts[0] isEqualToString:@"First line"] && [plainResult.texts[1] isEqualToString:@"Second line"]
              && [plainResult.provider isEqualToString:@"Imported LRC"],
              @"linked plain lyrics come back unsynced with both lines");
        NSString *plainDetail = SGImportedLRCDetail(plain);
        CHECK([plainDetail containsString:@"2 lines"] && [plainDetail containsString:@"untimed"],
              @"detail reports two untimed lines (%@)", plainDetail);
        CHECK([[NSString stringWithContentsOfFile:[lyricsDirectory() stringByAppendingPathComponent:plain] encoding:NSUTF8StringEncoding error:nil]
               isEqualToString:@"First line\nSecond line"], @"the saved file keeps the pasted text");

        // Same name gets a numbered file; unlinking and deleting behave.
        error = nil;
        NSString *second = SGImportLRCText(@"Another line", @"phase17 Paste", nil, &error);
        CHECK([second isEqualToString:@"phase17 Paste (2).lrc"], @"a duplicate name becomes (2) (%@)", second);
        CHECK([SGImportedLRCLinkedTo(uri) isEqualToString:plain], @"an unlinked paste does not replace the track link");
        CHECK(SGDeleteImportedLRC(plain), @"the linked file deletes");
        CHECK(SGImportedLRCLinkedTo(uri) == nil && !SGImportedLRCLinkedTo(uri).length, @"deleting removes every link to the file");
        CHECK(SGDeleteImportedLRC(second) && SGDeleteImportedLRC(second) == NO, @"deleting removes the second file and a missing file answers NO");

        // Timed LRC with offset, tags and an ordinary line; unlinked, matched by folded tags.
        error = nil;
        NSString *timedText = @"[ti:Phase 17 Song]\n[ar:Phase 17 Artist]\n[offset:500]\n"
                              @"[00:01.00]Hello\n[00:02.50]World\n[00:04.00][00:04.75]Again\n";
        NSString *timed = SGImportLRCText(timedText, @"Timed Paste.lrc", nil, &error);
        CHECK([timed isEqualToString:@"Timed Paste.lrc"], @"a timed paste keeps one .lrc extension (%@)", timed);
        CHECK(SGImportedLRCLinkedTo(@"spotify:track:phase17") == nil, @"the timed paste is not linked");
        SGLyricsResult *timedResult = SGImportedLRCFor(@"spotify:track:unlinked", @"Phase 17 Song", @"Phase 17 Artist");
        CHECK(timedResult != nil && timedResult.synced && timedResult.texts.count == 4
              && [timedResult.texts[0] isEqualToString:@"Hello"] && [timedResult.texts[1] isEqualToString:@"World"]
              && [timedResult.starts[0] isEqualToNumber:@500] && [timedResult.starts[1] isEqualToNumber:@2000],
              @"timed lyrics apply [offset:500], sort and keep repeated timestamps");
        CHECK([timedResult.starts[2] isEqualToNumber:@3500] && [timedResult.starts[3] isEqualToNumber:@4250],
              @"repeated timestamp on one row repeats its words at each time");
        NSString *timedDetail = SGImportedLRCDetail(timed);
        CHECK([timedDetail containsString:@"Phase 17 Song — Phase 17 Artist"] && [timedDetail containsString:@"4 lines"]
              && [timedDetail containsString:@"timed"], @"detail shows tags, count and timing (%@)", timedDetail);

        NSString *uri2 = @"spotify:track:phase17-linked";
        SGImportedLRCLink(uri2, timed);
        CHECK([SGImportedLRCLinkedTo(uri2) isEqualToString:timed], @"an existing file can be linked later");
        SGImportedLRCUnlink(uri2);
        CHECK(SGImportedLRCLinkedTo(uri2) == nil, @"unlink removes the track link but keeps the file");
        CHECK([SGImportedLRCFiles() containsObject:timed], @"the file remains after unlinking");

        // A filename and extension are cleaned up.
        error = nil;
        NSString *hidden = SGImportLRCText(@"Hidden line", @".hidden", nil, &error);
        CHECK([hidden isEqualToString:@"Lyrics.hidden.lrc"], @"a dot-file name is made visible and gets .lrc (%@)", hidden);
        CHECK(SGDeleteImportedLRC(hidden), @"the clean-name file deletes");

        // Importing a real .lrc file still works after the shared store refactor.
        NSString *source = sourceFile(@"phase17-file-source.lrc");
        [@"[00:01.00]From file\n[00:02.00]Second\n" writeToFile:source atomically:YES encoding:NSUTF8StringEncoding error:nil];
        error = nil;
        NSString *fromFile = SGImportLRC([NSURL fileURLWithPath:source], @"spotify:track:phase17-file", &error);
        CHECK([fromFile isEqualToString:@"phase17-file-source.lrc"] && error == nil, @"SGImportLRC imports a real .lrc (%@)", fromFile);
        CHECK([SGImportedLRCLinkedTo(@"spotify:track:phase17-file") isEqualToString:fromFile], @"an imported file is linked to the playing track");
        SGLyricsResult *fileResult = SGImportedLRCFor(@"spotify:track:phase17-file", nil, nil);
        CHECK(fileResult.synced && fileResult.texts.count == 2 && [fileResult.texts[0] isEqualToString:@"From file"],
              @"imported LRC plays back with its lines");

        NSString *bad = sourceFile(@"phase17-bad.txt");
        [@"[00:01.00]Wrong extension\n" writeToFile:bad atomically:YES encoding:NSUTF8StringEncoding error:nil];
        error = nil;
        CHECK(SGImportLRC([NSURL fileURLWithPath:bad], nil, &error) == nil && error != nil, @"a non-.lrc file is refused");

        // Folded title/artist matching finds an unlinked file regardless of case and accents.
        error = nil;
        NSString *cafe = SGImportLRCText(@"[ti:Café Song]\n[ar:Artist]\n[00:01.00]Bonsoir\n", @"phase17 cafe", nil, &error);
        CHECK(cafe != nil, @"tagged café lyric pastes");
        SGLyricsResult *cafeResult = SGImportedLRCFor(@"spotify:track:other", @"cafe song", @"ARTIST");
        CHECK(cafeResult != nil && cafeResult.synced && [cafeResult.texts.firstObject isEqualToString:@"Bonsoir"],
              @"unlinked files match folded title and artist");
        CHECK(SGImportedLRCFor(@"spotify:track:other", @"Different Song", @"ARTIST") == nil,
              @"a non-matching title does not borrow another file");

        // Default suggested name and cleanup.
        error = nil;
        NSString *defaultName = SGImportLRCText(@"Default line", nil, nil, &error);
        CHECK([defaultName isEqualToString:@"Pasted Lyrics.lrc"], @"nil suggested name uses Pasted Lyrics.lrc (%@)", defaultName);
        NSArray<NSString *> *mine = ownFiles();
        for (NSString *name in mine) CHECK(SGDeleteImportedLRC(name), @"cleanup deletes %@", name);
        CHECK(ownFiles().count == 0, @"all Phase 17 pasted files are removed");
        CHECK(changes > 0 && sg_forgotten > 0, @"changes and cache clears were observed");

        NSLog(@"Phase 17 paste tests: %d failures", failures);
        return failures ? 1 : 0;
    }
}
