// The repo's GitHub Releases, so a build that is already on someone's phone can tell them a newer one
// exists and show what changed in it. Release Please cuts every release from the commits, so the
// release body is the changelog itself: a "### Features" or "### Fixes" heading over a line per
// commit, each ending in a link to it. One request brings the last twenty releases rather than only
// the newest, which is what lets the Updates page show every version between this build and the
// newest one. Asked a few seconds after Spotify comes up (UpdateNotice.m) and when Mod Settings
// opens, at most once every six hours either way, and on demand from the page. A development
// preview build asks the temporary public repository; official builds keep their own endpoint.
//
// Channel policy isolation: production accepts only valid stable releases from its endpoint. A
// development preview build accepts only an explicitly marked Spotium development pre-release from
// codeboy2012/spotium with a single, fully validated expected IPA asset. Preview builds use their
// own cache/state keys, version comparison and labels; a preview response can never enter the
// production cache and a production cache entry can never be read as a preview update.
#import "Core/SGCore.h"
#import "About.h"
#import "UpdateChannel.h"
#import "UpdateParser.h"
#import "WebsiteAPI.h"

NSString *const SGUpdateCheckedNotification = @"spotifyglass.update.checked.notification";
static const NSTimeInterval kInterval = 6 * 60 * 60;

static NSString *sg_failure;
static BOOL sg_running;

@implementation SGUpdateChange
@end

@implementation SGUpdateRelease
@end

static NSString *stringOr(id value, NSString *fallback) {
    return [value isKindOfClass:NSString.class] ? value : fallback;
}

static BOOL previewPolicy(void) {
    return [SGUpdatePolicyForBuild() isEqualToString:SGUpdatePolicyDevelopmentPreview];
}

static NSArray<SGUpdateChange *> *changesFrom(NSArray<NSDictionary *> *entries) {
    NSMutableArray<SGUpdateChange *> *changes = [NSMutableArray array];
    for (NSDictionary *entry in entries) {
        if (![entry isKindOfClass:NSDictionary.class]) continue;
        NSString *text = stringOr(entry[@"text"], @"");
        if (!text.length) continue;
        SGUpdateChange *change = [SGUpdateChange new];
        change.kind = stringOr(entry[@"kind"], @"Changes");
        change.text = text;
        change.url = stringOr(entry[@"url"], nil);
        [changes addObject:change];
    }
    return changes;
}

#pragma mark - what the last check left

// Cached entries are re-validated in UpdateParser for the channel that reads them. Production keeps
// reading legacy production entries (no channel fields) and rejects any preview-marked entry.
// Preview requires an explicit preview channel marker and a valid preview version/download URL.
NSArray<SGUpdateRelease *> *SGUpdateReleases(void) {
    if (!SGUpdateChannelAllowsUpdateChecks()) return @[];
    BOOL preview = previewPolicy();
    NSString *policy = SGUpdatePolicyForBuild();
    NSArray *stored = [NSUserDefaults.standardUserDefaults arrayForKey:SGUpdateCacheKey(@"releases")];
    NSMutableArray<SGUpdateRelease *> *releases = [NSMutableArray array];
    for (id entry in stored) {
        if (![entry isKindOfClass:NSDictionary.class]) continue;
        NSDictionary *dict = entry;
        if (!SGUpdateCacheEntryBelongsToPolicy(dict, policy)) continue;
        NSString *version = stringOr(dict[@"version"], @"");
        if (!version.length) continue;
        SGUpdateRelease *release = [SGUpdateRelease new];
        release.version = version;
        release.date = stringOr(dict[@"date"], @"");
        release.url = stringOr(dict[@"url"], nil);
        release.downloadURL = stringOr(dict[@"download"], @"");
        release.changes = changesFrom(SGUpdateParseChanges(stringOr(dict[@"notes"], @"")));
        release.developmentPreview = preview;
        [releases addObject:release];
    }
    return releases;
}

SGUpdateRelease *SGUpdateNewestRelease(void) {
    return SGUpdateReleases().firstObject;
}

BOOL SGUpdateIsNewer(NSString *version) {
    if (!version.length) return NO;
    if (previewPolicy()) return SGUpdatePreviewVersionIsNewer(version, SGUpdateCurrentPreviewVersion());
    return SGUpdateVersionIsNewer(version, @(SG_VERSION));
}

NSString *SGUpdateVersion(void) {
    if (!SGUpdateChannelAllowsUpdateChecks()) return nil;
    NSString *newest = SGUpdateNewestRelease().version;
    return SGUpdateIsNewer(newest) ? newest : nil;
}

NSString *SGUpdateDisplayVersion(void) {
    if (!SGUpdateChannelAllowsUpdateChecks()) return nil;
    SGUpdateRelease *newest = SGUpdateNewestRelease();
    if (!newest || !SGUpdateIsNewer(newest.version)) return nil;
    return SGUpdateReleaseLabel(newest.version, newest.developmentPreview);
}

BOOL SGUpdateHasChecked(void) {
    return SGUpdateChannelAllowsUpdateChecks() && [NSUserDefaults.standardUserDefaults doubleForKey:SGUpdateCacheKey(@"checked")] > 0;
}

// What the Updates row shows on the right; the page's own ticker reads it while the page is open,
// so the async check lands in the cell without anything having to be told about it.
NSString *SGUpdateStatus(void) {
    if (!SGUpdateChannelAllowsUpdateChecks()) return @"disabled in testing build";
    if (sg_running) return @"checking…";
    if (sg_failure) return sg_failure;
    NSString *latest = SGUpdateDisplayVersion();
    if (latest) return [latest stringByAppendingString:@" is out"];
    if ([NSUserDefaults.standardUserDefaults doubleForKey:SGUpdateCacheKey(@"checked")] > 0) {
        if (SGUpdateReleases().count) return @"up to date";
#if SG_DEVELOPMENT_PREVIEW
        return previewPolicy() ? @"no development previews" : @"no stable releases";
#else
        return @"no stable releases";
#endif
    }
    return @"not checked";
}

#pragma mark - the check

static void askGitHub(NSString *url, void (^done)(NSArray<NSDictionary *> *releases, NSInteger status, NSError *error, NSString *failure)) {
    NSURLSessionConfiguration *configuration = NSURLSessionConfiguration.ephemeralSessionConfiguration;
    configuration.timeoutIntervalForRequest = 10;
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:url]
                                                           cachePolicy:NSURLRequestReloadIgnoringLocalCacheData
                                                       timeoutInterval:10];
    [request setValue:@"application/vnd.github+json" forHTTPHeaderField:@"Accept"];
    [request setValue:@"Spotium-Update-Check" forHTTPHeaderField:@"User-Agent"];
    NSURLSessionDataTask *task = [[NSURLSession sessionWithConfiguration:configuration]
        dataTaskWithRequest:request
          completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        NSInteger status = [response isKindOfClass:NSHTTPURLResponse.class] ? ((NSHTTPURLResponse *)response).statusCode : 0;
        NSString *failure = nil;
        NSArray<NSDictionary *> *releases = nil;
        if (!error) {
            releases = SGUpdateHandleResponse(status, data, &failure);
        } else {
            failure = SGUpdateFailureMessage(status);
        }
        done(releases, status, error, failure);
    }];
    [task resume];
}

// Production builds ask the public website API first (canonical domain, then backup domain, then
// the existing cached releases). Only a transport failure, HTTP 429 or HTTP 5xx on both API domains
// falls back to the existing GitHub Releases endpoint; a valid API answer is passed through the same
// SGUpdateHandleResponse validation as before. A development preview keeps its strict, fully
// validated GitHub preview check unchanged.
static void ask(NSString *url, void (^done)(NSArray<NSDictionary *> *releases, NSInteger status, NSError *error, NSString *failure)) {
#if SG_DEVELOPMENT_PREVIEW
    // Preview builds keep their strict GitHub preview check unchanged.
    askGitHub(url, done);
#else
    SGWebsiteAPIFetchProductionReleases(^(NSData *data, SGWebsiteAPIOutcome outcome, NSString *apiFailure) {
        if (outcome == SGWebsiteAPIOutcomeSuccess) {
            NSString *parseFailure = nil;
            NSArray<NSDictionary *> *releases = SGUpdateHandleResponse(200, data, &parseFailure);
            done(releases, 200, nil, parseFailure);
            return;
        }
        if (outcome == SGWebsiteAPIOutcomeInvalid) {
            done(nil, 200, nil, apiFailure.length ? apiFailure : @"invalid service response");
            return;
        }
        askGitHub(url, done);
    });
#endif
}

void SGCheckForUpdate(BOOL force) {
    // Fail safe: a testing build never contacts a release endpoint or treats test metadata as stable.
    if (!SGUpdateChannelAllowsUpdateChecks()) {
        SGLog(@"update check skipped: testing build (channel %@)", SGUpdateChannelCompiled());
        return;
    }
    NSUserDefaults *store = NSUserDefaults.standardUserDefaults;
    NSTimeInterval last = [store doubleForKey:SGUpdateCacheKey(@"checked")];
    if (sg_running) return;
    // The day's check runs on the first check of the day, whatever the six hours say.
    BOOL owed = SGUsageOwed();
    if (!force && !owed && last > 0 && NSDate.date.timeIntervalSince1970 - last < kInterval) return;
    NSString *endpoint = SGUpdateChannelUpdateURL();
    if (!endpoint.length) return;

#if SG_DEVELOPMENT_PREVIEW
    BOOL preview = previewPolicy();
#endif
    sg_running = YES;
    sg_failure = nil;
    void (^finish)(NSArray<NSDictionary *> *, NSInteger, NSError *, NSString *) = ^(NSArray<NSDictionary *> *releases, NSInteger status, NSError *error, NSString *failure) {
        dispatch_async(dispatch_get_main_queue(), ^{
            sg_running = NO;
            if (!releases) {
                // Unauthenticated GitHub allows sixty requests an hour per address; a phone behind a
                // carrier NAT can be told to wait, and that is worth reading apart from a dead network.
                sg_failure = failure.length ? failure : SGUpdateFailureMessage(status);
                SGLog(@"update check failed: HTTP %ld, %@", (long)status,
                      error.localizedDescription ?: failure ?: @"no release in the reply");
            } else {
                [store setObject:releases forKey:SGUpdateCacheKey(@"releases")];
                [store setDouble:NSDate.date.timeIntervalSince1970 forKey:SGUpdateCacheKey(@"checked")];
                if (releases.count) {
                    NSDictionary *newest = releases.firstObject;
                    SGLog(@"update check: newest is %@, this build is %s", newest[@"version"], SG_VERSION);
#if SG_DEVELOPMENT_PREVIEW
                } else if (preview) {
                    SGLog(@"update check: no valid development previews yet for this build %s", SG_VERSION);
#endif
                } else {
                    SGLog(@"update check: no stable releases yet for this build %s", SG_VERSION);
                }
            }
            [NSNotificationCenter.defaultCenter postNotificationName:SGUpdateCheckedNotification object:nil];
        });
    };
    if (owed) SGUsageNoteAsked();
    SGLog(@"update check: asking %@", endpoint);
    ask(endpoint, finish);
}
