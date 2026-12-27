#import <Foundation/Foundation.h>
#import <AVFoundation/AVFoundation.h>
#import "Shared/Lyrics/Lyrics.h"
#import "Shared/LyricsSources/LyricsSources.h"
#import "Shared/LyricsSources/LocalLyrics.h"
#import "Shared/LocalFiles/LocalFiles.h"

static int failures = 0;
#define CHECK(cond, ...) do { if (!(cond)) { failures++; NSLog(@"FAIL: " __VA_ARGS__); } else { NSLog(@"ok: " __VA_ARGS__); } } while (0)

static NSString *writeTemp(NSString *name, NSString *text) {
    NSString *path = [NSTemporaryDirectory() stringByAppendingPathComponent:name];
    [text writeToFile:path atomically:YES encoding:NSUTF8StringEncoding error:nil];
    return path;
}

static NSString *documentsPath(void) {
    return NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject;
}

static BOOL writeTone(NSURL *url) {
    NSError *error = nil;
    NSDictionary *settings = @{AVFormatIDKey: @(kAudioFormatLinearPCM), AVSampleRateKey: @44100.0, AVNumberOfChannelsKey: @2,
        AVLinearPCMBitDepthKey: @16, AVLinearPCMIsFloatKey: @NO, AVLinearPCMIsBigEndianKey: @NO, AVLinearPCMIsNonInterleavedKey: @NO};
    AVAudioFile *file = [[AVAudioFile alloc] initForWriting:url settings:settings commonFormat:AVAudioPCMFormatFloat32 interleaved:NO error:&error];
    if (!file) return NO;
    AVAudioFrameCount frames = 4410;
    AVAudioPCMBuffer *buffer = [[AVAudioPCMBuffer alloc] initWithPCMFormat:file.processingFormat frameCapacity:frames];
    buffer.frameLength = frames;
    for (AVAudioFrameCount i = 0; i < frames; i++) {
        float sample = 0.2f * sinf((float)(2.0 * M_PI * 440.0 * i / 44100.0));
        buffer.floatChannelData[0][i] = sample;
        buffer.floatChannelData[1][i] = sample;
    }
    return [file writeFromBuffer:buffer error:&error];
}

int main(void) {
    @autoreleasepool {
        // Start clean.
        for (NSString *name in SGImportedLRCFiles()) SGDeleteImportedLRC(name);
        [NSUserDefaults.standardUserDefaults removeObjectForKey:SGKeyImportedLRCLinks];
        [NSUserDefaults.standardUserDefaults removeObjectForKey:SGKeyLyricsProviders];
        NSArray<NSString *> *freshOrder = SGLyricsOrder();
        NSArray<NSString *> *wantFresh = @[SGImportedLRCKey, @"spicylyrics", @"binilyrics", @"amll", @"musixmatch",
            @"unison", @"netease", @"lrclib", @"petitlyrics", @"qqmusic", @"kugou", @"genius"];
        CHECK([freshOrder isEqualToArray:wantFresh], @"fresh install enables every source in table order (%@)", freshOrder);
        CHECK(SGLyricsEnabled(), @"fresh install has lyrics sources on");
        CHECK(SGLyricsProviderFor(@"amll").needsName == NO && SGLyricsProviderFor(SGSpicyLyricsKey).needsName == NO,
              @"id-only AMLL and Spicy Lyrics need no track name before asking");
        SGLyricsSetOrder(@[]);
        CHECK(SGLyricsOrder().count == 0 && !SGLyricsEnabled(), @"stored empty order keeps every source off");
        [NSUserDefaults.standardUserDefaults removeObjectForKey:SGKeyLyricsProviders];

        NSString *text = @"[ti:Test Song]\n[ar:Test Artist]\n[offset:500]\n"
                         @"[00:01.00]<00:01.00>Hello <00:01.50>world\n"
                         @"[00:03.5]Second [00:04.00]Line\n"
                         @"[00:10.00][00:20.00]Chorus\n"
                         @"[00:30.00]\n";
        NSError *error = nil;
        NSString *name = SGImportLRC([NSURL fileURLWithPath:writeTemp(@"test.lrc", text)], @"spotify:track:abc123", &error);
        CHECK(name.length > 0, @"import timed LRC (%@)", error);
        CHECK(SGImportedLRCFiles().count == 1, @"one file listed");
        CHECK([SGImportedLRCLinkedTo(@"spotify:track:abc123") isEqualToString:name], @"linked to current track");
        CHECK(SGLyricsOrder().firstObject && [SGLyricsOrder().firstObject isEqualToString:SGImportedLRCKey], @"provider put first (%@)", SGLyricsOrder());

        SGLyricsResult *linked = SGImportedLRCFor(@"spotify:track:abc123", nil, nil);
        CHECK(linked && linked.synced, @"linked result is timed");
        CHECK(linked.karaokeLines.count == 4, @"four timed lines (empty break dropped), got %lu", (unsigned long)linked.karaokeLines.count);
        SGKaraokeLine *first = linked.karaokeLines.firstObject;
        CHECK(first.start == 500, @"offset applied to first line (%ld)", (long)first.start);
        CHECK([SGKaraokeLineText(first) isEqualToString:@"Hello world"], @"enhanced tags stripped (%@)", SGKaraokeLineText(first));
        SGKaraokeLine *third = linked.karaokeLines[2];
        CHECK([SGKaraokeLineText(third) isEqualToString:@"Chorus"], @"first timestamp of repeated line");
        CHECK(third.start == 9500, @"offset applied to repeated stamp (%ld)", (long)third.start);
        SGKaraokeLine *fourth = linked.karaokeLines[3];
        CHECK([SGKaraokeLineText(fourth) isEqualToString:@"Chorus"], @"repeated stamp repeats words");
        CHECK(fourth.start == 19500, @"repeated stamp starts later (%ld)", (long)fourth.start);

        // Unlinked matching by folded title and artist.
        NSString *text2 = @"[ti:Beyoncé — Halo!]\n[ar:BEYONCE]\n[00:02.25]Untimed? no\n";
        NSString *name2 = SGImportLRC([NSURL fileURLWithPath:writeTemp(@"halo.lrc", text2)], nil, &error);
        CHECK(name2.length > 0, @"import unlinked LRC (%@)", error);
        SGLyricsResult *matched = SGImportedLRCFor(@"0123456789abcdef", @"beyonce halo", @"Beyoncé");
        CHECK(matched && matched.karaokeLines.count == 1, @"folded title/artist match");
        CHECK(matched.karaokeLines.firstObject.start == 2250, @"milliseconds from hundredths (%ld)", (long)matched.karaokeLines.firstObject.start);

        // Local file URI fallback.
        NSString *text3 = @"[00:04.00]Local words\n";
        NSString *name3 = SGImportLRC([NSURL fileURLWithPath:writeTemp(@"Local Artist - Local Song.lrc", text3)], nil, &error);
        CHECK(name3.length > 0, @"import local-title LRC (%@)", error);
        SGLyricsResult *local = SGImportedLRCFor(@"spotify:local:Local%20Artist:Some%20Album:Local%20Song:180", nil, nil);
        CHECK(local && [SGKaraokeLineText(local.karaokeLines.firstObject) isEqualToString:@"Local words"], @"local URI title/artist match");

        // Local file URIs use "+" for spaces, as LocalFiles writes them.
        CHECK(SGImportLRC([NSURL fileURLWithPath:writeTemp(@"Plus Artist - Plus Song.lrc", @"[00:05.00]Plus words\n")], nil, &error).length > 0, @"import plus-form LRC (%@)", error);
        SGLyricsResult *plusLocal = SGImportedLRCFor(@"spotify:local:Plus+Artist:Some+Album:Plus+Song:10", nil, nil);
        CHECK(plusLocal && [SGKaraokeLineText(plusLocal.karaokeLines.firstObject) isEqualToString:@"Plus words"], @"plus-encoded local URI title/artist match");

        // A local file renamed in Local Files keeps its imported LRC: the edit is laid over the URI tags.
        NSString *wavName = @"lrc-harness-old.wav";
        NSString *wavPath = [documentsPath() stringByAppendingPathComponent:wavName];
        CHECK(writeTone([NSURL fileURLWithPath:wavPath]), @"wrote real local WAV for lyrics overlay");
        SGLocalScanDocuments();
        SGLocalFile *localFile = nil;
        for (SGLocalFile *file in SGLocalLibrary()) if ([file.relativePath isEqualToString:wavName]) localFile = file;
        CHECK(localFile != nil, @"scanned local WAV for lyrics overlay");
        if (localFile) {
            SGLocalFileSaveEdit(localFile.uri, @{}, nil, NO, nil);
            NSString *editedLRC = SGImportLRC([NSURL fileURLWithPath:writeTemp(@"Edited Artist - Edited Title.lrc", @"[00:01.00]Edited words\n")], nil, &error);
            CHECK(editedLRC.length > 0, @"import LRC for renamed file (%@)", error);
            CHECK(SGImportedLRCFor(localFile.uri, @"lrc-harness-old", @"Unknown Artist") == nil, @"local file does not match before rename");
            __block int importedNotes = 0;
            id noteToken = [NSNotificationCenter.defaultCenter addObserverForName:SGImportedLRCDidChangeNotification object:nil queue:nil usingBlock:^(NSNotification *note) {
                importedNotes++;
            }];
            NSError *editError = nil;
            CHECK(SGLocalFileSaveEdit(localFile.uri, @{@"title": @"Edited Title", @"artist": @"Edited Artist"}, nil, NO, &editError), @"save local rename (%@)", editError);
            CHECK(importedNotes > 0, @"local edit reposts imported lyrics change");
            SGLyricsResult *edited = SGImportedLRCFor(localFile.uri, @"lrc-harness-old", @"Unknown Artist");
            CHECK(edited && [SGKaraokeLineText(edited.karaokeLines.firstObject) isEqualToString:@"Edited words"], @"imported LRC follows the edited local file names");
            NSString *lyricsKey = SGLocalFileLyricsKey(localFile.uri);
            CHECK(lyricsKey && ![lyricsKey isEqualToString:localFile.uri], @"rename produces a lyrics key");
            SGImportedLRCLink(lyricsKey, editedLRC);
            SGLyricsResult *byKey = SGImportedLRCFor(localFile.uri, nil, nil);
            CHECK(byKey && [SGKaraokeLineText(byKey.karaokeLines.firstObject) isEqualToString:@"Edited words"], @"link stored under the lyrics key resolves for the file");
            editError = nil;
            CHECK(SGLocalFileSaveEdit(localFile.uri, @{@"title": @"Third Title", @"artist": @"Edited Artist"}, nil, NO, &editError), @"second local rename (%@)", editError);
            NSString *secondKey = SGLocalFileLyricsKey(localFile.uri);
            CHECK(secondKey && ![secondKey isEqualToString:lyricsKey], @"second rename changes the lyrics key");
            SGLyricsResult *afterSecondRename = SGImportedLRCFor(localFile.uri, nil, nil);
            CHECK(afterSecondRename && [SGKaraokeLineText(afterSecondRename.karaokeLines.firstObject) isEqualToString:@"Edited words"], @"linked LRC survives a second local rename");
            [NSNotificationCenter.defaultCenter removeObserver:noteToken];
            SGImportedLRCUnlink(secondKey);
            SGLocalFileSaveEdit(localFile.uri, @{}, nil, NO, nil);
            SGDeleteImportedLRC(editedLRC);
            [[NSFileManager defaultManager] removeItemAtPath:wavPath error:nil];
            SGLocalLibraryReload();
        }

        // Untimed LRC and rejection paths.
        NSString *plain = @"[ti:Plain]\n[ar:Someone]\nJust one line\nAnd another\n";
        CHECK(SGImportLRC([NSURL fileURLWithPath:writeTemp(@"plain.lrc", plain)], nil, &error).length > 0, @"import plain LRC");
        SGLyricsResult *plainResult = SGImportedLRCFor(@"ffff", @"Plain", @"Someone");
        CHECK(plainResult && !plainResult.synced && plainResult.karaokeLines.count == 2, @"plain lines become untimed");
        CHECK(SGImportLRC([NSURL fileURLWithPath:writeTemp(@"bad.lrc", @"[ar:Nobody]\n")], nil, &error) == nil && error, @"file with no lyric lines refused");
        CHECK(SGImportLRC([NSURL fileURLWithPath:writeTemp(@"big.lrc", [@"" stringByPaddingToLength:1024 * 1024 + 10 withString:@"a" startingAtIndex:0])], nil, &error) == nil, @"over 1 MB refused");
        CHECK(SGImportLRC([NSURL fileURLWithPath:writeTemp(@"empty.lrc", @"")], nil, &error) == nil, @"empty refused");
        CHECK(SGImportLRC([NSURL fileURLWithPath:writeTemp(@"not.txt", @"[00:01.00]x\n")], nil, &error) == nil, @"non-.lrc refused");

        // Link, unlink, delete.
        SGImportedLRCLink(@"spotify:track:other", name2);
        CHECK(SGImportedLRCFor(@"spotify:track:other", nil, nil).karaokeLines.count == 1, @"link changes match");
        SGImportedLRCUnlink(@"spotify:track:other");
        CHECK(SGImportedLRCLinkedTo(@"spotify:track:other") == nil, @"unlink removes link");
        NSString *before = SGImportedLRCDetail(name);
        CHECK(before.length > 0, @"detail string (%@)", before);
        CHECK(SGDeleteImportedLRC(name3), @"delete file");
        CHECK(SGImportedLRCFor(@"spotify:local:Local%20Artist:Some%20Album:Local%20Song:180", nil, nil) == nil, @"deleted file no longer matches");

        // New imports keep the user's existing order otherwise.
        SGLyricsSetOrder(@[@"lrclib", @"musixmatch"]);
        SGImportedLRCLink(@"spotify:track:abc123", name);
        NSArray<NSString *> *wantOrder = @[SGImportedLRCKey, @"lrclib", @"musixmatch"];
        CHECK([SGLyricsOrder() isEqualToArray:wantOrder], @"order prepended without losing the rest (%@)", SGLyricsOrder());

        NSLog(@"LRC tests: %d failures", failures);
        return failures ? 1 : 0;
    }
}
