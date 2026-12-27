#import <Foundation/Foundation.h>
#import "App/About/UpdateParser.h"

static int checks = 0, failures = 0;
static void check(BOOL condition, NSString *what) {
    checks++;
    if (!condition) {
        failures++;
        fprintf(stderr, "FAIL: %s\n", what.UTF8String);
    }
}

int main(int argc, char *argv[]) {
    (void)argc; (void)argv;
    @autoreleasepool {
        // Stable version comparison.
        check(SGUpdateVersionIsNewer(@"3.7.0", @"3.6.2"), @"3.7.0 is newer than 3.6.2");
        check(!SGUpdateVersionIsNewer(@"3.6.2", @"3.6.2"), @"same version is not newer");
        check(!SGUpdateVersionIsNewer(@"3.6.1", @"3.6.2"), @"older version is not newer");
        check(SGUpdateVersionIsNewer(@"3.10.0", @"3.9.9"), @"numeric comparison is per component, not lexical");
        check(!SGUpdateVersionIsNewer(@"3.9.9", @"3.10.0"), @"3.9.9 is older than 3.10.0");
        check(SGUpdateVersionIsNewer(@"v4.0.0", @"3.6.2"), @"leading v accepted");
        check(SGUpdateVersionIsNewer(@"4", @"3.6.2"), @"missing components count as zero");
        check(!SGUpdateVersionIsNewer(@"4.0.0-beta.1", @"3.6.2"), @"beta suffix is never a stable update");
        check(!SGUpdateVersionIsNewer(@"4.0.0-dev.1", @"3.6.2"), @"dev suffix is never a stable update");
        check(!SGUpdateVersionIsNewer(@"", @"3.6.2"), @"empty candidate is not newer");

        // Stable tag rules.
        check(SGUpdateTagIsStable(@"v3.6.2"), @"v3.6.2 is a stable tag");
        check(SGUpdateTagIsStable(@"12"), @"single number is stable");
        check(!SGUpdateTagIsStable(@"v1.4.0-beta.1"), @"Chroma beta tag is not stable");
        check(!SGUpdateTagIsStable(@"v3.6.2-dev.1"), @"Spotium dev tag is not stable");
        check(!SGUpdateTagIsStable(@"v3.6.2-rc.1"), @"rc tag is not stable");
        check(!SGUpdateTagIsStable(@"v3.6.2+build.5"), @"build metadata tag is not stable");
        check(!SGUpdateTagIsStable(@"v3..6"), @"empty numeric component rejected");
        check(!SGUpdateTagIsStable(@"nightly"), @"word tag rejected");

        // Invalid responses versus a valid empty list.
        check(SGUpdateParseReleases(nil) == nil, @"nil data is an invalid response");
        check(SGUpdateParseReleases([@"not json" dataUsingEncoding:NSUTF8StringEncoding]) == nil, @"broken JSON is invalid");
        check(SGUpdateParseReleases([@"{\"message\":\"Not Found\"}" dataUsingEncoding:NSUTF8StringEncoding]) == nil,
              @"object error reply is invalid, not an empty release list");
        NSData *empty = [@"[]" dataUsingEncoding:NSUTF8StringEncoding];
        NSArray<NSDictionary *> *none = SGUpdateParseReleases(empty);
        check(none != nil && none.count == 0, @"valid empty releases list parses as empty");

        NSString *json = @"["
            @"{\"tag_name\":\"v3.6.2\",\"draft\":false,\"prerelease\":false,\"body\":\"### Fixes\\n* older\",\"published_at\":\"2026-12-01T00:00:00Z\",\"html_url\":\"https://github.com/codeboy2012/spotium/releases/tag/v3.6.2\",\"assets\":[]},"
            @"{\"tag_name\":\"v9.0.0\",\"draft\":true,\"prerelease\":false,\"html_url\":\"https://example.invalid/draft\"},"
            @"{\"tag_name\":\"v8.0.0\",\"draft\":false,\"prerelease\":true,\"html_url\":\"https://example.invalid/pre\"},"
            @"{\"tag_name\":\"v7.0.0-dev.1\",\"draft\":false,\"prerelease\":false,\"html_url\":\"https://example.invalid/devtag\"},"
            @"{\"tag_name\":\"v3.7.0\",\"draft\":false,\"prerelease\":false,\"body\":\"### Features\\n* new thing ([abcdef1](https://github.com/x/y/commit/abcdef1))\",\"published_at\":\"2026-12-24T00:00:00Z\",\"html_url\":\"https://github.com/codeboy2012/spotium/releases/tag/v3.7.0\",\"assets\":[{\"name\":\"Spotium.ipa\",\"browser_download_url\":\"https://example.invalid/Spotium.ipa\"},{\"name\":\"Spotium.deb\",\"browser_download_url\":\"https://example.invalid/Spotium.deb\"}]},"
            @"{\"tag_name\":\"v3.8.0\",\"draft\":false,\"prerelease\":false,\"html_url\":\"http://insecure.invalid/page\",\"assets\":[{\"name\":\"x.deb\",\"browser_download_url\":\"http://insecure.invalid/x.deb\"}]},"
            @"\"not a dictionary\""
            @"]";
        NSArray<NSDictionary *> *parsed = SGUpdateParseReleasesForPolicy([json dataUsingEncoding:NSUTF8StringEncoding], SGUpdatePolicyProduction, nil);
        check(parsed.count == 3, @"only stable non-prerelease tags survive filtering");
        check([parsed[0][@"version"] isEqualToString:@"3.8.0"], @"newest stable version sorted first");
        check([parsed[1][@"version"] isEqualToString:@"3.7.0"], @"3.7.0 sorted second");
        check([parsed[2][@"version"] isEqualToString:@"3.6.2"], @"3.6.2 sorted third");
        check([parsed[0][@"download"] isEqualToString:@""], @"http download asset is rejected");
        check([parsed[0][@"url"] isEqualToString:@""], @"http release URL is rejected");
        check([parsed[1][@"download"] isEqualToString:@"https://example.invalid/Spotium.deb"], @"IPA asset skipped, deb asset chosen");
        check([parsed[2][@"download"] isEqualToString:@""], @"missing asset yields empty download URL");
        check([parsed[2][@"date"] isEqualToString:@"2026-12-01T00:00:00Z"], @"published_at preserved");
        check([parsed[1][@"notes"] rangeOfString:@"new thing"].location != NSNotFound, @"release body preserved");

        // Changelog parsing.
        NSString *body = @"## [3.7.0](https://example.invalid) (2026-12-24)\n\n"
            @"### Features\n\n"
            @"* **player:** faster start ([abcdef1](https://github.com/x/y/commit/abcdef1))\n"
            @"* a hand written line that wraps\n"
            @"  onto a second line\n\n"
            @"### Fixes\n\n"
            @"- [a link](https://example.invalid) fixed ([1234567](https://github.com/x/y/commit/1234567))\n"
            @"### Performance\n\n"
            @"* less work on the main thread\n"
            @"* \n"
            @"not a bullet\n";
        NSArray<NSDictionary *> *changes = SGUpdateParseChanges(body);
        check(changes.count == 4, @"four non-empty changelog rows parsed");
        check([changes[0][@"kind"] isEqualToString:@"Features"], @"Features heading kept");
        check([changes[0][@"text"] isEqualToString:@"player: faster start"], @"markdown bold and commit trailer stripped");
        check([changes[0][@"url"] isEqualToString:@"https://github.com/x/y/commit/abcdef1"], @"commit URL captured");
        check([changes[1][@"text"] rangeOfString:@"onto a second line"].location != NSNotFound, @"wrapped line joined");
        check([changes[2][@"kind"] isEqualToString:@"Fixes"], @"Fixes heading kept");
        check([changes[2][@"text"] isEqualToString:@"a link fixed"], @"markdown link text kept");
        check([changes[3][@"kind"] isEqualToString:@"Performance"], @"Performance heading kept");
        check(SGUpdateParseChanges(nil).count == 0, @"nil body returns no rows");
        check(SGUpdateParseChanges(@"").count == 0, @"empty body returns no rows");

        // GitHub error and rate-limit handling.
        check([SGUpdateFailureMessage(403) isEqualToString:@"asked too often"], @"HTTP 403 is a rate-limit message");
        check([SGUpdateFailureMessage(429) isEqualToString:@"asked too often"], @"HTTP 429 is a rate-limit message");
        check([SGUpdateFailureMessage(500) isEqualToString:@"check failed"], @"HTTP 500 is a generic failure");
        check([SGUpdateFailureMessage(0) isEqualToString:@"check failed"], @"transport failure is a generic failure");

        // Compiled policy selection and the preview-only parser stay isolated by build flag.
#if SG_DEVELOPMENT_PREVIEW
        check([SGUpdatePolicyForBuild() isEqualToString:SGUpdatePolicyDevelopmentPreview], @"preview build selects the development-preview policy");
        check(SGUpdatePreviewTagIsValid(@"v3.6.2-dev.1-preview"), @"preview build compiles the preview tag rules");
        check([SGUpdateCurrentPreviewVersion() hasSuffix:@"-dev.174"], @"preview build knows its current build 174 dev version");
#else
        check([SGUpdatePolicyForBuild() isEqualToString:SGUpdatePolicyProduction], @"production build selects the production policy");
        check(!SGUpdatePreviewTagIsValid(@"v3.6.2-dev.1-preview"), @"production build compiles preview rules out (fail closed)");
        check(SGUpdateCurrentPreviewVersion() == nil, @"production build has no preview version");
#endif

        // Cache namespaces are isolated between preview and production builds.
#if SG_DEVELOPMENT_PREVIEW
        check([SGUpdateCacheKey(@"releases") isEqualToString:@"spotifyglass.update.preview.releases"], @"preview release cache uses its own key");
        check([SGUpdateCacheKey(@"checked") isEqualToString:@"spotifyglass.update.preview.checked"], @"preview checked key is isolated");
#else
        check([SGUpdateCacheKey(@"releases") isEqualToString:@"spotifyglass.update.releases"], @"production release cache keeps its legacy key");
        check([SGUpdateCacheKey(@"checked") isEqualToString:@"spotifyglass.update.checked"], @"production checked key keeps its legacy key");
#endif

        if (failures) {
            fprintf(stderr, "%d/%d checks failed\n", failures, checks);
            return 1;
        }
        printf("update parser: %d/%d checks passed\n", checks, checks);
        return 0;
    }
}
