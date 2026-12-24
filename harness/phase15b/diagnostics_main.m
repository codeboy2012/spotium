#import <Foundation/Foundation.h>
#import "Shared/Diagnostics/SGProblemReportStore.h"

static int failures;
static void check(BOOL ok, NSString *name) {
    printf("%s %s\n", ok ? "PASS" : "FAIL", name.UTF8String);
    if (!ok) failures++;
}

static NSURL *freshDirectory(NSString *name) {
    return [NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:
        [NSString stringWithFormat:@"sg-report-%@-%@", name, NSUUID.UUID.UUIDString]] isDirectory:YES];
}

static BOOL writeFile(NSURL *url, NSData *data) {
    return [data writeToURL:url atomically:YES];
}

int main(void) {
    @autoreleasepool {
        check([SGProblemReportDirectoryURL().path hasSuffix:@"Spotium/Reports"], @"report directory is scoped");
        check([SGProblemReportErrorDomain isEqualToString:@"com.spotium.problem-report"], @"error domain is stable");
        check(SGProblemReportMaxCount >= 10 && SGProblemReportMaxBytes >= 65536, @"retention limits are set");

        NSURL *dir = freshDirectory(@"main");
        NSError *error = nil;

        // Writing: unsafe values become JSON-safe and the file is a valid report.
        NSURL *report = SGWriteProblemReportToDirectory(dir, @"diagnostic", @{
            @"object": [NSObject new],
            @"ok": @YES,
            @"nan": @(NAN),
            @"nested": @[@1, @[@2, @{@"deep": @3}]],
        }, &error);
        check(report != nil && [[NSFileManager defaultManager] fileExistsAtPath:report.path], @"report is written atomically");
        NSData *stored = report ? [NSData dataWithContentsOfURL:report] : nil;
        NSDictionary *decoded = stored ? [NSJSONSerialization JSONObjectWithData:stored options:0 error:&error] : nil;
        check([decoded[@"context"][@"object"] isKindOfClass:NSString.class] && [decoded[@"context"][@"ok"] boolValue],
              @"unsafe values are made JSON-safe");
        check([decoded[@"context"][@"nan"] isKindOfClass:NSString.class] && [decoded[@"format"] integerValue] == 1,
              @"non-finite numbers and format are safe");

        // Reading and sorting.
        NSArray<NSDictionary *> *reports = SGReadProblemReportsInDirectory(dir, &error);
        check(reports.count == 1 && [reports.firstObject[@"kind"] isEqualToString:@"diagnostic"],
              @"written report is read back");
        check([reports.firstObject[@"url"] isKindOfClass:NSURL.class], @"read report carries its URL");

        // Kind is turned into a safe filename inside the directory.
        NSURL *odd = SGWriteProblemReportToDirectory(dir, @"../Bad Name!", @{@"note": @"x"}, &error);
        NSString *root = dir.URLByStandardizingPath.path;
        check(odd != nil && [odd.path hasPrefix:[root stringByAppendingString:@"/"]]
              && ![odd.lastPathComponent containsString:@"/"] && [odd.pathExtension isEqualToString:@"json"],
              @"kind cannot escape the report directory");

        // Malformed, nested and linked files are ignored.
        NSURL *outside = [NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:
            [NSString stringWithFormat:@"sg-outside-%@.json", NSUUID.UUID.UUIDString]]];
        NSData *manualJSON = [NSJSONSerialization dataWithJSONObject:@{
            @"format": @1, @"kind": @"manual", @"createdAt": @"2026-12-23T00:00:00Z", @"context": @{},
        } options:0 error:nil];
        writeFile(outside, manualJSON);
        writeFile([dir URLByAppendingPathComponent:@"garbage.json"], [@"not json" dataUsingEncoding:NSUTF8StringEncoding]);
        writeFile([dir URLByAppendingPathComponent:@"empty.json"], [NSData data]);
        writeFile([dir URLByAppendingPathComponent:@"array.json"], [@"[1,2,3]" dataUsingEncoding:NSUTF8StringEncoding]);
        writeFile([dir URLByAppendingPathComponent:@"format2.json"],
                  [@"{\"format\":2,\"kind\":\"x\",\"createdAt\":\"now\",\"context\":{}}" dataUsingEncoding:NSUTF8StringEncoding]);
        writeFile([dir URLByAppendingPathComponent:@"missing.json"],
                  [@"{\"format\":1,\"kind\":\"x\"}" dataUsingEncoding:NSUTF8StringEncoding]);
        writeFile([dir URLByAppendingPathComponent:@"note.txt"], [@"hello" dataUsingEncoding:NSUTF8StringEncoding]);
        writeFile([dir URLByAppendingPathComponent:@"manual.json"], manualJSON);
        NSURL *sub = [dir URLByAppendingPathComponent:@"sub" isDirectory:YES];
        [[NSFileManager defaultManager] createDirectoryAtURL:sub withIntermediateDirectories:YES attributes:nil error:nil];
        writeFile([sub URLByAppendingPathComponent:@"nested.json"], manualJSON);
        NSURL *link = [dir URLByAppendingPathComponent:@"link.json"];
        [[NSFileManager defaultManager] createSymbolicLinkAtURL:link withDestinationURL:outside error:nil];

        reports = SGReadProblemReportsInDirectory(dir, &error);
        check(reports.count == 3, @"malformed, nested and linked reports are ignored (3 valid)");

        // Deleting only accepts regular JSON files inside the directory.
        error = nil;
        check(!SGDeleteProblemReportInDirectory(dir, outside, &error) && error.code == SGProblemReportErrorUnsafePath,
              @"deleting outside the directory is refused");
        error = nil;
        check(!SGDeleteProblemReportInDirectory(dir, [sub URLByAppendingPathComponent:@"nested.json"], &error)
              && error.code == SGProblemReportErrorUnsafePath, @"deleting a nested report is refused");
        error = nil;
        check(!SGDeleteProblemReportInDirectory(dir, [dir URLByAppendingPathComponent:@"note.txt"], &error)
              && error.code == SGProblemReportErrorUnsafePath, @"deleting a non-JSON file is refused");
        error = nil;
        check(!SGDeleteProblemReportInDirectory(dir, link, &error) && error.code == SGProblemReportErrorUnsafePath,
              @"deleting a symlinked report is refused");
        error = nil;
        check(SGDeleteProblemReportInDirectory(dir, [dir URLByAppendingPathComponent:@"manual.json"], &error)
              && ![[NSFileManager defaultManager] fileExistsAtPath:[dir URLByAppendingPathComponent:@"manual.json"].path],
              @"deleting a valid local report succeeds");

        // A directory path that is really a file is refused.
        NSURL *notADirectory = [NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:
            [NSString stringWithFormat:@"sg-file-%@", NSUUID.UUID.UUIDString]]];
        writeFile(notADirectory, [@"file" dataUsingEncoding:NSUTF8StringEncoding]);
        error = nil;
        check(SGWriteProblemReportToDirectory(notADirectory, @"diagnostic", @{}, &error) == nil
              && error.code == SGProblemReportErrorInvalidDirectory, @"a file cannot be used as the report directory");

        // Retention: the oldest reports are pruned past the cap.
        NSURL *many = freshDirectory(@"many");
        for (NSUInteger i = 0; i < SGProblemReportMaxCount + 5; i++) {
            NSURL *one = SGWriteProblemReportToDirectory(many, @"diagnostic", @{@"index": @(i)}, NULL);
            if (!one) { check(NO, @"retention write failed"); break; }
        }
        NSArray<NSDictionary *> *kept = SGReadProblemReportsInDirectory(many, NULL);
        check(kept.count == SGProblemReportMaxCount, @"report count is capped at SGProblemReportMaxCount");
        NSNumber *newest = kept.firstObject[@"context"][@"index"];
        NSNumber *oldest = kept.lastObject[@"context"][@"index"];
        check([newest unsignedIntegerValue] == SGProblemReportMaxCount + 4 && [oldest unsignedIntegerValue] >= 5,
              @"retention keeps the newest reports");

        // Acknowledging: valid reports answer YES, malformed ones NO, and a pending crash notice clears.
        NSURL *crash = SGWriteProblemReportToDirectory(dir, @"uncaught-exception", @{@"name": @"NSException"}, NULL);
        check(crash != nil, @"crash report is written");
        [[NSUserDefaults standardUserDefaults] setBool:YES forKey:SGKeyPendingCrashReport];
        check(SGAcknowledgeProblemReport(crash), @"valid crash report is acknowledged");
        check([[NSUserDefaults standardUserDefaults] objectForKey:SGKeyPendingCrashReport] == nil,
              @"acknowledging clears the pending crash flag");
        check(!SGAcknowledgeProblemReport([dir URLByAppendingPathComponent:@"garbage.json"]),
              @"malformed report cannot be acknowledged");

        // Local crash capture honours the opt-out and does not claim a report when off.
        [[NSUserDefaults standardUserDefaults] setBool:NO forKey:SGKeyLocalCrashReports];
        [[NSUserDefaults standardUserDefaults] removeObjectForKey:SGKeyPendingCrashReport];
        SGRecordUncaughtException([NSException exceptionWithName:@"SGTest" reason:@"disabled" userInfo:nil]);
        check(SGProblemReportPendingCrashURL() == nil, @"uncaught exception capture respects the opt-out");
        SGInstallProblemReportExceptionCapture();
        check(!SGLocalCrashReportsEnabled() && SGAskAfterCrashEnabled(), @"report switches have their defaults");
        [[NSUserDefaults standardUserDefaults] removeObjectForKey:SGKeyLocalCrashReports];

        [[NSFileManager defaultManager] removeItemAtURL:dir error:nil];
        [[NSFileManager defaultManager] removeItemAtURL:many error:nil];
        [[NSFileManager defaultManager] removeItemAtURL:outside error:nil];
        [[NSFileManager defaultManager] removeItemAtURL:notADirectory error:nil];
        printf("diagnostics checks complete, failures: %d\n", failures);
    }
    return failures ? 1 : 0;
}
