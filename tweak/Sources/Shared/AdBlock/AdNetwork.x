// Ad requests and feed responses on their way into Spotify. The ad answers are empty; feed bodies
// lose only their ad/upsell sections. Login and session endpoints are never changed here.
//
// With Pixie in the IPA, the same response hooks also hand 9.2+ account attributes to the engine's
// rewriter (SAPRewriteOfflineAccountAttributes) and, when the build patched Offline Backup, force
// core-offline.offline_playable_cache in the remote configuration. Validators are stripped from
// patched requests so the server always sends a full body, and a 304 is answered from the last
// rewritten body when one is cached. This block is adapted from Vitrine's
// Shared/AdBlock/AdNetwork.x (GPL-3.0; see vendor/vitrine-pixie/SPOTIUM-INTEGRATION.md).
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
static NSMutableDictionary<NSString *, NSData *> *sg_rewriteCache;   // last rewritten body per path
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

static BOOL rewrittenURL(NSURL *url) {
    return pixiePatchedURL(url);
}

static NSString *rewriteCacheKey(NSURL *url) {
    return url.path.lowercaseString ?: url.absoluteString ?: @"";
}

static NSData *patchedCached(NSURL *url) {
    if (!url) return nil;
    NSString *key = rewriteCacheKey(url);
    NSData *cached = nil;
    @synchronized (sg_pixieLock) {
        cached = key.length ? sg_rewriteCache[key] : nil;
    }
    return cached.length ? cached : nil;
}

static void patchedClearCache(NSURL *url) {
    if (!url) return;
    NSString *key = rewriteCacheKey(url);
    @synchronized (sg_pixieLock) {
        if (key.length) [sg_rewriteCache removeObjectForKey:key];
    }
}

static void patchedStoreCache(NSURL *url, NSData *data) {
    if (!url || !data.length) return;
    NSString *key = rewriteCacheKey(url);
    @synchronized (sg_pixieLock) {
        if (!sg_rewriteCache) sg_rewriteCache = [NSMutableDictionary dictionary];
        if (key.length) sg_rewriteCache[key] = data;
    }
}

// The rewritten body for this path, cached for a later 304 replay; nil when the rewrite failed.
// A failed rewrite clears the old cache entry so a later 304 cannot replay a body that no longer
// matches this server response.
static NSData *patchedRewrite(NSURL *url, NSData *body) {
    if (!body.length) { patchedClearCache(url); return nil; }
    NSData *current = body;
    BOOL changed = NO;
    if (pixiePatchedURL(url)) {
        NSData *pixie = pixieAttributesURL(url) ? SGPixieRewriteAccountAttributes(current)
                                                : SGPixieForceOfflineBackup(current);
        if (pixie.length) {
            current = pixie;
            changed = YES;
        }
    }
    if (!changed || !current.length) { patchedClearCache(url); return nil; }
    patchedStoreCache(url, current);
    SGLog(@"rewrite: patched %@, %lu -> %lu bytes", url.path ?: @"", (unsigned long)body.length,
          (unsigned long)current.length);
    return current;
}

// A patched response the server says has not changed is answered with the rewritten one from last time.
// Requests for these paths go out without validators (unconditionalPixie), so this is a safety net for
// the case where one slips through; with no cached body the original 304 is left alone.
static NSHTTPURLResponse *pixieReplayResponse(NSURLSessionTask *task, NSURLResponse *response, BOOL *served) {
    *served = NO;
    if (![response isKindOfClass:NSHTTPURLResponse.class] || ((NSHTTPURLResponse *)response).statusCode != 304) return nil;
    NSURL *url = taskURL(task);
    NSData *cached = patchedCached(url);
    if (!rewrittenURL(url) || !cached.length) return nil;
    *served = YES;
    // Pin the body for this task now, so a concurrent rewrite/clear cannot change what it replays.
    objc_setAssociatedObject(task, &kPixieReplayKey, cached, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    SGLog(@"rewrite: replaying cached %@ for 304", url.path ?: @"");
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
    if (rewrittenURL(url)) {
        if (objc_getAssociatedObject(task, &kPixieBypassKey)) return NO;
        NSMutableData *buffer = objc_getAssociatedObject(task, &kPixieBufferKey);
        NSUInteger pending = buffer ? buffer.length : 0;
        if (pending > kPixieMaxBuffer || data.length > kPixieMaxBuffer - pending) {
            objc_setAssociatedObject(task, &kPixieBufferKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            objc_setAssociatedObject(task, &kPixieBypassKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            patchedClearCache(url);
            SGLog(@"rewrite: %@ response exceeds %lu bytes, passing through unrewritten", url.path ?: @"",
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
    if (rewrittenURL(url)) {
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
        NSData *out = nil;
        if (buffer.length) {
            out = patchedRewrite(url, buffer) ?: [buffer copy];
        } else if (served && replay.length) {
            out = replay;
        }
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
    NSURL *url = request.URL;
    NSString *host = url.host.lowercaseString ?: @"";
    if (!([host containsString:@"spotify"] || [host containsString:@"spclient"])) return nil;
    if (!pixiePatchedURL(url)) return nil;
    if (![request valueForHTTPHeaderField:@"If-None-Match"] &&
        ![request valueForHTTPHeaderField:@"If-Modified-Since"]) return nil;
    NSMutableURLRequest *plain = [request mutableCopy];
    [plain setValue:nil forHTTPHeaderField:@"If-None-Match"];
    [plain setValue:nil forHTTPHeaderField:@"If-Modified-Since"];
    plain.cachePolicy = NSURLRequestReloadIgnoringLocalCacheData;
    SGLog(@"rewrite: %@ sent without cache validators", url.path ?: @"");
    return plain;
}

typedef void (^SGCompletionHandler)(NSData *data, NSURLResponse *response, NSError *error);

// Completion-handler sessions do not send delegate callbacks, so the same ad/feed/rewrite policy
// runs on the data passed to the caller's block. The block still runs once, with the original
// error unless the request was an ad answered empty.
static BOOL completionNeedsHandling(NSURLRequest *request) {
    NSURL *url = request.URL;
    if (!url) return NO;
    if (sg_adNetworkOn && SGAdBlockActionForURL(url) != SGAdBlockURLPass) return YES;
    return rewrittenURL(url);
}

static SGCompletionHandler wrappedCompletionHandler(NSURLRequest *request, SGCompletionHandler handler) {
    if (!handler) return nil;
    NSURL *url = request.URL;
    return [^(NSData *data, NSURLResponse *response, NSError *error) {
        NSData *outData = data;
        NSURLResponse *outResponse = response;
        NSError *outError = error;
        SGAdBlockURLAction action = (sg_adNetworkOn && url) ? SGAdBlockActionForURL(url) : SGAdBlockURLPass;
        if (!outError && action == SGAdBlockURLBlock) {
            SGAdBlockSawOne(@"Requests");
            SGAdBlockCountOne(@"Requests");
            SGLog(@"answered ad completion request empty: %@", url.path ?: @"");
            outData = [NSData data];
        } else if (!outError && action == SGAdBlockURLFilterFeed && outData.length) {
            outData = filteredFeedBody(outData) ?: outData;
        } else if (!outError && rewrittenURL(url)) {
            NSHTTPURLResponse *http = [outResponse isKindOfClass:NSHTTPURLResponse.class]
                ? (NSHTTPURLResponse *)outResponse : nil;
            if (http.statusCode == 304) {
                NSData *cached = patchedCached(url);
                if (cached.length) {
                    outData = cached;
                    outResponse = [[NSHTTPURLResponse alloc] initWithURL:url ?: outResponse.URL
                                                              statusCode:200
                                                             HTTPVersion:@"HTTP/2.0"
                                                            headerFields:@{}];
                    SGLog(@"rewrite: replaying cached %@ for 304 completion", url.path ?: @"");
                }
            } else if (outData.length) {
                outData = patchedRewrite(url, outData) ?: outData;
            }
        }
        handler(outData, outResponse, outError);
    } copy];
}

%group SGPixieRequests
%hook NSURLSession
- (NSURLSessionDataTask *)dataTaskWithRequest:(NSURLRequest *)request {
    return %orig(unconditionalPixie(request) ?: request);
}
- (NSURLSessionDataTask *)dataTaskWithRequest:(NSURLRequest *)request completionHandler:(void (^)(NSData *, NSURLResponse *, NSError *))completionHandler {
    NSURLRequest *plain = unconditionalPixie(request) ?: request;
    if (!completionHandler || !completionNeedsHandling(plain)) return %orig(plain, completionHandler);
    SGCompletionHandler handler = wrappedCompletionHandler(plain, completionHandler);
    return %orig(plain, handler);
}
%end
%end

// The sessions Spotify makes are __NSURLSessionLocal; each extra group starts only when that
// class answers the selector itself, since a hook on an inherited method would sit on
// NSURLSession's twice.
%group SGPixieLocalRequests
%hook __NSURLSessionLocal
- (NSURLSessionDataTask *)dataTaskWithRequest:(NSURLRequest *)request {
    return %orig(unconditionalPixie(request) ?: request);
}
%end
%end

%group SGPixieLocalCompletionRequests
%hook __NSURLSessionLocal
- (NSURLSessionDataTask *)dataTaskWithRequest:(NSURLRequest *)request completionHandler:(void (^)(NSData *, NSURLResponse *, NSError *))completionHandler {
    NSURLRequest *plain = unconditionalPixie(request) ?: request;
    if (!completionHandler || !completionNeedsHandling(plain)) return %orig(plain, completionHandler);
    SGCompletionHandler handler = wrappedCompletionHandler(plain, completionHandler);
    return %orig(plain, handler);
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
    sg_rewriteCache = [NSMutableDictionary dictionary];
    %init(SGAdNetworkHook);
    if (sg_pixieAttributes || sg_pixieOfflineBackup || sg_adNetworkOn) {
        %init(SGPixieRequests);
        SEL selector = @selector(dataTaskWithRequest:);
        SEL completionSelector = @selector(dataTaskWithRequest:completionHandler:);
        Class local = objc_getClass("__NSURLSessionLocal");
        Method own = local ? class_getInstanceMethod(local, selector) : NULL;
        if (own && own != class_getInstanceMethod(NSURLSession.class, selector)) %init(SGPixieLocalRequests);
        Method ownCompletion = local ? class_getInstanceMethod(local, completionSelector) : NULL;
        if (ownCompletion && ownCompletion != class_getInstanceMethod(NSURLSession.class, completionSelector)) {
            %init(SGPixieLocalCompletionRequests);
        }
    }
    if (sg_adNetworkOn) SGRequireClasses(@[@"SPTDataLoaderService", @"_TtC26Connectivity_HttpClientKit20HttpClientURLSession", @"SPTCoreURLSessionDataDelegate"]);
    else SGRequireClasses(@[@"SPTDataLoaderService", @"_TtC26Connectivity_HttpClientKit20HttpClientURLSession"]);
}
