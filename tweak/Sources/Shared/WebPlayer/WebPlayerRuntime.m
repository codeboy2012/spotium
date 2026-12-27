// WebPlayerRuntime.m: serves a second-screen Now Playing page on the local Wi-Fi. It reads the
// phone's player state, fetches the current cover into a small local cache and asks Spotium's
// lyrics engine for the playing track's lines. Audio never leaves the phone and the page has no
// queue or guest session of its own. Everything here runs on the main thread.
#import <arpa/inet.h>
#import <ifaddrs.h>
#import <net/if.h>
#import <Network/Network.h>
#import <math.h>
#import "Core/SGCore.h"
#import "Shared/Player/PlayerState.h"
#import "Shared/Player/PlayerControl.h"
#import "Shared/Lyrics/Lyrics.h"
#import "Shared/LyricsSources/LyricsSources.h"
#import "WebPlayerInternal.h"
#import "WebPlayerModel.h"

NSString *const SGWebPlayerDidChangeNotification = @"spotifyglass.webplayer.didChange";
NSString *const SGWebPlayerPublicURLDidChangeNotification = @"spotifyglass.webplayer.publicURLDidChange";
static const uint16_t kSGWebPlayerPort = 8787;
// Without lyrics for this long the page says the song has none instead of looking forever.
static const NSTimeInterval kSGWebPlayerLyricsWait = 12.0;
static const NSUInteger kSGWebPlayerArtworkLimit = 8 * 1024 * 1024;

static NSString *lanIPv4(void) {
    struct ifaddrs *interfaces = NULL;
    if (getifaddrs(&interfaces) != 0 || !interfaces) return nil;
    NSString *fallback = nil;
    for (struct ifaddrs *entry = interfaces; entry; entry = entry->ifa_next) {
        if (!entry->ifa_addr || entry->ifa_addr->sa_family != AF_INET) continue;
        if (!(entry->ifa_flags & IFF_UP) || (entry->ifa_flags & IFF_LOOPBACK)) continue;
        char text[INET_ADDRSTRLEN] = {0};
        struct sockaddr_in *address = (struct sockaddr_in *)entry->ifa_addr;
        if (!inet_ntop(AF_INET, &address->sin_addr, text, sizeof text)) continue;
        NSString *ip = @(text);
        if ([ip hasPrefix:@"127."] || [ip hasPrefix:@"169.254."]) continue;
        NSString *name = @(entry->ifa_name);
        if ([name hasPrefix:@"en"]) {
            freeifaddrs(interfaces);
            return ip;
        }
        if (!fallback && ![name hasPrefix:@"utun"] && ![name hasPrefix:@"llw"] && ![name hasPrefix:@"awdl"]
            && ![name hasPrefix:@"bridge"] && ![name hasPrefix:@"pdp_ip"]) fallback = ip;
    }
    freeifaddrs(interfaces);
    return fallback;
}

static BOOL artworkHostAllowed(NSString *host) {
    NSString *lower = host.lowercaseString;
    return [lower isEqualToString:@"i.scdn.co"] || [lower hasSuffix:@".scdn.co"] || [lower hasSuffix:@".spotifycdn.com"] || [lower hasSuffix:@".spotify.com"];
}

static BOOL artworkRequestAllowed(NSURL *url) {
    return [url.scheme.lowercaseString isEqualToString:@"https"] && artworkHostAllowed(url.host);
}

@interface SGWebPlayerArtworkSessionDelegate : NSObject <NSURLSessionTaskDelegate>
@end

@implementation SGWebPlayerArtworkSessionDelegate
- (void)URLSession:(NSURLSession *)session task:(NSURLSessionTask *)task
    willPerformHTTPRedirection:(NSHTTPURLResponse *)response newRequest:(NSURLRequest *)request
    completionHandler:(void (^)(NSURLRequest * _Nullable))completionHandler {
    completionHandler(artworkRequestAllowed(request.URL) ? request : nil);
}
@end

static NSURLSession *artworkSession(void) {
    static NSURLSession *session;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        NSURLSessionConfiguration *configuration = [NSURLSessionConfiguration ephemeralSessionConfiguration];
        configuration.requestCachePolicy = NSURLRequestReturnCacheDataElseLoad;
        configuration.HTTPShouldSetCookies = NO;
        configuration.HTTPCookieAcceptPolicy = NSHTTPCookieAcceptPolicyNever;
        configuration.timeoutIntervalForRequest = 8;
        configuration.timeoutIntervalForResource = 12;
        NSOperationQueue *delegateQueue = [[NSOperationQueue alloc] init];
        delegateQueue.name = @"com.spotifyglass.webplayer.artwork";
        delegateQueue.maxConcurrentOperationCount = 1;
        session = [NSURLSession sessionWithConfiguration:configuration
                                                delegate:[SGWebPlayerArtworkSessionDelegate new]
                                           delegateQueue:delegateQueue];
    });
    return session;
}

static NSString *artForTrack(SPTPlayerTrack *track) {
    // Metadata stores the cover's image id under the image_* keys (see SGRBridges.x).
    NSDictionary *metadata = [track respondsToSelector:@selector(metadata)] && [track.metadata isKindOfClass:NSDictionary.class] ? track.metadata : nil;
    for (NSString *key in @[@"image_xlarge_url", @"image_large_url", @"image_url", @"image_small_url", @"image_uri"]) {
        id value = metadata[key];
        NSString *text = [value isKindOfClass:NSString.class] ? value : nil;
        if (!text.length) continue;
        NSString *candidate = text;
        if ([text hasPrefix:@"spotify:image:"]) candidate = [@"https://i.scdn.co/image/" stringByAppendingString:[text substringFromIndex:14]];
        if (![candidate hasPrefix:@"https://"]) continue;
        NSURL *url = [NSURL URLWithString:candidate];
        if (url && artworkHostAllowed(url.host)) return candidate;
    }
    return @"";
}

static NSString *trackIDForURI(NSString *uri) {
    if ([uri hasPrefix:@"spotify:track:"]) {
        NSString *track = [uri substringFromIndex:@"spotify:track:".length];
        return track.length ? track : nil;
    }
    if ([uri hasPrefix:@"spotify:local:"]) return uri;
    return nil;
}

@interface SGWebPlayerRuntime () <SGPlayerStateObserver>
@end

@implementation SGWebPlayerRuntime {
    SGWebPlayerModel *_model;
    SGWebPlayerHTTPServer *_server;
    SGWebPlayerTunnel *_tunnel;
    BOOL _active;
    BOOL _pendingTunnelStart;
    NSUInteger _pendingTunnelToken;
    BOOL _lastPathSatisfied;
    NSUInteger _lastPathMask;
    NSString *_tunnelSetupError;
    nw_path_monitor_t _pathMonitor;
    NSString *_lastJoinURL;
    dispatch_source_t _retryTimer;
    BOOL _inBackground;
    UIBackgroundTaskIdentifier _backgroundTask;
    NSString *_lastVerifiedTunnelURL;
    NSUInteger _foregroundToken;
    NSURLSession *_probeSession;
    NSString *_artURL;
    NSString *_artToken;
    NSString *_artFetchingURL;
    NSString *_lyricsTrack;
    NSTimeInterval _lyricsSince;
}

+ (instancetype)shared {
    static SGWebPlayerRuntime *shared;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ shared = [[self alloc] init]; });
    return shared;
}

- (instancetype)init {
    if (!(self = [super init])) return nil;
    _model = [SGWebPlayerModel new];
    _artToken = @"";
    _backgroundTask = UIBackgroundTaskInvalid;
    // Never resume a public link from a previous launch. The user confirms every exposure.
    SGSetEnabled(SGKeyWebPlayerTunnel, NO);
    NSURLSessionConfiguration *probeConfig = [NSURLSessionConfiguration ephemeralSessionConfiguration];
    probeConfig.timeoutIntervalForRequest = 2.0;
    probeConfig.timeoutIntervalForResource = 3.0;
    probeConfig.HTTPCookieStorage = nil;
    probeConfig.URLCache = nil;
    probeConfig.requestCachePolicy = NSURLRequestReloadIgnoringLocalAndRemoteCacheData;
    _probeSession = [NSURLSession sessionWithConfiguration:probeConfig];
    _backgroundTaskBegin = ^UIBackgroundTaskIdentifier(NSString *name, void (^expiration)(void)) {
        UIApplication *app = UIApplication.sharedApplication;
        if (!app) return UIBackgroundTaskInvalid;
        return [app beginBackgroundTaskWithName:name expirationHandler:expiration];
    };
    _backgroundTaskEnd = ^(UIBackgroundTaskIdentifier task) {
        if (task == UIBackgroundTaskInvalid) return;
        UIApplication *app = UIApplication.sharedApplication;
        if (app) [app endBackgroundTask:task];
    };
    __weak typeof(self) weakSelf = self;
    _tunnel = [[SGWebPlayerTunnel alloc] initWithPort:kSGWebPlayerPort];
    _tunnel.onAccessKeyChanged = ^(NSString *key) {
        SGWebPlayerRuntime *strong = weakSelf;
        if (strong) strong->_server.accessKey = key ?: @"";
    };
    _tunnel.onChange = ^{ [weakSelf tunnelStateChanged]; };
    _server = [[SGWebPlayerHTTPServer alloc] initWithPort:kSGWebPlayerPort];
    _server.pageHandler = ^NSString *{ return SGWebPlayerHTMLPage(); };
    _server.stateHandler = ^NSData *{ return [weakSelf stateData]; };
    _server.artworkHandler = ^NSDictionary *(NSString *token) { return [weakSelf artworkForToken:token]; };
    _server.controlHandler = ^NSDictionary *(NSString *action, id value) { return [weakSelf performControl:action value:value]; };
    _server.stateChanged = ^{ [weakSelf serverStateChanged]; };
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(appWillEnterForeground:) name:UIApplicationWillEnterForegroundNotification object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(appDidEnterBackground:) name:UIApplicationDidEnterBackgroundNotification object:nil];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(appWillTerminate:) name:UIApplicationWillTerminateNotification object:nil];
    _lastPathSatisfied = YES;
    _pathMonitor = nw_path_monitor_create();
    nw_path_monitor_set_update_handler(_pathMonitor, ^(nw_path_t path) {
        BOOL satisfied = nw_path_get_status(path) == nw_path_status_satisfied;
        NSUInteger mask = 0;
        if (nw_path_uses_interface_type(path, nw_interface_type_wifi)) mask |= 1;
        if (nw_path_uses_interface_type(path, nw_interface_type_cellular)) mask |= 2;
        if (nw_path_uses_interface_type(path, nw_interface_type_wired)) mask |= 4;
        if (nw_path_uses_interface_type(path, nw_interface_type_other)) mask |= 8;
        if (nw_path_uses_interface_type(path, nw_interface_type_loopback)) mask |= 16;
        dispatch_async(dispatch_get_main_queue(), ^{
            SGWebPlayerRuntime *strong = weakSelf;
            if (!strong) return;
            BOOL wasSatisfied = strong->_lastPathSatisfied;
            NSUInteger oldMask = strong->_lastPathMask;
            strong->_lastPathSatisfied = satisfied;
            strong->_lastPathMask = mask;
            // Revalidate on a new usable path, including Wi-Fi <-> cellular switches where the
            // status stays satisfied but the interface set changes. A lost path makes the tunnel
            // report Reconnecting until a path returns and the route is verified again.
            if (satisfied && (!wasSatisfied || mask != oldMask)) {
                if (!strong->_inBackground) [strong->_tunnel handlePathChange];
            } else if (!satisfied && wasSatisfied) {
                SGLog(@"web player: network path unavailable");
                [strong->_tunnel handlePathUnavailable];
                [strong postChange];
            }
        });
    });
    nw_path_monitor_set_queue(_pathMonitor, dispatch_get_main_queue());
    nw_path_monitor_start(_pathMonitor);
    SGAddPlayerStateObserver(self);
    return self;
}

- (SGWebPlayerModel *)model {
    return _model;
}

- (SGWebPlayerHTTPServer *)server {
    return _server;
}

- (SGWebPlayerTunnel *)tunnel {
    return _tunnel;
}

- (void)dealloc {
    if (_pathMonitor) nw_path_monitor_cancel(_pathMonitor);
    [NSNotificationCenter.defaultCenter removeObserver:self];
    [_probeSession invalidateAndCancel];
    _foregroundToken++;
}

- (BOOL)isActive {
    return _active;
}

- (void)postChange {
    [NSNotificationCenter.defaultCenter postNotificationName:SGWebPlayerDidChangeNotification object:self];
}

- (void)serverStateChanged {
    if (!_active) return;
    if (_pendingTunnelStart && _server.isListening) {
        _pendingTunnelStart = NO;
        _pendingTunnelToken++;
        [_tunnel start];
    } else if (!_server.isListening && (_server.hasFailed || _server.stoppedByUser)
               && (_tunnel.state == SGWebPlayerTunnelStateActive
                   || _tunnel.state == SGWebPlayerTunnelStateStarting || _tunnel.state == SGWebPlayerTunnelStateReconnecting
                   || _tunnel.state == SGWebPlayerTunnelStateBackgrounded)) {
        // A real listener failure or shutdown ends the public link; a transient waiting state
        // during a network change does not, so the tunnel can recover on the new path.
        [_tunnel abortWithMessage:@"The local Web Player server stopped."];
    }
    NSString *url = [self joinURLString];
    if ((url || _lastJoinURL) && ![url ?: @"" isEqualToString:_lastJoinURL ?: @""]) {
        _lastJoinURL = [url copy];
        [self postChange];
    }
}

- (void)tunnelStateChanged {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ [self tunnelStateChanged]; });
        return;
    }
    SGWebPlayerTunnelState state = _tunnel.state;
    NSString *url = _tunnel.publicURL;
    if (state == SGWebPlayerTunnelStateStarting || state == SGWebPlayerTunnelStateActive
        || state == SGWebPlayerTunnelStateReconnecting || state == SGWebPlayerTunnelStateBackgrounded) {
        _pendingTunnelStart = NO;
        _pendingTunnelToken++;
        SGSetEnabled(SGKeyWebPlayerTunnel, YES);
    } else if (state == SGWebPlayerTunnelStateStopping) {
        // Keep a queued start request on while the old engine shuts down; a normal stop is off.
        if (!_pendingTunnelStart) SGSetEnabled(SGKeyWebPlayerTunnel, NO);
    } else if (state == SGWebPlayerTunnelStateOff) {
        if (_pendingTunnelStart && _active && _server.isListening) {
            NSUInteger token = _pendingTunnelToken;
            __weak typeof(self) weakSelf = self;
            dispatch_async(dispatch_get_main_queue(), ^{
                SGWebPlayerRuntime *strong = weakSelf;
                if (!strong || !strong->_pendingTunnelStart || token != strong->_pendingTunnelToken) return;
                if (strong->_tunnel.state != SGWebPlayerTunnelStateOff || !strong->_server.isListening || !strong->_active) return;
                strong->_pendingTunnelStart = NO;
                strong->_pendingTunnelToken++;
                [strong->_tunnel start];
            });
            SGSetEnabled(SGKeyWebPlayerTunnel, YES);
        } else if (_pendingTunnelStart) {
            // Wait for the local server; serverStateChanged or the 15 s timeout handles it.
            SGSetEnabled(SGKeyWebPlayerTunnel, YES);
        } else {
            SGSetEnabled(SGKeyWebPlayerTunnel, NO);
            [self endTunnelBackgroundTask];
        }
    } else {
        if (_pendingTunnelStart) {
            _pendingTunnelStart = NO;
            _pendingTunnelToken++;
        }
        SGSetEnabled(SGKeyWebPlayerTunnel, NO);
        if (state == SGWebPlayerTunnelStateUnavailable) [self endTunnelBackgroundTask];
    }
    if (state == SGWebPlayerTunnelStateActive && url.length) {
        if (_lastVerifiedTunnelURL.length && ![url isEqualToString:_lastVerifiedTunnelURL]) {
            SGLog(@"web player: verified public URL changed after recovery");
            [NSNotificationCenter.defaultCenter postNotificationName:SGWebPlayerPublicURLDidChangeNotification object:self];
        } else if (!_lastVerifiedTunnelURL.length) {
            SGLog(@"web player: public URL verified");
        }
        _lastVerifiedTunnelURL = [url copy];
    }
    [self postChange];
}

- (void)beginTunnelBackgroundTask {
    if (_backgroundTask != UIBackgroundTaskInvalid) return;
    __block UIBackgroundTaskIdentifier taskId = UIBackgroundTaskInvalid;
    __weak typeof(self) weakSelf = self;
    void (^expiration)(void) = ^{
        SGWebPlayerRuntime *strong = weakSelf;
        if (!strong || strong->_backgroundTask != taskId) return;
        strong->_backgroundTask = UIBackgroundTaskInvalid;
        SGLog(@"web player: background execution expired (tunnel state %ld)", (long)strong->_tunnel.state);
        [strong->_tunnel handleBackgroundExpired];
    };
    UIBackgroundTaskIdentifier task = self.backgroundTaskBegin
        ? self.backgroundTaskBegin(@"SpotiumWebPlayerTunnel", expiration) : UIBackgroundTaskInvalid;
    taskId = task;
    if (task == UIBackgroundTaskInvalid) {
        SGLog(@"web player: background execution assertion was not granted");
        return;
    }
    _backgroundTask = task;
    SGLog(@"web player: background execution assertion started (tunnel state %ld)", (long)_tunnel.state);
}

- (void)endTunnelBackgroundTask {
    if (_backgroundTask == UIBackgroundTaskInvalid) return;
    UIBackgroundTaskIdentifier task = _backgroundTask;
    _backgroundTask = UIBackgroundTaskInvalid;
    if (self.backgroundTaskEnd) self.backgroundTaskEnd(task);
    SGLog(@"web player: background execution assertion ended");
}

- (void)appDidEnterBackground:(NSNotification *)note {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ [self appDidEnterBackground:note]; });
        return;
    }
    _inBackground = YES;
    _foregroundToken++;
    SGWebPlayerTunnelState state = _tunnel.state;
    BOOL running = _pendingTunnelStart || state == SGWebPlayerTunnelStateStarting
        || state == SGWebPlayerTunnelStateActive || state == SGWebPlayerTunnelStateReconnecting
        || state == SGWebPlayerTunnelStateBackgrounded;
    SGLog(@"web player: entered background (tunnel state %ld, server listening=%d)", (long)state, _server.isListening);
    if (running) [self beginTunnelBackgroundTask];
    [_tunnel handleBackground];
    [self postChange];
}

- (void)appWillEnterForeground:(NSNotification *)note {
    [self handleForeground];
}

- (void)appWillTerminate:(NSNotification *)note {
    // Best effort: the OS ends the process and closes the tunnel socket. Cloudflare reaps it.
    _foregroundToken++;
    _pendingTunnelStart = NO;
    _pendingTunnelToken++;
    _lastVerifiedTunnelURL = nil;
    [self endTunnelBackgroundTask];
    [_tunnel stop];
    [_server stop];
}

- (void)startRetryTimer {
    if (_retryTimer) return;
    _retryTimer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, dispatch_get_main_queue());
    dispatch_source_set_timer(_retryTimer, dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.0 * NSEC_PER_SEC)), (uint64_t)(2.0 * NSEC_PER_SEC), (uint64_t)(0.2 * NSEC_PER_SEC));
    __weak typeof(self) weakSelf = self;
    dispatch_source_set_event_handler(_retryTimer, ^{
        SGWebPlayerRuntime *strong = weakSelf;
        if (!strong || !strong->_active) return;
        if (strong->_server.hasFailed) [strong->_server start];
        NSString *url = [strong joinURLString];
        if ((url || strong->_lastJoinURL) && ![url ?: @"" isEqualToString:strong->_lastJoinURL ?: @""]) {
            strong->_lastJoinURL = [url copy];
            [strong postChange];
        }
    });
    dispatch_resume(_retryTimer);
}

- (void)stopRetryTimer {
    if (!_retryTimer) return;
    dispatch_source_cancel(_retryTimer);
    _retryTimer = nil;
}

- (void)applyEnabled:(BOOL)on {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ [self applyEnabled:on]; });
        return;
    }
    SGSetEnabled(SGKeyWebPlayer, on);
    if (!on) {
        _active = NO;
        [self stopRetryTimer];
        _pendingTunnelStart = NO;
        _pendingTunnelToken++;
        _foregroundToken++;
        _lastVerifiedTunnelURL = nil;
        _tunnelSetupError = nil;
        [self endTunnelBackgroundTask];
        if (_tunnel.state == SGWebPlayerTunnelStateStarting || _tunnel.state == SGWebPlayerTunnelStateActive
            || _tunnel.state == SGWebPlayerTunnelStateReconnecting || _tunnel.state == SGWebPlayerTunnelStateBackgrounded
            || _tunnel.state == SGWebPlayerTunnelStateStopping
            || (_tunnel.state == SGWebPlayerTunnelStateUnavailable && _tunnel.accessKey.length)) {
            [_tunnel stop];
        }
        SGSetEnabled(SGKeyWebPlayerTunnel, NO);
        [_server stop];
        [_model reset];
        _lastJoinURL = nil;
        _artURL = nil;
        _artToken = @"";
        _artFetchingURL = nil;
        _lyricsTrack = nil;
        _lyricsSince = 0;
        [self postChange];
        return;
    }
    _active = YES;
    _tunnelSetupError = nil;
    _lastJoinURL = nil;
    _artURL = nil;
    _artToken = @"";
    _artFetchingURL = nil;
    _lyricsTrack = nil;
    _lyricsSince = 0;
    [_model reset];
    [_server stop];
    [_server start];
    [self startRetryTimer];
    [self postChange];
    SPTPlayerState *state = SGPlayerState();
    if (state) [self playerStateDidChange:state];
}

- (void)schedulePendingTunnelTimeoutWithToken:(NSUInteger)token {
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(15.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        SGWebPlayerRuntime *strong = weakSelf;
        if (!strong || !strong->_pendingTunnelStart || token != strong->_pendingTunnelToken) return;
        strong->_pendingTunnelStart = NO;
        strong->_pendingTunnelToken++;
        if (strong->_server.isListening && strong->_active && strong->_tunnel.state == SGWebPlayerTunnelStateOff) {
            [strong->_tunnel start];
            return;
        }
        if (strong->_server.isListening && strong->_active) {
            [strong postChange];
            return;
        }
        strong->_tunnelSetupError = @"The local Web Player server did not start.";
        SGSetEnabled(SGKeyWebPlayerTunnel, NO);
        [strong postChange];
    });
}

- (void)applyTunnelEnabled:(BOOL)on {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ [self applyTunnelEnabled:on]; });
        return;
    }
    SGWebPlayerTunnelState state = _tunnel.state;
    if (!on) {
        _pendingTunnelStart = NO;
        _pendingTunnelToken++;
        _foregroundToken++;
        _tunnelSetupError = nil;
        _lastVerifiedTunnelURL = nil;
        [self endTunnelBackgroundTask];
        SGSetEnabled(SGKeyWebPlayerTunnel, NO);
        if (state == SGWebPlayerTunnelStateStarting || state == SGWebPlayerTunnelStateActive
            || state == SGWebPlayerTunnelStateReconnecting || state == SGWebPlayerTunnelStateBackgrounded
            || state == SGWebPlayerTunnelStateStopping
            || (state == SGWebPlayerTunnelStateUnavailable && _tunnel.accessKey.length)) {
            [_tunnel stop];
        }
        [self postChange];
        return;
    }
    SGSetEnabled(SGKeyWebPlayerTunnel, YES);
    if (state == SGWebPlayerTunnelStateStarting || state == SGWebPlayerTunnelStateActive
        || state == SGWebPlayerTunnelStateReconnecting || state == SGWebPlayerTunnelStateBackgrounded) {
        [self postChange];
        return;
    }
    _tunnelSetupError = nil;
    if (state == SGWebPlayerTunnelStateStopping) {
        // The old engine is still stopping. Wait for Off, then start once the server is ready.
        _pendingTunnelStart = YES;
        NSUInteger token = ++_pendingTunnelToken;
        [self schedulePendingTunnelTimeoutWithToken:token];
        [self postChange];
        return;
    }
    if (!_active) [self applyEnabled:YES];
    if (state == SGWebPlayerTunnelStateUnavailable && _tunnel.accessKey.length) {
        // The old engine is aborting; the tunnel queues a fresh start after its terminal event.
        if (_server.isListening) {
            _pendingTunnelStart = NO;
            _pendingTunnelToken++;
            [_tunnel start];
        } else {
            _pendingTunnelStart = YES;
            NSUInteger token = ++_pendingTunnelToken;
            [self schedulePendingTunnelTimeoutWithToken:token];
        }
        [self postChange];
        return;
    }
    _pendingTunnelStart = NO;
    NSUInteger token = ++_pendingTunnelToken;
    if (_server.isListening) {
        [_tunnel start];
    } else {
        _pendingTunnelStart = YES;
        [self schedulePendingTunnelTimeoutWithToken:token];
    }
    [self postChange];
}

- (NSString *)tunnelStatusText {
    if (_pendingTunnelStart) return @"Starting…";
    if (_tunnelSetupError.length) return [@"Unavailable — " stringByAppendingString:_tunnelSetupError];
    return [_tunnel statusText];
}

- (NSString *)publicURLString {
    return _tunnel.publicURL;
}

- (BOOL)tunnelIsActive {
    return _tunnel.state == SGWebPlayerTunnelStateActive;
}

- (BOOL)tunnelStatusVisible {
    return _pendingTunnelStart || _tunnel.state != SGWebPlayerTunnelStateOff || _tunnelSetupError.length > 0;
}

- (void)waitForServerListeningWithToken:(NSUInteger)token attempt:(NSInteger)attempt deadline:(NSTimeInterval)deadline {
    if (token != _foregroundToken) return;
    if (_server.isListening) {
        [self probeLocalServerWithToken:token attempt:attempt];
        return;
    }
    if (!_active) {
        [self foregroundServerFailedWithMessage:@"The local Web Player server is not answering."];
        return;
    }
    if (NSProcessInfo.processInfo.systemUptime >= deadline) {
        [self foregroundServerFailedWithMessage:@"The local Web Player server is not answering."];
        return;
    }
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.1 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        SGWebPlayerRuntime *strong = weakSelf;
        if (!strong || token != strong->_foregroundToken) return;
        [strong waitForServerListeningWithToken:token attempt:attempt deadline:deadline];
    });
}

- (void)foregroundServerFailedWithMessage:(NSString *)message {
    SGLog(@"web player: %@", message);
    [_tunnel abortWithMessage:message];
    [self postChange];
}

- (void)probeLocalServerWithToken:(NSUInteger)token attempt:(NSInteger)attempt {
    if (token != _foregroundToken) return;
    if (!_server.isListening) {
        if (attempt < 2 && _active) {
            SGLog(@"web player: foreground local server not listening; restarting listener");
            [_server restart];
            [self waitForServerListeningWithToken:token attempt:attempt deadline:NSProcessInfo.processInfo.systemUptime + 3.0];
        } else {
            [self foregroundServerFailedWithMessage:@"The local Web Player server is not answering."];
        }
        return;
    }
    uint16_t port = _server.port;
    NSString *key = _server.accessKey ?: @"";
    NSURL *address = port ? [NSURL URLWithString:[NSString stringWithFormat:@"http://127.0.0.1:%u/state", (unsigned)port]] : nil;
    if (!address || !_probeSession) {
        [self foregroundServerFailedWithMessage:@"The local Web Player server is not answering."];
        return;
    }
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:address cachePolicy:NSURLRequestReloadIgnoringLocalAndRemoteCacheData timeoutInterval:2];
    request.HTTPMethod = @"GET";
    if (key.length) [request setValue:key forHTTPHeaderField:@"X-Spotium-Key"];
    [request setValue:@"no-store" forHTTPHeaderField:@"Cache-Control"];
    __weak typeof(self) weakSelf = self;
    NSURLSessionDataTask *task = [_probeSession dataTaskWithRequest:request completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        NSInteger status = [response isKindOfClass:NSHTTPURLResponse.class] ? ((NSHTTPURLResponse *)response).statusCode : 0;
        BOOL ok = NO;
        if (!error && status == 200 && data.length) {
            id root = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
            ok = [root isKindOfClass:NSDictionary.class];
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            SGWebPlayerRuntime *strong = weakSelf;
            if (!strong || token != strong->_foregroundToken) return;
            if (ok) {
                SGLog(@"web player: local server probe passed; checking tunnel route");
                [strong->_tunnel handleForeground];
                return;
            }
            if (attempt < 2 && strong->_active) {
                SGLog(@"web player: local server probe failed (status %ld); restarting listener", (long)status);
                [strong->_server restart];
                [strong waitForServerListeningWithToken:token attempt:2 deadline:NSProcessInfo.processInfo.systemUptime + 3.0];
                return;
            }
            SGLog(@"web player: local server probe failed (status %ld)", (long)status);
            [strong foregroundServerFailedWithMessage:@"The local Web Player server is not answering."];
        });
    }];
    [task resume];
}

- (void)handleForeground {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ [self handleForeground]; });
        return;
    }
    _foregroundToken++;
    [self endTunnelBackgroundTask];
    _inBackground = NO;
    SGWebPlayerTunnelState state = _tunnel.state;
    SGLog(@"web player: entered foreground (tunnel state %ld, server listening=%d)", (long)state, _server.isListening);
    if (_pendingTunnelStart) {
        if (_server.isListening && _active && state == SGWebPlayerTunnelStateOff) {
            _pendingTunnelStart = NO;
            _pendingTunnelToken++;
            [_tunnel start];
        } else if (!_server.isListening && _active) {
            [_server start];
        }
        [self postChange];
        return;
    }
    if (state == SGWebPlayerTunnelStateOff || state == SGWebPlayerTunnelStateStopping
        || state == SGWebPlayerTunnelStateUnavailable) return;
    if (!_active) {
        [_tunnel handleForeground];
        return;
    }
    NSUInteger token = _foregroundToken;
    [self probeLocalServerWithToken:token attempt:1];
}

- (void)startIfEnabled {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ [self startIfEnabled]; });
        return;
    }
    if (SGHidden(SGKeyWebPlayer)) [self applyEnabled:YES];
}

- (NSString *)joinURLString {
    if (!_active || !_server.isListening) return nil;
    NSString *ip = lanIPv4();
    if (!ip.length) return nil;
    uint16_t port = _server.port;
    if (!port) return nil;
    return [NSString stringWithFormat:@"http://%@:%u", ip, (unsigned)port];
}

- (NSString *)statusText {
    if (!_active) return @"Off";
    if (_server.hasFailed) return @"Could not start the server on port 8787";
    NSString *url = [self joinURLString];
    if (url) return [@"Serving at " stringByAppendingString:url];
    return @"Waiting for Wi-Fi and the listener";
}

#pragma mark - artwork

- (void)syncArtworkForURL:(NSString *)url {
    NSString *current = [url isKindOfClass:NSString.class] ? url : @"";
    if ([current isEqualToString:_artURL ?: @""]) {
        // Same cover: nothing to do once it is cached or a fetch is already out. A cover whose fetch
        // failed has neither, so the next state read tries again.
        if (!current.length || _artToken.length || [_artFetchingURL isEqualToString:current]) return;
    } else {
        _artURL = current.length ? [current copy] : nil;
        if (!current.length) {
            _artToken = @"";
            return;
        }
    }
    NSString *token = [SGWebPlayerModel artworkTokenForURL:current];
    if ([_model artworkForToken:token]) {
        _artToken = token;
        return;
    }
    _artToken = @"";
    if ([_artFetchingURL isEqualToString:current]) return;
    _artFetchingURL = [current copy];
    NSURL *address = [NSURL URLWithString:current];
    if (!address || !artworkRequestAllowed(address)) {
        _artFetchingURL = nil;
        return;
    }
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:address cachePolicy:NSURLRequestReturnCacheDataElseLoad timeoutInterval:8];
    request.HTTPMethod = @"GET";
    __weak typeof(self) weakSelf = self;
    [[artworkSession() dataTaskWithRequest:request completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            SGWebPlayerRuntime *strong = weakSelf;
            if (!strong) return;
            if ([strong->_artFetchingURL isEqualToString:current]) strong->_artFetchingURL = nil;
            NSInteger status = [response isKindOfClass:NSHTTPURLResponse.class] ? ((NSHTTPURLResponse *)response).statusCode : 0;
            if (error || status != 200 || !data.length || data.length > kSGWebPlayerArtworkLimit) {
                if (error) SGLog(@"web player: artwork fetch failed: %@", error.localizedDescription);
                return;
            }
            NSString *mime = [response isKindOfClass:NSHTTPURLResponse.class] ? ((NSHTTPURLResponse *)response).MIMEType : nil;
            if (mime.length && ![SGWebPlayerImageType(mime) isEqualToString:mime.lowercaseString]) return;
            NSString *stored = [strong->_model storeArtworkData:data contentType:mime forURL:current];
            if (stored.length && [strong->_artURL isEqualToString:current]) strong->_artToken = stored;
        });
    }] resume];
}

- (NSDictionary *)artworkForToken:(NSString *)token {
    return [_model artworkForToken:token];
}

#pragma mark - state


- (NSData *)stateData {
    SPTPlayerState *state = SGPlayerState();
    SPTPlayerTrack *track = state.track;
    NSDictionary *metadata = [track respondsToSelector:@selector(metadata)] && [track.metadata isKindOfClass:NSDictionary.class] ? track.metadata : nil;
    NSString *uri = SGURIString(track.URI) ?: @"";
    NSString *title = track.trackTitle.length ? track.trackTitle : ([metadata[@"title"] isKindOfClass:NSString.class] ? metadata[@"title"] : @"");
    NSString *artist = track.artistName.length ? track.artistName : ([metadata[@"artist_name"] isKindOfClass:NSString.class] ? metadata[@"artist_name"] : @"");
    NSString *album = [metadata[@"album_title"] isKindOfClass:NSString.class] ? metadata[@"album_title"] : ([metadata[@"album_name"] isKindOfClass:NSString.class] ? metadata[@"album_name"] : @"");
    NSString *artURL = artForTrack(track);
    [self syncArtworkForURL:artURL];

    NSString *trackID = trackIDForURI(uri);
    if (track && trackID) SGKaraokeRememberTrack(track);
    NSTimeInterval now = NSProcessInfo.processInfo.systemUptime;
    if (trackID.length && ![trackID isEqualToString:_lyricsTrack ?: @""]) {
        _lyricsTrack = [trackID copy];
        _lyricsSince = now;
    }
    if (!trackID.length) _lyricsTrack = nil;
    NSArray<SGKaraokeLine *> *lines = trackID ? SGKaraokeLinesForTrack(trackID) : nil;
    if (trackID.length && !lines.count) SGKaraokeRequestLyrics(trackID);
    SGKaraokeTiming timing = lines.count ? SGKaraokeLinesTiming(lines) : SGKaraokeTimingNone;
    NSString *lyricsStatus = @"none";
    if (lines.count) lyricsStatus = timing == SGKaraokeTimingNone ? @"plain" : @"synced";
    else if (trackID.length && SGLyricsMayHave(trackID) && now - _lyricsSince < kSGWebPlayerLyricsWait) lyricsStatus = @"loading";
    NSString *source = trackID.length ? (SGLyricsCreditFor(trackID) ?: @"") : @"";
    NSDictionary *lyrics = [SGWebPlayerModel lyricsJSONForLines:lines timing:timing status:lyricsStatus source:source delayMs:SGKaraokeDelayMs()];

    BOOL playing = state && state.isPlaying && !state.isPaused;
    double position = 0;
    double duration = 0;
    if (state) {
        if (isfinite(state.position) && state.position > 0) position = state.position;
        if (isfinite(state.duration) && state.duration > 0) duration = state.duration;
    }
    if (duration <= 0) {
        id length = metadata[@"duration"];
        if ([length respondsToSelector:@selector(doubleValue)]) {
            double value = [length doubleValue];
            if (isfinite(value) && value > 0) duration = value > 1000 ? value / 1000.0 : value;
        }
    }
    SPTPlayerOptions *options = [state respondsToSelector:@selector(options)] ? state.options : nil;
    BOOL shuffle = options && [options respondsToSelector:@selector(shufflingContext)] && options.shufflingContext;
    NSString *repeat = @"off";
    if (options && [options respondsToSelector:@selector(repeatingTrack)] && options.repeatingTrack) repeat = @"track";
    else if (options && [options respondsToSelector:@selector(repeatingContext)] && options.repeatingContext) repeat = @"context";

    NSDictionary *nowDict = [SGWebPlayerModel trackJSONWithTitle:title artist:artist album:album uri:uri artworkToken:_artToken ?: @""];
    NSDictionary *snapshot = [SGWebPlayerModel snapshotWithNow:nowDict playing:playing position:position duration:duration
                                                         shuffle:shuffle repeat:repeat controls:SGPlayerControlCapabilities() lyrics:lyrics];
    return [NSJSONSerialization dataWithJSONObject:snapshot options:0 error:nil];
}

- (NSDictionary *)performControl:(NSString *)action value:(id)value {
    if (!_active) return @{@"ok": @NO, @"error": @"Web Player is off.", @"status": @503};
    if (![action isKindOfClass:NSString.class] || !action.length) return @{@"ok": @NO, @"error": @"Send a control action.", @"status": @400};
    BOOL ok = NO;
    if ([action isEqualToString:@"toggle"]) {
        ok = SGPlayerTogglePlayPause();
    } else if ([action isEqualToString:@"next"]) {
        ok = SGPlayerSkipToNext();
    } else if ([action isEqualToString:@"previous"]) {
        ok = SGPlayerSkipToPrevious();
    } else if ([action isEqualToString:@"seek"]) {
        if (![value isKindOfClass:NSNumber.class] || !isfinite([value doubleValue]) || [value doubleValue] < 0) {
            return @{@"ok": @NO, @"error": @"Send a valid position.", @"status": @400};
        }
        ok = SGPlayerSeekTo([value doubleValue]);
    } else if ([action isEqualToString:@"shuffle"]) {
        if (![value isKindOfClass:NSNumber.class]) return @{@"ok": @NO, @"error": @"Send on or off for shuffle.", @"status": @400};
        ok = SGPlayerSetShuffle([value boolValue]);
    } else if ([action isEqualToString:@"repeat"]) {
        if (![value isKindOfClass:NSString.class]) return @{@"ok": @NO, @"error": @"Send off, context or track for repeat.", @"status": @400};
        ok = SGPlayerSetRepeatMode(value);
    } else {
        return @{@"ok": @NO, @"error": @"Unknown control action.", @"status": @400};
    }
    if (!ok) return @{@"ok": @NO, @"error": @"Spotify's player cannot do that right now.", @"status": @503};
    return @{@"ok": @YES};
}

#pragma mark - player changes

- (void)playerStateDidChange:(SPTPlayerState *)state {
    if (!_active) return;
    SPTPlayerTrack *track = state.track;
    [self syncArtworkForURL:artForTrack(track)];
    NSString *uri = SGURIString(track.URI);
    NSString *trackID = trackIDForURI(uri);
    if (track && trackID) SGKaraokeRememberTrack(track);
    if (trackID.length && !SGKaraokeLinesForTrack(trackID).count) SGKaraokeRequestLyrics(trackID);
}

@end

#pragma mark - public surface

BOOL SGWebPlayerIsEnabled(void) {
    return SGHidden(SGKeyWebPlayer);
}

void SGWebPlayerApplyEnabled(BOOL on) {
    [[SGWebPlayerRuntime shared] applyEnabled:on];
}

void SGWebPlayerStartIfEnabled(void) {
    [[SGWebPlayerRuntime shared] startIfEnabled];
}

NSString *SGWebPlayerJoinURL(void) {
    return [[SGWebPlayerRuntime shared] joinURLString];
}

NSString *SGWebPlayerStatus(void) {
    return [[SGWebPlayerRuntime shared] statusText];
}

NSString *SGWebPlayerSummary(void) {
    return SGWebPlayerIsEnabled() ? @"On" : @"Off";
}
