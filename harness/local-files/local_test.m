// Real Local Files harness: writes a real WAV and a real AAC/M4A into the simulator's Documents
// folder, scans them with LocalFiles.m, decodes and plays them with AVAudioPlayer, then checks
// URIs, search, edits, covers, import, notifications and the player command sent for playback.
#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <AVFoundation/AVFoundation.h>
#import "Shared/LocalFiles/LocalFiles.h"
#import "Shared/Player/PlayerControl.h"
#import "Shared/Player/PlayerState.h"

static int failures = 0;
#define CHECK(cond, ...) do { if (!(cond)) { failures++; NSLog(@"FAIL: " __VA_ARGS__); } else { NSLog(@"ok: " __VA_ARGS__); } } while (0)

#pragma mark - spotify player stand-in

static id sgTestPlayer;

id SGPlayerInstance(void) {
    return sgTestPlayer;
}

SPTPlayerState *SGPlayerState(void) {
    return nil;
}

@interface ESPContext : NSObject
@property (nonatomic, copy) NSString *uri;
@end
@implementation ESPContext
@end

@interface FakePlayer : NSObject
@property (nonatomic, strong) ESPContext *lastContext;
@property (nonatomic, copy) NSString *lastURI;
@property (nonatomic) BOOL gotNilOptions;
@end
@implementation FakePlayer
- (id)playContext:(id)context options:(id)options loggingParams:(id)params origin:(id)origin {
    self.lastContext = context;
    self.lastURI = [(ESPContext *)context uri];
    self.gotNilOptions = options == nil && params == nil && origin == nil;
    return nil;
}
@end

#pragma mark - helpers

static NSString *documentsPath(void) {
    return NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject;
}

static void removePrefixFiles(NSString *directory, NSString *prefix) {
    NSFileManager *fm = NSFileManager.defaultManager;
    for (NSString *name in [fm contentsOfDirectoryAtPath:directory error:nil]) {
        if (![name hasPrefix:prefix]) continue;
        [fm removeItemAtPath:[directory stringByAppendingPathComponent:name] error:nil];
    }
}

static NSArray<NSString *> *relativePaths(NSArray<SGLocalFile *> *files) {
    NSMutableArray<NSString *> *paths = [NSMutableArray array];
    for (SGLocalFile *file in files) [paths addObject:file.relativePath];
    return paths;
}

static SGLocalFile *fileNamed(NSArray<SGLocalFile *> *files, NSString *relative) {
    for (SGLocalFile *file in files) if ([file.relativePath isEqualToString:relative]) return file;
    return nil;
}

static SGLocalFile *fileForURI(NSString *uri) {
    for (SGLocalFile *file in SGLocalLibrary()) if ([file.uri isEqualToString:uri]) return file;
    return nil;
}

// Writes a real tone with AVAudioFile: 16-bit stereo WAV or AAC in an M4A container.
static BOOL writeTone(NSURL *url, double seconds, BOOL aac) {
    NSError *error = nil;
    NSDictionary *settings = aac
        ? @{AVFormatIDKey: @(kAudioFormatMPEG4AAC), AVSampleRateKey: @44100.0, AVNumberOfChannelsKey: @2, AVEncoderBitRateKey: @128000}
        : @{AVFormatIDKey: @(kAudioFormatLinearPCM), AVSampleRateKey: @44100.0, AVNumberOfChannelsKey: @2,
            AVLinearPCMBitDepthKey: @16, AVLinearPCMIsFloatKey: @NO, AVLinearPCMIsBigEndianKey: @NO, AVLinearPCMIsNonInterleavedKey: @NO};
    AVAudioFile *file = [[AVAudioFile alloc] initForWriting:url settings:settings commonFormat:AVAudioPCMFormatFloat32 interleaved:NO error:&error];
    if (!file) {
        NSLog(@"writeTone: could not open %@: %@", url.path, error);
        return NO;
    }
    AVAudioFrameCount chunk = 4096;
    AVAudioPCMBuffer *buffer = [[AVAudioPCMBuffer alloc] initWithPCMFormat:file.processingFormat frameCapacity:chunk];
    double sampleRate = file.processingFormat.sampleRate;
    NSUInteger total = (NSUInteger)(seconds * sampleRate);
    NSUInteger done = 0;
    while (done < total) {
        AVAudioFrameCount frames = (AVAudioFrameCount)MIN((NSUInteger)chunk, total - done);
        buffer.frameLength = frames;
        for (AVAudioChannelCount channel = 0; channel < buffer.format.channelCount; channel++) {
            float *samples = buffer.floatChannelData[channel];
            for (AVAudioFrameCount i = 0; i < frames; i++) {
                double t = (double)(done + i) / sampleRate;
                samples[i] = 0.25f * sinf((float)(2.0 * M_PI * (channel == 0 ? 440.0 : 660.0) * t));
            }
        }
        if (![file writeFromBuffer:buffer error:&error]) {
            NSLog(@"writeTone: write failed for %@: %@", url.path, error);
            return NO;
        }
        done += frames;
    }
    // Closing the file flushes the encoder trailer.
    file = nil;
    return YES;
}

static UIImage *makeImage(UIColor *color, CGFloat side) {
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat preferredFormat];
    format.scale = 1;
    return [[[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(side, side) format:format] imageWithActions:^(UIGraphicsImageRendererContext *context) {
        [color setFill];
        UIRectFill((CGRect){CGPointZero, CGSizeMake(side, side)});
    }];
}

// Exports the WAV as an M4A carrying real iTunes tags and an embedded JPEG cover.
static BOOL writeTaggedM4A(NSURL *source, NSURL *dest, NSData *artwork) {
    AVURLAsset *asset = [AVURLAsset URLAssetWithURL:source options:nil];
    AVAssetExportSession *session = [[AVAssetExportSession alloc] initWithAsset:asset presetName:AVAssetExportPresetAppleM4A];
    if (!session) return NO;
    session.outputURL = dest;
    session.outputFileType = AVFileTypeAppleM4A;
    NSMutableArray<AVMetadataItem *> *metadata = [NSMutableArray array];
    NSArray<NSArray *> *fields = @[@[@"Tagged Title", AVMetadataCommonKeyTitle],
                                   @[@"Tagged Artist", AVMetadataCommonKeyArtist],
                                   @[@"Tagged Album", AVMetadataCommonKeyAlbumName]];
    for (NSArray *field in fields) {
        AVMutableMetadataItem *item = [AVMutableMetadataItem metadataItem];
        item.keySpace = AVMetadataKeySpaceCommon;
        item.key = field[1];
        item.value = field[0];
        [metadata addObject:item];
    }
    if (artwork.length) {
        AVMutableMetadataItem *cover = [AVMutableMetadataItem metadataItem];
        cover.keySpace = AVMetadataKeySpaceCommon;
        cover.key = AVMetadataCommonKeyArtwork;
        cover.value = artwork;
        [metadata addObject:cover];
    }
    session.metadata = metadata;
    [session exportAsynchronouslyWithCompletionHandler:^{}];
    NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:10];
    while ((session.status == AVAssetExportSessionStatusWaiting || session.status == AVAssetExportSessionStatusExporting) && deadline.timeIntervalSinceNow > 0) {
        [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.05]];
    }
    if (session.status != AVAssetExportSessionStatusCompleted) {
        NSLog(@"writeTaggedM4A: export status %ld error %@", (long)session.status, session.error);
        return NO;
    }
    return [NSFileManager.defaultManager fileExistsAtPath:dest.path];
}

int main(void) {
    @autoreleasepool {
        NSFileManager *fm = NSFileManager.defaultManager;
        NSString *docs = documentsPath();
        NSString *prefix = @"lf-test-";
        NSLog(@"Documents: %@", docs);
        removePrefixFiles(docs, prefix);
        [fm removeItemAtPath:[docs stringByAppendingPathComponent:@".lf-test-hidden.wav"] error:nil];
        [fm removeItemAtPath:[docs stringByAppendingPathComponent:@"_lf-test-temp.wav"] error:nil];
        [fm removeItemAtPath:[docs stringByAppendingPathComponent:@"spoti.pw/lf-test-ignored.wav"] error:nil];
        [NSUserDefaults.standardUserDefaults removeObjectForKey:SGKeyLocalFilesEdits];

        // Keep a tally of the notifications the module posts.
        __block int filesChanged = 0, editsChanged = 0;
        __block NSString *observedEditURI = nil;
        [NSNotificationCenter.defaultCenter addObserverForName:SGLocalFilesDidChangeNotification object:nil queue:nil usingBlock:^(NSNotification *note) {
            filesChanged++;
        }];
        [NSNotificationCenter.defaultCenter addObserverForName:SGLocalFileEditsDidChangeNotification object:nil queue:nil usingBlock:^(NSNotification *note) {
            editsChanged++;
            observedEditURI = note.object;
        }];

        // Real audio files: WAV at the root, AAC/M4A in a subfolder, plus files scanning must skip.
        NSURL *wavURL = [NSURL fileURLWithPath:[docs stringByAppendingPathComponent:@"lf-test-tone.wav"]];
        NSURL *subURL = [NSURL fileURLWithPath:[docs stringByAppendingPathComponent:@"lf-test-sub"]];
        [fm createDirectoryAtURL:subURL withIntermediateDirectories:YES attributes:nil error:nil];
        NSURL *m4aURL = [subURL URLByAppendingPathComponent:@"lf-test-aac.m4a"];
        CHECK(writeTone(wavURL, 2.0, NO), @"wrote real WAV");
        CHECK(writeTone(m4aURL, 1.5, YES), @"wrote real AAC/M4A");
        CHECK([fm fileExistsAtPath:wavURL.path] && [fm fileExistsAtPath:m4aURL.path], @"audio files exist");
        NSURL *taggedURL = [NSURL fileURLWithPath:[docs stringByAppendingPathComponent:@"lf-test-tagged.m4a"]];
        BOOL tagged = writeTaggedM4A(wavURL, taggedURL, UIImageJPEGRepresentation(makeImage(UIColor.greenColor, 96), 0.9));
        NSLog(@"tagged M4A export: %@", tagged ? @"ok" : @"unavailable");

        [fm copyItemAtPath:wavURL.path toPath:[docs stringByAppendingPathComponent:@".lf-test-hidden.wav"] error:nil];
        [fm copyItemAtPath:wavURL.path toPath:[docs stringByAppendingPathComponent:@"_lf-test-temp.wav"] error:nil];
        [fm createDirectoryAtPath:[docs stringByAppendingPathComponent:@"spoti.pw"] withIntermediateDirectories:YES attributes:nil error:nil];
        [fm copyItemAtPath:wavURL.path toPath:[docs stringByAppendingPathComponent:@"spoti.pw/lf-test-ignored.wav"] error:nil];
        [@"not audio" writeToFile:[docs stringByAppendingPathComponent:@"lf-test-notes.txt"] atomically:YES encoding:NSUTF8StringEncoding error:nil];
        [@"not audio" writeToFile:[docs stringByAppendingPathComponent:@"lf-test-garbage.wav"] atomically:YES encoding:NSUTF8StringEncoding error:nil];

        NSArray<SGLocalFile *> *all = SGLocalScanDocuments();
        NSArray<NSString *> *paths = relativePaths(all);
        NSLog(@"scanned: %@", paths);
        SGLocalFile *wav = fileNamed(all, @"lf-test-tone.wav");
        SGLocalFile *m4a = fileNamed(all, @"lf-test-sub/lf-test-aac.m4a");
        CHECK(wav != nil, @"scanner found the real WAV");
        CHECK(m4a != nil, @"scanner found the real M4A in a subfolder");
        SGLocalFile *taggedFile = fileNamed(all, @"lf-test-tagged.m4a");
        if (tagged) {
            CHECK(taggedFile != nil, @"scanner found the tagged M4A");
            CHECK([taggedFile.title isEqualToString:@"Tagged Title"], @"title read from M4A tags (%@)", taggedFile.title);
            CHECK([taggedFile.artist isEqualToString:@"Tagged Artist"], @"artist read from M4A tags (%@)", taggedFile.artist);
            CHECK([taggedFile.album isEqualToString:@"Tagged Album"], @"album read from M4A tags (%@)", taggedFile.album);
            CHECK([taggedFile.uri isEqualToString:@"spotify:local:Tagged+Artist:Tagged+Album:Tagged+Title:2"], @"tagged M4A URI (%@)", taggedFile.uri);
            CHECK(taggedFile.artwork != nil && taggedFile.artwork.size.width > 0, @"embedded artwork read from M4A tags (%@)", NSStringFromCGSize(taggedFile.artwork.size));
            CHECK(taggedFile.displayArtwork != nil, @"display artwork falls back to embedded artwork");
        }
        CHECK(![paths containsObject:@".lf-test-hidden.wav"], @"dot file skipped");
        CHECK(![paths containsObject:@"_lf-test-temp.wav"], @"underscore file skipped");
        CHECK(![paths containsObject:@"spoti.pw/lf-test-ignored.wav"], @"spoti.pw folder skipped");
        CHECK(![paths containsObject:@"lf-test-notes.txt"], @"txt skipped");
        if (wav) {
            CHECK([wav.title isEqualToString:@"lf-test-tone"], @"WAV title falls back to filename (%@)", wav.title);
            CHECK([wav.artist isEqualToString:@"Unknown Artist"], @"WAV artist fallback (%@)", wav.artist);
            CHECK(wav.album.length == 0, @"WAV album empty (%@)", wav.album);
            CHECK(wav.duration > 1.8 && wav.duration < 2.3, @"WAV duration read from file (%.2f)", wav.duration);
            CHECK([wav.uri hasPrefix:@"spotify:local:Unknown+Artist::lf-test-tone:2"], @"WAV local URI (%@)", wav.uri);
            NSDictionary *tags = SGLocalFileTags(wav.uri);
            CHECK([tags[@"title"] isEqualToString:@"lf-test-tone"] && [tags[@"artist"] isEqualToString:@"Unknown Artist"]
                  && [tags[@"seconds"] integerValue] == 2, @"WAV URI tags round trip (%@)", tags);
            CHECK(fileForURI(wav.uri) == wav || [fileForURI(wav.uri).path isEqualToString:wav.path], @"lookup by URI");
        }
        if (m4a) {
            CHECK([m4a.title isEqualToString:@"lf-test-aac"], @"M4A title from filename (%@)", m4a.title);
            CHECK(m4a.duration > 1.2 && m4a.duration < 1.9, @"M4A duration read from file (%.2f)", m4a.duration);
            CHECK([m4a.relativePath isEqualToString:@"lf-test-sub/lf-test-aac.m4a"], @"M4A relative path (%@)", m4a.relativePath);
        }

        // The decoded files really play through AVFoundation, not just look right in the index.
        for (SGLocalFile *file in @[wav ?: [SGLocalFile new], m4a ?: [SGLocalFile new]]) {
            if (!file.path.length) continue;
            NSError *playError = nil;
            AVAudioPlayer *player = [[AVAudioPlayer alloc] initWithContentsOfURL:[NSURL fileURLWithPath:file.path] error:&playError];
            CHECK(player != nil, @"AVAudioPlayer opens %@ (%@)", file.path.lastPathComponent, playError);
            if (!player) continue;
            CHECK(player.duration > 1.0, @"AVAudioPlayer duration %.2f for %@", player.duration, file.path.lastPathComponent);
            CHECK([player prepareToPlay], @"AVAudioPlayer prepares %@", file.path.lastPathComponent);
            CHECK([player play], @"AVAudioPlayer plays %@", file.path.lastPathComponent);
            [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.3]];
            CHECK(player.currentTime > 0.05, @"playback advanced %.2f s for %@", player.currentTime, file.path.lastPathComponent);
            [player stop];
        }

        // URI encoding with spaces and reserved characters round-trips.
        NSString *special = SGLocalFileURI(@"Beyoncé & Co", @"Album: Deluxe", @"Song #1 + More", 245.4);
        NSLog(@"special URI: %@", special);
        CHECK([special containsString:@"+"], @"spaces become plus (%@)", special);
        CHECK(![[special substringFromIndex:@"spotify:local:".length] containsString:@"#"] || [special containsString:@"%23"], @"hash is escaped");
        NSDictionary *specialTags = SGLocalFileTags(special);
        CHECK([specialTags[@"artist"] isEqualToString:@"Beyoncé & Co"], @"unicode artist round trip (%@)", specialTags[@"artist"]);
        CHECK([specialTags[@"title"] isEqualToString:@"Song #1 + More"], @"title with # and + round trip (%@)", specialTags[@"title"]);
        CHECK([specialTags[@"album"] isEqualToString:@"Album: Deluxe"], @"colon album round trip (%@)", specialTags[@"album"]);
        CHECK([specialTags[@"seconds"] integerValue] == 245, @"rounded seconds (%@)", specialTags[@"seconds"]);
        CHECK(SGLocalFileTags(@"spotify:local:Local%20Artist:Some%20Album:Local%20Song:180") != nil, @"percent-encoded URI also decodes");
        CHECK(!SGLocalFileIs(@"spotify:track:abc"), @"track URI is not local");
        CHECK(SGLocalFileTags(@"spotify:track:abc") == nil, @"non-local tags nil");

        // Search is case- and diacritic-insensitive over names and filename.
        NSArray<SGLocalFile *> *hits = SGLocalSearchFiles(all, @"LF-TEST");
        CHECK([relativePaths(hits) containsObject:@"lf-test-tone.wav"] && [relativePaths(hits) containsObject:@"lf-test-sub/lf-test-aac.m4a"], @"search finds both tests");
        CHECK(SGLocalSearchFiles(all, @"aac").count >= 1, @"search matches filename");
        CHECK(SGLocalSearchFiles(all, @"zzzz-no-match").count == 0, @"search misses unknown");

        // Edits: names + cover, rename key, cover replacement, cover keep, reset.
        CHECK(wav != nil, @"have WAV for edits");
        if (wav) {
            NSString *uri = wav.uri;
            UIImage *cover1 = makeImage(UIColor.redColor, 64);
            UIImage *cover2 = makeImage(UIColor.blueColor, 80);
            NSError *editError = nil;
            int beforeEdits = editsChanged;
            NSDictionary *names = @{@"title": @"  Edited Title  ", @"artist": @"Edited Artist", @"album": @"Edited Album"};
            CHECK(SGLocalFileSaveEdit(uri, names, cover1, NO, &editError), @"save names and cover (%@)", editError);
            NSDictionary *edit1 = SGLocalFileEditFor(uri);
            CHECK([edit1[@"title"] isEqualToString:@"Edited Title"] && [edit1[@"artist"] isEqualToString:@"Edited Artist"]
                  && [edit1[@"album"] isEqualToString:@"Edited Album"], @"stored trimmed names (%@)", edit1);
            CHECK([edit1[@"number"] isKindOfClass:NSNumber.class], @"rename gets a lyric number");
            NSString *key1 = SGLocalFileLyricsKey(uri);
            CHECK([key1 hasPrefix:[uri stringByAppendingString:@"#"]] && key1.length > uri.length + 1, @"lyrics key has suffix (%@)", key1);
            NSDictionary *keyInfo = SGLocalFileInfo(key1);
            CHECK([keyInfo[@"title"] isEqualToString:@"Edited Title"] && [keyInfo[@"seconds"] integerValue] == 2, @"lyrics key reads back info (%@)", keyInfo);
            NSDictionary *info = SGLocalFileInfo(uri);
            CHECK([info[@"title"] isEqualToString:@"Edited Title"] && [info[@"artist"] isEqualToString:@"Edited Artist"]
                  && [info[@"album"] isEqualToString:@"Edited Album"] && [info[@"seconds"] integerValue] == 2, @"info overlays edits (%@)", info);
            CHECK([wav.displayTitle isEqualToString:@"Edited Title"] && [wav.displayArtist isEqualToString:@"Edited Artist"]
                  && [wav.displayAlbum isEqualToString:@"Edited Album"], @"file display names use edits");
            CHECK(wav.displayArtwork != nil, @"display cover is available");
            NSString *coverPath1 = SGLocalCoverPath(edit1);
            CHECK(coverPath1.length && [fm fileExistsAtPath:coverPath1], @"cover file written (%@)", coverPath1);
            CHECK([coverPath1 hasPrefix:SGLocalCoversDirectory()], @"cover lives in the covers directory");
            NSString *coverURL = SGLocalFileCoverURL(coverPath1);
            CHECK([coverURL hasPrefix:@"spotify:localfileimage:"], @"cover URL prefix (%@)", coverURL);
            CHECK([SGLocalFileCoverPathFromURL(coverURL) isEqualToString:coverPath1], @"cover URL round trips");
            CHECK(SGLocalFileCoverPathFromURL(SGLocalFileCoverURL(@"/tmp/elsewhere.jpg")) == nil, @"foreign cover path refused");
            CHECK(SGLocalFileCoverPathFromURL([@"spotify:localfileimage:" stringByAppendingString:
                  [[SGLocalCoversDirectory() stringByAppendingPathComponent:@"../escape.jpg"] stringByAddingPercentEncodingWithAllowedCharacters:NSCharacterSet.URLPathAllowedCharacterSet]]) == nil, @"traversal refused");
            CHECK(editsChanged > beforeEdits, @"save posts edit note (%d)", editsChanged);
            CHECK([observedEditURI isEqualToString:uri], @"edit note carries the URI (%@)", observedEditURI);
            NSArray<NSString *> *foundEdited = relativePaths(SGLocalSearchFiles(all, @"edited album"));
            CHECK([foundEdited containsObject:@"lf-test-tone.wav"], @"search uses edited album (%@)", foundEdited);

            // Same edited names with a new cover: number stays, old cover file goes.
            editError = nil;
            CHECK(SGLocalFileSaveEdit(uri, @{@"title": @"Edited Title", @"artist": @"Edited Artist", @"album": @"Edited Album"}, cover2, NO, &editError), @"replace cover (%@)", editError);
            NSDictionary *edit2 = SGLocalFileEditFor(uri);
            CHECK([edit2[@"number"] isEqual:edit1[@"number"]], @"cover change keeps lyric number");
            NSString *coverPath2 = SGLocalCoverPath(edit2);
            CHECK(coverPath2.length && ![coverPath2 isEqualToString:coverPath1] && [fm fileExistsAtPath:coverPath2], @"new cover written");
            CHECK(![fm fileExistsAtPath:coverPath1], @"old cover deleted");

            // Keeping the cover leaves it in place when the same names are saved again.
            editError = nil;
            CHECK(SGLocalFileSaveEdit(uri, @{@"title": @"Edited Title", @"artist": @"Edited Artist", @"album": @"Edited Album"}, nil, YES, &editError), @"save names with kept cover (%@)", editError);
            NSDictionary *edit3 = SGLocalFileEditFor(uri);
            CHECK([SGLocalCoverPath(edit3) isEqualToString:coverPath2] && [edit3[@"number"] isEqual:edit1[@"number"]], @"kept cover and number (%@)", edit3);

            // A rename-only edit moves the lyric number; the old cover is removed when keepCover is NO.
            editError = nil;
            CHECK(SGLocalFileSaveEdit(uri, @{@"title": @"Second Name"}, nil, NO, &editError), @"rename without cover (%@)", editError);
            NSDictionary *edit4 = SGLocalFileEditFor(uri);
            CHECK(!edit4[@"number"] || ![edit4[@"number"] isEqual:edit1[@"number"]], @"rename gets a new lyric number");
            CHECK(![fm fileExistsAtPath:coverPath2], @"dropped cover file deleted");

            // Back to the file's own names and no cover removes the edit.
            editError = nil;
            CHECK(SGLocalFileSaveEdit(uri, @{@"title": wav.title, @"artist": wav.artist, @"album": @""}, nil, NO, &editError), @"reset to own tags (%@)", editError);
            CHECK(SGLocalFileEditFor(uri) == nil, @"reset edit is removed");
            CHECK([SGLocalFileLyricsKey(uri) isEqualToString:uri], @"lyrics key returns to the URI");
            CHECK(wav.displayTitle.length > 0 && ![wav.displayTitle isEqualToString:@"Second Name"], @"display returns to own tag");
            CHECK(wav.displayArtwork == nil, @"display cover cleared with the edit");

            // Error paths.
            editError = nil;
            CHECK(!SGLocalFileSaveEdit(@"spotify:track:abc", names, nil, NO, &editError) && editError, @"non-local edit refused (%@)", editError);
            editError = nil;
            CHECK(!SGLocalFileSaveEdit(uri, names, [UIImage new], NO, &editError) && editError, @"empty cover image refused (%@)", editError);
            CHECK(SGLocalFileEditFor(uri) == nil, @"failed save left no edit");

            // Clearing covers drops only the cover from an edit.
            UIImage *coverForClear = makeImage(UIColor.redColor, 64);
            editError = nil;
            CHECK(SGLocalFileSaveEdit(uri, names, coverForClear, NO, &editError), @"save edit with cover for clear (%@)", editError);
            NSString *keptKey = SGLocalFileLyricsKey(uri);
            CHECK(SGLocalCoversDirectory().length > 0 && [fm fileExistsAtPath:SGLocalCoversDirectory()], @"covers folder exists before clear");
            beforeEdits = editsChanged;
            SGLocalClearCovers();
            NSDictionary *afterClear = SGLocalFileEditFor(uri);
            CHECK([afterClear[@"title"] isEqualToString:@"Edited Title"] && [afterClear[@"artist"] isEqualToString:@"Edited Artist"]
                  && [afterClear[@"album"] isEqualToString:@"Edited Album"] && !afterClear[@"cover"], @"clear keeps names, drops cover (%@)", afterClear);
            CHECK(![fm fileExistsAtPath:SGLocalCoversDirectory()], @"clear removes covers folder");
            CHECK([SGLocalFileLyricsKey(uri) isEqualToString:keptKey], @"clear covers keeps lyrics key");
            CHECK(editsChanged > beforeEdits, @"clear covers posts edit note");
            CHECK(SGLocalFileSaveEdit(uri, @{}, nil, NO, &editError), @"remove clear-test edit (%@)", editError);
            CHECK(SGLocalFileEditFor(uri) == nil, @"clear-test edit removed");
        }

        // Import copies real files into Documents under unique names, then reloads.
        NSString *tmp = NSTemporaryDirectory();
        NSURL *importSource = [NSURL fileURLWithPath:[tmp stringByAppendingPathComponent:@"lf-test-import.wav"]];
        removePrefixFiles(tmp, prefix);
        CHECK(writeTone(importSource, 1.0, NO), @"wrote import source WAV");
        NSError *importError = nil;
        int beforeFiles = filesChanged;
        CHECK(SGLocalImportURLs(@[importSource], &importError), @"import copies WAV (%@)", importError);
        NSString *copiedPath = [docs stringByAppendingPathComponent:@"lf-test-import.wav"];
        CHECK([fm fileExistsAtPath:copiedPath], @"imported file is in Documents root (%@)", relativePaths(SGLocalLibrary()));
        CHECK([relativePaths(SGLocalLibrary()) containsObject:@"lf-test-import.wav"], @"library refreshed after import");
        CHECK(filesChanged > beforeFiles, @"import posts files-changed note");
        CHECK(SGLocalImportURLs(@[importSource], &importError), @"second import succeeds (%@)", importError);
        CHECK([fm fileExistsAtPath:[docs stringByAppendingPathComponent:@"lf-test-import 2.wav"]], @"second import gets a unique name");
        importError = nil;
        CHECK(!SGLocalImportURLs(@[], &importError) && importError, @"empty import refused (%@)", importError);
        NSURL *textURL = [NSURL fileURLWithPath:[tmp stringByAppendingPathComponent:@"lf-test-import.txt"]];
        [@"x" writeToFile:textURL.path atomically:YES encoding:NSUTF8StringEncoding error:nil];
        importError = nil;
        CHECK(!SGLocalImportURLs(@[textURL], &importError) && importError, @"non-audio import refused (%@)", importError);
        [fm removeItemAtPath:textURL.path error:nil];
        [fm removeItemAtPath:importSource.path error:nil];

        // Playback sends the local URI through the player's context command.
        SGLocalFile *freshWAV = fileForURI(wav.uri);
        FakePlayer *player = [FakePlayer new];
        sgTestPlayer = player;
        CHECK(SGLocalPlayFile(freshWAV ?: wav), @"play command accepted");
        CHECK([player.lastURI isEqualToString:wav.uri], @"player got the local URI (%@)", player.lastURI);
        CHECK(player.gotNilOptions, @"context options and origin were nil");
        sgTestPlayer = nil;
        CHECK(!SGLocalPlayFile(wav), @"play returns NO without a player");

        // Simulated reload posts the library note.
        beforeFiles = filesChanged;
        SGLocalLibraryReload();
        CHECK(filesChanged > beforeFiles, @"reload posts files-changed note");

        // Clean up test files and settings.
        removePrefixFiles(docs, prefix);
        [fm removeItemAtPath:[docs stringByAppendingPathComponent:@".lf-test-hidden.wav"] error:nil];
        [fm removeItemAtPath:[docs stringByAppendingPathComponent:@"_lf-test-temp.wav"] error:nil];
        [fm removeItemAtPath:[docs stringByAppendingPathComponent:@"spoti.pw/lf-test-ignored.wav"] error:nil];
        [NSUserDefaults.standardUserDefaults removeObjectForKey:SGKeyLocalFilesEdits];
        SGLocalClearCovers();

        NSLog(@"Local Files tests: %d failures", failures);
        return failures ? 1 : 0;
    }
}
