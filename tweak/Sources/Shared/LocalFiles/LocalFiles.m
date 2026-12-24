// LocalFiles.h says what is kept and why. This file holds the library scan (AVFoundation reads the
// tags, length and embedded picture of each file), the edits laid over those tags, the cover store
// and the import copy. The files themselves are never changed.
#import <AVFoundation/AVFoundation.h>
#import <ImageIO/ImageIO.h>
#import <os/lock.h>
#import "Core/SGCore.h"
#import "Shared/Player/PlayerControl.h"
#import "LocalFiles.h"

NSNotificationName const SGLocalFilesDidChangeNotification = @"spotifyglass.localFiles.didChange";
NSNotificationName const SGLocalFileEditsDidChangeNotification = @"spotifyglass.localFiles.editsDidChange";

static NSString *const kLocalPrefix = @"spotify:local:";
static NSString *const kCoverPrefix = @"spotify:localfileimage:";
static const CGFloat kCoverSide = 1200;
static const NSUInteger kMaxScanWait = 2;

#pragma mark - helpers

static void postOnMain(NSNotificationName name, id object) {
    void (^post)(void) = ^{ [NSNotificationCenter.defaultCenter postNotificationName:name object:object]; };
    if (NSThread.isMainThread) post();
    else dispatch_async(dispatch_get_main_queue(), post);
}

static NSError *localError(NSInteger code, NSString *message) {
    return [NSError errorWithDomain:@"spotifyglass.localFiles" code:code userInfo:@{NSLocalizedDescriptionKey: message}];
}

static NSString *trimmed(NSString *text) {
    return [text isKindOfClass:NSString.class] ? [text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet] : nil;
}

// A bare URI, with any "#number" lyrics suffix taken off. nil for anything but a local file.
static NSString *baseURI(NSString *uri) {
    if (![uri isKindOfClass:NSString.class] || ![uri hasPrefix:kLocalPrefix]) return nil;
    NSRange hash = [uri rangeOfString:@"#" options:NSBackwardsSearch];
    return hash.location == NSNotFound ? uri : [uri substringToIndex:hash.location];
}

#pragma mark - URI parts

NSString *SGLocalFileDocumentsPath(void) {
    static NSString *path;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        path = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject ?: @"";
    });
    return path;
}

NSArray<NSString *> *SGLocalAudioExtensions(void) {
    return @[@"mp3", @"m4a", @"flac", @"wav", @"aac", @"alac", @"ogg"];
}

BOOL SGLocalFileIs(NSString *uri) {
    return [uri isKindOfClass:NSString.class] && [uri hasPrefix:kLocalPrefix];
}

NSString *SGLocalFileEncodePart(NSString *text) {
    if (![text isKindOfClass:NSString.class] || !text.length) return @"";
    static NSCharacterSet *allowed;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        NSMutableCharacterSet *set = [NSCharacterSet.URLQueryAllowedCharacterSet mutableCopy];
        // ':' separates the URI's parts, '#' starts a lyrics key, '+' is our space, '%' escapes, and
        // the query separators have no meaning in a path part.
        [set removeCharactersInString:@":#+%&?=/"];
        allowed = [set copy];
    });
    NSString *escaped = [text stringByAddingPercentEncodingWithAllowedCharacters:allowed] ?: @"";
    return [escaped stringByReplacingOccurrencesOfString:@"%20" withString:@"+"];
}

static NSString *decodePart(NSString *part) {
    if (![part isKindOfClass:NSString.class] || !part.length) return @"";
    NSString *spaced = [part stringByReplacingOccurrencesOfString:@"+" withString:@" "];
    return spaced.stringByRemovingPercentEncoding ?: spaced;
}

NSString *SGLocalFileURI(NSString *artist, NSString *album, NSString *title, NSTimeInterval duration) {
    long seconds = duration > 0 && isfinite(duration) ? MAX(1, lround(duration)) : 0;
    return [NSString stringWithFormat:@"%@%@:%@:%@:%ld", kLocalPrefix,
            SGLocalFileEncodePart(artist), SGLocalFileEncodePart(album), SGLocalFileEncodePart(title), seconds];
}

NSDictionary<NSString *, id> *SGLocalFileTags(NSString *uri) {
    NSString *base = baseURI(uri);
    if (!base) return nil;
    NSArray<NSString *> *parts = [[base substringFromIndex:kLocalPrefix.length] componentsSeparatedByString:@":"];
    if (parts.count != 4) return nil;
    NSMutableDictionary<NSString *, id> *tags = [NSMutableDictionary dictionary];
    NSString *artist = decodePart(parts[0]), *album = decodePart(parts[1]), *title = decodePart(parts[2]);
    if (title.length) tags[@"title"] = title;
    if (artist.length) tags[@"artist"] = artist;
    if (album.length) tags[@"album"] = album;
    tags[@"seconds"] = @(MAX(parts[3].integerValue, 0));
    return [tags copy];
}

#pragma mark - edits

static NSDictionary<NSString *, NSDictionary *> *sg_edits;
static os_unfair_lock sg_editsLock = OS_UNFAIR_LOCK_INIT;
static dispatch_once_t sg_editsOnce;

static NSDictionary<NSString *, NSDictionary *> *editsSnapshot(void) {
    dispatch_once(&sg_editsOnce, ^{
        id stored = [NSUserDefaults.standardUserDefaults dictionaryForKey:SGKeyLocalFilesEdits];
        os_unfair_lock_lock(&sg_editsLock);
        sg_edits = [stored isKindOfClass:NSDictionary.class] ? [stored copy] : @{};
        os_unfair_lock_unlock(&sg_editsLock);
    });
    os_unfair_lock_lock(&sg_editsLock);
    NSDictionary *copy = sg_edits;
    os_unfair_lock_unlock(&sg_editsLock);
    return copy;
}

static void storeEdits(NSDictionary<NSString *, NSDictionary *> *edits) {
    // Make sure the one-time load has happened before replacing the table.
    (void)editsSnapshot();
    os_unfair_lock_lock(&sg_editsLock);
    sg_edits = [edits copy];
    os_unfair_lock_unlock(&sg_editsLock);
    NSUserDefaults *store = NSUserDefaults.standardUserDefaults;
    if (edits.count) [store setObject:edits forKey:SGKeyLocalFilesEdits];
    else [store removeObjectForKey:SGKeyLocalFilesEdits];
}

NSDictionary<NSString *, id> *SGLocalFileEditFor(NSString *uri) {
    NSString *base = baseURI(uri);
    if (!base) return nil;
    id edit = editsSnapshot()[base];
    return [edit isKindOfClass:NSDictionary.class] ? [edit copy] : nil;
}

NSDictionary<NSString *, id> *SGLocalFileInfo(NSString *uri) {
    NSDictionary *tags = SGLocalFileTags(uri);
    if (!tags) return nil;
    NSDictionary *edit = SGLocalFileEditFor(uri);
    if (!edit.count) return tags;
    NSMutableDictionary<NSString *, id> *info = [tags mutableCopy];
    for (NSString *field in @[@"title", @"artist", @"album"]) {
        NSString *value = edit[field];
        if ([value isKindOfClass:NSString.class] && value.length) info[field] = value;
    }
    return [info copy];
}

NSString *SGLocalFileLyricsKey(NSString *uri) {
    NSString *base = baseURI(uri);
    if (!base) return nil;
    id number = SGLocalFileEditFor(base)[@"number"];
    if (!number) return base;
    return [NSString stringWithFormat:@"%@#%@", base, [number isKindOfClass:NSNumber.class] ? [(NSNumber *)number stringValue] : [number description]];
}

NSString *SGLocalCoversDirectory(void) {
    static NSString *directory;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        // Application Support, not Documents: Documents is scanned as music and shown in Files.
        NSString *support = NSSearchPathForDirectoriesInDomains(NSApplicationSupportDirectory, NSUserDomainMask, YES).firstObject ?: @"";
        directory = [support stringByAppendingPathComponent:@"spoti.pw/Local file covers"];
    });
    return directory;
}

static NSString *coverName(NSDictionary *edit) {
    id value = edit[@"cover"];
    if (![value isKindOfClass:NSString.class]) return nil;
    NSString *name = value;
    if (!name.length || [name isEqualToString:@"."] || [name isEqualToString:@".."] || name.pathComponents.count != 1) return nil;
    return name;
}

NSString *SGLocalCoverPath(NSDictionary<NSString *, id> *edit) {
    NSString *name = coverName(edit);
    return name ? [SGLocalCoversDirectory() stringByAppendingPathComponent:name] : nil;
}

static UIImage *resizedCover(UIImage *image) {
    if (![image isKindOfClass:UIImage.class] || image.size.width <= 0 || image.size.height <= 0) return nil;
    CGFloat factor = MIN(1, kCoverSide / MAX(image.size.width, image.size.height));
    CGSize size = CGSizeMake(MAX(1, round(image.size.width * factor)), MAX(1, round(image.size.height * factor)));
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat preferredFormat];
    format.scale = 1;
    format.opaque = YES;
    return [[[UIGraphicsImageRenderer alloc] initWithSize:size format:format] imageWithActions:^(UIGraphicsImageRendererContext *context) {
        [image drawInRect:(CGRect){CGPointZero, size}];
    }];
}

static NSString *writeCover(UIImage *image, NSError **error) {
    UIImage *drawn = resizedCover(image);
    NSData *data = drawn ? UIImageJPEGRepresentation(drawn, 0.9) : nil;
    if (!data.length) {
        if (error) *error = localError(2, @"The selected cover image could not be read.");
        return nil;
    }
    NSString *directory = SGLocalCoversDirectory();
    NSError *folderError = nil;
    if (![NSFileManager.defaultManager createDirectoryAtPath:directory withIntermediateDirectories:YES attributes:nil error:&folderError]) {
        if (error) *error = folderError ?: localError(3, @"The cover folder could not be made.");
        return nil;
    }
    NSString *name = [NSUUID.UUID.UUIDString stringByAppendingPathExtension:@"jpg"];
    NSError *writeError = nil;
    if (![data writeToFile:[directory stringByAppendingPathComponent:name] options:NSDataWritingAtomic error:&writeError]) {
        if (error) *error = writeError ?: localError(4, @"The cover image could not be saved.");
        return nil;
    }
    return name;
}

BOOL SGLocalFileSaveEdit(NSString *uri, NSDictionary<NSString *, NSString *> *names, UIImage *cover, BOOL keepCover, NSError **error) {
    NSString *base = baseURI(uri);
    NSDictionary *tags = base ? SGLocalFileTags(base) : nil;
    if (!tags) {
        if (error) *error = localError(1, @"That item is not one of your local files.");
        return NO;
    }
    NSDictionary *old = SGLocalFileEditFor(base) ?: @{};
    NSMutableDictionary<NSString *, id> *edit = [NSMutableDictionary dictionary];
    for (NSString *field in @[@"title", @"artist", @"album"]) {
        NSString *value = trimmed(names[field]);
        if (!value.length) continue;
        NSString *own = tags[field];
        if (![value isEqualToString:(own ?: @"")]) edit[field] = value;
    }

    NSString *oldName = coverName(old);
    NSString *oldPath = SGLocalCoverPath(old);
    NSString *newName = nil;
    if (cover) {
        newName = writeCover(cover, error);
        if (!newName) return NO;
        edit[@"cover"] = newName;
    } else if (keepCover && oldName) {
        edit[@"cover"] = oldName;
    }
    if (oldPath && ![oldName isEqualToString:newName]) [NSFileManager.defaultManager removeItemAtPath:oldPath error:nil];

    // The lyrics key changes only when a name does; a fresh number keeps two renames apart.
    BOOL named = edit[@"title"] || edit[@"artist"] || edit[@"album"];
    BOOL renamed = NO;
    for (NSString *field in @[@"title", @"artist", @"album"]) {
        id was = old[field], now = edit[field];
        if (!(was == now || [was isEqual:now])) renamed = YES;
    }
    if (named) {
        NSNumber *oldNumber = [old[@"number"] isKindOfClass:NSNumber.class] ? old[@"number"] : nil;
        if (renamed || !oldNumber) {
            long long stamp = (long long)(NSDate.date.timeIntervalSince1970 * 1000);
            if (oldNumber && stamp <= oldNumber.longLongValue) stamp = oldNumber.longLongValue + 1;
            edit[@"number"] = @(stamp);
        } else {
            edit[@"number"] = oldNumber;
        }
    }

    NSMutableDictionary<NSString *, NSDictionary *> *edits = [editsSnapshot() mutableCopy];
    if (edit.count) edits[base] = [edit copy];
    else [edits removeObjectForKey:base];
    storeEdits(edits);
    SGLog(@"local files: %@ %@", base, edit.count ? [NSString stringWithFormat:@"edited %@", edit] : @"back to its own tags");
    postOnMain(SGLocalFileEditsDidChangeNotification, base);
    return YES;
}

void SGLocalClearCovers(void) {
    NSFileManager *fm = NSFileManager.defaultManager;
    if ([fm fileExistsAtPath:SGLocalCoversDirectory()]) [fm removeItemAtPath:SGLocalCoversDirectory() error:nil];
    NSMutableDictionary<NSString *, NSDictionary *> *edits = [editsSnapshot() mutableCopy];
    NSMutableArray<NSString *> *changed = [NSMutableArray array];
    for (NSString *uri in edits.allKeys) {
        NSDictionary *edit = edits[uri];
        if (!coverName(edit)) continue;
        NSMutableDictionary *copy = [edit mutableCopy];
        [copy removeObjectForKey:@"cover"];
        if (copy.count) edits[uri] = [copy copy];
        else [edits removeObjectForKey:uri];
        [changed addObject:uri];
    }
    if (changed.count) {
        storeEdits(edits);
        for (NSString *uri in changed) postOnMain(SGLocalFileEditsDidChangeNotification, uri);
    }
    SGLog(@"local files: cleared downloaded covers (%lu edits changed)", (unsigned long)changed.count);
}

NSString *SGLocalFileCoverURL(NSString *path) {
    if (![path isKindOfClass:NSString.class] || !path.length) return nil;
    static NSCharacterSet *allowed;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        NSMutableCharacterSet *set = [NSCharacterSet.URLPathAllowedCharacterSet mutableCopy];
        // Spotify's URI parser splits on ":" and "/", so the path travels as one plain part.
        [set removeCharactersInString:@":/"];
        allowed = [set copy];
    });
    NSString *escaped = [path stringByAddingPercentEncodingWithAllowedCharacters:allowed];
    return escaped.length ? [kCoverPrefix stringByAppendingString:escaped] : nil;
}

NSString *SGLocalFileCoverPathFromURL(NSString *url) {
    if (![url isKindOfClass:NSString.class] || ![url hasPrefix:kCoverPrefix]) return nil;
    NSString *path = [url substringFromIndex:kCoverPrefix.length].stringByRemovingPercentEncoding;
    NSString *directory = [SGLocalCoversDirectory() stringByAppendingString:@"/"];
    if (![path hasPrefix:directory]) return nil;
    NSString *name = [path substringFromIndex:directory.length];
    if (!name.length || [name isEqualToString:@"."] || [name isEqualToString:@".."] || name.pathComponents.count != 1) return nil;
    return [directory stringByAppendingString:name];
}

#pragma mark - scanned file

@interface SGLocalFile ()
@property (nonatomic, copy, readwrite) NSString *path;
@property (nonatomic, copy, readwrite) NSString *relativePath;
@property (nonatomic, copy, readwrite) NSString *title;
@property (nonatomic, copy, readwrite) NSString *artist;
@property (nonatomic, copy, readwrite) NSString *album;
@property (nonatomic, readwrite) NSTimeInterval duration;
@property (nonatomic, strong, readwrite) UIImage *artwork;
@property (nonatomic, copy, readwrite) NSString *uri;
@end

@implementation SGLocalFile {
    NSString *_shownCover;
    UIImage *_shownCoverImage;
}

- (NSString *)displayTitle {
    NSString *edited = SGLocalFileEditFor(self.uri)[@"title"];
    return edited.length ? edited : self.title;
}

- (NSString *)displayArtist {
    NSString *edited = SGLocalFileEditFor(self.uri)[@"artist"];
    return edited.length ? edited : self.artist;
}

- (NSString *)displayAlbum {
    NSString *edited = SGLocalFileEditFor(self.uri)[@"album"];
    return edited.length ? edited : self.album;
}

- (UIImage *)displayArtwork {
    NSString *path = SGLocalCoverPath(SGLocalFileEditFor(self.uri));
    if (!path.length) return self.artwork;
    if (![_shownCover isEqualToString:path]) {
        _shownCover = [path copy];
        _shownCoverImage = [UIImage imageWithContentsOfFile:path];
    }
    return _shownCoverImage ?: self.artwork;
}

- (NSString *)description {
    return [NSString stringWithFormat:@"<SGLocalFile %@ — %@>", self.artist, self.title];
}

@end

#pragma mark - scanning

static NSString *textOfItem(AVMetadataItem *item) {
    if (![item isKindOfClass:AVMetadataItem.class]) return nil;
    id value = item.value;
    NSString *text = nil;
    if ([value isKindOfClass:NSString.class]) text = value;
    else if ([value isKindOfClass:NSData.class]) text = [[NSString alloc] initWithData:value encoding:NSUTF8StringEncoding];
    if (!text.length) text = item.stringValue;
    return trimmed(text);
}

static UIImage *imageOfItem(AVMetadataItem *item) {
    if (![item isKindOfClass:AVMetadataItem.class]) return nil;
    @try {
        id value = item.value;
        UIImage *image = nil;
        if ([value isKindOfClass:UIImage.class]) image = value;
        else {
            NSData *data = [value isKindOfClass:NSData.class] ? value : item.dataValue;
            if (data.length) image = [UIImage imageWithData:data];
        }
        return image && (image.CGImage || image.CIImage) ? image : nil;
    } @catch (NSException *exception) {
        return nil;
    }
}

static SGLocalFile *scanFile(NSString *documents, NSString *relative) {
    NSString *path = [documents stringByAppendingPathComponent:relative];
    NSFileManager *fm = NSFileManager.defaultManager;
    if (![fm isReadableFileAtPath:path]) return nil;
    NSDictionary *attributes = [fm attributesOfItemAtPath:path error:nil];
    if (![attributes[NSFileType] isEqual:NSFileTypeRegular] || [attributes[NSFileSize] unsignedLongLongValue] == 0) return nil;

    // AVFoundation has no Ogg Vorbis decoder here; list the file by its name instead of waiting on
    // a metadata load that cannot finish.
    if ([relative.pathExtension.lowercaseString isEqualToString:@"ogg"]) {
        NSString *filename = relative.lastPathComponent;
        SGLocalFile *file = [SGLocalFile new];
        file.path = path;
        file.relativePath = relative;
        file.title = filename.stringByDeletingPathExtension;
        file.artist = @"Unknown Artist";
        file.album = @"";
        file.duration = 0;
        file.uri = SGLocalFileURI(file.artist, file.album, file.title, 0);
        return file;
    }

    NSURL *url = [NSURL fileURLWithPath:path];
    AVURLAsset *asset = [AVURLAsset URLAssetWithURL:url options:@{AVURLAssetPreferPreciseDurationAndTimingKey: @YES}];
    // Local files load in a moment; the wait is bounded so a file AVFoundation cannot open does not
    // hold up the whole folder. Such a file still lists by its name and extension.
    dispatch_semaphore_t ready = dispatch_semaphore_create(0);
    [asset loadValuesAsynchronouslyForKeys:@[@"duration", @"commonMetadata", @"metadata"] completionHandler:^{
        dispatch_semaphore_signal(ready);
    }];
    dispatch_semaphore_wait(ready, dispatch_time(DISPATCH_TIME_NOW, (int64_t)(kMaxScanWait * NSEC_PER_SEC)));

    NSString *title = nil, *artist = nil, *album = nil;
    UIImage *artwork = nil;
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
    NSError *loadError = nil;
    if ([asset statusOfValueForKey:@"commonMetadata" error:&loadError] == AVKeyValueStatusLoaded) {
        for (AVMetadataItem *item in asset.commonMetadata) {
            NSString *key = item.commonKey;
            if ([key isEqualToString:AVMetadataCommonKeyTitle]) title = title.length ? title : textOfItem(item);
            else if ([key isEqualToString:AVMetadataCommonKeyArtist]) artist = artist.length ? artist : textOfItem(item);
            else if ([key isEqualToString:AVMetadataCommonKeyAlbumName]) album = album.length ? album : textOfItem(item);
            else if ([key isEqualToString:AVMetadataCommonKeyArtwork] && !artwork) artwork = imageOfItem(item);
        }
    }
    if (!artwork && [asset statusOfValueForKey:@"metadata" error:nil] == AVKeyValueStatusLoaded) {
        for (AVMetadataItem *item in asset.metadata) {
            if ([item.commonKey isEqualToString:AVMetadataCommonKeyArtwork]) {
                artwork = imageOfItem(item);
                if (artwork) break;
            }
        }
    }
    double seconds = 0;
    if ([asset statusOfValueForKey:@"duration" error:nil] == AVKeyValueStatusLoaded) {
        double value = CMTimeGetSeconds(asset.duration);
        if (isfinite(value) && value > 0) seconds = value;
    }
#pragma clang diagnostic pop

    NSString *filename = relative.lastPathComponent;
    NSString *fallbackTitle = filename.stringByDeletingPathExtension;
    title = title.length ? title : fallbackTitle;
    artist = artist.length ? artist : @"Unknown Artist";
    if (![album isKindOfClass:NSString.class]) album = @"";

    SGLocalFile *file = [SGLocalFile new];
    file.path = path;
    file.relativePath = relative;
    file.title = title;
    file.artist = artist;
    file.album = album;
    file.duration = seconds;
    file.artwork = artwork;
    file.uri = SGLocalFileURI(artist, album, title, seconds);
    return file;
}

static NSArray<SGLocalFile *> *sg_library;
static BOOL sg_libraryLoaded;
static os_unfair_lock sg_libraryLock = OS_UNFAIR_LOCK_INIT;

NSArray<SGLocalFile *> *SGLocalScanDocuments(void) {
    NSString *documents = SGLocalFileDocumentsPath();
    NSFileManager *fm = NSFileManager.defaultManager;
    NSArray<NSString *> *extensions = SGLocalAudioExtensions();
    NSMutableArray<SGLocalFile *> *found = [NSMutableArray array];
    if (documents.length && [fm fileExistsAtPath:documents]) {
        NSDirectoryEnumerator<NSString *> *walker = [fm enumeratorAtPath:documents];
        for (NSString *relative in walker) {
            NSArray<NSString *> *components = relative.pathComponents;
            BOOL skip = NO;
            for (NSString *component in components) {
                if ([component isEqualToString:@"spoti.pw"] || [component hasPrefix:@"."] || [component hasPrefix:@"_"]) {
                    skip = YES;
                    break;
                }
            }
            if (skip) continue;
            NSString *extension = relative.pathExtension.lowercaseString;
            if (![extensions containsObject:extension]) continue;
            SGLocalFile *file = scanFile(documents, relative);
            if (file) [found addObject:file];
        }
    }
    [found sortUsingComparator:^NSComparisonResult(SGLocalFile *a, SGLocalFile *b) {
        return [a.relativePath localizedStandardCompare:b.relativePath];
    }];
    NSArray<SGLocalFile *> *list = [found copy];
    os_unfair_lock_lock(&sg_libraryLock);
    sg_library = list;
    sg_libraryLoaded = YES;
    os_unfair_lock_unlock(&sg_libraryLock);
    SGLog(@"local files: scanned %lu audio files", (unsigned long)list.count);
    return list;
}

NSArray<SGLocalFile *> *SGLocalLibrary(void) {
    os_unfair_lock_lock(&sg_libraryLock);
    BOOL loaded = sg_libraryLoaded;
    NSArray<SGLocalFile *> *list = sg_library;
    os_unfair_lock_unlock(&sg_libraryLock);
    if (!loaded) {
        list = SGLocalScanDocuments();
    }
    return list ?: @[];
}

void SGLocalLibraryReload(void) {
    SGLocalScanDocuments();
    postOnMain(SGLocalFilesDidChangeNotification, nil);
}

NSArray<SGLocalFile *> *SGLocalSearchFiles(NSArray<SGLocalFile *> *files, NSString *query) {
    NSString *needle = trimmed(query);
    if (!needle.length || ![files isKindOfClass:NSArray.class]) return files ?: @[];
    NSUInteger options = NSCaseInsensitiveSearch | NSDiacriticInsensitiveSearch | NSWidthInsensitiveSearch;
    NSMutableArray<SGLocalFile *> *matches = [NSMutableArray array];
    for (SGLocalFile *file in files) {
        if (![file isKindOfClass:SGLocalFile.class]) continue;
        NSArray<NSString *> *fields = @[file.displayTitle ?: @"", file.displayArtist ?: @"", file.displayAlbum ?: @"",
                                        file.relativePath.lastPathComponent ?: @""];
        for (NSString *field in fields) {
            if ([field rangeOfString:needle options:options].location != NSNotFound) {
                [matches addObject:file];
                break;
            }
        }
    }
    return [matches copy];
}

#pragma mark - import

static NSString *uniqueDestination(NSString *documents, NSString *filename) {
    NSFileManager *fm = NSFileManager.defaultManager;
    NSString *clean = filename.length ? filename : @"Audio";
    if ([clean hasPrefix:@"."] || [clean hasPrefix:@"_"]) clean = [@"Audio " stringByAppendingString:clean];
    clean = [clean stringByReplacingOccurrencesOfString:@"/" withString:@"-"];
    clean = [clean stringByReplacingOccurrencesOfString:@":" withString:@"-"];
    NSString *extension = clean.pathExtension;
    NSString *base = clean.stringByDeletingPathExtension;
    if (!base.length) base = @"Audio";
    NSString *candidate = clean;
    NSUInteger number = 2;
    while ([fm fileExistsAtPath:[documents stringByAppendingPathComponent:candidate]]) {
        candidate = extension.length ? [NSString stringWithFormat:@"%@ %lu.%@", base, (unsigned long)number++, extension]
                                     : [NSString stringWithFormat:@"%@ %lu", base, (unsigned long)number++];
    }
    return [documents stringByAppendingPathComponent:candidate];
}

BOOL SGLocalImportURLs(NSArray<NSURL *> *urls, NSError **error) {
    NSString *documents = SGLocalFileDocumentsPath();
    NSFileManager *fm = NSFileManager.defaultManager;
    if (!documents.length) {
        if (error) *error = localError(5, @"Spotify's Documents folder is not available.");
        return NO;
    }
    NSError *folderError = nil;
    if (![fm createDirectoryAtPath:documents withIntermediateDirectories:YES attributes:nil error:&folderError]) {
        if (error) *error = folderError ?: localError(5, @"Spotify's Documents folder could not be opened.");
        return NO;
    }
    NSArray<NSString *> *extensions = SGLocalAudioExtensions();
    NSUInteger copied = 0;
    NSError *lastError = nil;
    for (NSURL *url in urls) {
        if (![url isKindOfClass:NSURL.class] || !url.isFileURL) continue;
        if (![extensions containsObject:url.pathExtension.lowercaseString]) {
            lastError = localError(6, @"Only MP3, M4A, FLAC, WAV, AAC, ALAC and OGG audio files can be imported.");
            continue;
        }
        BOOL scoped = [url startAccessingSecurityScopedResource];
        @try {
            if (![fm isReadableFileAtPath:url.path]) {
                lastError = localError(7, @"That file could not be read.");
                continue;
            }
            NSString *destination = uniqueDestination(documents, url.lastPathComponent);
            NSError *copyError = nil;
            if ([fm copyItemAtPath:url.path toPath:destination error:&copyError]) {
                copied++;
                SGLog(@"local files: imported %@", destination.lastPathComponent);
            } else {
                lastError = copyError ?: localError(8, @"That file could not be copied.");
                SGLog(@"local files: could not import %@: %@", url.lastPathComponent, lastError.localizedDescription);
            }
        } @finally {
            if (scoped) [url stopAccessingSecurityScopedResource];
        }
    }
    if (!copied) {
        if (error) *error = lastError ?: localError(9, @"No audio files were chosen.");
        return NO;
    }
    SGLocalLibraryReload();
    return YES;
}

BOOL SGLocalPlayFile(SGLocalFile *file) {
    if (![file isKindOfClass:SGLocalFile.class] || !file.uri.length) return NO;
    BOOL sent = SGPlayerPlayURI(file.uri);
    if (!sent) SGLog(@"local files: could not send play command for %@", file.uri);
    return sent;
}
