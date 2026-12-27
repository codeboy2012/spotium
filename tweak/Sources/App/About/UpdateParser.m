#import "UpdateParser.h"
#import "UpdateChannel.h"

#ifndef SG_DEVELOPMENT_PREVIEW
#define SG_DEVELOPMENT_PREVIEW 0
#endif
#ifndef SG_VERSION
#define SG_VERSION "0.0.0"
#endif
#ifndef SG_DEVELOPMENT_PREVIEW_BUILD
#define SG_DEVELOPMENT_PREVIEW_BUILD 174
#endif

NSString *const SGUpdatePolicyProduction = @"production";
NSString *const SGUpdatePolicyDevelopmentPreview = @"development-preview";

#if SG_DEVELOPMENT_PREVIEW
NSString *const SGUpdatePreviewMarker = @"Spotium development preview (unstable)";
#else
// Production builds do not compile the preview policy or its repository constants.
NSString *const SGUpdatePreviewMarker = @"";
#endif

static NSString *stringOr(id value, NSString *fallback) {
    return [value isKindOfClass:NSString.class] ? value : fallback;
}

static BOOL isBooleanNumber(id value) {
    return [value isKindOfClass:NSNumber.class] && CFGetTypeID((__bridge CFTypeRef)value) == CFBooleanGetTypeID();
}

static BOOL booleanNumber(id value, BOOL *out) {
    if (!isBooleanNumber(value)) return NO;
    if (out) *out = [value boolValue];
    return YES;
}

#if SG_DEVELOPMENT_PREVIEW
static BOOL finiteNumber(id value, double *out) {
    if (![value isKindOfClass:NSNumber.class] || isBooleanNumber(value)) return NO;
    double number = [value doubleValue];
    if (!isfinite(number)) return NO;
    if (out) *out = number;
    return YES;
}
#endif

static NSArray<NSString *> *numericParts(NSString *version) {
    if (![version isKindOfClass:NSString.class]) return nil;
    NSString *text = [version stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceCharacterSet];
    if ([text hasPrefix:@"v"] || [text hasPrefix:@"V"]) text = [text substringFromIndex:1];
    if (!text.length) return nil;
    for (NSUInteger i = 0; i < text.length; i++) {
        unichar c = [text characterAtIndex:i];
        if ((c < '0' || c > '9') && c != '.') return nil;
    }
    NSArray<NSString *> *parts = [text componentsSeparatedByString:@"."];
    if (!parts.count) return nil;
    for (NSString *part in parts) {
        if (!part.length) return nil;
        for (NSUInteger i = 0; i < part.length; i++) {
            unichar c = [part characterAtIndex:i];
            if (c < '0' || c > '9') return nil;
        }
    }
    return parts;
}

BOOL SGUpdateTagIsStable(NSString *tag) {
    return numericParts(tag) != nil;
}

BOOL SGUpdateVersionIsNewer(NSString *candidate, NSString *current) {
    if (!SGUpdateTagIsStable(candidate)) return NO;
    NSArray<NSString *> *left = numericParts(candidate);
    NSArray<NSString *> *right = numericParts(current ?: @"");
    if (!left.count || !right.count) return NO;
    for (NSUInteger i = 0; i < MAX(left.count, right.count); i++) {
        NSInteger a = i < left.count ? left[i].integerValue : 0;
        NSInteger b = i < right.count ? right[i].integerValue : 0;
        if (a != b) return a > b;
    }
    return NO;
}

static BOOL httpsURLString(id value) {
    if (![value isKindOfClass:NSString.class]) return NO;
    NSString *text = value;
    if (![text hasPrefix:@"https://"]) return NO;
    return [NSURL URLWithString:text] != nil;
}

static void note(NSMutableArray<NSDictionary *> *diagnostics, NSString *tag, NSString *version,
                 BOOL valid, NSString *reason, NSString *expectedAsset, NSDictionary *extra) {
    if (!diagnostics) return;
    NSMutableDictionary *entry = [@{
        @"tag_name": tag ?: @"",
        @"version": version ?: @"",
        @"valid": @(valid),
        @"offered": @(valid),
        @"reason": reason ?: @"",
    } mutableCopy];
    if (expectedAsset.length) entry[@"expectedAsset"] = expectedAsset;
    if (extra) [entry addEntriesFromDictionary:extra];
    [diagnostics addObject:entry];
}

#pragma mark - production policy

static NSArray<NSDictionary *> *parseProductionReleases(NSArray *json, NSMutableArray<NSDictionary *> *diagnostics) {
    NSMutableArray<NSDictionary *> *entries = [NSMutableArray array];
    for (id item in json) {
        if (![item isKindOfClass:NSDictionary.class]) {
            note(diagnostics, nil, nil, NO, @"malformed_release", nil, nil);
            continue;
        }
        NSDictionary *release = item;
        NSString *tag = stringOr(release[@"tag_name"], nil);
        BOOL draft = NO;
        BOOL prerelease = NO;
        if (!booleanNumber(release[@"draft"], &draft) || !booleanNumber(release[@"prerelease"], &prerelease)) {
            note(diagnostics, tag, nil, NO, @"malformed_release", nil, nil);
            continue;
        }
        if (draft) {
            note(diagnostics, tag, nil, NO, @"draft_release", nil, nil);
            continue;
        }
        if (prerelease) {
            note(diagnostics, tag, nil, NO, @"prerelease_release", nil, nil);
            continue;
        }
        if (!SGUpdateTagIsStable(tag)) {
            note(diagnostics, tag, nil, NO, tag.length ? @"invalid_version_metadata" : @"missing_version_metadata", nil, nil);
            continue;
        }
        NSString *download = @"";
        id assets = release[@"assets"];
        if ([assets isKindOfClass:NSArray.class]) {
            for (id asset in (NSArray *)assets) {
                if (![asset isKindOfClass:NSDictionary.class]) continue;
                NSString *url = stringOr(asset[@"browser_download_url"], nil);
                if (!httpsURLString(url)) continue;
                // Never offer an IPA (a proprietary Spotify binary) as a production update asset.
                NSString *name = stringOr(asset[@"name"], @"");
                if ([name.lowercaseString hasSuffix:@".ipa"]) continue;
                download = url;
                break;
            }
        }
        NSString *version = [tag hasPrefix:@"v"] || [tag hasPrefix:@"V"] ? [tag substringFromIndex:1] : tag;
        NSString *url = stringOr(release[@"html_url"], @"");
        if (!httpsURLString(url)) url = @"";
        note(diagnostics, tag, version, YES, @"accepted", nil, nil);
        [entries addObject:@{
            @"version": version,
            @"notes": stringOr(release[@"body"], @""),
            @"date": stringOr(release[@"published_at"], @""),
            @"url": url,
            @"download": download,
            @"channel": SGUpdatePolicyProduction,
            @"isDevelopmentPreview": @NO,
        }];
    }
    [entries sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
        if (SGUpdateVersionIsNewer(a[@"version"], b[@"version"])) return NSOrderedAscending;
        if (SGUpdateVersionIsNewer(b[@"version"], a[@"version"])) return NSOrderedDescending;
        return NSOrderedSame;
    }];
    return entries;
}

#pragma mark - development-preview policy (compiled only into preview builds)

#if SG_DEVELOPMENT_PREVIEW

// Canonical decimal component: digits only, no leading zeros, bounded length so numeric
// comparisons cannot overflow or collapse distinct tags.
static BOOL canonicalDigits(NSString *text, NSUInteger maxLength) {
    if (![text isKindOfClass:NSString.class] || !text.length || text.length > maxLength) return NO;
    if (text.length > 1 && [text characterAtIndex:0] == '0') return NO;
    for (NSUInteger i = 0; i < text.length; i++) {
        unichar c = [text characterAtIndex:i];
        if (c < '0' || c > '9') return NO;
    }
    return YES;
}

static NSArray<NSString *> *canonicalCoreParts(NSString *coreTag) {
    if (![coreTag isKindOfClass:NSString.class] || !coreTag.length) return nil;
    NSArray<NSString *> *parts = [coreTag componentsSeparatedByString:@"."];
    if (parts.count != 3) return nil;
    for (NSString *part in parts) {
        if (!canonicalDigits(part, 9)) return nil;
    }
    return parts;
}

static BOOL parsePreviewTag(NSString *tag, NSString **versionOut) {
    if (![tag isKindOfClass:NSString.class] || !tag.length || ![tag hasPrefix:@"v"]) return NO;
    NSString *text = [tag substringFromIndex:1];
    static NSString *const previewSuffix = @"-preview";
    if (![text hasSuffix:previewSuffix]) return NO;
    text = [text substringToIndex:text.length - previewSuffix.length];
    NSRange devRange = [text rangeOfString:@"-dev." options:NSBackwardsSearch];
    if (devRange.location == NSNotFound) return NO;
    NSString *coreTag = [text substringToIndex:devRange.location];
    NSString *buildText = [text substringFromIndex:NSMaxRange(devRange)];
    if (!canonicalCoreParts(coreTag) || !canonicalDigits(buildText, 18)) return NO;
    long long build = buildText.longLongValue;
    if (build <= 0) return NO;
    if (versionOut) *versionOut = [NSString stringWithFormat:@"%@-dev.%lld", coreTag, build];
    return YES;
}

BOOL SGUpdatePreviewTagIsValid(NSString *tag) {
    return parsePreviewTag(tag, NULL);
}

NSString *SGUpdatePreviewVersionFromTag(NSString *tag) {
    NSString *version = nil;
    return parsePreviewTag(tag, &version) ? version : nil;
}

static BOOL parsePreviewVersion(NSString *version, NSArray<NSString *> **coreOut, long long *buildOut) {
    if (![version isKindOfClass:NSString.class] || !version.length) return NO;
    NSRange devRange = [version rangeOfString:@"-dev." options:NSBackwardsSearch];
    if (devRange.location == NSNotFound) return NO;
    NSString *coreTag = [version substringToIndex:devRange.location];
    NSString *buildText = [version substringFromIndex:NSMaxRange(devRange)];
    NSArray<NSString *> *core = canonicalCoreParts(coreTag);
    if (!core || !canonicalDigits(buildText, 18)) return NO;
    long long build = buildText.longLongValue;
    if (build <= 0) return NO;
    if (coreOut) *coreOut = core;
    if (buildOut) *buildOut = build;
    return YES;
}

BOOL SGUpdatePreviewVersionStringIsValid(NSString *version) {
    return parsePreviewVersion(version, NULL, NULL);
}

NSString *SGUpdatePreviewExpectedAssetName(NSString *tag) {
    NSString *version = SGUpdatePreviewVersionFromTag(tag);
    if (!version.length) return nil;
    return [NSString stringWithFormat:@"Spotium-%@-unstable.ipa", version];
}

BOOL SGUpdatePreviewVersionIsNewer(NSString *candidate, NSString *current) {
    NSArray<NSString *> *left = nil, *right = nil;
    long long leftBuild = 0, rightBuild = 0;
    if (!parsePreviewVersion(candidate, &left, &leftBuild)) return NO;
    if (!parsePreviewVersion(current, &right, &rightBuild)) return NO;
    for (NSUInteger i = 0; i < 3; i++) {
        NSInteger a = left[i].integerValue;
        NSInteger b = right[i].integerValue;
        if (a != b) return a > b;
    }
    return leftBuild > rightBuild;
}

static BOOL repositoryURL(NSString *url, NSString *suffix) {
    if (![url isKindOfClass:NSString.class]) return NO;
    NSString *prefix = [[@"https://github.com/codeboy2012/spotium/" stringByAppendingString:suffix ?: @""] lowercaseString];
    NSString *lower = url.lowercaseString;
    return [lower hasPrefix:prefix];
}

static BOOL apiRepositoryURL(NSString *url, NSString *suffix) {
    if (![url isKindOfClass:NSString.class]) return NO;
    NSString *prefix = [[@"https://api.github.com/repos/codeboy2012/spotium/" stringByAppendingString:suffix ?: @""] lowercaseString];
    return [url.lowercaseString hasPrefix:prefix];
}

NSString *SGUpdatePreviewExpectedDownloadURL(NSString *tag, NSString *assetName) {
    if (!SGUpdatePreviewTagIsValid(tag) || !assetName.length) return nil;
    return [NSString stringWithFormat:@"https://github.com/codeboy2012/spotium/releases/download/%@/%@", tag, assetName];
}

BOOL SGUpdatePreviewDownloadURLIsValid(NSString *url, NSString *version) {
    if (!SGUpdatePreviewVersionStringIsValid(version)) return NO;
    NSString *tag = [NSString stringWithFormat:@"v%@-preview", version];
    NSString *asset = SGUpdatePreviewExpectedAssetName(tag);
    NSString *expected = SGUpdatePreviewExpectedDownloadURL(tag, asset);
    return expected.length && [url isKindOfClass:NSString.class] && [url isEqualToString:expected];
}

static BOOL validDigest(id value) {
    if (![value isKindOfClass:NSString.class]) return NO;
    NSString *digest = value;
    if (![digest.lowercaseString hasPrefix:@"sha256:"]) return NO;
    NSString *hex = [digest substringFromIndex:7];
    if (hex.length != 64) return NO;
    for (NSUInteger i = 0; i < hex.length; i++) {
        unichar c = [hex characterAtIndex:i];
        BOOL digit = c >= '0' && c <= '9';
        BOOL lower = c >= 'a' && c <= 'f';
        BOOL upper = c >= 'A' && c <= 'F';
        if (!digit && !lower && !upper) return NO;
    }
    return YES;
}

static BOOL previewAssetIsValid(NSDictionary *asset, NSString *expectedName, NSString *expectedURL, NSString **reasonOut) {
    NSString *reason = nil;
    if (![asset isKindOfClass:NSDictionary.class]) {
        reason = @"malformed_asset";
    } else {
        NSString *name = stringOr(asset[@"name"], nil);
        if (!name.length) reason = @"malformed_asset";
        else if (![name isEqualToString:expectedName]) reason = @"incorrect_asset_name";
        else {
            NSString *state = stringOr(asset[@"state"], nil);
            if (!state.length) reason = @"malformed_asset_metadata";
            else if (![state isEqualToString:@"uploaded"]) reason = @"asset_not_uploaded";
            else {
                double size = 0;
                if (!finiteNumber(asset[@"size"], &size) || size < 1 || size > (double)SGUpdatePreviewMaxIPABytes ||
                    floor(size) != size) {
                    reason = @"invalid_asset_size";
                } else {
                    NSString *type = stringOr(asset[@"content_type"], nil);
                    NSString *lowerType = type.lowercaseString;
                    BOOL allowedType = [lowerType isEqualToString:@"application/octet-stream"] ||
                                       [lowerType isEqualToString:@"application/zip"] ||
                                       [lowerType isEqualToString:@"application/x-ios-app"];
                    if (!type.length) reason = @"malformed_asset_metadata";
                    else if (!allowedType) reason = @"invalid_asset_type";
                    else if (!validDigest(asset[@"digest"])) reason = @"invalid_asset_digest";
                    else {
                        NSString *download = stringOr(asset[@"browser_download_url"], nil);
                        if (!download.length) reason = @"invalid_download_url";
                        else if ([download isEqualToString:expectedURL]) {
                            id apiURL = asset[@"url"];
                            if (apiURL && !apiRepositoryURL(apiURL, @"releases/assets/")) reason = @"invalid_asset_api_url";
                        } else if (![download.lowercaseString hasPrefix:@"https://github.com/"]) {
                            reason = @"non_github_download_url";
                        } else if (!repositoryURL(download, @"releases/download/")) {
                            reason = @"invalid_repository";
                        } else {
                            reason = @"invalid_asset_url";
                        }
                    }
                }
            }
        }
    }
    if (reason && reasonOut) *reasonOut = reason;
    return reason == nil;
}

BOOL SGUpdatePreviewAssetIsValid(NSDictionary *asset, NSString *tag) {
    NSString *expectedName = SGUpdatePreviewExpectedAssetName(tag);
    NSString *expectedURL = SGUpdatePreviewExpectedDownloadURL(tag, expectedName);
    if (!expectedName.length || !expectedURL.length) return NO;
    return previewAssetIsValid(asset, expectedName, expectedURL, NULL);
}

static NSArray<NSDictionary *> *parsePreviewReleases(NSArray *json, NSMutableArray<NSDictionary *> *diagnostics) {
    NSMutableArray<NSDictionary *> *entries = [NSMutableArray array];
    for (id item in json) {
        if (![item isKindOfClass:NSDictionary.class]) {
            note(diagnostics, nil, nil, NO, @"malformed_release", nil, nil);
            continue;
        }
        NSDictionary *release = item;
        NSString *tag = stringOr(release[@"tag_name"], nil);
        NSString *expectedAsset = SGUpdatePreviewExpectedAssetName(tag);
        NSString *version = SGUpdatePreviewVersionFromTag(tag);
        NSString *reason = nil;

        id draft = release[@"draft"];
        id prerelease = release[@"prerelease"];
        if (!isBooleanNumber(draft)) reason = @"missing_draft_flag";
        else if ([draft boolValue]) reason = @"draft_release";
        else if (!isBooleanNumber(prerelease)) reason = @"missing_prerelease_flag";
        else if (![prerelease boolValue]) reason = @"not_prerelease_stable_release";
        else if (!tag.length) reason = @"missing_version_metadata";
        else if (!SGUpdatePreviewTagIsValid(tag)) reason = @"invalid_version_metadata";
        else if (!repositoryURL(stringOr(release[@"html_url"], nil), @"releases/tag/")) reason = @"invalid_repository";
        else {
            NSString *html = stringOr(release[@"html_url"], @"");
            NSString *expectedHTML = [NSString stringWithFormat:@"https://github.com/codeboy2012/spotium/releases/tag/%@", tag];
            if (![html.lowercaseString isEqualToString:expectedHTML.lowercaseString]) reason = @"invalid_repository";
            else if (!apiRepositoryURL(release[@"url"], @"releases/")) reason = @"invalid_repository";
            else if (release[@"assets_url"] && !apiRepositoryURL(release[@"assets_url"], @"releases/")) reason = @"invalid_repository";
        }
        NSString *body = stringOr(release[@"body"], @"");
        if (!reason && ([body rangeOfString:SGUpdatePreviewMarker options:NSCaseInsensitiveSearch].location == NSNotFound))
            reason = @"not_marked_development_preview";
        NSDictionary *acceptedAsset = nil;
        if (!reason) {
            id assets = release[@"assets"];
            if (![assets isKindOfClass:NSArray.class]) reason = @"missing_ipa_asset";
            else if ([(NSArray *)assets count] == 0) reason = @"missing_ipa_asset";
            else if ([(NSArray *)assets count] != 1) reason = @"unexpected_asset";
            else {
                id asset = [(NSArray *)assets firstObject];
                NSString *expectedURL = SGUpdatePreviewExpectedDownloadURL(tag, expectedAsset);
                NSString *assetReason = nil;
                if (![asset isKindOfClass:NSDictionary.class]) {
                    reason = @"malformed_asset";
                } else if (previewAssetIsValid(asset, expectedAsset, expectedURL, &assetReason)) {
                    acceptedAsset = asset;
                } else {
                    reason = assetReason ?: @"malformed_asset";
                }
            }
        }
        if (reason) {
            NSMutableDictionary *extra = [NSMutableDictionary dictionary];
            if (tag.length) extra[@"detectedTag"] = tag;
            if (version.length) extra[@"affectedVersion"] = version;
            extra[@"assetCount"] = @([release[@"assets"] isKindOfClass:NSArray.class] ? [(NSArray *)release[@"assets"] count] : 0);
            note(diagnostics, tag, version, NO, reason, expectedAsset, extra);
            continue;
        }
        NSString *date = stringOr(release[@"published_at"], @"");
        NSMutableDictionary *extra = [NSMutableDictionary dictionaryWithDictionary:@{
            @"assetName": stringOr(acceptedAsset[@"name"], @""),
            @"download": stringOr(acceptedAsset[@"browser_download_url"], @""),
        }];
        if ([acceptedAsset[@"size"] isKindOfClass:NSNumber.class]) extra[@"assetSize"] = acceptedAsset[@"size"];
        if ([acceptedAsset[@"digest"] isKindOfClass:NSString.class]) extra[@"assetDigest"] = acceptedAsset[@"digest"];
        note(diagnostics, tag, version, YES, @"accepted", expectedAsset, extra);
        [entries addObject:@{
            @"version": version,
            @"notes": body,
            @"date": date,
            @"url": stringOr(release[@"html_url"], @""),
            @"download": stringOr(acceptedAsset[@"browser_download_url"], @""),
            @"channel": SGUpdatePolicyDevelopmentPreview,
            @"isDevelopmentPreview": @YES,
            @"expectedAssetName": expectedAsset,
            @"assetName": stringOr(acceptedAsset[@"name"], @""),
            @"assetSize": acceptedAsset[@"size"] ?: @0,
            @"assetDigest": stringOr(acceptedAsset[@"digest"], @""),
        }];
    }
    [entries sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
        if (SGUpdatePreviewVersionIsNewer(a[@"version"], b[@"version"])) return NSOrderedAscending;
        if (SGUpdatePreviewVersionIsNewer(b[@"version"], a[@"version"])) return NSOrderedDescending;
        return [a[@"version"] compare:b[@"version"]];
    }];
    return entries;
}

#else

// Production builds fail closed if asked for the preview policy: the implementation, repository
// owner/name, marker and asset contract are not compiled in.
BOOL SGUpdatePreviewTagIsValid(NSString *tag) { (void)tag; return NO; }
NSString *SGUpdatePreviewVersionFromTag(NSString *tag) { (void)tag; return nil; }
BOOL SGUpdatePreviewVersionStringIsValid(NSString *version) { (void)version; return NO; }
NSString *SGUpdatePreviewExpectedAssetName(NSString *tag) { (void)tag; return nil; }
BOOL SGUpdatePreviewVersionIsNewer(NSString *candidate, NSString *current) { (void)candidate; (void)current; return NO; }
NSString *SGUpdatePreviewExpectedDownloadURL(NSString *tag, NSString *assetName) { (void)tag; (void)assetName; return nil; }
BOOL SGUpdatePreviewDownloadURLIsValid(NSString *url, NSString *version) { (void)url; (void)version; return NO; }
BOOL SGUpdatePreviewAssetIsValid(NSDictionary *asset, NSString *tag) { (void)asset; (void)tag; return NO; }

#endif

#pragma mark - channel-aware entry points

NSString *SGUpdatePolicyForBuild(void) {
#if SG_DEVELOPMENT_PREVIEW
    return SGUpdatePolicyDevelopmentPreview;
#else
    return SGUpdatePolicyProduction;
#endif
}

NSString *SGUpdateCurrentPreviewVersion(void) {
#if SG_DEVELOPMENT_PREVIEW
    return [NSString stringWithFormat:@"%s-dev.%d", SG_VERSION, SG_DEVELOPMENT_PREVIEW_BUILD];
#else
    return nil;
#endif
}

NSString *SGUpdateReleaseLabel(NSString *version, BOOL developmentPreview) {
    NSString *text = stringOr(version, @"");
#if SG_DEVELOPMENT_PREVIEW
    if (developmentPreview) return [NSString stringWithFormat:@"%@ (development preview — alpha)", text];
#else
    (void)developmentPreview;
#endif
    return text;
}

NSArray<NSDictionary *> *SGUpdateParseReleasesForPolicy(NSData *data, NSString *policy,
                                                        NSMutableArray<NSDictionary *> *diagnostics) {
    id json = data ? [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL] : nil;
    if (![json isKindOfClass:NSArray.class]) return nil;
    if ([policy isEqualToString:SGUpdatePolicyProduction]) {
        return parseProductionReleases((NSArray *)json, diagnostics);
    }
    if ([policy isEqualToString:SGUpdatePolicyDevelopmentPreview]) {
#if SG_DEVELOPMENT_PREVIEW
        return parsePreviewReleases((NSArray *)json, diagnostics);
#else
        note(diagnostics, nil, nil, NO, @"preview_policy_not_compiled", nil, nil);
        return nil;
#endif
    }
    note(diagnostics, nil, nil, NO, @"unknown_policy", nil, nil);
    return nil;
}

NSArray<NSDictionary *> *SGUpdateParseReleases(NSData *data) {
    return SGUpdateParseReleasesForPolicy(data, SGUpdatePolicyForBuild(), nil);
}

NSString *SGUpdateFailureMessage(NSInteger status) {
    return status == 403 || status == 429 ? @"asked too often" : @"check failed";
}

NSArray<NSDictionary *> *SGUpdateResponseReleases(NSInteger status, NSData *data, NSString *policy,
                                                   NSString **failure) {
    if (failure) *failure = nil;
    if (status != 200) {
        if (failure) *failure = SGUpdateFailureMessage(status);
        return nil;
    }
    NSArray<NSDictionary *> *releases = SGUpdateParseReleasesForPolicy(data, policy, nil);
    if (!releases) {
        if (failure) *failure = SGUpdateFailureMessage(status);
    }
    return releases;
}

NSArray<NSDictionary *> *SGUpdateHandleResponse(NSInteger status, NSData *data, NSString **failure) {
    return SGUpdateResponseReleases(status, data, SGUpdatePolicyForBuild(), failure);
}

NSString *SGUpdateCacheKey(NSString *suffix) {
    NSString *safe = [suffix isKindOfClass:NSString.class] ? suffix : @"";
#if SG_DEVELOPMENT_PREVIEW
    return [@"spotifyglass.update.preview." stringByAppendingString:safe];
#else
    return [@"spotifyglass.update." stringByAppendingString:safe];
#endif
}

BOOL SGUpdateCacheEntryBelongsToPolicy(NSDictionary *entry, NSString *policy) {
    if (![entry isKindOfClass:NSDictionary.class]) return NO;
    NSString *version = stringOr(entry[@"version"], nil);
    if (!version.length) return NO;
    NSString *channel = stringOr(entry[@"channel"], @"");
    id previewFlag = entry[@"isDevelopmentPreview"];
    BOOL markedFlag = NO;
    if (previewFlag != nil && !booleanNumber(previewFlag, &markedFlag)) return NO;
    BOOL markedPreview = markedFlag || [channel isEqualToString:SGUpdatePolicyDevelopmentPreview];
    if ([policy isEqualToString:SGUpdatePolicyProduction]) {
        return !markedPreview && SGUpdateTagIsStable(version);
    }
    if ([policy isEqualToString:SGUpdatePolicyDevelopmentPreview]) {
#if SG_DEVELOPMENT_PREVIEW
        if (!markedPreview || ![channel isEqualToString:SGUpdatePolicyDevelopmentPreview]) return NO;
        if (!SGUpdatePreviewVersionStringIsValid(version)) return NO;
        return SGUpdatePreviewDownloadURLIsValid(stringOr(entry[@"download"], @""), version);
#else
        return NO;
#endif
    }
    return NO;
}

#pragma mark - release-note changelogs

static NSString *plainText(NSString *markdown) {
    static NSRegularExpression *link;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        link = [NSRegularExpression regularExpressionWithPattern:@"\\[([^\\]]*)\\]\\([^)]*\\)" options:0 error:NULL];
    });
    NSString *text = [link stringByReplacingMatchesInString:markdown options:0
                                                      range:NSMakeRange(0, markdown.length) withTemplate:@"$1"];
    text = [text stringByReplacingOccurrencesOfString:@"**" withString:@""];
    return [text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceCharacterSet];
}

static NSString *takeCommitURL(NSString **line) {
    static NSRegularExpression *trailer;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        trailer = [NSRegularExpression regularExpressionWithPattern:@"\\s*\\(\\[[0-9a-f]{6,}\\]\\(([^)]+)\\)\\)\\s*$" options:0 error:NULL];
    });
    NSString *text = *line;
    NSTextCheckingResult *match = [trailer firstMatchInString:text options:0 range:NSMakeRange(0, text.length)];
    if (!match) return nil;
    *line = [text substringToIndex:match.range.location];
    return [text substringWithRange:[match rangeAtIndex:1]];
}

NSArray<NSDictionary *> *SGUpdateParseChanges(NSString *body) {
    NSMutableArray<NSDictionary *> *changes = [NSMutableArray array];
    if (![body isKindOfClass:NSString.class]) return changes;
    NSString *kind = @"Changes";
    NSMutableDictionary *open = nil;
    for (NSString *raw in [body componentsSeparatedByCharactersInSet:NSCharacterSet.newlineCharacterSet]) {
        NSString *line = [raw stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceCharacterSet];
        if ([line hasPrefix:@"###"]) {
            kind = plainText([line stringByTrimmingCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@"# "]]);
            open = nil;
        } else if ([line hasPrefix:@"* "] || [line hasPrefix:@"- "]) {
            NSString *text = [line substringFromIndex:2];
            NSString *url = takeCommitURL(&text);
            text = plainText(text);
            if (!text.length) { open = nil; continue; }
            open = [@{
                @"kind": kind,
                @"text": text,
                @"url": url ?: @"",
            } mutableCopy];
            [changes addObject:open];
        } else if (line.length && ![line hasPrefix:@"#"] && open) {
            NSString *text = line;
            NSString *url = takeCommitURL(&text);
            open[@"text"] = [open[@"text"] stringByAppendingFormat:@" %@", plainText(text)];
            if (url) open[@"url"] = url;
        } else {
            open = nil;
        }
    }
    return changes;
}
