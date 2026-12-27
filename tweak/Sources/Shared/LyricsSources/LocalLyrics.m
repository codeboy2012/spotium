// Imported LRC files, written for Spotium. LocalLyrics.h says what is kept and how a track finds
// its file. The parser accepts line timestamps (including repeated timestamps on one line),
// [ti:], [ar:] and [offset:] tags, strips enhanced word tags, and otherwise keeps plain untimed
// lines. Reading and matching are safe off the main thread; writes and links run on main.
#import <os/lock.h>
#import "Core/SGCore.h"
#import "Shared/Lyrics/Lyrics.h"
#import "Shared/LocalFiles/LocalFiles.h"
#import "Shared/LyricsSources/LyricsSources.h"
#import "LocalLyrics.h"

NSString *const SGImportedLRCKey = @"importedLRC";
NSNotificationName const SGImportedLRCDidChangeNotification = @"spotifyglass.localFiles.lrcDidChange";

static NSString *const kLRCErrorDomain = @"spotifyglass.lrc";
static NSString *const kLRCCredit = @"Imported LRC";
static const NSUInteger kLRCMaxBytes = 1024 * 1024;

static NSError *lrcError(NSString *message) {
    return [NSError errorWithDomain:kLRCErrorDomain code:1 userInfo:@{NSLocalizedDescriptionKey: message}];
}

#pragma mark - files and links

static NSString *lyricsDirectory(void) {
    static NSString *path;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        // Documents, which the app's backups keep, beside the audio effects' libraries.
        NSString *documents = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject;
        path = [documents stringByAppendingPathComponent:@"spoti.pw/Lyrics"];
    });
    return path;
}

static NSString *pathForName(NSString *name) {
    if (![name isKindOfClass:NSString.class] || !name.length || name.pathComponents.count != 1) return nil;
    return [lyricsDirectory() stringByAppendingPathComponent:name];
}

NSArray<NSString *> *SGImportedLRCFiles(void) {
    NSMutableArray<NSString *> *names = [NSMutableArray array];
    for (NSString *name in [NSFileManager.defaultManager contentsOfDirectoryAtPath:lyricsDirectory() error:nil]) {
        if ([name.pathExtension.lowercaseString isEqualToString:@"lrc"]) [names addObject:name];
    }
    return [names sortedArrayUsingSelector:@selector(localizedStandardCompare:)];
}

static NSDictionary<NSString *, NSString *> *sg_links;
static os_unfair_lock sg_linksLock = OS_UNFAIR_LOCK_INIT;

static NSDictionary<NSString *, NSString *> *allLinks(void) {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        id stored = [NSUserDefaults.standardUserDefaults dictionaryForKey:SGKeyImportedLRCLinks];
        os_unfair_lock_lock(&sg_linksLock);
        sg_links = [stored isKindOfClass:NSDictionary.class] ? [stored copy] : @{};
        os_unfair_lock_unlock(&sg_linksLock);
    });
    os_unfair_lock_lock(&sg_linksLock);
    NSDictionary<NSString *, NSString *> *links = sg_links;
    os_unfair_lock_unlock(&sg_linksLock);
    return links;
}

static void storeLinks(NSDictionary<NSString *, NSString *> *links) {
    os_unfair_lock_lock(&sg_linksLock);
    sg_links = [links copy];
    os_unfair_lock_unlock(&sg_linksLock);
    if (links.count) [NSUserDefaults.standardUserDefaults setObject:links forKey:SGKeyImportedLRCLinks];
    else [NSUserDefaults.standardUserDefaults removeObjectForKey:SGKeyImportedLRCLinks];
}

// A lyrics key can carry "#<number>" after the URI; the link is to the track, so it holds through it.
static NSString *linkKey(NSString *uri) {
    if (![uri isKindOfClass:NSString.class] || !uri.length) return nil;
    NSRange mark = [uri rangeOfString:@"#" options:NSBackwardsSearch];
    return mark.location == NSNotFound ? uri : [uri substringToIndex:mark.location];
}

static void putImportedFirst(void) {
    NSArray<NSString *> *current = SGLyricsOrder();
    if (current.count && [current.firstObject isEqualToString:SGImportedLRCKey]) return;
    NSMutableArray<NSString *> *order = [current mutableCopy];
    if (!order) order = [NSMutableArray array];
    [order removeObject:SGImportedLRCKey];
    [order insertObject:SGImportedLRCKey atIndex:0];
    SGLyricsSetOrder(order);
}

static void notifyChange(void) {
    SGLyricsForgetAll();
    [NSNotificationCenter.defaultCenter postNotificationName:SGImportedLRCDidChangeNotification object:nil];
}

// LocalFiles.m posts the edit note; imported lyrics owns its own change note, so LocalFiles does
// not depend on the lyrics source (one-way Shared dependency).
__attribute__((constructor)) static void observeLocalFileEdits(void) {
    [NSNotificationCenter.defaultCenter addObserverForName:SGLocalFileEditsDidChangeNotification object:nil queue:nil usingBlock:^(NSNotification *note) {
        notifyChange();
    }];
}

NSString *SGImportedLRCLinkedTo(NSString *uri) {
    NSString *key = linkKey(uri);
    if (!key) return nil;
    id name = allLinks()[key];
    return [name isKindOfClass:NSString.class] ? name : nil;
}

void SGImportedLRCLink(NSString *uri, NSString *name) {
    NSString *key = linkKey(uri);
    if (!key || !pathForName(name) || ![NSFileManager.defaultManager fileExistsAtPath:pathForName(name)]) return;
    NSMutableDictionary<NSString *, NSString *> *links = [allLinks() mutableCopy];
    links[key] = name;
    storeLinks(links);
    putImportedFirst();
    notifyChange();
}

void SGImportedLRCUnlink(NSString *uri) {
    NSString *key = linkKey(uri);
    if (!key) return;
    NSMutableDictionary<NSString *, NSString *> *links = [allLinks() mutableCopy];
    if (!links[key]) return;
    [links removeObjectForKey:key];
    storeLinks(links);
    notifyChange();
}

#pragma mark - reading LRC

@interface SGLRCSheet : NSObject
@property (nonatomic, copy) NSString *title, *artist;
@property (nonatomic, copy) NSArray<SGKaraokeLine *> *lines;
@property (nonatomic) BOOL synced;
@end

@implementation SGLRCSheet
@end

static NSString *trimmed(NSString *text) {
    return [text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
}

// [mm:ss], [mm:ss.x], [mm:ss.xx], [mm:ss.xxx], with "." or ":" before the fraction. Several stamps
// at the start of one row repeat its words at each time. Enhanced word stamps in <...> are removed
// so the line's words stay whole; the workspace estimates word timing inside a line.
static SGLRCSheet *sheetFrom(NSString *lrc) {
    static NSRegularExpression *stamp, *meta, *enhanced;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        stamp = [NSRegularExpression regularExpressionWithPattern:@"\\[(\\d{1,3}):(\\d{1,2})(?:[.:](\\d{1,3}))?\\]" options:0 error:nil];
        meta = [NSRegularExpression regularExpressionWithPattern:@"^\\[([A-Za-z]+):([^\\]]*)\\]$" options:0 error:nil];
        enhanced = [NSRegularExpression regularExpressionWithPattern:@"<\\d{1,3}:\\d{1,2}(?:[.:]\\d{1,3})?>" options:0 error:nil];
    });
    if (!lrc.length) return nil;
    lrc = [[lrc stringByReplacingOccurrencesOfString:@"\r\n" withString:@"\n"] stringByReplacingOccurrencesOfString:@"\r" withString:@"\n"];

    NSString *title = nil, *artist = nil;
    NSInteger offset = 0;
    NSMutableArray<NSDictionary *> *stamped = [NSMutableArray array];
    NSMutableArray<NSString *> *plain = [NSMutableArray array];
    NSUInteger rowIndex = 0;

    for (NSString *raw in [lrc componentsSeparatedByString:@"\n"]) {
        NSString *row = trimmed(raw);
        if (!row.length) continue;
        NSArray<NSTextCheckingResult *> *matches = [stamp matchesInString:row options:0 range:NSMakeRange(0, row.length)];
        NSUInteger cursor = 0;
        NSMutableArray<NSNumber *> *times = [NSMutableArray array];
        for (NSTextCheckingResult *match in matches) {
            if (match.range.location != cursor) break;   // only stamps at the start belong to the row
            cursor = NSMaxRange(match.range);
            NSInteger minutes = [row substringWithRange:[match rangeAtIndex:1]].integerValue;
            NSInteger seconds = [row substringWithRange:[match rangeAtIndex:2]].integerValue;
            NSInteger fraction = 0;
            NSRange part = [match rangeAtIndex:3];
            if (part.location != NSNotFound) {
                NSString *digits = [row substringWithRange:part];
                fraction = digits.integerValue * (digits.length == 1 ? 100 : digits.length == 2 ? 10 : 1);
            }
            [times addObject:@((minutes * 60 + seconds) * 1000 + fraction)];
        }
        if (times.count) {
            NSString *text = [[row substringFromIndex:cursor] stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceCharacterSet];
            text = [enhanced stringByReplacingMatchesInString:text options:0 range:NSMakeRange(0, text.length) withTemplate:@""];
            text = trimmed(text);
            for (NSNumber *at in times) [stamped addObject:@{@"at": at, @"text": text, @"row": @(rowIndex)}];
            rowIndex++;
            continue;
        }
        NSTextCheckingResult *tag = [meta firstMatchInString:row options:0 range:NSMakeRange(0, row.length)];
        if (tag) {
            NSString *name = [[row substringWithRange:[tag rangeAtIndex:1]] lowercaseString];
            NSString *value = trimmed([row substringWithRange:[tag rangeAtIndex:2]]);
            if ([name isEqualToString:@"ti"]) title = value;
            else if ([name isEqualToString:@"ar"]) artist = value;
            else if ([name isEqualToString:@"offset"]) offset = value.integerValue;
            continue;
        }
        NSString *text = [enhanced stringByReplacingMatchesInString:row options:0 range:NSMakeRange(0, row.length) withTemplate:@""];
        text = trimmed(text);
        if (text.length) [plain addObject:text];
    }

    SGLRCSheet *sheet = [SGLRCSheet new];
    sheet.title = title;
    sheet.artist = artist;
    NSArray<SGKaraokeLine *> *lines = nil;
    if (stamped.count) {
        [stamped sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
            NSComparisonResult byTime = [a[@"at"] compare:b[@"at"]];
            return byTime != NSOrderedSame ? byTime : [a[@"row"] compare:b[@"row"]];
        }];
        NSMutableArray<NSNumber *> *starts = [NSMutableArray array];
        NSMutableArray<NSString *> *texts = [NSMutableArray array];
        for (NSDictionary *entry in stamped) {
            NSInteger at = MAX(0, [entry[@"at"] integerValue] - offset);
            [starts addObject:@(at)];
            [texts addObject:entry[@"text"]];
        }
        lines = SGKaraokeEstimatedLines(starts, texts);
        sheet.synced = lines.count > 0;
    } else if (plain.count) {
        lines = SGKaraokeStaticLines(plain);
        sheet.synced = NO;
    }
    if (!lines.count) return nil;
    sheet.lines = lines;
    return sheet;
}

static SGLRCSheet *sheetForFile(NSString *name) {
    NSString *path = pathForName(name);
    if (!path) return nil;
    NSData *data = [NSData dataWithContentsOfFile:path];
    if (!data.length) return nil;
    NSString *text = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding]
                  ?: [[NSString alloc] initWithData:data encoding:NSUTF16StringEncoding];
    return text ? sheetFrom(text) : nil;
}

// Case, diacritics, width and everything but letters and digits are ignored when names are matched.
static NSString *folded(NSString *text) {
    if (![text isKindOfClass:NSString.class] || !text.length) return nil;
    NSString *lowered = [text decomposedStringWithCanonicalMapping].lowercaseString;
    NSMutableString *out = [NSMutableString string];
    NSCharacterSet *letters = NSCharacterSet.alphanumericCharacterSet;
    NSCharacterSet *marks = NSCharacterSet.nonBaseCharacterSet;
    for (NSUInteger i = 0; i < lowered.length; i++) {
        unichar c = [lowered characterAtIndex:i];
        if ([marks characterIsMember:c]) continue;   // accents and other combining marks
        if ([letters characterIsMember:c]) [out appendFormat:@"%C", c];
    }
    return out.length ? out : nil;
}

// spotify:local:<artist>:<album>:<title>:<seconds>, with the text fields percent-encoded.
static void namesFromLocalURI(NSString *uri, NSString **title, NSString **artist) {
    NSString *prefix = @"spotify:local:";
    if (![uri hasPrefix:prefix]) return;
    NSArray<NSString *> *parts = [[uri substringFromIndex:prefix.length] componentsSeparatedByString:@":"];
    if (parts.count < 4) return;
    NSString *a = [[parts[0] stringByReplacingOccurrencesOfString:@"+" withString:@" "] stringByRemovingPercentEncoding] ?: parts[0];
    NSString *t = [[parts[2] stringByReplacingOccurrencesOfString:@"+" withString:@" "] stringByRemovingPercentEncoding] ?: parts[2];
    if ((!*artist || !(*artist).length) && a.length) *artist = a;
    if ((!*title || !(*title).length) && t.length) *title = t;
}

static void namesFromFileName(NSString *name, NSString **title, NSString **artist) {
    NSString *base = name.stringByDeletingPathExtension;
    NSRange dash = [base rangeOfString:@" - "];
    if (dash.location != NSNotFound) {
        NSString *a = trimmed([base substringToIndex:dash.location]);
        NSString *t = trimmed([base substringFromIndex:NSMaxRange(dash)]);
        if ((!*artist || !(*artist).length) && a.length) *artist = a;
        if ((!*title || !(*title).length) && t.length) *title = t;
    } else if ((!*title || !(*title).length) && base.length) {
        *title = base;
    }
}

static SGLyricsResult *resultFromSheet(SGLRCSheet *sheet) {
    if (!sheet.lines.count) return nil;
    SGLyricsResult *result = [SGLyricsResult new];
    result.provider = kLRCCredit;
    result.synced = sheet.synced;
    result.wordTimed = NO;
    result.karaokeLines = sheet.lines;
    NSArray<NSNumber *> *starts = nil;
    NSArray<NSString *> *texts = nil;
    SGLyricsPageLines(sheet.lines, &starts, &texts);
    result.starts = starts;
    result.texts = texts;
    result.title = sheet.title;
    result.artist = sheet.artist;
    return result;
}

SGLyricsResult *SGImportedLRCFor(NSString *trackID, NSString *title, NSString *artist) {
    BOOL localFile = SGLocalFileIs(trackID);
    NSString *linked = SGImportedLRCLinkedTo(trackID);
    if (linked) {
        SGLRCSheet *sheet = sheetForFile(linked);
        if (sheet) return resultFromSheet(sheet);
    }
    NSDictionary<NSString *, id> *local = localFile ? SGLocalFileInfo(trackID) : nil;
    NSString *wantTitleText = title, *wantArtistText = artist;
    if ([local[@"title"] isKindOfClass:NSString.class] && [local[@"title"] length]) wantTitleText = local[@"title"];
    if ([local[@"artist"] isKindOfClass:NSString.class] && [local[@"artist"] length]) wantArtistText = local[@"artist"];
    namesFromLocalURI(trackID, &wantTitleText, &wantArtistText);
    NSString *wantTitle = folded(wantTitleText), *wantArtist = folded(wantArtistText);
    if (!wantTitle.length) return nil;
    for (NSString *name in SGImportedLRCFiles()) {
        SGLRCSheet *sheet = sheetForFile(name);
        if (!sheet) continue;
        NSString *fileTitle = sheet.title, *fileArtist = sheet.artist;
        namesFromFileName(name, &fileTitle, &fileArtist);
        if (![folded(fileTitle) isEqualToString:wantTitle]) continue;
        if (wantArtist.length && folded(fileArtist).length && ![folded(fileArtist) isEqualToString:wantArtist]) continue;
        return resultFromSheet(sheet);
    }
    return nil;
}

SGLyricsAsk SGImportedLRCAsk = ^(SGLyricsQuery *query, void (^done)(SGLyricsResult *result)) {
    done(SGImportedLRCFor(query.trackID, query.title, query.artist));
};

NSString *SGImportedLRCDetail(NSString *name) {
    SGLRCSheet *sheet = sheetForFile(name);
    if (!sheet) return @"Could not read";
    NSString *title = sheet.title ?: name.stringByDeletingPathExtension;
    NSString *artist = sheet.artist;
    NSMutableArray<NSString *> *parts = [NSMutableArray array];
    if (artist.length) [parts addObject:[NSString stringWithFormat:@"%@ — %@", title, artist]];
    else if (title.length) [parts addObject:title];
    NSUInteger count = sheet.lines.count;
    [parts addObject:[NSString stringWithFormat:@"%lu %@", (unsigned long)count, count == 1 ? @"line" : @"lines"]];
    [parts addObject:sheet.synced ? @"timed" : @"untimed"];
    return [parts componentsJoinedByString:@" · "];
}

#pragma mark - importing and deleting

static NSString *freeName(NSString *given) {
    NSString *name = [given.lastPathComponent stringByReplacingOccurrencesOfString:@"/" withString:@"-"];
    if (![name.pathExtension.lowercaseString isEqualToString:@"lrc"]) name = [name stringByAppendingPathExtension:@"lrc"];
    NSString *base = name.stringByDeletingPathExtension;
    if (!base.length || [base hasPrefix:@"."]) base = [@"Lyrics" stringByAppendingString:base];
    NSString *candidate = [base stringByAppendingPathExtension:@"lrc"];
    for (NSUInteger n = 2; [NSFileManager.defaultManager fileExistsAtPath:[lyricsDirectory() stringByAppendingPathComponent:candidate]]; n++) {
        candidate = [NSString stringWithFormat:@"%@ (%lu).lrc", base, (unsigned long)n];
    }
    return candidate;
}

// Writes validated lyric text, links it when `uri` is given, and tells the lyrics source chain.
static NSString *storeLRCText(NSString *text, NSString *givenName, NSString *uri, NSError **error) {
    NSString *name = freeName(givenName);
    NSError *writeError = nil;
    [NSFileManager.defaultManager createDirectoryAtPath:lyricsDirectory() withIntermediateDirectories:YES attributes:nil error:&writeError];
    NSString *path = [lyricsDirectory() stringByAppendingPathComponent:name];
    if (![text writeToFile:path atomically:YES encoding:NSUTF8StringEncoding error:&writeError]) {
        SGLog(@"lrc: an import was not written");
        if (error) *error = writeError ?: lrcError(@"The file could not be saved.");
        return nil;
    }
    NSString *key = linkKey(uri);
    if (key) {
        NSMutableDictionary<NSString *, NSString *> *links = [allLinks() mutableCopy];
        links[key] = name;
        storeLinks(links);
    }
    putImportedFirst();
    SGLog(@"lrc: imported");
    notifyChange();
    return name;
}

NSString *SGImportLRCText(NSString *text, NSString *suggestedName, NSString *uri, NSError **error) {
    if (![text isKindOfClass:NSString.class] || !text.length) {
        if (error) *error = lrcError(@"There are no lyrics to paste.");
        return nil;
    }
    if ([text lengthOfBytesUsingEncoding:NSUTF8StringEncoding] > kLRCMaxBytes) {
        if (error) *error = lrcError(@"The lyrics are over 1 MB, too large for lyrics.");
        return nil;
    }
    if (!sheetFrom(text)) {
        if (error) *error = lrcError(@"There are no lyric lines in the text.");
        return nil;
    }
    NSString *given = [suggestedName isKindOfClass:NSString.class] && suggestedName.length ? suggestedName : @"Pasted Lyrics";
    return storeLRCText(text, given, uri, error);
}

NSString *SGImportLRC(NSURL *url, NSString *uri, NSError **error) {
    if (!url) {
        if (error) *error = lrcError(@"No file was chosen.");
        return nil;
    }
    if (![url.pathExtension.lowercaseString isEqualToString:@"lrc"]) {
        if (error) *error = lrcError(@"Pick a file whose name ends in .lrc.");
        return nil;
    }
    BOOL scoped = [url startAccessingSecurityScopedResource];
    NSError *readError = nil;
    NSData *data = [NSData dataWithContentsOfURL:url options:0 error:&readError];
    if (scoped) [url stopAccessingSecurityScopedResource];
    if (!data) {
        if (error) *error = readError ?: lrcError(@"The file could not be read.");
        return nil;
    }
    if (!data.length) {
        if (error) *error = lrcError(@"The file is empty.");
        return nil;
    }
    if (data.length > kLRCMaxBytes) {
        if (error) *error = lrcError(@"The file is over 1 MB, too large for lyrics.");
        return nil;
    }
    NSString *text = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding]
                  ?: [[NSString alloc] initWithData:data encoding:NSUTF16StringEncoding];
    if (!text) {
        if (error) *error = lrcError(@"The file is not UTF-8 or UTF-16 text.");
        return nil;
    }
    if (![text containsString:@"]"] || !sheetFrom(text)) {
        if (error) *error = lrcError(@"The file has no LRC tags or lyric lines.");
        return nil;
    }
    return storeLRCText(text, url.lastPathComponent, uri, error);
}

BOOL SGDeleteImportedLRC(NSString *name) {
    NSString *path = pathForName(name);
    if (!path) return NO;
    NSError *error = nil;
    if (![NSFileManager.defaultManager removeItemAtPath:path error:&error]) {
        SGLog(@"lrc: a file was not deleted");
        return NO;
    }
    NSMutableDictionary<NSString *, NSString *> *links = [allLinks() mutableCopy];
    [links removeObjectsForKeys:[links allKeysForObject:name]];
    storeLinks(links);
    notifyChange();
    return YES;
}
