// The repo's GitHub Releases, so a build that is already on someone's phone can tell them a newer one
// exists and show what changed in it. Release Please cuts every release from the commits, so the
// release body is the changelog itself: a "### Features" or "### Fixes" heading over a line per
// commit, each ending in a link to it. One request brings the last twenty releases rather than only
// the newest, which is what lets the Updates page show every version between this build and the
// newest one. Asked a few seconds after Spotify comes up (UpdateNotice.m) and when Mod Settings
// opens, at most once every six hours either way, and on demand from the page. A development
// preview build asks the temporary public repository; official builds keep their own endpoint.
#import "Core/SGCore.h"
#import "About.h"
#import "UpdateChannel.h"
#import "UpdateParser.h"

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

NSArray<SGUpdateRelease *> *SGUpdateReleases(void) {
    if (!SGUpdateChannelAllowsUpdateChecks()) return @[];
    NSArray *stored = [NSUserDefaults.standardUserDefaults arrayForKey:SGUpdateCacheKey(@"releases")];
    NSMutableArray<SGUpdateRelease *> *releases = [NSMutableArray array];
    for (id entry in stored) {
        if (![entry isKindOfClass:NSDictionary.class]) continue;
        NSString *version = stringOr(entry[@"version"], nil);
        if (!version.length || !SGUpdateTagIsStable(version)) continue;
        SGUpdateRelease *release = [SGUpdateRelease new];
        release.version = version;
        release.date = stringOr(entry[@"date"], @"");
        release.url = stringOr(entry[@"url"], nil);
        release.downloadURL = stringOr(entry[@"download"], @"");
        release.changes = changesFrom(SGUpdateParseChanges(stringOr(entry[@"notes"], @"")));
        [releases addObject:release];
    }
    return releases;
}

SGUpdateRelease *SGUpdateNewestRelease(void) {
    return SGUpdateReleases().firstObject;
}

BOOL SGUpdateIsNewer(NSString *version) {
    return version.length && SGUpdateVersionIsNewer(version, @(SG_VERSION));
}

NSString *SGUpdateVersion(void) {
    if (!SGUpdateChannelAllowsUpdateChecks()) return nil;
    NSString *newest = SGUpdateNewestRelease().version;
    return SGUpdateIsNewer(newest) ? newest : nil;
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
    NSString *latest = SGUpdateVersion();
    if (latest) return [latest stringByAppendingString:@" is out"];
    if ([NSUserDefaults.standardUserDefaults doubleForKey:SGUpdateCacheKey(@"checked")] > 0)
        return SGUpdateReleases().count ? @"up to date" : @"no stable releases";
    return @"not checked";
}

#pragma mark - the check

static void ask(NSString *url, void (^done)(NSArray<NSDictionary *> *releases, NSInteger status, NSError *error)) {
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
        done(status == 200 ? SGUpdateParseReleases(data) : nil, status, error);
    }];
    [task resume];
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

    sg_running = YES;
    sg_failure = nil;
    void (^finish)(NSArray<NSDictionary *> *, NSInteger, NSError *) = ^(NSArray<NSDictionary *> *releases, NSInteger status, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            sg_running = NO;
            if (!releases) {
                // Unauthenticated GitHub allows sixty requests an hour per address; a phone behind a
                // carrier NAT can be told to wait, and that is worth reading apart from a dead network.
                sg_failure = SGUpdateFailureMessage(status);
                SGLog(@"update check failed: HTTP %ld, %@", (long)status,
                      error.localizedDescription ?: @"no release in the reply");
            } else {
                [store setObject:releases forKey:SGUpdateCacheKey(@"releases")];
                [store setDouble:NSDate.date.timeIntervalSince1970 forKey:SGUpdateCacheKey(@"checked")];
                if (releases.count)
                    SGLog(@"update check: the newest is %@, this build is %s", releases.firstObject[@"version"], SG_VERSION);
                else
                    SGLog(@"update check: no stable releases yet for this build %s", SG_VERSION);
            }
            [NSNotificationCenter.defaultCenter postNotificationName:SGUpdateCheckedNotification object:nil];
        });
    };
    if (owed) SGUsageNoteAsked();
    SGLog(@"update check: asking %@", endpoint);
    ask(endpoint, finish);
}
