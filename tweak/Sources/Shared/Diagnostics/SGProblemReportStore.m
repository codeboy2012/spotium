#import "SGProblemReportStore.h"
#import <math.h>
#import <sys/sysctl.h>
#import <CoreFoundation/CoreFoundation.h>
#import "Core/SGVersion.h"

NSString *const SGProblemReportErrorDomain = @"com.spotium.problem-report";
NSString *const SGKeyLocalCrashReports = @"spotifyglass.localCrashReports";
NSString *const SGKeyAskAfterCrash = @"spotifyglass.askAfterCrash";
NSString *const SGKeyPendingCrashReport = @"spotifyglass.pendingCrashReport";
NSUInteger const SGProblemReportMaxCount = 50;
NSUInteger const SGProblemReportMaxBytes = 256 * 1024;
static const NSUInteger kMaxContextDepth = 5;
static const NSUInteger kMaxContextItems = 100;
static const NSUInteger kMaxStringLength = 4096;

// Hardware model, e.g. iPhone16,2. Never a user or account identifier.
static NSString *sgHardwareModel(void) {
    char value[128] = {0};
    size_t size = sizeof(value);
    if (sysctlbyname("hw.machine", value, &size, NULL, 0) != 0 || size == 0) return @"";
    value[sizeof(value) - 1] = '\0';
    return @(value);
}

// Build metadata attached to a crash report so a maintainer can identify the build, the Spotify
// app and the OS without asking for account information.
static NSDictionary *sgCrashBuildMetadata(void) {
    NSDictionary *info = NSBundle.mainBundle.infoDictionary ?: @{};
    return @{
        @"mod": @SG_VERSION,
        @"modDisplay": SGSpotiumVersionDisplay(),
        @"previewBuild": @(SGSpotiumDevelopmentBuild()),
        @"spotifyVersion": info[@"CFBundleShortVersionString"] ?: @"",
        @"spotifyBuild": info[@"CFBundleVersion"] ?: @"",
        @"ios": NSProcessInfo.processInfo.operatingSystemVersionString ?: @"",
        @"device": sgHardwareModel() ?: @"",
    };
}

static NSUncaughtExceptionHandler *sgPreviousExceptionHandler;
static BOOL sgExceptionCaptureInstalled;
static BOOL sgCapturingException;

// Fractional seconds keep reports written in the same second in a stable newest-first order.
static NSISO8601DateFormatter *sgTimestampFormatter(void) {
    static NSISO8601DateFormatter *formatter;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        formatter = [NSISO8601DateFormatter new];
        formatter.formatOptions = NSISO8601DateFormatWithInternetDateTime | NSISO8601DateFormatWithFractionalSeconds;
    });
    return formatter;
}

static NSISO8601DateFormatter *sgPlainTimestampFormatter(void) {
    static NSISO8601DateFormatter *formatter;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        formatter = [NSISO8601DateFormatter new];
        formatter.formatOptions = NSISO8601DateFormatWithInternetDateTime;
    });
    return formatter;
}

static BOOL sgTimestampIsValid(NSString *value) {
    if (![value isKindOfClass:NSString.class] || value.length == 0) return NO;
    return [sgTimestampFormatter() dateFromString:value] != nil
        || [sgPlainTimestampFormatter() dateFromString:value] != nil;
}

static NSError *sgError(SGProblemReportError code, NSString *description) {
    return [NSError errorWithDomain:SGProblemReportErrorDomain code:code
                           userInfo:@{NSLocalizedDescriptionKey: description ?: @"Problem report error"}];
}

static NSURL *sgDirectory(void) {
    NSURL *documents = [[[NSFileManager defaultManager] URLsForDirectory:NSDocumentDirectory inDomains:NSUserDomainMask] firstObject];
    return [[documents URLByAppendingPathComponent:@"Spotium" isDirectory:YES] URLByAppendingPathComponent:@"Reports" isDirectory:YES];
}

NSURL *SGProblemReportDirectoryURL(void) { return sgDirectory(); }

static BOOL sgDefaultsFlag(NSString *key, BOOL fallback) {
    id stored = [[NSUserDefaults standardUserDefaults] objectForKey:key];
    return stored ? [stored boolValue] : fallback;
}

BOOL SGLocalCrashReportsEnabled(void) { return sgDefaultsFlag(SGKeyLocalCrashReports, YES); }
BOOL SGAskAfterCrashEnabled(void) { return sgDefaultsFlag(SGKeyAskAfterCrash, YES); }

static NSString *sgTruncate(NSString *string) {
    if (string.length <= kMaxStringLength) return string;
    return [[string substringToIndex:kMaxStringLength] stringByAppendingString:@"…"];
}

static NSString *sgSafeString(id value) {
    if ([value isKindOfClass:NSString.class]) return sgTruncate(value);
    if ([value isKindOfClass:NSNumber.class]) return value ? [value description] : @"";
    if ([value isKindOfClass:NSDate.class]) return [[NSISO8601DateFormatter new] stringFromDate:value] ?: @"";
    if ([value isKindOfClass:NSData.class]) return [NSString stringWithFormat:@"<data %lu bytes>", (unsigned long)[value length]];
    NSString *described = value ? [value description] : @"";
    return sgTruncate(described ?: @"");
}

// Every value written or retained must survive JSON serialisation. Strings are capped, arrays and
// dictionaries are capped in width and depth, non-finite numbers become text, and objects with no
// JSON form become their description.
static id sgSafeJSONValue(id value, NSUInteger depth) {
    if (!value || value == NSNull.null) return NSNull.null;
    if ([value isKindOfClass:NSString.class]) return sgTruncate(value);
    if ([value isKindOfClass:NSNumber.class]) {
        double number = [value doubleValue];
        if (!isfinite(number)) return sgSafeString(value);
        return value;
    }
    if (depth >= kMaxContextDepth) return @"[nested value]";
    if ([value isKindOfClass:NSDictionary.class]) {
        NSMutableDictionary *safe = [NSMutableDictionary dictionary];
        NSUInteger count = 0;
        for (id key in (NSDictionary *)value) {
            if (count >= kMaxContextItems) break;
            if (![key isKindOfClass:NSString.class]) continue;
            safe[sgTruncate(key)] = sgSafeJSONValue(((NSDictionary *)value)[key], depth + 1);
            count++;
        }
        return safe;
    }
    if ([value isKindOfClass:NSArray.class]) {
        NSMutableArray *safe = [NSMutableArray array];
        NSUInteger count = 0;
        for (id item in (NSArray *)value) {
            if (count >= kMaxContextItems) break;
            [safe addObject:sgSafeJSONValue(item, depth + 1)];
            count++;
        }
        return safe;
    }
    return sgSafeString(value);
}

static NSDictionary *sgSafeContext(NSDictionary *context) {
    id safe = sgSafeJSONValue(context ?: @{}, 0);
    return [safe isKindOfClass:NSDictionary.class] ? safe : @{};
}

static NSString *sgSafeKind(NSString *kind) {
    NSString *lower = [(kind ?: @"") lowercaseString];
    NSMutableString *safe = [NSMutableString string];
    for (NSUInteger i = 0; i < lower.length && safe.length < 32; i++) {
        unichar c = [lower characterAtIndex:i];
        if ((c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') || c == '-') [safe appendFormat:@"%C", c];
        else if (c == ' ' || c == '_' || c == '.') [safe appendString:@"-"];
    }
    return safe.length ? safe : @"problem";
}

static BOOL sgDirectoryIsSafe(NSURL *directory) {
    if (!directory.isFileURL) return NO;
    NSNumber *isDirectory = nil, *isSymlink = nil;
    if (![directory getResourceValue:&isDirectory forKey:NSURLIsDirectoryKey error:nil]) return NO;
    if (!isDirectory.boolValue) return NO;
    if ([directory getResourceValue:&isSymlink forKey:NSURLIsSymbolicLinkKey error:nil] && isSymlink.boolValue) return NO;
    return YES;
}

static BOOL sgEnsureDirectory(NSURL *directory, NSError **error) {
    NSFileManager *fileManager = NSFileManager.defaultManager;
    NSNumber *existing = nil;
    if ([directory getResourceValue:&existing forKey:NSURLIsDirectoryKey error:nil]) {
        if (existing.boolValue && sgDirectoryIsSafe(directory)) return YES;
        if (error) *error = sgError(SGProblemReportErrorInvalidDirectory, @"Report directory is not a regular directory.");
        return NO;
    }
    if (![fileManager createDirectoryAtURL:directory withIntermediateDirectories:YES attributes:nil error:error]) return NO;
    if (sgDirectoryIsSafe(directory)) return YES;
    if (error) *error = sgError(SGProblemReportErrorInvalidDirectory, @"Report directory is not a regular directory.");
    return NO;
}

static BOOL sgIsRegularJSONFileAtURL(NSURL *url) {
    if (!url.isFileURL || ![url.pathExtension.lowercaseString isEqualToString:@"json"]) return NO;
    NSNumber *regular = nil, *symlink = nil, *size = nil;
    if (![url getResourceValue:&regular forKey:NSURLIsRegularFileKey error:nil] || !regular.boolValue) return NO;
    if ([url getResourceValue:&symlink forKey:NSURLIsSymbolicLinkKey error:nil] && symlink.boolValue) return NO;
    if ([url getResourceValue:&size forKey:NSURLFileSizeKey error:nil] && size.unsignedLongLongValue > SGProblemReportMaxBytes) return NO;
    return YES;
}

static NSDictionary *sgReportAtURL(NSURL *url) {
    if (!sgIsRegularJSONFileAtURL(url)) return nil;
    NSData *data = [NSData dataWithContentsOfURL:url options:0 error:nil];
    if (!data.length || data.length > SGProblemReportMaxBytes) return nil;
    id object = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
    if (![object isKindOfClass:NSDictionary.class]) return nil;
    NSDictionary *payload = object;
    id format = payload[@"format"];
    if (![format isKindOfClass:NSNumber.class] || CFGetTypeID((__bridge CFTypeRef)format) == CFBooleanGetTypeID()
        || [format integerValue] != 1) return nil;
    NSString *kind = payload[@"kind"];
    NSString *createdAt = payload[@"createdAt"];
    NSCharacterSet *spaces = NSCharacterSet.whitespaceAndNewlineCharacterSet;
    if (![kind isKindOfClass:NSString.class] || [kind stringByTrimmingCharactersInSet:spaces].length == 0) return nil;
    if (!sgTimestampIsValid(createdAt)) return nil;
    if (![payload[@"context"] isKindOfClass:NSDictionary.class]) return nil;
    NSMutableDictionary *report = [payload mutableCopy];
    report[@"url"] = url;
    // Internal sort key, never written back: reports created in the same millisecond still order
    // by the file's modification time.
    NSDate *modified = nil;
    if ([url getResourceValue:&modified forKey:NSURLContentModificationDateKey error:nil] && modified) report[@"modifiedAt"] = modified;
    return report;
}

NSArray<NSDictionary *> *SGReadProblemReportsInDirectory(NSURL *directory, NSError **error) {
    if (!directory) return @[];
    NSFileManager *fileManager = NSFileManager.defaultManager;
    NSNumber *isDirectory = nil;
    if (![directory getResourceValue:&isDirectory forKey:NSURLIsDirectoryKey error:nil]) {
        // A directory that never existed has no reports and is not an error.
        return @[];
    }
    if (!isDirectory.boolValue || !sgDirectoryIsSafe(directory)) {
        if (error) *error = sgError(SGProblemReportErrorInvalidDirectory, @"Report directory is not a regular directory.");
        return @[];
    }
    NSArray<NSURL *> *urls = [fileManager contentsOfDirectoryAtURL:directory includingPropertiesForKeys:@[NSURLIsRegularFileKey, NSURLIsSymbolicLinkKey, NSURLFileSizeKey]
                                                           options:NSDirectoryEnumerationSkipsHiddenFiles error:error];
    if (!urls) return @[];
    NSMutableArray<NSDictionary *> *reports = [NSMutableArray array];
    for (NSURL *url in urls) {
        NSDictionary *report = sgReportAtURL(url);
        if (report) [reports addObject:report];
    }
    [reports sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
        NSComparisonResult result = [b[@"createdAt"] localizedStandardCompare:a[@"createdAt"]];
        if (result != NSOrderedSame) return result;
        NSDate *aDate = [a[@"modifiedAt"] isKindOfClass:NSDate.class] ? a[@"modifiedAt"] : [NSDate distantPast];
        NSDate *bDate = [b[@"modifiedAt"] isKindOfClass:NSDate.class] ? b[@"modifiedAt"] : [NSDate distantPast];
        result = [bDate compare:aDate];
        if (result != NSOrderedSame) return result;
        NSURL *aURL = [a[@"url"] isKindOfClass:NSURL.class] ? a[@"url"] : nil;
        NSURL *bURL = [b[@"url"] isKindOfClass:NSURL.class] ? b[@"url"] : nil;
        return [(bURL.path ?: @"") localizedStandardCompare:(aURL.path ?: @"")];
    }];
    return reports;
}

NSArray<NSDictionary *> *SGReadProblemReports(NSError **error) {
    return SGReadProblemReportsInDirectory(sgDirectory(), error);
}

// URLByStandardizingPath is available on both macOS and iOS, unlike standardizedFileURL.
static NSString *sgStandardPath(NSURL *url) {
    NSURL *standard = url.URLByStandardizingPath ?: url;
    return standard.path ?: @"";
}

static BOOL sgDeleteInDirectory(NSURL *directory, NSURL *url, BOOL pruneOnly, NSError **error) {
    if (!directory || !url.isFileURL) {
        if (error) *error = sgError(SGProblemReportErrorUnsafePath, @"Report URL is invalid.");
        return NO;
    }
    if (!sgDirectoryIsSafe(directory)) {
        // Deleting from an absent directory is a no-op; an invalid directory is not.
        NSNumber *exists = nil;
        if (![directory getResourceValue:&exists forKey:NSURLIsDirectoryKey error:nil]) return YES;
        if (error) *error = sgError(SGProblemReportErrorUnsafePath, @"Report directory is not safe.");
        return NO;
    }
    NSString *root = sgStandardPath(directory);
    NSString *path = sgStandardPath(url);
    NSString *prefix = [root hasSuffix:@"/"] ? root : [root stringByAppendingString:@"/"];
    if (![path hasPrefix:prefix] || path.length == prefix.length) {
        if (error) *error = sgError(SGProblemReportErrorUnsafePath, @"Refusing to delete a file outside the report directory.");
        return NO;
    }
    NSString *relative = [path substringFromIndex:prefix.length];
    if ([relative containsString:@"/"] || ![path.pathExtension.lowercaseString isEqualToString:@"json"]) {
        if (error) *error = sgError(SGProblemReportErrorUnsafePath, @"Refusing to delete a nested or non-report file.");
        return NO;
    }
    if (!sgIsRegularJSONFileAtURL(url)) {
        if (pruneOnly) return YES;
        if (error) *error = sgError(SGProblemReportErrorUnsafePath, @"Report is not a regular JSON file.");
        return NO;
    }
    return [NSFileManager.defaultManager removeItemAtURL:url error:error];
}

BOOL SGDeleteProblemReportInDirectory(NSURL *directory, NSURL *url, NSError **error) {
    return sgDeleteInDirectory(directory, url, NO, error);
}

BOOL SGDeleteProblemReport(NSURL *url, NSError **error) {
    return SGDeleteProblemReportInDirectory(sgDirectory(), url, error);
}

BOOL SGDeleteAllProblemReportsInDirectory(NSURL *directory, NSError **error) {
    if (!directory || !directory.isFileURL) {
        if (error) *error = sgError(SGProblemReportErrorInvalidDirectory, @"Report directory URL is invalid.");
        return NO;
    }
    NSFileManager *fm = NSFileManager.defaultManager;
    NSNumber *isDirectory = nil;
    if (![directory getResourceValue:&isDirectory forKey:NSURLIsDirectoryKey error:nil]) {
        // Nothing stored yet: deletion is a no-op.
        return YES;
    }
    if (!isDirectory.boolValue || !sgDirectoryIsSafe(directory)) {
        if (error) *error = sgError(SGProblemReportErrorInvalidDirectory, @"Report directory is not a regular directory.");
        return NO;
    }
    NSError *listError = nil;
    NSArray<NSURL *> *urls = [fm contentsOfDirectoryAtURL:directory
        includingPropertiesForKeys:@[NSURLIsRegularFileKey, NSURLIsSymbolicLinkKey]
                           options:NSDirectoryEnumerationSkipsHiddenFiles error:&listError];
    if (!urls) {
        if (error) *error = listError;
        return NO;
    }
    // Delete every regular top-level .json file in the report folder, including malformed or
    // oversized ones that do not parse as reports: otherwise "Delete all" could leave files behind
    // that the list does not show. Symlinks and non-JSON files are left untouched.
    for (NSURL *url in urls) {
        if (![url.pathExtension.lowercaseString isEqualToString:@"json"]) continue;
        NSNumber *symlink = nil, *regular = nil;
        if ([url getResourceValue:&symlink forKey:NSURLIsSymbolicLinkKey error:nil] && symlink.boolValue) continue;
        if (![url getResourceValue:&regular forKey:NSURLIsRegularFileKey error:nil] || !regular.boolValue) continue;
        NSError *removeError = nil;
        if (![fm removeItemAtURL:url error:&removeError]) {
            if (error) *error = removeError;
            return NO;
        }
    }
    return YES;
}

BOOL SGDeleteAllProblemReports(NSError **error) {
    NSURL *directory = sgDirectory();
    if (!SGDeleteAllProblemReportsInDirectory(directory, error)) return NO;
    // A pending crash flag must not point at a report that no longer exists.
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    if ([defaults objectForKey:SGKeyPendingCrashReport]) {
        BOOL hasCrash = NO;
        for (NSDictionary *report in SGReadProblemReportsInDirectory(directory, NULL)) {
            if ([report[@"kind"] isEqual:@"crash"]) { hasCrash = YES; break; }
        }
        if (!hasCrash) [defaults removeObjectForKey:SGKeyPendingCrashReport];
    }
    return YES;
}

static void sgPruneDirectory(NSURL *directory) {
    NSArray<NSDictionary *> *reports = SGReadProblemReportsInDirectory(directory, NULL);
    for (NSUInteger i = SGProblemReportMaxCount; i < reports.count; i++) {
        sgDeleteInDirectory(directory, reports[i][@"url"], YES, NULL);
    }
}

NSURL *SGWriteProblemReportToDirectory(NSURL *directory, NSString *kind, NSDictionary *context, NSError **error) {
    if (!directory || !directory.isFileURL) {
        if (error) *error = sgError(SGProblemReportErrorInvalidDirectory, @"Report directory URL is invalid.");
        return nil;
    }
    if (!sgEnsureDirectory(directory, error)) return nil;
    NSDictionary *payload = @{
        @"format": @1,
        @"kind": sgSafeKind(kind),
        @"createdAt": [sgTimestampFormatter() stringFromDate:[NSDate date]] ?: @"",
        @"context": sgSafeContext(context),
    };
    NSData *data = [NSJSONSerialization dataWithJSONObject:payload options:NSJSONWritingPrettyPrinted | NSJSONWritingSortedKeys error:error];
    if (!data) return nil;
    if (data.length > SGProblemReportMaxBytes) {
        if (error) *error = sgError(SGProblemReportErrorWriteFailed, @"Report is too large to store.");
        return nil;
    }
    NSURL *url = [directory URLByAppendingPathComponent:[NSString stringWithFormat:@"%@-%@.json", payload[@"kind"], NSUUID.UUID.UUIDString.lowercaseString]];
    if (![data writeToURL:url options:NSDataWritingAtomic error:error]) return nil;
    sgPruneDirectory(directory);
    return url;
}

NSURL *SGWriteProblemReport(NSString *kind, NSDictionary *context, NSError **error) {
    return SGWriteProblemReportToDirectory(sgDirectory(), kind, context, error);
}

static NSURL *sgNewestCrashReport(void) {
    for (NSDictionary *report in SGReadProblemReportsInDirectory(sgDirectory(), NULL)) {
        if ([report[@"kind"] isEqualToString:@"uncaught-exception"]) return report[@"url"];
    }
    return nil;
}

NSURL *SGProblemReportPendingCrashURL(void) {
    if (!sgDefaultsFlag(SGKeyPendingCrashReport, NO)) return nil;
    NSURL *url = sgNewestCrashReport();
    if (!url) [[NSUserDefaults standardUserDefaults] removeObjectForKey:SGKeyPendingCrashReport];
    return url;
}

BOOL SGAcknowledgeProblemReport(NSURL *url) {
    if (!url) return NO;
    NSDictionary *report = sgReportAtURL(url);
    if (!report) return NO;
    if ([report[@"kind"] isEqualToString:@"uncaught-exception"]) {
        NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
        NSURL *pending = sgNewestCrashReport();
        if (!pending || [sgStandardPath(pending) isEqualToString:sgStandardPath(url)]) {
            [defaults removeObjectForKey:SGKeyPendingCrashReport];
        }
    }
    return YES;
}

void SGRecordUncaughtException(NSException *exception) {
    if (!SGLocalCrashReportsEnabled()) return;
    if (sgCapturingException) return;
    sgCapturingException = YES;
    @try {
        NSMutableDictionary *context = [sgCrashBuildMetadata() mutableCopy];
        context[@"name"] = exception.name ?: @"NSException";
        context[@"reason"] = exception.reason ?: @"";
        context[@"callStack"] = exception.callStackSymbols ?: @[];
        if (SGWriteProblemReport(@"uncaught-exception", context, NULL)) {
            [[NSUserDefaults standardUserDefaults] setBool:YES forKey:SGKeyPendingCrashReport];
        }
    } @catch (__unused NSException *ignored) {
        // A report failure must never replace the exception being reported.
    } @finally {
        sgCapturingException = NO;
    }
}

static void sgExceptionHandler(NSException *exception) {
    SGRecordUncaughtException(exception);
    if (sgPreviousExceptionHandler) sgPreviousExceptionHandler(exception);
}

void SGInstallProblemReportExceptionCapture(void) {
    @synchronized (NSProcessInfo.processInfo) {
        if (sgExceptionCaptureInstalled) return;
        sgPreviousExceptionHandler = NSGetUncaughtExceptionHandler();
        NSSetUncaughtExceptionHandler(&sgExceptionHandler);
        sgExceptionCaptureInstalled = YES;
    }
}

__attribute__((constructor)) static void SGProblemReportCaptureInit(void) {
    SGInstallProblemReportExceptionCapture();
}
