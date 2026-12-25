#import "Core/SGCore.h"
#import "UpdateChannel.h"
#import "UpdateParser.h"
#import "WebsiteAPI.h"

#ifndef SG_VERSION
#define SG_VERSION "0.0.0"
#endif

NSString *const SGWebsiteAPIDidUpdateNotification = @"spotifyglass.websiteapi.updated.notification";
NSString *const SGWebsiteAPIMainBaseURL = @"https://spotium.dpdns.org/api/v1";
NSString *const SGWebsiteAPIBackupBaseURL = @"https://codeboy2012-spotium.freebuff.site/api/v1";

static const NSTimeInterval kTimeout = 8;
static const NSTimeInterval kStatusTTL = 15 * 60;
static const NSTimeInterval kNoticesTTL = 6 * 60 * 60;
static const NSTimeInterval kStatusMaxAge = 24 * 60 * 60;
static const NSTimeInterval kNoticesMaxAge = 7 * 24 * 60 * 60;
static const NSUInteger kMaxDismissed = 200;

static BOOL sg_refreshing;

static NSString *sg_string(id value) {
    return [value isKindOfClass:NSString.class] ? value : nil;
}

static NSString *sg_nonEmpty(id value) {
    NSString *text = sg_string(value);
    return text.length ? text : nil;
}

static BOOL sg_bool(id value, BOOL *out) {
    if (![value isKindOfClass:NSNumber.class]) return NO;
    if (CFGetTypeID((__bridge CFTypeRef)value) != CFBooleanGetTypeID()) return NO;
    if (out) *out = [value boolValue];
    return YES;
}

static BOOL sg_number(id value, double *out) {
    if (![value isKindOfClass:NSNumber.class]) return NO;
    if (CFGetTypeID((__bridge CFTypeRef)value) == CFBooleanGetTypeID()) return NO;
    double number = [value doubleValue];
    if (!isfinite(number)) return NO;
    if (out) *out = number;
    return YES;
}

static NSString *sg_cacheKey(NSString *suffix) {
    return SGUpdateCacheKey([@"website." stringByAppendingString:suffix]);
}

static NSString *sg_channel(void) {
    return [SGUpdatePolicyForBuild() isEqualToString:SGUpdatePolicyDevelopmentPreview] ? @"preview" : @"production";
}

static NSString *sg_appVersion(void) {
    NSString *preview = SGUpdateCurrentPreviewVersion();
    return preview.length ? preview : @(SG_VERSION);
}

static BOOL sg_https(NSString *url) {
    if (![url isKindOfClass:NSString.class] || ![url hasPrefix:@"https://"]) return NO;
    NSURL *parsed = [NSURL URLWithString:url];
    return parsed != nil && [parsed.scheme.lowercaseString isEqualToString:@"https"] && parsed.host.length > 0;
}

#if !SG_DEVELOPMENT_PREVIEW
// Release links must stay on the two Spotium GitHub repositories. Other hosts and schemes are dropped.
static BOOL sg_approvedGitHubURL(NSString *url, NSString *pathPart) {
    if (!sg_https(url)) return NO;
    NSURLComponents *parts = [NSURLComponents componentsWithURL:[NSURL URLWithString:url] resolvingAgainstBaseURL:NO];
    if (![parts.host.lowercaseString isEqualToString:@"github.com"]) return NO;
    NSString *path = parts.path.lowercaseString ?: @"";
    if (![path containsString:pathPart]) return NO;
    return [path hasPrefix:@"/codeboy2012/pweevee/"] || [path hasPrefix:@"/codeboy2012/spotium/"];
}

#endif

static NSDate *sg_date(id value) {
    NSString *text = sg_nonEmpty(value);
    if (!text.length) return nil;
    static NSISO8601DateFormatter *fractional;
    static NSISO8601DateFormatter *plain;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        fractional = [NSISO8601DateFormatter new];
        fractional.formatOptions = NSISO8601DateFormatWithInternetDateTime | NSISO8601DateFormatWithFractionalSeconds;
        plain = [NSISO8601DateFormatter new];
        plain.formatOptions = NSISO8601DateFormatWithInternetDateTime;
    });
    return [fractional dateFromString:text] ?: [plain dateFromString:text];
}

#pragma mark - persistent cache and dismissals

static void sg_store(NSString *suffix, id payload) {
    if (!payload) return;
    NSDictionary *record = @{@"checkedAt": @(NSDate.date.timeIntervalSince1970), @"payload": payload};
    [NSUserDefaults.standardUserDefaults setObject:record forKey:sg_cacheKey(suffix)];
}

static id sg_read(NSString *suffix, NSTimeInterval maxAge) {
    NSDictionary *record = [NSUserDefaults.standardUserDefaults dictionaryForKey:sg_cacheKey(suffix)];
    if (![record isKindOfClass:NSDictionary.class]) return nil;
    double checkedAt = 0;
    if (!sg_number(record[@"checkedAt"], &checkedAt) || checkedAt <= 0) return nil;
    double age = NSDate.date.timeIntervalSince1970 - checkedAt;
    // Tolerate small clock adjustments, reject future timestamps and anything past maxAge.
    if (age < -300 || age > maxAge) return nil;
    return record[@"payload"];
}

static BOOL sg_fresh(NSString *suffix, NSTimeInterval ttl) {
    return sg_read(suffix, ttl) != nil;
}

static NSArray<NSString *> *sg_dismissed(void) {
    NSArray *stored = [NSUserDefaults.standardUserDefaults arrayForKey:sg_cacheKey(@"dismissed")];
    if (![stored isKindOfClass:NSArray.class]) return @[];
    NSMutableArray<NSString *> *ids = [NSMutableArray array];
    for (id item in stored) {
        if ([item isKindOfClass:NSString.class] && ((NSString *)item).length) [ids addObject:item];
        if (ids.count >= kMaxDismissed) break;
    }
    return ids;
}

BOOL SGWebsiteAPIHasCachedData(void) {
    return sg_read(@"status", kStatusMaxAge) != nil || sg_read(@"notices", kNoticesMaxAge) != nil;
}

#pragma mark - response validation

// Returns a normalized, locally re-validated notice or nil when the entry is not safe to show.
static NSDictionary *sg_validNotice(id value, NSString *channel) {
    if (![value isKindOfClass:NSDictionary.class]) return nil;
    NSDictionary *raw = value;
    NSString *identifier = sg_nonEmpty(raw[@"id"]);
    NSString *title = sg_nonEmpty(raw[@"title"]);
    NSString *body = sg_nonEmpty(raw[@"body"]);
    NSString *level = sg_nonEmpty(raw[@"level"]);
    if (!identifier.length || !title.length || !body.length || !level.length) return nil;
    BOOL dismissible = NO;
    if (raw[@"dismissible"] != nil && !sg_bool(raw[@"dismissible"], &dismissible)) return nil;
    NSString *dismissId = sg_nonEmpty(raw[@"dismissId"]);
    if (dismissible && !dismissId.length) return nil;
    if (raw[@"dismissId"] != nil && raw[@"dismissId"] != NSNull.null && !dismissId.length) return nil;
    NSArray *channels = raw[@"channels"];
    if (channels != nil && channels != NSNull.null) {
        if (![channels isKindOfClass:NSArray.class]) return nil;
        BOOL matches = NO;
        for (id item in channels) {
            if ([item isKindOfClass:NSString.class] && [(NSString *)item isEqualToString:channel]) { matches = YES; break; }
        }
        if (!matches) return nil;
    }
    id urlRaw = raw[@"url"];
    NSString *url = nil;
    if (urlRaw != nil && urlRaw != NSNull.null) {
        url = sg_string(urlRaw);
        if (!url) return nil;
        if (url.length && !sg_https(url)) url = nil;   // drop an unsafe link, keep the notice
    }
    for (NSString *key in @[@"startsAt", @"expiresAt"]) {
        id rawDate = raw[key];
        if (rawDate == nil || rawDate == NSNull.null) continue;
        if (!sg_string(rawDate)) return nil;
    }
    NSDate *now = NSDate.date;
    NSDate *startsAt = sg_date(raw[@"startsAt"]);
    if (startsAt && [startsAt compare:now] == NSOrderedDescending) return nil;
    NSDate *expiresAt = sg_date(raw[@"expiresAt"]);
    if (expiresAt && [expiresAt compare:now] != NSOrderedDescending) return nil;
    NSMutableDictionary *notice = [@{
        @"id": identifier,
        @"level": level,
        @"title": title,
        @"body": body,
        @"dismissible": @(dismissible),
        @"dismissId": dismissId ?: @"",
    } mutableCopy];
    if (url.length) notice[@"url"] = url;
    return notice;
}

static NSArray<NSDictionary *> *sg_parseNotices(NSData *data, NSString *channel) {
    id json = [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL];
    if (![json isKindOfClass:NSDictionary.class]) return nil;
    NSDictionary *root = json;
    if (![sg_string(root[@"apiVersion"]) isEqualToString:@"v1"]) return nil;
    NSArray *items = root[@"notices"];
    if (![items isKindOfClass:NSArray.class]) return nil;
    NSMutableArray<NSDictionary *> *notices = [NSMutableArray array];
    for (id item in items) {
        NSDictionary *notice = sg_validNotice(item, channel);
        if (notice) [notices addObject:notice];   // malformed, expired or other-channel entries are dropped
    }
    return notices;
}

static NSDictionary *sg_parseStatus(NSData *data) {
    id json = [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL];
    if (![json isKindOfClass:NSDictionary.class]) return nil;
    NSDictionary *root = json;
    if (![sg_string(root[@"apiVersion"]) isEqualToString:@"v1"]) return nil;
    BOOL ok = NO, maintenance = NO;
    if (!sg_bool(root[@"ok"], &ok) || !ok) return nil;
    if (!sg_bool(root[@"maintenance"], &maintenance)) return nil;
    NSString *status = sg_nonEmpty(root[@"status"]);
    if (!status.length) return nil;
    id rawMessage = root[@"message"];
    NSString *message = nil;
    if (rawMessage && rawMessage != NSNull.null) {
        message = sg_string(rawMessage);
        if (!message) return nil;
    }
    BOOL enabled = maintenance;
    NSString *startsAt = nil, *endsAt = nil, *infoMessage = nil;
    id rawInfo = root[@"maintenanceInfo"];
    if (rawInfo && rawInfo != NSNull.null) {
        if (![rawInfo isKindOfClass:NSDictionary.class]) return nil;
        NSDictionary *info = rawInfo;
        if (info[@"enabled"] != nil && !sg_bool(info[@"enabled"], &enabled)) return nil;
        for (NSString *key in @[@"startsAt", @"endsAt", @"message"]) {
            id item = info[key];
            if (item == nil || item == NSNull.null || sg_string(item)) continue;
            return nil;
        }
        startsAt = sg_nonEmpty(info[@"startsAt"]);
        endsAt = sg_nonEmpty(info[@"endsAt"]);
        infoMessage = sg_nonEmpty(info[@"message"]);
    }
    return @{
        @"status": status,
        @"maintenance": @(maintenance),
        @"enabled": @(enabled),
        @"message": infoMessage ?: message ?: @"",
        @"startsAt": startsAt ?: @"",
        @"endsAt": endsAt ?: @"",
    };
}

#if !SG_DEVELOPMENT_PREVIEW
static const NSUInteger kMaxNotesLength = 20000;

static NSDictionary *sg_mapProductionRelease(id value) {
    if (![value isKindOfClass:NSDictionary.class]) return nil;
    NSDictionary *raw = value;
    NSString *tag = sg_nonEmpty(raw[@"tag"]);
    if (!tag.length) return nil;
    if (![sg_nonEmpty(raw[@"channel"]) isEqualToString:@"stable"]) return nil;
    BOOL prerelease = NO;
    if (!sg_bool(raw[@"prerelease"], &prerelease) || prerelease) return nil;
    NSString *page = sg_nonEmpty(raw[@"url"]);
    if (!sg_approvedGitHubURL(page, @"/releases/tag/")) return nil;
    NSString *notes = sg_string(raw[@"notes"]) ?: @"";
    if (notes.length > kMaxNotesLength) notes = [notes substringToIndex:kMaxNotesLength];
    NSMutableArray *assets = [NSMutableArray array];
    id rawAssets = raw[@"assets"];
    if ([rawAssets isKindOfClass:NSArray.class]) {
        for (id item in (NSArray *)rawAssets) {
            if (![item isKindOfClass:NSDictionary.class]) continue;
            NSDictionary *rawAsset = item;
            NSString *name = sg_nonEmpty(rawAsset[@"name"]);
            NSString *url = sg_nonEmpty(rawAsset[@"url"]);
            if (!name.length || !sg_approvedGitHubURL(url, @"/releases/download/")) continue;
            NSMutableDictionary *asset = [@{@"name": name, @"browser_download_url": url} mutableCopy];
            double number = 0;
            if (sg_number(rawAsset[@"size"], &number) && number >= 0 && floor(number) == number) asset[@"size"] = @(number);
            NSString *sha = sg_nonEmpty(rawAsset[@"sha256"]);
            if (sha.length == 64) {
                NSCharacterSet *nonHex = [[NSCharacterSet characterSetWithCharactersInString:@"0123456789abcdefABCDEF"] invertedSet];
                if ([sha rangeOfCharacterFromSet:nonHex].location == NSNotFound) asset[@"digest"] = [@"sha256:" stringByAppendingString:sha.lowercaseString];
            }
            [assets addObject:asset];
        }
    }
    return @{
        @"tag_name": tag,
        @"name": sg_nonEmpty(raw[@"name"]) ?: tag,
        @"body": notes,
        @"draft": @NO,
        @"prerelease": @NO,
        @"published_at": sg_nonEmpty(raw[@"publishedAt"]) ?: @"",
        @"html_url": page,
        @"assets": assets,
    };
}

// Maps /releases?repo=pweevee&channel=stable into GitHub-shaped JSON. Nil means the API contract
// was not met. Unknown extra fields are ignored; malformed entries and unsafe URLs are dropped.
static NSData *sg_productionReleasesData(NSData *data, NSString **failure) {
    id json = [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL];
    if (![json isKindOfClass:NSDictionary.class]) return nil;
    NSDictionary *root = json;
    if (![sg_string(root[@"apiVersion"]) isEqualToString:@"v1"]) return nil;
    NSDictionary *repos = root[@"repos"];
    if (![repos isKindOfClass:NSDictionary.class]) return nil;
    NSDictionary *repo = repos[@"pweevee"];
    if (![repo isKindOfClass:NSDictionary.class]) return nil;
    NSArray *releases = repo[@"releases"];
    if (![releases isKindOfClass:NSArray.class]) return nil;
    NSMutableArray *mapped = [NSMutableArray array];
    for (id item in releases) {
        NSDictionary *release = sg_mapProductionRelease(item);
        if (release) [mapped addObject:release];
    }
    if (![NSJSONSerialization isValidJSONObject:mapped]) return nil;
    NSData *out = [NSJSONSerialization dataWithJSONObject:mapped options:0 error:NULL];
    if (!out && failure) *failure = @"invalid service response";
    return out;
}

#endif

#pragma mark - HTTPS transport, main then backup

static void sg_attempt(NSString *base, NSString *path, void (^done)(NSInteger status, NSData *data, NSError *error)) {
    NSString *urlText = [base stringByAppendingString:path];
    NSURL *url = [NSURL URLWithString:urlText];
    if (!sg_https(base) || !url) {
        done(0, nil, [NSError errorWithDomain:@"SpotiumWebsiteAPI" code:1 userInfo:nil]);
        return;
    }
    NSURLSessionConfiguration *configuration = NSURLSessionConfiguration.ephemeralSessionConfiguration;
    configuration.timeoutIntervalForRequest = kTimeout;
    configuration.timeoutIntervalForResource = kTimeout * 2;
    configuration.HTTPShouldSetCookies = NO;
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:url cachePolicy:NSURLRequestReloadIgnoringLocalCacheData timeoutInterval:kTimeout];
    request.HTTPMethod = @"GET";
    [request setValue:@"application/json" forHTTPHeaderField:@"Accept"];
    [request setValue:[NSString stringWithFormat:@"Spotium-Website-API/%@ (%@)", @(SG_VERSION), sg_channel()] forHTTPHeaderField:@"User-Agent"];
    NSURLSessionDataTask *task = [[NSURLSession sessionWithConfiguration:configuration] dataTaskWithRequest:request
        completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
            NSInteger status = [response isKindOfClass:NSHTTPURLResponse.class] ? ((NSHTTPURLResponse *)response).statusCode : 0;
            done(error ? 0 : status, error ? nil : data, error);
        }];
    [task resume];
}

// Fallback is only for transport failures, HTTP 429 and HTTP 5xx. A valid HTTP 4xx (other than 429)
// or a malformed 200 from the main domain is returned as-is, never concealed by the backup domain.
static void sg_fetch(NSString *path, void (^done)(NSInteger status, NSData *data, BOOL unavailable)) {
    sg_attempt(SGWebsiteAPIMainBaseURL, path, ^(NSInteger status, NSData *data, NSError *error) {
        BOOL retry = error != nil || status == 0 || status == 429 || status >= 500;
        if (!retry) {
            done(status, status == 200 ? data : nil, NO);
            return;
        }
        sg_attempt(SGWebsiteAPIBackupBaseURL, path, ^(NSInteger backupStatus, NSData *backupData, NSError *backupError) {
            BOOL backupRetry = backupError != nil || backupStatus == 0 || backupStatus == 429 || backupStatus >= 500;
            if (backupRetry) {
                done(0, nil, YES);
                return;
            }
            done(backupStatus, backupStatus == 200 ? backupData : nil, NO);
        });
    });
}

#pragma mark - production update releases

void SGWebsiteAPIFetchProductionReleases(void (^done)(NSData *data, SGWebsiteAPIOutcome outcome, NSString *failure)) {
#if SG_DEVELOPMENT_PREVIEW
    if (done) done(nil, SGWebsiteAPIOutcomeInvalid, @"preview builds keep the GitHub preview check");
#else
    if (!SGUpdateChannelAllowsUpdateChecks()) {
        if (done) done(nil, SGWebsiteAPIOutcomeInvalid, @"update checks are disabled");
        return;
    }
    sg_fetch(@"/releases?repo=pweevee&channel=stable&limit=20", ^(NSInteger status, NSData *data, BOOL unavailable) {
        if (unavailable) {
            SGLog(@"website API: releases unavailable on main and backup");
            if (done) done(nil, SGWebsiteAPIOutcomeUnavailable, @"website API unavailable");
            return;
        }
        if (status != 200) {
            SGLog(@"website API: releases refused with HTTP %ld", (long)status);
            if (done) done(nil, SGWebsiteAPIOutcomeInvalid, @"invalid service response");
            return;
        }
        NSString *failure = nil;
        NSData *mapped = sg_productionReleasesData(data, &failure);
        if (!mapped) {
            SGLog(@"website API: invalid releases response ignored");
            if (done) done(nil, SGWebsiteAPIOutcomeInvalid, failure ?: @"invalid service response");
            return;
        }
        if (done) done(mapped, SGWebsiteAPIOutcomeSuccess, nil);
    });
#endif
}

#pragma mark - background notices and status

static void sg_finishRefresh(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        sg_refreshing = NO;
        [NSNotificationCenter.defaultCenter postNotificationName:SGWebsiteAPIDidUpdateNotification object:nil];
    });
}

void SGWebsiteAPIRefresh(BOOL force) {
    if (!SGUpdateChannelAllowsUpdateChecks()) return;
    if (sg_refreshing) return;
    BOOL needStatus = force || !sg_fresh(@"status", kStatusTTL);
    BOOL needNotices = force || !sg_fresh(@"notices", kNoticesTTL);
    if (!needStatus && !needNotices) return;
    sg_refreshing = YES;
    NSString *channel = sg_channel();
    void (^noticesStep)(void) = ^{
        if (!needNotices) { sg_finishRefresh(); return; }
        NSString *version = [sg_appVersion() stringByAddingPercentEncodingWithAllowedCharacters:NSCharacterSet.URLQueryAllowedCharacterSet] ?: @"";
        NSString *path = [NSString stringWithFormat:@"/notices?channel=%@&appVersion=%@", channel, version];
        sg_fetch(path, ^(NSInteger status, NSData *data, BOOL unavailable) {
            if (!unavailable && status == 200 && data) {
                NSArray *notices = sg_parseNotices(data, channel);
                if (notices) sg_store(@"notices", notices);
                else SGLog(@"website API: invalid notices response ignored");
            } else if (!unavailable) {
                SGLog(@"website API: notices refused with HTTP %ld", (long)status);
            }
            sg_finishRefresh();
        });
    };
    if (!needStatus) { noticesStep(); return; }
    sg_fetch(@"/status", ^(NSInteger status, NSData *data, BOOL unavailable) {
        if (!unavailable && status == 200 && data) {
            NSDictionary *parsed = sg_parseStatus(data);
            if (parsed) sg_store(@"status", parsed);
            else SGLog(@"website API: invalid status response ignored");
        } else if (!unavailable) {
            SGLog(@"website API: status refused with HTTP %ld", (long)status);
        }
        noticesStep();
    });
}

#pragma mark - reading cached service information

NSArray<NSDictionary<NSString *, id> *> *SGWebsiteAPIVisibleNotices(void) {
    if (!SGUpdateChannelAllowsUpdateChecks()) return @[];
    id stored = sg_read(@"notices", kNoticesMaxAge);
    if (![stored isKindOfClass:NSArray.class]) return @[];
    NSString *channel = sg_channel();
    NSSet<NSString *> *dismissed = [NSSet setWithArray:sg_dismissed()];
    NSMutableArray<NSDictionary<NSString *, id> *> *visible = [NSMutableArray array];
    for (id item in (NSArray *)stored) {
        NSDictionary *notice = sg_validNotice(item, channel);
        if (!notice) continue;
        if ([notice[@"dismissible"] boolValue] && [dismissed containsObject:notice[@"dismissId"]]) continue;
        [visible addObject:notice];
    }
    return visible;
}

void SGWebsiteAPIDismissNotice(NSString *dismissId) {
    if (![dismissId isKindOfClass:NSString.class] || !dismissId.length || dismissId.length > 200) return;
    NSMutableArray<NSString *> *ids = [sg_dismissed() mutableCopy];
    if ([ids containsObject:dismissId]) return;
    [ids addObject:dismissId];
    while (ids.count > kMaxDismissed) [ids removeObjectAtIndex:0];
    [NSUserDefaults.standardUserDefaults setObject:ids forKey:sg_cacheKey(@"dismissed")];
    dispatch_async(dispatch_get_main_queue(), ^{
        [NSNotificationCenter.defaultCenter postNotificationName:SGWebsiteAPIDidUpdateNotification object:nil];
    });
}

NSString *SGWebsiteAPIMaintenanceMessage(void) {
    if (!SGUpdateChannelAllowsUpdateChecks()) return nil;
    id stored = sg_read(@"status", kStatusMaxAge);
    if (![stored isKindOfClass:NSDictionary.class]) return nil;
    NSDictionary *status = stored;
    BOOL maintenance = NO, enabled = NO;
    sg_bool(status[@"maintenance"], &maintenance);
    sg_bool(status[@"enabled"], &enabled);
    NSString *state = sg_nonEmpty(status[@"status"]) ?: @"";
    if (!maintenance && !enabled) return nil;
    NSDate *now = NSDate.date;
    NSDate *endsAt = sg_date(status[@"endsAt"]);
    if (endsAt && [endsAt compare:now] != NSOrderedDescending) return nil;
    NSDate *startsAt = sg_date(status[@"startsAt"]);
    if (startsAt && [startsAt compare:now] == NSOrderedDescending) return nil;
    if (!maintenance && !startsAt) return nil;   // scheduled but no active window yet
    NSString *message = sg_nonEmpty(status[@"message"]);
    if (message.length) return message;
    if ([state isEqualToString:@"offline"] || [state isEqualToString:@"degraded"])
        return @"The Spotium online service is unavailable. Cached information may be out of date.";
    return @"The Spotium online service is under maintenance. Some online features may be unavailable.";
}

NSString *SGWebsiteAPIStatusSummary(void) {
    if (!SGUpdateChannelAllowsUpdateChecks()) return @"disabled in testing build";
    if (SGWebsiteAPIMaintenanceMessage().length) return @"maintenance";
    NSUInteger count = SGWebsiteAPIVisibleNotices().count;
    if (count == 1) return @"1 announcement";
    if (count > 1) return [NSString stringWithFormat:@"%lu announcements", (unsigned long)count];
    if (!SGWebsiteAPIHasCachedData()) return @"not checked";
    return @"no announcements";
}
