// Clean shared links, clean-room implementation for Spotium: Spotify adds tracking parameters
// (si, nd, pt, context and utm_*) to the open.spotify.com links it copies and shares. Only those
// parameters are removed; the path (including intl-xx/), fragment, start-time parameter (t) and all
// other parameters keep their order and percent-encoding. Foundation only, safe off the main thread.
#import "CleanLinks.h"

static NSString *const kSGLinkHost = @"open.spotify.com";
static const NSUInteger kSGCleanMaxTextLength = 256 * 1024;

static BOOL SGCleanLinkParamIsTracking(NSString *name) {
    if (![name isKindOfClass:NSString.class] || !name.length) return NO;
    NSString *lower = name.lowercaseString;
    if ([lower isEqualToString:@"si"] || [lower isEqualToString:@"nd"] ||
        [lower isEqualToString:@"pt"] || [lower isEqualToString:@"context"]) return YES;
    return [lower hasPrefix:@"utm_"];
}

static BOOL SGCleanLinkHostMatches(NSURL *url) {
    NSString *host = url.host;
    return host.length && [host caseInsensitiveCompare:kSGLinkHost] == NSOrderedSame;
}

NSURL *SGCleanLinkURL(NSURL *url) {
    if (![url isKindOfClass:NSURL.class] || !SGCleanLinkHostMatches(url)) return url;
    NSURLComponents *parts = [NSURLComponents componentsWithURL:url resolvingAgainstBaseURL:NO];
    if (!parts) return url;
    NSArray<NSURLQueryItem *> *items = parts.percentEncodedQueryItems;
    if (!items.count) return url;
    NSMutableArray<NSURLQueryItem *> *kept = [NSMutableArray arrayWithCapacity:items.count];
    for (NSURLQueryItem *item in items) {
        if (!SGCleanLinkParamIsTracking(item.name)) [kept addObject:item];
    }
    if (kept.count == items.count) return url;
    // Setting nil rather than an empty array avoids leaving a bare "?" on the URL.
    parts.percentEncodedQueryItems = kept.count ? kept : nil;
    return parts.URL ?: url;
}

NSString *SGCleanLinksInText(NSString *text) {
    if (![text isKindOfClass:NSString.class] || text.length > kSGCleanMaxTextLength ||
        [text rangeOfString:kSGLinkHost options:NSCaseInsensitiveSearch].location == NSNotFound) {
        return text;
    }
    static NSDataDetector *detector;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        detector = [NSDataDetector dataDetectorWithTypes:NSTextCheckingTypeLink error:NULL];
    });
    NSArray<NSTextCheckingResult *> *matches = [detector matchesInString:text options:0 range:NSMakeRange(0, text.length)];
    if (!matches.count) return text;
    NSMutableString *result = nil;
    // Work backwards so earlier ranges remain valid after each replacement.
    for (NSInteger i = (NSInteger)matches.count - 1; i >= 0; i--) {
        NSRange range = matches[(NSUInteger)i].range;
        if (range.location == NSNotFound || NSMaxRange(range) > text.length) continue;
        NSString *written = [text substringWithRange:range];
        NSURL *url = [NSURL URLWithString:written];
        if (!url) continue;
        NSURL *clean = SGCleanLinkURL(url);
        if (clean == url) continue;
        NSString *replacement = clean.absoluteString;
        if (!replacement.length) continue;
        if (!result) result = [text mutableCopy];
        [result replaceCharactersInRange:range withString:replacement];
    }
    return result ? [result copy] : text;
}

id SGCleanLinkObject(id object) {
    if ([object isKindOfClass:NSURL.class]) return SGCleanLinkURL(object);
    if ([object isKindOfClass:NSString.class]) return SGCleanLinksInText(object);
    return object;
}

NSArray *SGCleanLinkObjects(NSArray *objects) {
    if (![objects isKindOfClass:NSArray.class] || !objects.count) return objects;
    NSMutableArray *result = [NSMutableArray arrayWithCapacity:objects.count];
    BOOL changed = NO;
    for (id object in objects) {
        id cleaned = SGCleanLinkObject(object);
        if (cleaned != object) changed = YES;
        [result addObject:cleaned ?: object];
    }
    return changed ? [result copy] : objects;
}

BOOL SGCleanLinkIsTextType(NSString *type) {
    if (![type isKindOfClass:NSString.class]) return NO;
    return [type isEqualToString:@"public.url"] || [type isEqualToString:@"public.text"] ||
           [type isEqualToString:@"public.plain-text"] || [type isEqualToString:@"public.utf8-plain-text"];
}

NSData *SGCleanLinkData(NSData *data, NSString *type) {
    if (![data isKindOfClass:NSData.class] || !SGCleanLinkIsTextType(type) || data.length > kSGCleanMaxTextLength) return data;
    NSString *text = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
    if (!text) return data;
    NSString *cleaned = SGCleanLinksInText(text);
    if (cleaned == text) return data;
    NSData *encoded = [cleaned dataUsingEncoding:NSUTF8StringEncoding];
    return encoded ?: data;
}

static id SGCleanLinkPasteboardValue(id value, NSString *type) {
    if ([value isKindOfClass:NSData.class]) return SGCleanLinkData(value, type);
    if ([value isKindOfClass:NSString.class] || [value isKindOfClass:NSURL.class]) {
        // Only clean string/URL values under text or link types; other object types pass through.
        if (type && !SGCleanLinkIsTextType(type)) return value;
        return SGCleanLinkObject(value);
    }
    return value;
}

NSDictionary *SGCleanLinkItem(NSDictionary *item) {
    if (![item isKindOfClass:NSDictionary.class] || !item.count) return item;
    NSMutableDictionary *copy = [NSMutableDictionary dictionaryWithCapacity:item.count];
    BOOL changed = NO;
    for (id key in item) {
        id value = item[key];
        id cleaned = [key isKindOfClass:NSString.class] ? SGCleanLinkPasteboardValue(value, key) : value;
        if (cleaned != value) changed = YES;
        copy[key] = cleaned ?: value;
    }
    return changed ? [copy copy] : item;
}
