// Ad requests and feed responses on their way into Spotify. The ad answers are empty; feed bodies
// lose only their ad/upsell sections. No product state, subscription response, login response or
// session endpoint is changed here.
//
// With Pixie in the IPA, the same response hooks also hand 9.2+ account attributes to the engine's
// rewriter (SAPRewriteOfflineAccountAttributes) and, when the build patched Offline Backup, force
// core-offline.offline_playable_cache in the remote configuration. Validators are stripped from
// those two requests so the server always sends a full body, and a 304 is answered from the last
// rewritten body when one is cached. This block is adapted from Vitrine's Shared/AdBlock/AdNetwork.x
// (GPL-3.0; see vendor/vitrine-pixie/SPOTIUM-INTEGRATION.md).
#import "Core/SGCore.h"
#import "Core/SGSpotifyBuild.h"
#import "AdBlock.h"
#import "Shared/Pixie/PixieDownloads.h"
#import "Shared/Pixie/PixieNetwork.h"

static BOOL sg_adNetworkOn;
// Pixie's rewrite of the 9.2+ account attributes; the nebula attributes reach Spotify only through
// these hooks, so they run with every Spotium switch off.
static BOOL sg_pixieAttributes;
// Pixie's build patched Spotify for Offline Backup, so the core property that turns it on is safe to force.
static BOOL sg_pixieOfflineBackup;
static void deliverBody(id delegate, NSURLSession *session, NSURLSessionTask *task, NSData *data);
static NSObject *sg_pixieLock;
static NSData *sg_pixieNebulaCache;          // last rewritten nebula attributes, replayed for 304s
static NSData *sg_pixieRemoteCache;          // last rewritten remote configuration, replayed the same way
// Responses larger than this are not buffered: already-buffered chunks and the rest pass straight
// through unrewritten, so a huge body cannot grow the app's memory without bound.
static const NSUInteger kPixieMaxBuffer = 4 * 1024 * 1024;
static char kAdBlockedKey, kAdBufferKey, kAdDeliveredKey, kAdCoreBlockedKey;
static char kPixieBufferKey, kPixieBypassKey, kPixieServedKey, kPixieReplayKey;

static NSURL *taskURL(NSURLSessionTask *task) {
    NSURL *url = task.originalRequest.URL;
    if (!url) url = task.currentRequest.URL;
    return url;
}

static SGAdBlockURLAction taskAction(NSURLSessionTask *task) {
    return sg_adNetworkOn ? SGAdBlockActionForURL(taskURL(task)) : SGAdBlockURLPass;
}

static BOOL urlPathHas(NSURL *url, NSString *needle) {
    NSString *path = url.path.lowercaseString ?: @"";
    return [path containsString:needle];
}

// Both endpoints belong to the 9.2+ architecture (Vitrine's SGSpotifyUses92Architecture guard): keep
// them off 9.1.x builds so the Pixie hooks do not touch endpoints those versions do not use.
static BOOL pixieAttributesURL(NSURL *url) {
    return sg_pixieAttributes && SGSpotifyUses92Architecture() && url && urlPathHas(url, @"nebula/v1/configuration/attributes");
}

static BOOL pixieRemoteURL(NSURL *url) {
    return sg_pixieOfflineBackup && SGSpotifyUses92Architecture() && url && urlPathHas(url, @"remote-config-resolver/v3/configuration");
}

static BOOL pixiePatchedURL(NSURL *url) {
    return pixieAttributesURL(url) || pixieRemoteURL(url);
}

static NSData *pixieCached(NSURL *url) {
    @synchronized (sg_pixieLock) {
        if (pixieAttributesURL(url)) return sg_pixieNebulaCache;
        if (pixieRemoteURL(url)) return sg_pixieRemoteCache;
        return nil;
    }
}

static void pixieClearCache(NSURL *url) {
    @synchronized (sg_pixieLock) {
        if (pixieAttributesURL(url)) sg_pixieNebulaCache = nil;
        else if (pixieRemoteURL(url)) sg_pixieRemoteCache = nil;
    }
}

// The rewritten body for this path, cached for a later 304 replay; nil when the rewrite failed.
// A failed rewrite clears the old cache entry so a later 304 cannot replay a body that no longer
// matches this server response.
static NSData *pixieRewrite(NSURL *url, NSData *body) {
    if (!body.length) { pixieClearCache(url); return nil; }
    NSData *result = nil;
    if (pixieAttributesURL(url)) result = SGPixieRewriteAccountAttributes(body);
    else if (pixieRemoteURL(url)) result = SGPixieForceOfflineBackup(body);
    if (!result.length) { pixieClearCache(url); return nil; }
    @synchronized (sg_pixieLock) {
        if (pixieAttributesURL(url)) sg_pixieNebulaCache = result;
        else if (pixieRemoteURL(url)) sg_pixieRemoteCache = result;
    }
    SGLog(@"pixie: rewrote %@, %lu -> %lu bytes", url.path ?: @"", (unsigned long)body.length, (unsigned long)result.length);
    return result;
}

// A patched response the server says has not changed is answered with the rewritten one from last time.
// Requests for these paths go out without validators (unconditionalPixie), so this is a safety net for
// the case where one slips through; with no cached body the original 304 is left alone.
static NSHTTPURLResponse *pixieReplayResponse(NSURLSessionTask *task, NSURLResponse *response, BOOL *served) {
    *served = NO;
    if (![response isKindOfClass:NSHTTPURLResponse.class] || ((NSHTTPURLResponse *)response).statusCode != 304) return nil;
    NSURL *url = taskURL(task);
    NSData *cached = pixieCached(url);
    if (!pixiePatchedURL(url) || !cached.length) return nil;
    *served = YES;
    // Pin the body for this task now, so a concurrent rewrite/clear cannot change what it replays.
    objc_setAssociatedObject(task, &kPixieReplayKey, cached, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    SGLog(@"pixie: replaying cached %@ for 304", url.path ?: @"");
    return [[NSHTTPURLResponse alloc] initWithURL:url ?: response.URL statusCode:200 HTTPVersion:@"HTTP/2.0" headerFields:@{}];
}

// Hand a body to the delegate through its own hooked didReceiveData:, marked so the hook lets it by.
static void deliverBody(id delegate, NSURLSession *session, NSURLSessionTask *task, NSData *data) {
    objc_setAssociatedObject(task, &kAdDeliveredKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if ([delegate respondsToSelector:@selector(URLSession:dataTask:didReceiveData:)]) {
        [delegate URLSession:session dataTask:(NSURLSessionDataTask *)task didReceiveData:data];
    }
    objc_setAssociatedObject(task, &kAdDeliveredKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static void beginResponse(NSURLSessionTask *task) {
    if (taskAction(task) == SGAdBlockURLBlock) {
        objc_setAssociatedObject(task, &kAdBlockedKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}

// YES when the delegate must not see this chunk yet: dropped for an ad, or buffered for feed
// filtering or a Pixie rewrite. A Pixie response that outgrows kPixieMaxBuffer stops being
// buffered: its buffered chunks are delivered first and this and later chunks pass through.
static BOOL swallowData(id delegate, NSURLSession *session, NSURLSessionTask *task, NSData *data) {
    if (objc_getAssociatedObject(task, &kAdDeliveredKey)) return NO;
    SGAdBlockURLAction action = taskAction(task);
    if (action == SGAdBlockURLBlock) return YES;
    if (action == SGAdBlockURLFilterFeed) {
        NSMutableData *buffer = objc_getAssociatedObject(task, &kAdBufferKey);
        if (!buffer) objc_setAssociatedObject(task, &kAdBufferKey, (buffer = [NSMutableData data]), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [buffer appendData:data];
        return YES;
    }
    NSURL *url = taskURL(task);
    if (pixiePatchedURL(url)) {
        if (objc_getAssociatedObject(task, &kPixieBypassKey)) return NO;
        NSMutableData *buffer = objc_getAssociatedObject(task, &kPixieBufferKey);
        NSUInteger pending = buffer ? buffer.length : 0;
        if (pending > kPixieMaxBuffer || data.length > kPixieMaxBuffer - pending) {
            objc_setAssociatedObject(task, &kPixieBufferKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            objc_setAssociatedObject(task, &kPixieBypassKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            pixieClearCache(url);
            SGLog(@"pixie: %@ response exceeds %lu bytes, passing through unrewritten", url.path ?: @"",
                  (unsigned long)kPixieMaxBuffer);
            if (buffer.length) deliverBody(delegate, session, task, buffer);
            return NO;
        }
        if (!buffer) objc_setAssociatedObject(task, &kPixieBufferKey, (buffer = [NSMutableData data]), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [buffer appendData:data];
        return YES;
    }
    return NO;
}

static NSData *filteredFeedBody(NSData *body) {
    NSUInteger sections = 0, dropped = 0;
    NSData *filtered = SGAdBlockFilterFeed(body, &sections, &dropped);
    for (NSUInteger i = 0; i < sections; i++) SGAdBlockSawOne(@"Feed sections");
    for (NSUInteger i = 0; i < dropped; i++) SGAdBlockCountOne(@"Feed sections");
    return filtered;
}

// Returns YES when the request was answered or rewritten here; the hook then completes with nil error.
static BOOL completeAdTask(id delegate, NSURLSession *session, NSURLSessionTask *task, NSError *error) {
    SGAdBlockURLAction action = taskAction(task);
    if (!error && action == SGAdBlockURLBlock) {
        SGAdBlockSawOne(@"Requests");
        SGAdBlockCountOne(@"Requests");
        SGLog(@"answered ad request empty: %@", taskURL(task).path ?: @"");
        deliverBody(delegate, session, task, [NSData data]);
        return YES;
    }
    if (!error && action == SGAdBlockURLFilterFeed) {
        NSMutableData *buffer = objc_getAssociatedObject(task, &kAdBufferKey);
        objc_setAssociatedObject(task, &kAdBufferKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if (buffer) {
            deliverBody(delegate, session, task, filteredFeedBody(buffer) ?: buffer);
            return YES;
        }
    }
    NSURL *url = taskURL(task);
    if (pixiePatchedURL(url)) {
        NSMutableData *buffer = objc_getAssociatedObject(task, &kPixieBufferKey);
        objc_setAssociatedObject(task, &kPixieBufferKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        BOOL bypass = [objc_getAssociatedObject(task, &kPixieBypassKey) boolValue];
        objc_setAssociatedObject(task, &kPixieBypassKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        BOOL served = [objc_getAssociatedObject(task, &kPixieServedKey) boolValue];
        objc_setAssociatedObject(task, &kPixieServedKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        NSData *replay = objc_getAssociatedObject(task, &kPixieReplayKey);
        objc_setAssociatedObject(task, &kPixieReplayKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        // Oversized responses already streamed through; let the original completion run.
        if (bypass || error) return NO;
        NSData *out = buffer.length ? (pixieRewrite(url, buffer) ?: [buffer copy]) : served ? replay : nil;
        if (out.length) {
            deliverBody(delegate, session, task, out);
            return YES;
        }
    }
    return NO;
}

%group SGAdNetworkHook

%hook SPTDataLoaderService
- (void)URLSession:(NSURLSession *)session dataTask:(NSURLSessionDataTask *)task didReceiveResponse:(NSURLResponse *)response completionHandler:(void (^)(NSURLSessionResponseDisposition))handler {
    BOOL served = NO;
    NSHTTPURLResponse *replay = pixieReplayResponse(task, response, &served);
    if (served) objc_setAssociatedObject(task, &kPixieServedKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    beginResponse(task);
    %orig(session, task, replay ?: response, handler);
}
- (void)URLSession:(NSURLSession *)session dataTask:(NSURLSessionDataTask *)task didReceiveData:(NSData *)data {
    if (!swallowData((id)self, session, task, data)) %orig;
}
- (void)URLSession:(NSURLSession *)session task:(NSURLSessionTask *)task didCompleteWithError:(NSError *)error {
    if (completeAdTask((id)self, session, task, error)) { %orig(session, task, nil); return; }
    %orig;
}
%end

%hook _TtC26Connectivity_HttpClientKit20HttpClientURLSession
- (void)URLSession:(NSURLSession *)session dataTask:(NSURLSessionDataTask *)task didReceiveResponse:(NSURLResponse *)response completionHandler:(void (^)(NSURLSessionResponseDisposition))handler {
    BOOL served = NO;
    NSHTTPURLResponse *replay = pixieReplayResponse(task, response, &served);
    if (served) objc_setAssociatedObject(task, &kPixieServedKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    beginResponse(task);
    %orig(session, task, replay ?: response, handler);
}
- (void)URLSession:(NSURLSession *)session dataTask:(NSURLSessionDataTask *)task didReceiveData:(NSData *)data {
    if (!swallowData((id)self, session, task, data)) %orig;
}
- (void)URLSession:(NSURLSession *)session task:(NSURLSessionTask *)task didCompleteWithError:(NSError *)error {
    if (completeAdTask((id)self, session, task, error)) { %orig(session, task, nil); return; }
    %orig;
}
%end

// The C++ core's requests: only ad URLs are answered with an empty 200; failures keep their error.
%hook SPTCoreURLSessionDataDelegate
- (void)URLSession:(NSURLSession *)session dataTask:(NSURLSessionDataTask *)task didReceiveResponse:(NSURLResponse *)response completionHandler:(void (^)(NSURLSessionResponseDisposition))handler {
    NSURL *url = taskURL(task);
    if (sg_adNetworkOn && SGAdBlockActionForURL(url) == SGAdBlockURLBlock) {
        objc_setAssociatedObject(task, &kAdCoreBlockedKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        response = [[NSHTTPURLResponse alloc] initWithURL:url statusCode:200 HTTPVersion:@"HTTP/2.0" headerFields:@{}];
    }
    %orig(session, task, response, handler);
}
- (void)URLSession:(NSURLSession *)session dataTask:(NSURLSessionDataTask *)task didReceiveData:(NSData *)data {
    if (!objc_getAssociatedObject(task, &kAdCoreBlockedKey) || objc_getAssociatedObject(task, &kAdDeliveredKey)) %orig;
}
- (void)URLSession:(NSURLSession *)session task:(NSURLSessionTask *)task didCompleteWithError:(NSError *)error {
    if (!error && objc_getAssociatedObject(task, &kAdCoreBlockedKey)) {
        SGAdBlockSawOne(@"Requests");
        SGAdBlockCountOne(@"Requests");
        SGLog(@"answered core ad request empty: %@", taskURL(task).path ?: @"");
        deliverBody((id)self, session, task, [NSData data]);
        %orig(session, task, error);
        return;
    }
    %orig;
}
%end

%end

// The config comes back 304 with no body when the app holds a copy of it and asks whether that is still
// current; a copy taken before Pixie was loaded is the server's own and there is nothing to rewrite.
// So these two go out without the question, and the server always answers in full.
static NSURLRequest *unconditionalPixie(NSURLRequest *request) {
    if (![request valueForHTTPHeaderField:@"If-None-Match"] && ![request valueForHTTPHeaderField:@"If-Modified-Since"]) return nil;
    NSURL *url = request.URL;
    NSString *host = url.host.lowercaseString ?: @"";
    if (!([host containsString:@"spotify"] || [host containsString:@"spclient"])) return nil;
    if (!pixiePatchedURL(url)) return nil;
    NSMutableURLRequest *plain = [request mutableCopy];
    [plain setValue:nil forHTTPHeaderField:@"If-None-Match"];
    [plain setValue:nil forHTTPHeaderField:@"If-Modified-Since"];
    plain.cachePolicy = NSURLRequestReloadIgnoringLocalCacheData;
    SGLog(@"pixie: %@ sent without its validators", url.path ?: @"");
    return plain;
}

%group SGPixieRequests
%hook NSURLSession
- (NSURLSessionDataTask *)dataTaskWithRequest:(NSURLRequest *)request {
    return %orig(unconditionalPixie(request) ?: request);
}
%end
%end

// The sessions Spotify makes are __NSURLSessionLocal; hooked as well only when that class answers
// dataTaskWithRequest: itself, since a hook on an inherited method would sit on NSURLSession's twice.
%group SGPixieLocalRequests
%hook __NSURLSessionLocal
- (NSURLSessionDataTask *)dataTaskWithRequest:(NSURLRequest *)request {
    return %orig(unconditionalPixie(request) ?: request);
}
%end
%end

%ctor {
    sg_adNetworkOn = SGFlag(SGKeyHideAds, YES);
    sg_pixieAttributes = SGPixieCanRewriteAttributes();
    // Offline Backup rewriting depends only on the build's patch flag, not on the attributes rewriter.
    sg_pixieOfflineBackup = SGPixieOfflineBackupPatched();
    if (!sg_adNetworkOn && !sg_pixieAttributes && !sg_pixieOfflineBackup) return;
    sg_pixieLock = [NSObject new];
    %init(SGAdNetworkHook);
    if (sg_pixieAttributes || sg_pixieOfflineBackup) {
        %init(SGPixieRequests);
        SEL selector = @selector(dataTaskWithRequest:);
        Class local = objc_getClass("__NSURLSessionLocal");
        Method own = local ? class_getInstanceMethod(local, selector) : NULL;
        if (own && own != class_getInstanceMethod(NSURLSession.class, selector)) %init(SGPixieLocalRequests);
    }
    if (sg_adNetworkOn) SGRequireClasses(@[@"SPTDataLoaderService", @"_TtC26Connectivity_HttpClientKit20HttpClientURLSession", @"SPTCoreURLSessionDataDelegate"]);
    else SGRequireClasses(@[@"SPTDataLoaderService", @"_TtC26Connectivity_HttpClientKit20HttpClientURLSession"]);
}
