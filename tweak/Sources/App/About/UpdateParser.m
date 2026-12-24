#import "UpdateParser.h"

#ifndef SG_DEVELOPMENT_PREVIEW
#define SG_DEVELOPMENT_PREVIEW 0
#endif

static NSString *stringOr(id value, NSString *fallback) {
    return [value isKindOfClass:NSString.class] ? value : fallback;
}

static NSArray<NSString *> *numericParts(NSString *version) {
    NSString *text = [version stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceCharacterSet];
    if ([text hasPrefix:@"v"] || [text hasPrefix:@"V"]) text = [text substringFromIndex:1];
    if (!text.length) return nil;
    for (NSUInteger i = 0; i < text.length; i++) {
        unichar c = [text characterAtIndex:i];
        if ((c < '0' || c > '9') && c != '.') return nil;
    }
    return [text componentsSeparatedByString:@"."];
}

BOOL SGUpdateTagIsStable(NSString *tag) {
    if (![tag isKindOfClass:NSString.class]) return NO;
    NSArray<NSString *> *parts = numericParts(tag);
    if (!parts.count) return NO;
    for (NSString *part in parts) {
        if (!part.length) return NO;
        for (NSUInteger i = 0; i < part.length; i++) {
            unichar c = [part characterAtIndex:i];
            if (c < '0' || c > '9') return NO;
        }
    }
    return YES;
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

NSArray<NSDictionary *> *SGUpdateParseReleases(NSData *data) {
    id json = data ? [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL] : nil;
    if (![json isKindOfClass:NSArray.class]) return nil;
    NSMutableArray<NSDictionary *> *entries = [NSMutableArray array];
    for (id item in (NSArray *)json) {
        if (![item isKindOfClass:NSDictionary.class]) continue;
        NSDictionary *release = item;
        if ([release[@"draft"] boolValue] || [release[@"prerelease"] boolValue]) continue;
        NSString *tag = stringOr(release[@"tag_name"], nil);
        if (!SGUpdateTagIsStable(tag)) continue;
        NSString *download = @"";
        id assets = release[@"assets"];
        if ([assets isKindOfClass:NSArray.class]) {
            for (id asset in (NSArray *)assets) {
                if (![asset isKindOfClass:NSDictionary.class]) continue;
                NSString *url = stringOr(asset[@"browser_download_url"], nil);
                if (!httpsURLString(url)) continue;
                // Never offer an IPA (a proprietary Spotify binary) as an update asset.
                NSString *name = stringOr(asset[@"name"], @"");
                if ([name.lowercaseString hasSuffix:@".ipa"]) continue;
                download = url;
                break;
            }
        }
        NSString *version = [tag hasPrefix:@"v"] || [tag hasPrefix:@"V"] ? [tag substringFromIndex:1] : tag;
        NSString *url = stringOr(release[@"html_url"], @"");
        if (!httpsURLString(url)) url = @"";
        [entries addObject:@{
            @"version": version,
            @"notes": stringOr(release[@"body"], @""),
            @"date": stringOr(release[@"published_at"], @""),
            @"url": url,
            @"download": download,
        }];
    }
    [entries sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
        if (SGUpdateVersionIsNewer(a[@"version"], b[@"version"])) return NSOrderedAscending;
        if (SGUpdateVersionIsNewer(b[@"version"], a[@"version"])) return NSOrderedDescending;
        return NSOrderedSame;
    }];
    return entries;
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

NSString *SGUpdateFailureMessage(NSInteger status) {
    return status == 403 || status == 429 ? @"asked too often" : @"check failed";
}

NSString *SGUpdateCacheKey(NSString *suffix) {
    NSString *safe = [suffix isKindOfClass:NSString.class] ? suffix : @"";
#if SG_DEVELOPMENT_PREVIEW
    return [@"spotifyglass.update.preview." stringByAppendingString:safe];
#else
    return [@"spotifyglass.update." stringByAppendingString:safe];
#endif
}
