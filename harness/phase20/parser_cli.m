#import <Foundation/Foundation.h>
#import "App/About/UpdateParser.h"

// Reads GitHub releases-list JSON on stdin and prints the result of the real compiled parser for
// the policy this binary was compiled with, plus per-release diagnostics. Used by the Phase 20
// live check and the controlled-fixture validation.
int main(int argc, char *argv[]) {
    (void)argc; (void)argv;
    @autoreleasepool {
        NSData *data = [[NSFileHandle fileHandleWithStandardInput] readDataToEndOfFile];
        NSString *policy = SGUpdatePolicyForBuild();
        NSMutableArray<NSDictionary *> *diagnostics = [NSMutableArray array];
        NSArray<NSDictionary *> *releases = SGUpdateParseReleasesForPolicy(data, policy, diagnostics);
        if (!releases) {
            printf("policy=%s current=%s valid=0 offered=0\n", policy.UTF8String,
                   (SGUpdateCurrentPreviewVersion() ?: @"(none)").UTF8String);
            for (NSDictionary *diag in diagnostics) {
                printf("diagnostic tag=%s version=%s valid=%d offered=%d reason=%s expected=%s\n",
                       [diag[@"tag_name"] UTF8String] ?: "",
                       [diag[@"version"] UTF8String] ?: "",
                       [diag[@"valid"] boolValue] ? 1 : 0,
                       [diag[@"offered"] boolValue] ? 1 : 0,
                       [diag[@"reason"] UTF8String] ?: "",
                       [diag[@"expectedAsset"] UTF8String] ?: "(none)");
            }
            return 2;
        }
        printf("policy=%s current=%s valid=1 offered=%lu\n", policy.UTF8String,
               (SGUpdateCurrentPreviewVersion() ?: @"(none)").UTF8String, (unsigned long)releases.count);
        for (NSDictionary *diag in diagnostics) {
            printf("diagnostic tag=%s version=%s valid=%d offered=%d reason=%s expected=%s asset=%s\n",
                   [diag[@"tag_name"] UTF8String] ?: "",
                   [diag[@"version"] UTF8String] ?: "",
                   [diag[@"valid"] boolValue] ? 1 : 0,
                   [diag[@"offered"] boolValue] ? 1 : 0,
                   [diag[@"reason"] UTF8String] ?: "",
                   [diag[@"expectedAsset"] UTF8String] ?: "(none)",
                   [diag[@"assetName"] UTF8String] ?: "(none)");
        }
        for (NSDictionary *release in releases) {
            printf("release version=%s preview=%d download=%s label=%s\n",
                   [release[@"version"] UTF8String] ?: "",
                   [release[@"isDevelopmentPreview"] boolValue] ? 1 : 0,
                   [release[@"download"] length] ? [release[@"download"] UTF8String] : "(none)",
                   [SGUpdateReleaseLabel(release[@"version"], [release[@"isDevelopmentPreview"] boolValue]) UTF8String]);
        }
        return 0;
    }
}
