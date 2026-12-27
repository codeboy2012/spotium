#import <Foundation/Foundation.h>
#import "App/About/UpdateParser.h"
#import "App/About/UpdateChannel.h"

#ifndef SG_DEVELOPMENT_PREVIEW
#define SG_DEVELOPMENT_PREVIEW 0
#endif

// Phase 20 update-channel policy checks. Compiled twice by harness/phase20/test.sh:
//   production (no SG_DEVELOPMENT_PREVIEW): production policy, fail-closed preview stubs;
//   preview (-DSG_DEVELOPMENT_PREVIEW=1 -DSG_VERSION="3.6.2" -DSG_DEVELOPMENT_PREVIEW_BUILD=1):
//   development-preview policy with the real preview parser and validation.
static int checks = 0, failures = 0;

static void check(BOOL condition, NSString *what) {
    checks++;
    if (!condition) {
        failures++;
        fprintf(stderr, "FAIL: %s\n", what.UTF8String);
    }
}

static NSData *jsonData(id object) {
    return [NSJSONSerialization dataWithJSONObject:object options:0 error:NULL];
}

static NSDictionary *prodRelease(NSString *tag, BOOL draft, BOOL prerelease, NSArray *assets) {
    return @{
        @"tag_name": tag ?: @"",
        @"draft": @(draft),
        @"prerelease": @(prerelease),
        @"body": @"### Fixes\n* a fix",
        @"published_at": @"2026-12-24T00:00:00Z",
        @"html_url": [NSString stringWithFormat:@"https://github.com/codeboy2012/PwEevee/releases/tag/%@", tag ?: @"x"],
        @"assets": assets ?: @[],
    };
}

static NSDictionary *previewAsset(NSString *tag) {
    NSString *name = SGUpdatePreviewExpectedAssetName(tag);
    NSString *url = SGUpdatePreviewExpectedDownloadURL(tag, name);
    return @{
        @"name": name ?: @"",
        @"state": @"uploaded",
        @"size": @157016132,
        @"content_type": @"application/octet-stream",
        @"digest": [@"sha256:" stringByAppendingString:[@"" stringByPaddingToLength:64 withString:@"a" startingAtIndex:0]],
        @"browser_download_url": url ?: @"",
        @"url": @"https://api.github.com/repos/codeboy2012/spotium/releases/assets/123456",
    };
}

static NSDictionary *previewRelease(NSString *tag, NSString *body, NSArray *assets) {
    return @{
        @"tag_name": tag ?: @"",
        @"name": @"Spotium 3.6.2 Development Preview (unstable, temporary repository)",
        @"draft": @NO,
        @"prerelease": @YES,
        @"body": body ?: @"",
        @"published_at": @"2026-12-24T00:00:00Z",
        @"html_url": [NSString stringWithFormat:@"https://github.com/codeboy2012/spotium/releases/tag/%@", tag ?: @"x"],
        @"url": @"https://api.github.com/repos/codeboy2012/spotium/releases/495732370",
        @"assets_url": @"https://api.github.com/repos/codeboy2012/spotium/releases/495732370/assets",
        @"assets": assets ?: @[],
    };
}

static NSArray *parse(NSData *data, NSString *policy, NSMutableArray *diagnostics) {
    return SGUpdateParseReleasesForPolicy(data, policy, diagnostics);
}

static NSString *reasonFor(NSArray *diagnostics, NSUInteger index) {
    if (index >= diagnostics.count || ![diagnostics[index] isKindOfClass:NSDictionary.class]) return @"";
    return diagnostics[index][@"reason"] ?: @"";
}

int main(int argc, char *argv[]) {
    (void)argc; (void)argv;
    @autoreleasepool {
        NSString *marker = @"Spotium development preview (unstable)";
        NSString *validTag = @"v3.6.2-dev.2-preview";
        NSString *validBody = [NSString stringWithFormat:@"Temporary testing release.\n\n%@\n\nNo IPA is attached.", marker];
        NSDictionary *validAsset = previewAsset(validTag);
        NSDictionary *validPreview = previewRelease(validTag, validBody, @[validAsset]);
        NSString *debURL = @"https://github.com/codeboy2012/PwEevee/releases/download/v3.6.2/PwEevee.deb";

        // 1. Production stable release accepted (with asset and without asset).
        NSDictionary *stable = prodRelease(@"v3.6.2", NO, NO, @[@{@"name": @"PwEevee.deb", @"browser_download_url": debURL}]);
        NSMutableArray *diag = [NSMutableArray array];
        NSArray *out = parse(jsonData(@[stable]), SGUpdatePolicyProduction, diag);
        check(out.count == 1, @"production stable release accepted");
        check([out.firstObject[@"version"] isEqualToString:@"3.6.2"], @"production stable version parsed");
        check([out.firstObject[@"download"] isEqualToString:debURL], @"production deb asset kept");
        check([out.firstObject[@"channel"] isEqualToString:SGUpdatePolicyProduction], @"production entry marked as production");
        check(![out.firstObject[@"isDevelopmentPreview"] boolValue], @"production entry is not a preview");
        check([reasonFor(diag, 0) isEqualToString:@"accepted"], @"production diagnostics mark accepted");
        NSDictionary *stableNoAsset = prodRelease(@"v3.6.1", NO, NO, @[]);
        out = parse(jsonData(@[stableNoAsset]), SGUpdatePolicyProduction, nil);
        check(out.count == 1 && [out.firstObject[@"download"] isEqualToString:@""],
              @"production stable release without asset remains accepted with no download");

        // 2. Production prerelease rejected (flag and prerelease tag, even with false flag).
        diag = [NSMutableArray array];
        out = parse(jsonData(@[prodRelease(@"v3.7.0", NO, YES, @[])]), SGUpdatePolicyProduction, diag);
        check(out.count == 0 && [reasonFor(diag, 0) isEqualToString:@"prerelease_release"],
              @"production prerelease flag rejected");
        diag = [NSMutableArray array];
        out = parse(jsonData(@[prodRelease(@"v3.7.0-dev.1", NO, NO, @[])]), SGUpdatePolicyProduction, diag);
        check(out.count == 0 && [reasonFor(diag, 0) isEqualToString:@"invalid_version_metadata"],
              @"production prerelease tag rejected even when prerelease flag is false");
        diag = [NSMutableArray array];
        out = parse(jsonData(@[prodRelease(@"v3.7.0-beta.1", NO, NO, @[])]), SGUpdatePolicyProduction, diag);
        check(out.count == 0, @"production beta tag rejected");

        // 3. Production draft rejected.
        diag = [NSMutableArray array];
        out = parse(jsonData(@[prodRelease(@"v3.9.0", YES, NO, @[])]), SGUpdatePolicyProduction, diag);
        check(out.count == 0 && [reasonFor(diag, 0) isEqualToString:@"draft_release"], @"production draft rejected");

        // Malformed draft/prerelease types fail closed instead of raising an exception.
        for (NSString *field in @[@"draft", @"prerelease"]) {
            for (id badValue in @[@[], @{}, @"true", NSNull.null]) {
                NSMutableDictionary *badFlags = [stable mutableCopy];
                badFlags[field] = badValue;
                diag = [NSMutableArray array];
                out = parse(jsonData(@[badFlags]), SGUpdatePolicyProduction, diag);
                check(out.count == 0 && [reasonFor(diag, 0) isEqualToString:@"malformed_release"],
                      ([NSString stringWithFormat:@"production rejects malformed %@ type without crashing", field]));
            }
        }

        // 12/13/14. HTTP errors, rate limits, network failure and malformed JSON.
        check([SGUpdateFailureMessage(403) isEqualToString:@"asked too often"], @"HTTP 403 maps to rate-limit message");
        check([SGUpdateFailureMessage(429) isEqualToString:@"asked too often"], @"HTTP 429 maps to rate-limit message");
        check([SGUpdateFailureMessage(404) isEqualToString:@"check failed"], @"HTTP 404 maps to check failure");
        check([SGUpdateFailureMessage(0) isEqualToString:@"check failed"], @"transport failure maps to check failure");
        NSString *failure = nil;
        check(SGUpdateResponseReleases(403, jsonData(@[stable]), SGUpdatePolicyProduction, &failure) == nil &&
              [failure isEqualToString:@"asked too often"], @"HTTP 403 returns no releases and rate-limit message");
        failure = nil;
        check(SGUpdateResponseReleases(404, jsonData(@[stable]), SGUpdatePolicyProduction, &failure) == nil &&
              [failure isEqualToString:@"check failed"], @"HTTP 404 returns no releases and check-failed message");
        failure = nil;
        check(SGUpdateResponseReleases(0, nil, SGUpdatePolicyProduction, &failure) == nil &&
              [failure isEqualToString:@"check failed"], @"network failure returns no releases and failure message");
        failure = @"stale";
        check(SGUpdateResponseReleases(200, nil, SGUpdatePolicyProduction, &failure) == nil &&
              [failure isEqualToString:@"check failed"], @"HTTP 200 with no data is malformed");
        failure = @"stale";
        check(SGUpdateResponseReleases(200, [@"not json" dataUsingEncoding:NSUTF8StringEncoding],
                                       SGUpdatePolicyProduction, &failure) == nil &&
              [failure isEqualToString:@"check failed"], @"HTTP 200 with broken JSON fails");
        failure = @"stale";
        check(SGUpdateResponseReleases(200, jsonData(@{@"message": @"Not Found"}), SGUpdatePolicyProduction, &failure) == nil &&
              [failure isEqualToString:@"check failed"], @"HTTP 200 error object fails");
        failure = @"stale";
        out = SGUpdateResponseReleases(200, jsonData(@[]), SGUpdatePolicyProduction, &failure);
        check(out != nil && out.count == 0 && failure == nil, @"HTTP 200 empty list is valid and not a failure");

        // Preview build: the preview policy is accepted; production build: it fails closed.
#if SG_DEVELOPMENT_PREVIEW
        check([SGUpdatePolicyForBuild() isEqualToString:SGUpdatePolicyDevelopmentPreview], @"preview build compiles preview policy");
        check([SGUpdatePolicyForBuild() isEqualToString:(SGUpdateChannelIsDevelopmentPreview() ? SGUpdatePolicyDevelopmentPreview : SGUpdatePolicyProduction)],
              @"preview build policy agrees with SGUpdateChannelIsDevelopmentPreview");
        check([SGUpdatePreviewMarker isEqualToString:@"Spotium development preview (unstable)"], @"preview build has explicit marker");
        check([SGUpdateCurrentPreviewVersion() isEqualToString:@"3.6.2-dev.1"], @"preview build current version is 3.6.2-dev.1");

        // 4. Preview stable release rejected per documented policy (stable or prerelease flag false).
        NSMutableDictionary *stableOnPreview = [previewRelease(@"v3.6.3", validBody, @[]) mutableCopy];
        stableOnPreview[@"prerelease"] = @NO;
        diag = [NSMutableArray array];
        out = parse(jsonData(@[stableOnPreview]), SGUpdatePolicyDevelopmentPreview, diag);
        check(out.count == 0 && [reasonFor(diag, 0) isEqualToString:@"not_prerelease_stable_release"],
              @"preview channel rejects stable releases");
        NSMutableDictionary *prereleaseStableTag = [previewRelease(@"v3.6.3", validBody, @[]) mutableCopy];
        diag = [NSMutableArray array];
        out = parse(jsonData(@[prereleaseStableTag]), SGUpdatePolicyDevelopmentPreview, diag);
        check(out.count == 0 && [reasonFor(diag, 0) isEqualToString:@"invalid_version_metadata"],
              @"preview channel rejects a prerelease flag with a non-preview stable tag");
        NSDictionary *unflaggedPreview = @{
            @"tag_name": validTag, @"draft": @NO, @"prerelease": @NO, @"body": validBody,
            @"html_url": validPreview[@"html_url"], @"url": validPreview[@"url"], @"assets": @[validAsset],
        };
        diag = [NSMutableArray array];
        out = parse(jsonData(@[unflaggedPreview]), SGUpdatePolicyDevelopmentPreview, diag);
        check(out.count == 0 && [reasonFor(diag, 0) isEqualToString:@"not_prerelease_stable_release"],
              @"preview channel only accepts prerelease=true");

        // 5. Preview prerelease accepted only when explicitly marked and fully valid.
        diag = [NSMutableArray array];
        out = parse(jsonData(@[validPreview]), SGUpdatePolicyDevelopmentPreview, diag);
        check(out.count == 1, @"valid marked preview prerelease accepted");
        check([out.firstObject[@"version"] isEqualToString:@"3.6.2-dev.2"], @"preview version parsed");
        check([out.firstObject[@"download"] isEqualToString:validAsset[@"browser_download_url"]], @"preview expected asset download selected");
        check([out.firstObject[@"isDevelopmentPreview"] boolValue], @"preview entry explicitly marked development preview");
        check([out.firstObject[@"channel"] isEqualToString:SGUpdatePolicyDevelopmentPreview], @"preview entry carries preview channel");
        check([out.firstObject[@"assetDigest"] isEqualToString:validAsset[@"digest"]], @"preview asset digest carried");
        check(SGUpdateCacheEntryBelongsToPolicy(out.firstObject, SGUpdatePolicyDevelopmentPreview),
              @"accepted preview release passes preview cache policy round-trip");
        check([SGUpdateReleaseLabel(@"3.6.2-dev.2", YES) containsString:@"development preview — alpha"], @"preview label identifies public-alpha development preview");
        check([reasonFor(diag, 0) isEqualToString:@"accepted"] &&
              [diag[0][@"expectedAsset"] isEqualToString:@"Spotium-3.6.2-dev.2-unstable.ipa"],
              @"preview diagnostics identify the expected asset");
        diag = [NSMutableArray array];
        out = parse(jsonData(@[previewRelease(validTag, @"A prerelease with no explicit marker.", @[validAsset])]),
                    SGUpdatePolicyDevelopmentPreview, diag);
        check(out.count == 0 && [reasonFor(diag, 0) isEqualToString:@"not_marked_development_preview"],
              @"preview prerelease without explicit marker rejected");

        // 6. Preview draft rejected.
        NSMutableDictionary *draftPreview = [validPreview mutableCopy];
        draftPreview[@"draft"] = @YES;
        diag = [NSMutableArray array];
        out = parse(jsonData(@[draftPreview]), SGUpdatePolicyDevelopmentPreview, diag);
        check(out.count == 0 && [reasonFor(diag, 0) isEqualToString:@"draft_release"], @"preview draft rejected");
        NSMutableDictionary *missingDraft = [validPreview mutableCopy];
        [missingDraft removeObjectForKey:@"draft"];
        diag = [NSMutableArray array];
        out = parse(jsonData(@[missingDraft]), SGUpdatePolicyDevelopmentPreview, diag);
        check(out.count == 0 && [reasonFor(diag, 0) isEqualToString:@"missing_draft_flag"], @"preview missing draft flag rejected");

        // 7. Missing IPA asset rejected.
        diag = [NSMutableArray array];
        out = parse(jsonData(@[previewRelease(validTag, validBody, @[])]), SGUpdatePolicyDevelopmentPreview, diag);
        check(out.count == 0 && [reasonFor(diag, 0) isEqualToString:@"missing_ipa_asset"], @"preview missing asset rejected");
        NSMutableDictionary *noAssetsKey = [validPreview mutableCopy];
        [noAssetsKey removeObjectForKey:@"assets"];
        diag = [NSMutableArray array];
        out = parse(jsonData(@[noAssetsKey]), SGUpdatePolicyDevelopmentPreview, diag);
        check(out.count == 0 && [reasonFor(diag, 0) isEqualToString:@"missing_ipa_asset"], @"preview absent assets list rejected");

        // 8. Incorrect asset name / malformed / unexpected assets rejected.
        NSMutableDictionary *wrongName = [validAsset mutableCopy];
        wrongName[@"name"] = @"Spotium-3.6.2-dev.2.ipa";
        diag = [NSMutableArray array];
        out = parse(jsonData(@[previewRelease(validTag, validBody, @[wrongName])]), SGUpdatePolicyDevelopmentPreview, diag);
        check(out.count == 0 && [reasonFor(diag, 0) isEqualToString:@"incorrect_asset_name"], @"preview incorrect asset name rejected");
        NSMutableDictionary *wrongVersionName = [validAsset mutableCopy];
        wrongVersionName[@"name"] = @"Spotium-3.6.2-dev.1-unstable.ipa";
        diag = [NSMutableArray array];
        out = parse(jsonData(@[previewRelease(validTag, validBody, @[wrongVersionName])]), SGUpdatePolicyDevelopmentPreview, diag);
        check(out.count == 0 && [reasonFor(diag, 0) isEqualToString:@"incorrect_asset_name"], @"preview asset name must match tag version");
        diag = [NSMutableArray array];
        out = parse(jsonData(@[previewRelease(validTag, validBody, @[validAsset, validAsset])]),
                    SGUpdatePolicyDevelopmentPreview, diag);
        check(out.count == 0 && [reasonFor(diag, 0) isEqualToString:@"unexpected_asset"], @"preview extra asset rejected");
        diag = [NSMutableArray array];
        out = parse(jsonData(@[previewRelease(validTag, validBody, @[@"not a dictionary"])]),
                    SGUpdatePolicyDevelopmentPreview, diag);
        check(out.count == 0 && [reasonFor(diag, 0) isEqualToString:@"malformed_asset"], @"preview malformed asset rejected");

        // Asset metadata validation.
        NSMutableDictionary *bad = [validAsset mutableCopy]; bad[@"state"] = @"starter";
        diag = [NSMutableArray array];
        out = parse(jsonData(@[previewRelease(validTag, validBody, @[bad])]), SGUpdatePolicyDevelopmentPreview, diag);
        check(out.count == 0 && [reasonFor(diag, 0) isEqualToString:@"asset_not_uploaded"], @"preview non-uploaded asset rejected");
        bad = [validAsset mutableCopy]; bad[@"size"] = @0;
        diag = [NSMutableArray array];
        out = parse(jsonData(@[previewRelease(validTag, validBody, @[bad])]), SGUpdatePolicyDevelopmentPreview, diag);
        check(out.count == 0 && [reasonFor(diag, 0) isEqualToString:@"invalid_asset_size"], @"preview zero asset size rejected");
        bad = [validAsset mutableCopy]; bad[@"size"] = @(SGUpdatePreviewMaxIPABytes + 1);
        diag = [NSMutableArray array];
        out = parse(jsonData(@[previewRelease(validTag, validBody, @[bad])]), SGUpdatePolicyDevelopmentPreview, diag);
        check(out.count == 0 && [reasonFor(diag, 0) isEqualToString:@"invalid_asset_size"], @"preview oversized asset rejected");
        bad = [validAsset mutableCopy]; bad[@"size"] = @YES;
        diag = [NSMutableArray array];
        out = parse(jsonData(@[previewRelease(validTag, validBody, @[bad])]), SGUpdatePolicyDevelopmentPreview, diag);
        check(out.count == 0 && [reasonFor(diag, 0) isEqualToString:@"invalid_asset_size"], @"preview boolean asset size rejected");
        bad = [validAsset mutableCopy]; bad[@"content_type"] = @"text/html";
        diag = [NSMutableArray array];
        out = parse(jsonData(@[previewRelease(validTag, validBody, @[bad])]), SGUpdatePolicyDevelopmentPreview, diag);
        check(out.count == 0 && [reasonFor(diag, 0) isEqualToString:@"invalid_asset_type"], @"preview unexpected asset content type rejected");
        bad = [validAsset mutableCopy]; [bad removeObjectForKey:@"digest"];
        diag = [NSMutableArray array];
        out = parse(jsonData(@[previewRelease(validTag, validBody, @[bad])]), SGUpdatePolicyDevelopmentPreview, diag);
        check(out.count == 0 && [reasonFor(diag, 0) isEqualToString:@"invalid_asset_digest"], @"preview missing asset digest rejected");
        bad = [validAsset mutableCopy]; bad[@"digest"] = @"sha256:xyz";
        diag = [NSMutableArray array];
        out = parse(jsonData(@[previewRelease(validTag, validBody, @[bad])]), SGUpdatePolicyDevelopmentPreview, diag);
        check(out.count == 0 && [reasonFor(diag, 0) isEqualToString:@"invalid_asset_digest"], @"preview malformed asset digest rejected");

        // 9. Invalid version metadata rejected and preview version comparisons isolated.
        for (NSString *badTag in @[@"v3.6.2-dev.2", @"v3.6.2-dev.0-preview", @"v3.6.2-rc.1-preview",
                                   @"3.6-preview", @"v3.6.2.1-dev.2-preview", @"nightly",
                                   @"V3.6.2-dev.2-preview", @"3.6.2-dev.2-preview", @"v3.6.2-dev.02-preview",
                                   @"v3.6.2-dev.0002-preview", @"v03.6.2-dev.2-preview",
                                   @"v3.6.2-dev.9999999999999999999-preview"]) {
            NSMutableDictionary *badRelease = [validPreview mutableCopy];
            badRelease[@"tag_name"] = badTag;
            diag = [NSMutableArray array];
            out = parse(jsonData(@[badRelease]), SGUpdatePolicyDevelopmentPreview, diag);
            check(out.count == 0 && [reasonFor(diag, 0) isEqualToString:@"invalid_version_metadata"],
                  ([NSString stringWithFormat:@"preview invalid tag rejected: %@", badTag]));
        }
        NSMutableDictionary *missingTag = [validPreview mutableCopy];
        [missingTag removeObjectForKey:@"tag_name"];
        diag = [NSMutableArray array];
        out = parse(jsonData(@[missingTag]), SGUpdatePolicyDevelopmentPreview, diag);
        check(out.count == 0 && [reasonFor(diag, 0) isEqualToString:@"missing_version_metadata"], @"preview missing tag rejected");
        check(SGUpdatePreviewTagIsValid(@"v3.6.2-dev.1-preview"), @"preview tag valid");
        check(!SGUpdatePreviewTagIsValid(@"v3.6.2-preview"), @"preview tag without dev number invalid");
        check(!SGUpdatePreviewVersionStringIsValid(@"3.6.2-dev.1-preview"), @"preview version string excludes -preview");
        check(SGUpdatePreviewVersionStringIsValid(@"3.6.2-dev.1"), @"preview version string valid");
        check(!SGUpdatePreviewVersionStringIsValid(@"3.6.2-dev.01") && !SGUpdatePreviewVersionStringIsValid(@"03.6.2-dev.1"),
              @"non-canonical preview version strings rejected");
        check([SGUpdatePreviewExpectedAssetName(@"v3.6.2-dev.1-preview") isEqualToString:@"Spotium-3.6.2-dev.1-unstable.ipa"],
              @"expected asset name matches development IPA naming");
        check([SGUpdatePreviewVersionFromTag(@"v3.6.2-dev.1-preview") isEqualToString:@"3.6.2-dev.1"], @"tag converts to preview version");
        check(SGUpdatePreviewVersionIsNewer(@"3.6.2-dev.2", @"3.6.2-dev.1"), @"higher dev build is newer");
        check(!SGUpdatePreviewVersionIsNewer(@"3.6.2-dev.1", @"3.6.2-dev.1"), @"same preview version is not newer");
        check(!SGUpdatePreviewVersionIsNewer(@"3.6.2-dev.1", @"3.6.2-dev.2"), @"lower dev build is not newer");
        check(SGUpdatePreviewVersionIsNewer(@"3.7.0-dev.1", @"3.6.9-dev.9"), @"preview comparison checks core version first");
        check(SGUpdatePreviewVersionIsNewer(@"3.6.3-dev.1", @"3.6.2-dev.9"), @"patch increase is newer than dev build increase");
        check(!SGUpdatePreviewVersionIsNewer(@"3.6.2-dev.2", @"3.6.2"), @"preview version never compared as a stable version");
        check(!SGUpdateVersionIsNewer(@"3.6.2-dev.2", @"3.6.2"), @"production comparison rejects preview version");
        check(SGUpdatePreviewDownloadURLIsValid(@"https://github.com/codeboy2012/spotium/releases/download/v3.6.2-dev.2-preview/Spotium-3.6.2-dev.2-unstable.ipa",
                                                @"3.6.2-dev.2"), @"expected preview download URL accepted");
        check(!SGUpdatePreviewDownloadURLIsValid(@"https://github.com/evil/spotium/releases/download/v3.6.2-dev.2-preview/Spotium-3.6.2-dev.2-unstable.ipa",
                                                 @"3.6.2-dev.2"), @"wrong-owner preview download URL rejected");

        // 10. Invalid repository owner/repository rejected.
        NSMutableDictionary *wrongRepo = [validPreview mutableCopy];
        wrongRepo[@"html_url"] = @"https://github.com/evil/spotium/releases/tag/v3.6.2-dev.2-preview";
        diag = [NSMutableArray array];
        out = parse(jsonData(@[wrongRepo]), SGUpdatePolicyDevelopmentPreview, diag);
        check(out.count == 0 && [reasonFor(diag, 0) isEqualToString:@"invalid_repository"], @"invalid repository owner rejected");
        wrongRepo = [validPreview mutableCopy];
        wrongRepo[@"html_url"] = @"https://github.com/codeboy2012/other/releases/tag/v3.6.2-dev.2-preview";
        diag = [NSMutableArray array];
        out = parse(jsonData(@[wrongRepo]), SGUpdatePolicyDevelopmentPreview, diag);
        check(out.count == 0 && [reasonFor(diag, 0) isEqualToString:@"invalid_repository"], @"invalid repository name rejected");
        wrongRepo = [validPreview mutableCopy];
        wrongRepo[@"url"] = @"https://api.github.com/repos/evil/spotium/releases/1";
        diag = [NSMutableArray array];
        out = parse(jsonData(@[wrongRepo]), SGUpdatePolicyDevelopmentPreview, diag);
        check(out.count == 0 && [reasonFor(diag, 0) isEqualToString:@"invalid_repository"], @"invalid API repository URL rejected");
        wrongRepo = [validPreview mutableCopy];
        wrongRepo[@"assets_url"] = @"https://api.github.com/repos/codeboy2012/other/releases/1/assets";
        diag = [NSMutableArray array];
        out = parse(jsonData(@[wrongRepo]), SGUpdatePolicyDevelopmentPreview, diag);
        check(out.count == 0 && [reasonFor(diag, 0) isEqualToString:@"invalid_repository"], @"invalid assets API repository URL rejected");
        bad = [validAsset mutableCopy];
        bad[@"url"] = @"https://api.github.com/repos/evil/spotium/releases/assets/1";
        diag = [NSMutableArray array];
        out = parse(jsonData(@[previewRelease(validTag, validBody, @[bad])]), SGUpdatePolicyDevelopmentPreview, diag);
        check(out.count == 0 && [reasonFor(diag, 0) isEqualToString:@"invalid_asset_api_url"], @"asset API URL from other repository rejected");

        // 11. Non-GitHub / wrong-repository download URLs rejected.
        for (NSString *badURL in @[@"http://github.com/codeboy2012/spotium/releases/download/v3.6.2-dev.2-preview/Spotium-3.6.2-dev.2-unstable.ipa",
                                   @"https://evil.example/Spotium-3.6.2-dev.2-unstable.ipa",
                                   @"https://raw.githubusercontent.com/codeboy2012/spotium/main/Spotium.ipa",
                                   @"https://github.com/evil/spotium/releases/download/v3.6.2-dev.2-preview/Spotium-3.6.2-dev.2-unstable.ipa",
                                   @"https://github.com/codeboy2012/spotium/releases/tag/v3.6.2-dev.2-preview",
                                   @"https://github.com/codeboy2012/spotium/releases/download/v3.6.2-dev.1-preview/Spotium-3.6.2-dev.1-unstable.ipa"]) {
            bad = [validAsset mutableCopy];
            bad[@"browser_download_url"] = badURL;
            diag = [NSMutableArray array];
            out = parse(jsonData(@[previewRelease(validTag, validBody, @[bad])]), SGUpdatePolicyDevelopmentPreview, diag);
            BOOL rejected = out.count == 0;
            NSString *reason = reasonFor(diag, 0);
            rejected = rejected && ([reason isEqualToString:@"non_github_download_url"] ||
                                    [reason isEqualToString:@"invalid_repository"] ||
                                    [reason isEqualToString:@"invalid_asset_url"]);
            check(rejected, ([NSString stringWithFormat:@"preview rejects download URL: %@", badURL]));
        }

        // Sorting, diagnostics and the compiled preview wrapper.
        NSDictionary *dev3 = previewRelease(@"v3.6.2-dev.3-preview", validBody, @[previewAsset(@"v3.6.2-dev.3-preview")]);
        NSMutableArray *sortedDiag = [NSMutableArray array];
        out = parse(jsonData(@[validPreview, dev3]), SGUpdatePolicyDevelopmentPreview, sortedDiag);
        check(out.count == 2 && [out[0][@"version"] isEqualToString:@"3.6.2-dev.3"] &&
              [out[1][@"version"] isEqualToString:@"3.6.2-dev.2"], @"preview releases sort newest preview first");
        check(sortedDiag.count == 2, @"preview diagnostics has one entry per release");
        check([SGUpdateParseReleases(jsonData(@[validPreview])) isEqual:@[]] == NO &&
              [SGUpdateParseReleases(jsonData(@[validPreview])) count] == 1, @"compiled preview wrapper accepts marked preview release");
        check([SGUpdateParseReleases(jsonData(@[stable])) count] == 0, @"compiled preview wrapper rejects a production stable release");
        check([SGUpdateCacheKey(@"releases") isEqualToString:@"spotifyglass.update.preview.releases"], @"preview cache key isolated");
        check([SGUpdateCacheKey(@"told") isEqualToString:@"spotifyglass.update.preview.told"], @"preview notice state key isolated");

        // 15/16. Cache entry policy isolation (logic; NSUserDefaults proof is in cache_probe).
        NSDictionary *previewEntry = out.firstObject;
        NSDictionary *prodEntry = @{@"version": @"3.6.2", @"channel": SGUpdatePolicyProduction, @"isDevelopmentPreview": @NO, @"download": debURL};
        check(SGUpdateCacheEntryBelongsToPolicy(previewEntry, SGUpdatePolicyDevelopmentPreview), @"preview cache entry accepted only by preview policy");
        check(!SGUpdateCacheEntryBelongsToPolicy(previewEntry, SGUpdatePolicyProduction), @"preview cache entry rejected by production policy");
        check(SGUpdateCacheEntryBelongsToPolicy(prodEntry, SGUpdatePolicyProduction), @"production cache entry accepted by production policy");
        check(!SGUpdateCacheEntryBelongsToPolicy(prodEntry, SGUpdatePolicyDevelopmentPreview), @"production cache entry rejected by preview policy");
        NSDictionary *legacyEntry = @{@"version": @"3.5.0", @"download": debURL};
        check(SGUpdateCacheEntryBelongsToPolicy(legacyEntry, SGUpdatePolicyProduction), @"legacy production cache entry still accepted");
        check(!SGUpdateCacheEntryBelongsToPolicy(legacyEntry, SGUpdatePolicyDevelopmentPreview), @"legacy production cache entry rejected by preview");
        NSMutableDictionary *tamperedPreview = [previewEntry mutableCopy];
        tamperedPreview[@"download"] = debURL;
        check(!SGUpdateCacheEntryBelongsToPolicy(tamperedPreview, SGUpdatePolicyDevelopmentPreview), @"tampered preview cache download rejected");
        for (id badFlag in @[@[], @{}, @"true", NSNull.null]) {
            NSMutableDictionary *corruptPreview = [previewEntry mutableCopy];
            corruptPreview[@"isDevelopmentPreview"] = badFlag;
            check(!SGUpdateCacheEntryBelongsToPolicy(corruptPreview, SGUpdatePolicyDevelopmentPreview),
                  @"preview rejects corrupted cache preview flag without crashing");
        }
#else
        check([SGUpdatePolicyForBuild() isEqualToString:SGUpdatePolicyProduction], @"production build compiles production policy");
        check([SGUpdatePolicyForBuild() isEqualToString:(SGUpdateChannelIsDevelopmentPreview() ? SGUpdatePolicyDevelopmentPreview : SGUpdatePolicyProduction)],
              @"production build policy agrees with SGUpdateChannelIsDevelopmentPreview");
        check([SGUpdatePreviewMarker isEqualToString:@""], @"production build has no preview marker text");
        check(SGUpdateCurrentPreviewVersion() == nil, @"production build has no preview version");
        check(!SGUpdatePreviewTagIsValid(validTag), @"production build preview tag parser fails closed");
        check(SGUpdatePreviewExpectedAssetName(validTag) == nil, @"production build preview asset helper fails closed");
        check(!SGUpdatePreviewAssetIsValid(validAsset, validTag), @"production build preview asset validator fails closed");
        check(!SGUpdatePreviewVersionIsNewer(@"3.6.2-dev.2", @"3.6.2-dev.1"), @"production build preview comparison fails closed");
        check(!SGUpdatePreviewDownloadURLIsValid(validAsset[@"browser_download_url"], @"3.6.2-dev.2"), @"production build preview URL validator fails closed");
        diag = [NSMutableArray array];
        out = parse(jsonData(@[validPreview]), SGUpdatePolicyDevelopmentPreview, diag);
        check(out == nil && [reasonFor(diag, 0) isEqualToString:@"preview_policy_not_compiled"],
              @"production build refuses preview policy with no releases");
        check([SGUpdateParseReleases(jsonData(@[stable])) count] == 1, @"compiled production wrapper accepts stable release");
        check([SGUpdateParseReleases(jsonData(@[validPreview])) count] == 0, @"compiled production wrapper rejects preview tag");
        check([SGUpdateCacheKey(@"releases") isEqualToString:@"spotifyglass.update.releases"], @"production cache key unchanged");
        check([SGUpdateCacheKey(@"told") isEqualToString:@"spotifyglass.update.told"], @"production notice state key unchanged");

        // Cache entry policy isolation in the production build: preview entries always fail closed.
        NSDictionary *previewEntry = @{@"version": @"3.6.2-dev.2", @"channel": SGUpdatePolicyDevelopmentPreview,
                                       @"isDevelopmentPreview": @YES, @"download": validAsset[@"browser_download_url"]};
        out = SGUpdateParseReleases(jsonData(@[stable]));
        NSDictionary *prodEntry = out.firstObject;
        check(!SGUpdateCacheEntryBelongsToPolicy(previewEntry, SGUpdatePolicyProduction), @"production rejects preview cache entry");
        check(!SGUpdateCacheEntryBelongsToPolicy(previewEntry, SGUpdatePolicyDevelopmentPreview), @"production build refuses preview cache policy");
        check(SGUpdateCacheEntryBelongsToPolicy(prodEntry, SGUpdatePolicyProduction), @"production accepts production cache entry");
        NSMutableDictionary *marked = [prodEntry mutableCopy];
        marked[@"isDevelopmentPreview"] = @YES;
        check(!SGUpdateCacheEntryBelongsToPolicy(marked, SGUpdatePolicyProduction), @"production rejects a cache entry marked as preview");
        for (id badFlag in @[@[], @{}, @"true", NSNull.null]) {
            NSMutableDictionary *corruptEntry = [prodEntry mutableCopy];
            corruptEntry[@"isDevelopmentPreview"] = badFlag;
            check(!SGUpdateCacheEntryBelongsToPolicy(corruptEntry, SGUpdatePolicyProduction),
                  @"production rejects corrupted cache preview flag without crashing");
        }
        NSDictionary *legacyEntry = @{@"version": @"3.5.0", @"download": debURL};
        check(SGUpdateCacheEntryBelongsToPolicy(legacyEntry, SGUpdatePolicyProduction), @"production legacy cache entry accepted");
#endif

        if (failures) {
            fprintf(stderr, "%d/%d update policy checks failed\n", failures, checks);
            return 1;
        }
        printf("update policy (%s): %d/%d checks passed\n",
               SG_DEVELOPMENT_PREVIEW ? "development-preview" : "production", checks, checks);
        return 0;
    }
}
