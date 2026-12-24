#import <Foundation/Foundation.h>
#import "App/About/UpdateParser.h"

// Phase 23 testing-only probe around the real compiled update parser. It prints JSON describing
// parsed entries, diagnostics, update availability against the compiled current version, and
// preview labels. It never contacts GitHub and changes no application code.
int main(int argc, char *argv[]) {
    (void)argc; (void)argv;
    @autoreleasepool {
        NSData *data = [[NSFileHandle fileHandleWithStandardInput] readDataToEndOfFile];
        NSString *policy = SGUpdatePolicyForBuild();
        NSString *current = SGUpdateCurrentPreviewVersion();
        NSMutableArray<NSDictionary *> *diagnostics = [NSMutableArray array];
        NSArray<NSDictionary *> *releases = SGUpdateParseReleasesForPolicy(data, policy, diagnostics);
        if (!releases) {
            NSMutableArray *mapped = [NSMutableArray array];
            for (NSDictionary *diag in diagnostics) {
                [mapped addObject:@{
                    @"tag_name": diag[@"tag_name"] ?: @"",
                    @"version": diag[@"version"] ?: @"",
                    @"valid": @([diag[@"valid"] boolValue]),
                    @"reason": diag[@"reason"] ?: @"",
                    @"expectedAsset": diag[@"expectedAsset"] ?: @"",
                    @"assetCount": diag[@"assetCount"] ?: @0,
                }];
            }
            NSDictionary *out = @{@"policy": policy, @"currentPreviewVersion": current ?: @"",
                                  @"parsed": @NO, @"releases": @[], @"diagnostics": mapped};
            NSData *json = [NSJSONSerialization dataWithJSONObject:out options:NSJSONWritingPrettyPrinted error:NULL];
            fwrite(json.bytes, 1, json.length, stdout);
            return 2;
        }
        NSMutableArray *entries = [NSMutableArray array];
        for (NSDictionary *release in releases) {
            NSString *version = release[@"version"] ?: @"";
            BOOL newer = NO;
#if SG_DEVELOPMENT_PREVIEW
            if (current.length && version.length) newer = SGUpdatePreviewVersionIsNewer(version, current);
#endif
            NSString *label = SGUpdateReleaseLabel(version, [release[@"isDevelopmentPreview"] boolValue]);
            [entries addObject:@{
                @"version": version,
                @"notes": release[@"notes"] ?: @"",
                @"date": release[@"date"] ?: @"",
                @"url": release[@"url"] ?: @"",
                @"download": release[@"download"] ?: @"",
                @"channel": release[@"channel"] ?: @"",
                @"isDevelopmentPreview": @([release[@"isDevelopmentPreview"] boolValue]),
                @"expectedAssetName": release[@"expectedAssetName"] ?: @"",
                @"assetName": release[@"assetName"] ?: @"",
                @"assetSize": release[@"assetSize"] ?: @0,
                @"assetDigest": release[@"assetDigest"] ?: @"",
                @"newerThanCurrent": @(newer),
                @"offeredUpdate": @(newer && [release[@"isDevelopmentPreview"] boolValue]),
                @"label": label ?: @"",
            }];
        }
        NSMutableArray *mapped = [NSMutableArray array];
        for (NSDictionary *diag in diagnostics) {
            [mapped addObject:@{
                @"tag_name": diag[@"tag_name"] ?: @"",
                @"version": diag[@"version"] ?: @"",
                @"valid": @([diag[@"valid"] boolValue]),
                @"reason": diag[@"reason"] ?: @"",
                @"expectedAsset": diag[@"expectedAsset"] ?: @"",
                @"assetCount": diag[@"assetCount"] ?: @0,
            }];
        }
        NSDictionary *out = @{@"policy": policy, @"currentPreviewVersion": current ?: @"",
                              @"parsed": @YES, @"releases": entries, @"diagnostics": mapped};
        NSData *json = [NSJSONSerialization dataWithJSONObject:out options:NSJSONWritingPrettyPrinted error:NULL];
        fwrite(json.bytes, 1, json.length, stdout);
        return 0;
    }
}
