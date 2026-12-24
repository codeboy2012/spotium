// Phase 16 diagnostics lifecycle checks: local storage, size limits, invalid report safety,
// explicit deletion (including malformed/oversized files), symlink refusal and no leftover files.
// Uses an isolated temporary directory; never the user's Documents folder.
#import <Foundation/Foundation.h>
#import "Shared/Diagnostics/SGProblemReportStore.h"

static int failures = 0;
static int checks = 0;

static void check(BOOL condition, NSString *label, NSString *detail) {
    checks++;
    if (condition) {
        printf("PASS %s\n", label.UTF8String);
    } else {
        failures++;
        printf("FAIL %s%s%s\n", label.UTF8String, detail.length ? " -- " : "", detail.UTF8String ?: "");
    }
}

static BOOL writeData(NSURL *url, NSData *data) {
    return [data writeToURL:url atomically:YES];
}

static NSData *jsonData(id object) {
    return [NSJSONSerialization dataWithJSONObject:object options:0 error:nil];
}

int main(void) {
    @autoreleasepool {
        NSFileManager *fm = NSFileManager.defaultManager;
        NSURL *root = [[NSURL fileURLWithPath:NSTemporaryDirectory() isDirectory:YES]
            URLByAppendingPathComponent:[NSString stringWithFormat:@"spotium-diag16-%@", NSUUID.UUID.UUIDString] isDirectory:YES];
        NSURL *dir = [root URLByAppendingPathComponent:@"Reports" isDirectory:YES];
        [fm createDirectoryAtURL:dir withIntermediateDirectories:YES attributes:nil error:nil];

        // 1. A written report is local, bounded and readable.
        NSMutableString *longString = [NSMutableString string];
        for (int i = 0; i < 6000; i++) [longString appendString:@"x"];
        NSMutableArray *longArray = [NSMutableArray array];
        for (int i = 0; i < 500; i++) [longArray addObject:@(i)];
        NSError *error = nil;
        NSURL *first = SGWriteProblemReportToDirectory(dir, @"  Crash!!  ", @{
            @"note": longString, @"items": longArray, @"nested": @{@"ok": @YES},
        }, &error);
        check(first != nil && [fm fileExistsAtPath:first.path], @"report is written locally", error.localizedDescription);
        NSNumber *size = nil;
        [first getResourceValue:&size forKey:NSURLFileSizeKey error:nil];
        check(size.unsignedLongLongValue > 0 && size.unsignedLongLongValue <= SGProblemReportMaxBytes,
              @"report stays within the size limit", [NSString stringWithFormat:@"%llu bytes", size.unsignedLongLongValue]);
        check([first.path hasPrefix:dir.path], @"report lives inside the report folder", first.path);

        NSArray<NSDictionary *> *reports = SGReadProblemReportsInDirectory(dir, &error);
        check(reports.count == 1, @"written report is read back", [NSString stringWithFormat:@"%lu", (unsigned long)reports.count]);
        NSDictionary *payload = reports.firstObject[@"context"];
        check([payload[@"note"] length] <= 4097, @"long string context is capped", [NSString stringWithFormat:@"%lu chars", (unsigned long)[payload[@"note"] length]]);
        check([payload[@"items"] count] <= 100, @"long array context is capped", [NSString stringWithFormat:@"%lu items", (unsigned long)[payload[@"items"] count]]);
        NSString *kind = reports.firstObject[@"kind"];
        check([kind containsString:@"crash"] && [kind rangeOfCharacterFromSet:[NSCharacterSet characterSetWithCharactersInString:@"abcdefghijklmnopqrstuvwxyz0123456789-"].invertedSet].location == NSNotFound,
              @"kind is normalized to a safe filename token", kind);

        // 2. Invalid or foreign files are skipped by the list but still occupy the folder.
        NSURL *malformed = [dir URLByAppendingPathComponent:@"bad.json"];
        writeData(malformed, [@"{not json" dataUsingEncoding:NSUTF8StringEncoding]);
        NSURL *boolFormat = [dir URLByAppendingPathComponent:@"bool.json"];
        writeData(boolFormat, jsonData(@{@"format": @YES, @"kind": @"crash", @"createdAt": @"2026-01-01T00:00:00Z", @"context": @{}}));
        NSURL *emptyKind = [dir URLByAppendingPathComponent:@"empty.json"];
        writeData(emptyKind, jsonData(@{@"format": @1, @"kind": @"   ", @"createdAt": @"2026-01-01T00:00:00Z", @"context": @{}}));
        NSURL *noContext = [dir URLByAppendingPathComponent:@"nocontext.json"];
        writeData(noContext, jsonData(@{@"format": @1, @"kind": @"crash", @"createdAt": @"2026-01-01T00:00:00Z", @"context": @[]}));
        NSURL *badDate = [dir URLByAppendingPathComponent:@"baddate.json"];
        writeData(badDate, jsonData(@{@"format": @1, @"kind": @"crash", @"createdAt": @"yesterday", @"context": @{}}));
        NSURL *good = [dir URLByAppendingPathComponent:@"good.json"];
        writeData(good, jsonData(@{@"format": @1, @"kind": @"crash", @"createdAt": @"2026-01-02T00:00:00Z", @"context": @{@"safe": @YES}}));
        NSMutableData *huge = [NSMutableData dataWithData:jsonData(@{@"format": @1, @"kind": @"crash", @"createdAt": @"2026-01-01T00:00:00Z", @"context": @{@"pad": @""}})];
        [huge appendData:[NSMutableData dataWithLength:SGProblemReportMaxBytes + 1024]];
        NSURL *oversized = [dir URLByAppendingPathComponent:@"huge.json"];
        writeData(oversized, huge);
        NSURL *note = [dir URLByAppendingPathComponent:@"note.txt"];
        writeData(note, [@"keep" dataUsingEncoding:NSUTF8StringEncoding]);
        NSURL *nested = [dir URLByAppendingPathComponent:@"nested" isDirectory:YES];
        [fm createDirectoryAtURL:nested withIntermediateDirectories:YES attributes:nil error:nil];
        NSURL *nestedReport = [nested URLByAppendingPathComponent:@"inside.json"];
        writeData(nestedReport, jsonData(@{@"format": @1, @"kind": @"crash", @"createdAt": @"2026-01-01T00:00:00Z", @"context": @{}}));
        NSURL *outside = [root URLByAppendingPathComponent:@"outside.json"];
        writeData(outside, jsonData(@{@"format": @1, @"kind": @"crash", @"createdAt": @"2026-01-01T00:00:00Z", @"context": @{}}));
        NSURL *link = [dir URLByAppendingPathComponent:@"link.json"];
        [fm createSymbolicLinkAtURL:link withDestinationURL:outside error:nil];

        NSArray<NSDictionary *> *afterInvalid = SGReadProblemReportsInDirectory(dir, nil);
        check(afterInvalid.count == 2, @"invalid reports are skipped, valid ones remain",
              [NSString stringWithFormat:@"%lu", (unsigned long)afterInvalid.count]);
        for (NSDictionary *report in afterInvalid) {
            check([report[@"url"] isKindOfClass:NSURL.class], @"report entry has a URL", nil);
        }

        // 3. Single deletion refuses nested, symlinked, non-JSON and outside paths.
        NSError *deleteError = nil;
        check(!SGDeleteProblemReportInDirectory(dir, nestedReport, &deleteError), @"nested report cannot be deleted directly", nil);
        check([fm fileExistsAtPath:nestedReport.path], @"nested report is left in place", nil);
        deleteError = nil;
        check(!SGDeleteProblemReportInDirectory(dir, link, &deleteError), @"symlink report cannot be deleted directly", nil);
        check([fm fileExistsAtPath:link.path] || [fm destinationOfSymbolicLinkAtPath:link.path error:nil] != nil, @"symlink is left in place", nil);
        deleteError = nil;
        check(!SGDeleteProblemReportInDirectory(dir, note, &deleteError), @"non-JSON file cannot be deleted directly", nil);
        check([fm fileExistsAtPath:note.path], @"non-JSON file is left in place", nil);
        deleteError = nil;
        check(!SGDeleteProblemReportInDirectory(dir, outside, &deleteError), @"file outside the folder cannot be deleted", nil);
        check([fm fileExistsAtPath:outside.path], @"outside file is left in place", nil);
        check(SGDeleteProblemReportInDirectory(dir, good, &deleteError), @"valid report can be deleted", deleteError.localizedDescription);
        check(![fm fileExistsAtPath:good.path], @"deleted report is gone from disk", nil);

        // 4. Delete all removes every top-level regular JSON file, including malformed and
        // oversized reports the list did not show, and leaves unrelated files and symlinks.
        deleteError = nil;
        check(SGDeleteAllProblemReportsInDirectory(dir, &deleteError), @"delete all succeeds", deleteError.localizedDescription);
        check(![fm fileExistsAtPath:first.path], @"written report removed by delete all", nil);
        check(![fm fileExistsAtPath:malformed.path], @"malformed JSON removed by delete all", nil);
        check(![fm fileExistsAtPath:boolFormat.path], @"boolean-format report removed by delete all", nil);
        check(![fm fileExistsAtPath:emptyKind.path], @"empty-kind report removed by delete all", nil);
        check(![fm fileExistsAtPath:noContext.path], @"context-less report removed by delete all", nil);
        check(![fm fileExistsAtPath:oversized.path], @"oversized file removed by delete all", nil);
        check([fm fileExistsAtPath:note.path], @"non-JSON file kept by delete all", nil);
        check([fm fileExistsAtPath:nestedReport.path], @"nested folder kept by delete all", nil);
        check([fm destinationOfSymbolicLinkAtPath:link.path error:nil] != nil && [fm fileExistsAtPath:outside.path],
              @"symlink and its target kept by delete all", nil);
        NSArray<NSDictionary *> *none = SGReadProblemReportsInDirectory(dir, nil);
        check(none.count == 0, @"no reports remain after delete all", [NSString stringWithFormat:@"%lu", (unsigned long)none.count]);

        // 5. Deletion in an absent folder is a no-op; a file or symlink used as the folder is rejected.
        NSURL *absent = [root URLByAppendingPathComponent:@"Absent" isDirectory:YES];
        check(SGDeleteAllProblemReportsInDirectory(absent, &deleteError), @"delete all in an absent folder is a no-op", deleteError.localizedDescription);
        NSURL *notADirectory = [root URLByAppendingPathComponent:@"not-a-dir"];
        writeData(notADirectory, [@"file" dataUsingEncoding:NSUTF8StringEncoding]);
        deleteError = nil;
        check(!SGDeleteAllProblemReportsInDirectory(notADirectory, &deleteError) && deleteError.code == SGProblemReportErrorInvalidDirectory,
              @"file used as report folder is rejected", deleteError.localizedDescription);
        NSURL *dirLink = [root URLByAppendingPathComponent:@"ReportsLink" isDirectory:YES];
        [fm createSymbolicLinkAtURL:dirLink withDestinationURL:dir error:nil];
        deleteError = nil;
        check(!SGDeleteAllProblemReportsInDirectory(dirLink, &deleteError) && deleteError.code == SGProblemReportErrorInvalidDirectory,
              @"symlinked report folder is rejected", deleteError.localizedDescription);

        // 6. A symlinked report file is never followed by the reader.
        NSURL *reportDir2 = [root URLByAppendingPathComponent:@"Reports2" isDirectory:YES];
        [fm createDirectoryAtURL:reportDir2 withIntermediateDirectories:YES attributes:nil error:nil];
        NSURL *target = [root URLByAppendingPathComponent:@"target.json"];
        writeData(target, jsonData(@{@"format": @1, @"kind": @"crash", @"createdAt": @"2026-01-03T00:00:00Z", @"context": @{}}));
        NSURL *link2 = [reportDir2 URLByAppendingPathComponent:@"link.json"];
        [fm createSymbolicLinkAtURL:link2 withDestinationURL:target error:nil];
        check(SGReadProblemReportsInDirectory(reportDir2, nil).count == 0, @"reader refuses a symlinked report", nil);

        // 7. The count cap prunes the oldest reports and keeps the newest.
        NSMutableArray<NSURL *> *written = [NSMutableArray array];
        for (int i = 0; i < 55; i++) {
            NSURL *url = SGWriteProblemReportToDirectory(reportDir2, @"crash", @{@"index": @(i)}, nil);
            if (url) [written addObject:url];
        }
        NSArray<NSDictionary *> *capped = SGReadProblemReportsInDirectory(reportDir2, nil);
        check(written.count == 55, @"all bounded writes returned a path", [NSString stringWithFormat:@"%lu", (unsigned long)written.count]);
        check(capped.count == 50, @"report count is capped at 50", [NSString stringWithFormat:@"%lu", (unsigned long)capped.count]);
        check(capped.count > 0 && [capped.firstObject[@"context"][@"index"] intValue] == 54, @"newest report is kept first",
              [NSString stringWithFormat:@"%@", capped.firstObject[@"context"]]);
        NSInteger remaining = 0;
        for (NSURL *url in [fm contentsOfDirectoryAtURL:reportDir2 includingPropertiesForKeys:@[NSURLIsSymbolicLinkKey] options:0 error:nil]) {
            NSNumber *symlink = nil;
            if ([url getResourceValue:&symlink forKey:NSURLIsSymbolicLinkKey error:nil] && symlink.boolValue) continue;
            if ([url.pathExtension isEqualToString:@"json"]) remaining++;
        }
        check(remaining == 50, @"pruned reports are removed from disk", [NSString stringWithFormat:@"%ld", (long)remaining]);

        // 8. Crash capture switches remain opt-in/local and have safe defaults.
        NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
        [defaults removeObjectForKey:SGKeyLocalCrashReports];
        [defaults removeObjectForKey:SGKeyAskAfterCrash];
        check(SGLocalCrashReportsEnabled() && SGAskAfterCrashEnabled(), @"local crash capture and ask switch default on", nil);
        [defaults setBool:NO forKey:SGKeyLocalCrashReports];
        check(!SGLocalCrashReportsEnabled(), @"local crash capture can be switched off", nil);
        [defaults setBool:NO forKey:SGKeyAskAfterCrash];
        check(!SGAskAfterCrashEnabled(), @"ask-after-crash can be switched off", nil);
        [defaults removeObjectForKey:SGKeyLocalCrashReports];
        [defaults removeObjectForKey:SGKeyAskAfterCrash];

        [fm removeItemAtURL:root error:nil];
        printf("diagnostics checks: %d, failures: %d\n", checks, failures);
    }
    return failures ? 1 : 0;
}
