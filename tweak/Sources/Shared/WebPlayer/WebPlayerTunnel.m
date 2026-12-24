// WebPlayerTunnel.m: owns the Rust Quick Tunnel engine, a random access key and the public-URL
// health check. Active is reported only after https://<name>.trycloudflare.com/state answers 200
// with the key. Replacing a tunnel stops the old engine and waits for its terminal event before a
// new engine starts, so two quick tunnels never overlap. The key stays on the local server until
// that terminal event and is replaced only after the new engine is ready to start. All methods run
// on the main thread.
#import <Security/Security.h>
#import "Core/SGCore.h"
#import "WebPlayerTunnel.h"
#import "SpotiumCloudflareTunnel.h"

// Three replacements after the original connection fails, then Unavailable. The engine itself
// already retries the existing connection with its own ten-attempt backoff before it fails.
static const NSInteger kSGWebPlayerMaxRecoveryAttempts = 3;
// The C wrapper's graceful shutdown budget is 5 s. If no terminal event arrives after this, force
// cleanup without starting a second engine while the old one's exit is unconfirmed.
static const NSTimeInterval kSGWebPlayerStopTimeout = 12.0;

@interface SGWebPlayerTunnelCallbackContext : NSObject
@property (nonatomic, weak) SGWebPlayerTunnel *tunnel;
@property (nonatomic) NSUInteger generation;
@end
@implementation SGWebPlayerTunnelCallbackContext
@end

@interface SGWebPlayerTunnel ()
- (void)handleEvent:(int)event url:(NSString *)url detail:(NSString *)detail generation:(NSUInteger)generation;
@end

static void sgTunnelEvent(void *context, int event, const char *url, const char *detail) {
    // This runs on the Rust engine thread, which has no autorelease pool.
    @autoreleasepool {
        BOOL terminal = event == SGCloudflareTunnelEventFailed || event == SGCloudflareTunnelEventStopped;
        NSString *urlText = url ? [NSString stringWithUTF8String:url] : nil;
        NSString *detailText = detail ? [NSString stringWithUTF8String:detail] : nil;
        if (terminal) {
            // The engine sends one terminal event; take the retained context now and hold it until the block runs.
            SGWebPlayerTunnelCallbackContext *ctx = (__bridge_transfer SGWebPlayerTunnelCallbackContext *)context;
            SGWebPlayerTunnel *tunnel = ctx.tunnel;
            NSUInteger generation = ctx.generation;
            dispatch_async(dispatch_get_main_queue(), ^{
                [tunnel handleEvent:event url:urlText detail:detailText generation:generation];
                (void)ctx;
            });
        } else {
            SGWebPlayerTunnelCallbackContext *ctx = (__bridge SGWebPlayerTunnelCallbackContext *)context;
            SGWebPlayerTunnel *tunnel = ctx.tunnel;
            NSUInteger generation = ctx.generation;
            dispatch_async(dispatch_get_main_queue(), ^{
                [tunnel handleEvent:event url:urlText detail:detailText generation:generation];
            });
        }
    }
}

@implementation SGWebPlayerTunnel {
    uint16_t _port;
    SGWebPlayerTunnelState _state;
    NSString *_baseURL, *_publicURL, *_accessKey, *_errorMessage, *_failMessage;
    SGCloudflareTunnelHandle *_handle;
    BOOL _awaitingTerminal, _stopping, _aborting, _restartPending, _desired, _everActive;
    BOOL _engineExitUnconfirmed;
    NSUInteger _engineExitGeneration;
    NSUInteger _generation, _healthGeneration, _pathToken, _stopToken, _startToken, _recoveryAttempts;
    NSURLSession *_session;
}

- (instancetype)initWithPort:(uint16_t)port {
    if (!(self = [super init])) return nil;
    _port = port;
    _state = SGWebPlayerTunnelStateOff;
    // Cloudflare's edge DNS/routing can take over a minute to answer after the engine reports
    // Active (about 78 s in the live test), so keep Starting through roughly two minutes of retries.
    _healthAttempts = 60;
    _healthRetryDelay = 2.0;
    _resumeAttempts = 3;
    _resumeRetryDelay = 1.0;
    NSURLSessionConfiguration *config = [NSURLSessionConfiguration ephemeralSessionConfiguration];
    config.timeoutIntervalForRequest = 5;
    config.timeoutIntervalForResource = 8;
    config.HTTPCookieStorage = nil;
    config.URLCache = nil;
    config.requestCachePolicy = NSURLRequestReloadIgnoringLocalAndRemoteCacheData;
    _session = [NSURLSession sessionWithConfiguration:config];
    __weak typeof(self) weakSelf = self;
    _healthCheck = ^(NSString *base, NSString *key, void (^done)(NSString *error)) {
        [weakSelf checkPublicStateAtBaseURL:base key:key done:done];
    };
    return self;
}

- (void)dealloc {
    if (_handle) {
        SGCloudflareTunnelStop(_handle);
        SGCloudflareTunnelRelease(_handle);
        _handle = NULL;
    }
    [_session invalidateAndCancel];
}

- (SGWebPlayerTunnelState)state { return _state; }
- (NSString *)baseURL { return _baseURL; }
- (NSString *)publicURL { return _state == SGWebPlayerTunnelStateActive ? _publicURL : nil; }
- (NSString *)accessKey { return _accessKey; }
- (NSString *)errorMessage { return _errorMessage; }

- (void)notifyChange {
    if (self.onChange) self.onChange();
}

- (void)logEvent:(NSString *)event {
    SGLog(@"web player tunnel: %@ (state %ld)", event, (long)_state);
}

- (NSString *)statusText {
    switch (_state) {
        case SGWebPlayerTunnelStateOff: return @"Off";
        case SGWebPlayerTunnelStateStarting: return @"Starting…";
        case SGWebPlayerTunnelStateActive: return @"Active";
        case SGWebPlayerTunnelStateReconnecting: return @"Reconnecting…";
        case SGWebPlayerTunnelStateBackgrounded: return @"Backgrounded";
        case SGWebPlayerTunnelStateStopping: return @"Stopping…";
        case SGWebPlayerTunnelStateUnavailable:
            return _errorMessage.length ? [@"Unavailable — " stringByAppendingString:_errorMessage] : @"Unavailable";
    }
    return @"Unavailable";
}

- (NSString *)newAccessKey {
    uint8_t bytes[24] = {0};
    if (SecRandomCopyBytes(kSecRandomDefault, sizeof bytes, bytes) != errSecSuccess) return nil;
    NSData *data = [NSData dataWithBytes:bytes length:sizeof bytes];
    NSString *text = [data base64EncodedStringWithOptions:0];
    text = [text stringByReplacingOccurrencesOfString:@"+" withString:@"-"];
    text = [text stringByReplacingOccurrencesOfString:@"/" withString:@"_"];
    text = [text stringByReplacingOccurrencesOfString:@"=" withString:@""];
    return text;
}

static BOOL sgTunnelURLAllowed(NSString *text) {
    if (![text isKindOfClass:NSString.class] || !text.length || text.length > 200) return NO;
    NSURLComponents *parts = [NSURLComponents componentsWithString:text];
    if (!parts || ![parts.scheme.lowercaseString isEqualToString:@"https"]) return NO;
    if (parts.user.length || parts.password.length || parts.port || parts.path.length || parts.query.length || parts.fragment.length) return NO;
    NSString *host = parts.host.lowercaseString;
    NSString *suffix = @".trycloudflare.com";
    if (![host hasSuffix:suffix] || host.length <= suffix.length) return NO;
    NSString *label = [host substringToIndex:host.length - suffix.length];
    if ([label hasPrefix:@"."] || [label hasSuffix:@"."] || [label rangeOfString:@".."].location != NSNotFound) return NO;
    NSCharacterSet *allowed = [NSCharacterSet characterSetWithCharactersInString:@"abcdefghijklmnopqrstuvwxyz0123456789-"];
    return [label rangeOfCharacterFromSet:allowed.invertedSet].location == NSNotFound;
}

- (NSString *)fullURL {
    if (!_baseURL.length || !_accessKey.length) return nil;
    return [NSString stringWithFormat:@"%@/#k=%@", _baseURL, _accessKey];
}

- (void)callKeyChanged:(NSString *)key {
    if (self.onAccessKeyChanged) self.onAccessKeyChanged(key);
}

#pragma mark - start / stop / replace

- (BOOL)beginStart {
    [self cancelHealth];
    [self cancelStopWatchdog];
    [self cancelStartWatchdog];
    if (_engineExitUnconfirmed) {
        _state = SGWebPlayerTunnelStateUnavailable;
        _errorMessage = @"The previous tunnel engine did not stop.";
        _desired = NO;
        [self notifyChange];
        return NO;
    }
    _generation++;
    _awaitingTerminal = NO;
    _stopping = NO;
    _aborting = NO;
    _restartPending = NO;
    _desired = YES;
    _errorMessage = nil;
    _failMessage = nil;
    _baseURL = nil;
    _publicURL = nil;
    NSString *key = [self newAccessKey];
    if (!key.length) {
        _state = SGWebPlayerTunnelStateUnavailable;
        _errorMessage = @"Could not create a private access key.";
        _desired = NO;
        [self clearKey];
        [self notifyChange];
        return NO;
    }
    _accessKey = key;
    [self callKeyChanged:_accessKey];
    _state = SGWebPlayerTunnelStateStarting;
    [self notifyChange];

    SGWebPlayerTunnelCallbackContext *context = [SGWebPlayerTunnelCallbackContext new];
    context.tunnel = self;
    context.generation = _generation;
    void *rawContext = (__bridge_retained void *)context;
    _handle = SGCloudflareTunnelStart(_port, sgTunnelEvent, rawContext);
    if (!_handle) {
        CFBridgingRelease(rawContext);
        _state = SGWebPlayerTunnelStateUnavailable;
        _errorMessage = @"Could not start the tunnel engine.";
        _desired = NO;
        [self clearKey];
        [self notifyChange];
        return NO;
    }
    [self logEvent:@"engine started"];
    // The engine's own start timeout is 45 s; this covers a stalled engine thread as well.
    [self scheduleStartWatchdogForGeneration:_generation];
    return YES;
}

- (BOOL)start {
    if (!NSThread.isMainThread) {
        __block BOOL result = NO;
        dispatch_sync(dispatch_get_main_queue(), ^{ result = [self start]; });
        return result;
    }
    if (_state == SGWebPlayerTunnelStateStarting || _state == SGWebPlayerTunnelStateActive
        || _state == SGWebPlayerTunnelStateReconnecting || _state == SGWebPlayerTunnelStateBackgrounded) return YES;
    if (_state == SGWebPlayerTunnelStateStopping || _awaitingTerminal) {
        // A stop is still waiting for the old engine to end. Queue a fresh start for its terminal
        // event so two engines never run at the same time.
        SGLog(@"web player tunnel: start queued until the previous engine ends");
        [self cancelHealth];
        [self cancelStartWatchdog];
        _restartPending = YES;
        _desired = YES;
        _recoveryAttempts = 0;
        _everActive = NO;
        _errorMessage = nil;
        _failMessage = nil;
        _baseURL = nil;
        _publicURL = nil;
        _state = SGWebPlayerTunnelStateStarting;
        [self notifyChange];
        return YES;
    }
    _recoveryAttempts = 0;
    _everActive = NO;
    _desired = YES;
    return [self beginStart];
}

- (void)cancelHealth {
    _healthGeneration++;
    [self cancelPathTimer];
}

- (void)clearKey {
    _accessKey = nil;
    [self callKeyChanged:nil];
}

- (void)finishStop {
    [self cancelStopWatchdog];
    if (_handle) {
        SGCloudflareTunnelRelease(_handle);
        _handle = NULL;
    }
    _awaitingTerminal = NO;
    _stopping = NO;
    _aborting = NO;
    _restartPending = NO;
    _desired = NO;
    _generation++;
    _state = SGWebPlayerTunnelStateOff;
    _errorMessage = nil;
    _failMessage = nil;
    _baseURL = nil;
    _publicURL = nil;
    _recoveryAttempts = 0;
    _everActive = NO;
    [self clearKey];
    [self logEvent:@"stopped"];
    [self notifyChange];
}

- (void)finishAbort {
    [self cancelStopWatchdog];
    if (_handle) {
        SGCloudflareTunnelRelease(_handle);
        _handle = NULL;
    }
    _awaitingTerminal = NO;
    _stopping = NO;
    _aborting = NO;
    _restartPending = NO;
    _desired = NO;
    _generation++;
    _state = SGWebPlayerTunnelStateUnavailable;
    _errorMessage = _failMessage.length ? _failMessage : @"The tunnel stopped unexpectedly.";
    _failMessage = nil;
    _baseURL = nil;
    _publicURL = nil;
    [self clearKey];
    [self logEvent:@"unavailable"];
    [self notifyChange];
}

- (void)failFromEngine:(NSString *)detail {
    [self cancelHealth];
    [self cancelStartWatchdog];
    [self cancelStopWatchdog];
    _awaitingTerminal = NO;
    _stopping = NO;
    _aborting = NO;
    _restartPending = NO;
    _desired = NO;
    _generation++;
    _state = SGWebPlayerTunnelStateUnavailable;
    _errorMessage = detail.length ? detail : @"The tunnel stopped unexpectedly.";
    _failMessage = nil;
    _baseURL = nil;
    _publicURL = nil;
    [self clearKey];
    [self logEvent:@"engine failed"];
    [self notifyChange];
}

- (void)stop {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ [self stop]; });
        return;
    }
    if (_state == SGWebPlayerTunnelStateOff || _state == SGWebPlayerTunnelStateStopping) return;
    [self cancelHealth];
    [self cancelStartWatchdog];
    _desired = NO;
    _restartPending = NO;
    _stopping = YES;
    _aborting = NO;
    _errorMessage = nil;
    _failMessage = nil;
    _state = SGWebPlayerTunnelStateStopping;
    _baseURL = nil;
    _publicURL = nil;
    [self logEvent:@"stop requested"];
    [self notifyChange];
    if (_handle) {
        _awaitingTerminal = YES;
        SGCloudflareTunnelStop(_handle);
        [self scheduleStopWatchdog];
        return;
    }
    if (_awaitingTerminal) {
        [self scheduleStopWatchdog];
        return;
    }
    [self finishStop];
}

- (void)abortWithMessage:(NSString *)message {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ [self abortWithMessage:message]; });
        return;
    }
    if (_state == SGWebPlayerTunnelStateOff || _state == SGWebPlayerTunnelStateStopping) return;
    NSString *reason = message.length ? message : @"The tunnel stopped unexpectedly.";
    [self cancelHealth];
    [self cancelStartWatchdog];
    _desired = NO;
    _restartPending = NO;
    _baseURL = nil;
    _publicURL = nil;
    _errorMessage = reason;
    _failMessage = reason;
    _state = SGWebPlayerTunnelStateUnavailable;
    _stopping = NO;
    _aborting = YES;
    [self logEvent:@"abort requested"];
    if (_handle) {
        _awaitingTerminal = YES;
        // Keep the access key on the local server until the engine's terminal event: the tunnel
        // can still receive requests for a moment while it shuts down.
        SGCloudflareTunnelStop(_handle);
        [self scheduleStopWatchdog];
        [self notifyChange];
        return;
    }
    if (_awaitingTerminal) {
        [self scheduleStopWatchdog];
        [self notifyChange];
        return;
    }
    _aborting = NO;
    [self clearKey];
    [self notifyChange];
}

- (void)scheduleReplacementWithReason:(NSString *)reason {
    if (_state == SGWebPlayerTunnelStateOff || _state == SGWebPlayerTunnelStateStopping || !_desired) return;
    [self cancelHealth];
    [self cancelStartWatchdog];
    if (_recoveryAttempts >= kSGWebPlayerMaxRecoveryAttempts) {
        SGLog(@"web player tunnel: replacement limit reached");
        [self abortWithMessage:@"The public link could not recover after several attempts."];
        return;
    }
    _recoveryAttempts++;
    _restartPending = YES;
    _stopping = NO;
    _aborting = NO;
    _errorMessage = nil;
    _failMessage = nil;
    _baseURL = nil;
    _publicURL = nil;
    _state = SGWebPlayerTunnelStateReconnecting;
    SGLog(@"web player tunnel: replacing tunnel (attempt %lu, reason: %@)",
          (unsigned long)_recoveryAttempts, reason.length ? reason : @"unhealthy");
    [self notifyChange];
    if (_handle) {
        _awaitingTerminal = YES;
        SGCloudflareTunnelStop(_handle);
        [self scheduleStopWatchdog];
        return;
    }
    if (_awaitingTerminal) {
        [self scheduleStopWatchdog];
        return;
    }
    // No engine is live. Invalidate the old key before the replacement can expose a new one.
    [self clearKey];
    _restartPending = NO;
    [self beginStart];
}

#pragma mark - watchdogs

- (void)scheduleStartWatchdogForGeneration:(NSUInteger)generation {
    NSUInteger token = ++_startToken;
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(60.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        SGWebPlayerTunnel *strong = weakSelf;
        if (!strong || token != strong->_startToken || generation != strong->_generation) return;
        if ((strong->_state == SGWebPlayerTunnelStateStarting || strong->_state == SGWebPlayerTunnelStateReconnecting)
            && !strong->_baseURL.length && strong->_handle && !strong->_awaitingTerminal
            && !strong->_stopping && !strong->_aborting && !strong->_restartPending) {
            [strong abortWithMessage:@"The tunnel did not start in time."];
        }
    });
}

- (void)cancelStartWatchdog {
    _startToken++;
}

- (void)scheduleStopWatchdog {
    NSUInteger token = ++_stopToken;
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(kSGWebPlayerStopTimeout * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        SGWebPlayerTunnel *strong = weakSelf;
        if (!strong || token != strong->_stopToken || !strong->_awaitingTerminal) return;
        SGLog(@"web player tunnel: engine did not confirm stop; forcing cleanup");
        strong->_engineExitUnconfirmed = YES;
        strong->_engineExitGeneration = strong->_generation;
        if (strong->_handle) {
            SGCloudflareTunnelRelease(strong->_handle);
            strong->_handle = NULL;
        }
        strong->_awaitingTerminal = NO;
        if (strong->_restartPending) {
            // Never start a second engine while the old engine's exit is unconfirmed.
            strong->_restartPending = NO;
            strong->_stopping = NO;
            strong->_aborting = NO;
            strong->_desired = NO;
            strong->_generation++;
            strong->_state = SGWebPlayerTunnelStateUnavailable;
            strong->_errorMessage = @"The tunnel engine did not stop in time.";
            strong->_failMessage = nil;
            strong->_baseURL = nil;
            strong->_publicURL = nil;
            [strong clearKey];
            [strong logEvent:@"replacement cancelled after stop timeout"];
            [strong notifyChange];
        } else if (strong->_stopping) {
            [strong finishStop];
        } else if (strong->_aborting) {
            [strong finishAbort];
        } else {
            strong->_desired = NO;
            strong->_generation++;
            strong->_state = SGWebPlayerTunnelStateUnavailable;
            strong->_errorMessage = @"The tunnel engine did not stop in time.";
            strong->_failMessage = nil;
            strong->_baseURL = nil;
            strong->_publicURL = nil;
            [strong clearKey];
            [strong notifyChange];
        }
    });
}

- (void)cancelStopWatchdog {
    _stopToken++;
}

- (void)cancelPathTimer {
    _pathToken++;
}

#pragma mark - engine events

- (void)handleEvent:(int)event url:(NSString *)url detail:(NSString *)detail generation:(NSUInteger)generation {
    BOOL terminalEvent = event == SGCloudflareTunnelEventFailed || event == SGCloudflareTunnelEventStopped;
    if (terminalEvent && _engineExitUnconfirmed && generation == _engineExitGeneration) {
        // The old engine finally confirmed its exit after the stop watchdog released its handle.
        _engineExitUnconfirmed = NO;
        SGLog(@"web player tunnel: previous engine confirmed exit after stop timeout");
        if (_state == SGWebPlayerTunnelStateUnavailable && [_errorMessage isEqualToString:@"The previous tunnel engine did not stop."]) {
            _errorMessage = @"The previous tunnel engine stopped. Try starting the tunnel again.";
        }
        [self notifyChange];
    }
    if (generation != _generation) return; // stale engine from a stopped or restarted session

    if (event == SGCloudflareTunnelEventActive) {
        if (_state == SGWebPlayerTunnelStateStopping || _stopping || _aborting || _restartPending || _awaitingTerminal) return;
        if (!sgTunnelURLAllowed(url)) {
            [self abortWithMessage:@"Cloudflare returned an invalid public address."];
            return;
        }
        _baseURL = [url copy];
        _publicURL = [self fullURL];
        if (_state == SGWebPlayerTunnelStateBackgrounded) {
            [self logEvent:@"engine active while backgrounded; verification deferred"];
            [self notifyChange];
            return;
        }
        BOOL wasEverActive = _everActive;
        if (_state == SGWebPlayerTunnelStateActive || _state == SGWebPlayerTunnelStateReconnecting) {
            _state = SGWebPlayerTunnelStateReconnecting;
        } else {
            _state = SGWebPlayerTunnelStateStarting;
        }
        [self logEvent:@"engine active; checking public route"];
        [self notifyChange];
        [self validateHealthWithAttempts:_healthAttempts delay:_healthRetryDelay restartOnFailure:wasEverActive];
        return;
    }
    if (event == SGCloudflareTunnelEventReconnecting) {
        if (_state == SGWebPlayerTunnelStateStopping || _stopping || _aborting || _restartPending || _awaitingTerminal) return;
        [self cancelHealth];
        [self cancelStartWatchdog];
        if (_state == SGWebPlayerTunnelStateBackgrounded) {
            [self logEvent:@"engine reconnecting while backgrounded"];
            [self notifyChange];
            return;
        }
        _state = SGWebPlayerTunnelStateReconnecting;
        [self logEvent:@"engine reconnecting"];
        [self notifyChange];
        return;
    }
    if (event == SGCloudflareTunnelEventFailed || event == SGCloudflareTunnelEventStopped) {
        _awaitingTerminal = NO;
        [self cancelStopWatchdog];
        if (_handle) {
            SGCloudflareTunnelRelease(_handle);
            _handle = NULL;
        }
        if (_restartPending) {
            if (_state == SGWebPlayerTunnelStateBackgrounded) {
                // Do not start the replacement engine while the app is backgrounded. The
                // foreground check starts it when Spotify can run again.
                _restartPending = NO;
                _stopping = NO;
                _aborting = NO;
                _desired = YES;
                _baseURL = nil;
                _publicURL = nil;
                [self clearKey];
                [self logEvent:@"replacement deferred while backgrounded"];
                [self notifyChange];
                return;
            }
            [self logEvent:@"old engine ended; starting replacement"];
            [self clearKey];
            _restartPending = NO;
            _stopping = NO;
            _aborting = NO;
            _errorMessage = nil;
            _failMessage = nil;
            _baseURL = nil;
            _publicURL = nil;
            [self beginStart];
            return;
        }
        if (_stopping) {
            [self finishStop];
            return;
        }
        if (_aborting) {
            [self finishAbort];
            return;
        }
        BOOL unexpected = (event == SGCloudflareTunnelEventFailed || _state != SGWebPlayerTunnelStateOff);
        if (!unexpected) return;
        NSString *reason = event == SGCloudflareTunnelEventFailed
            ? (detail.length ? detail : @"The tunnel stopped unexpectedly.")
            : @"The tunnel stopped unexpectedly.";
        if (_desired && _state == SGWebPlayerTunnelStateBackgrounded) {
            [self cancelHealth];
            [self cancelStartWatchdog];
            _baseURL = nil;
            _publicURL = nil;
            [self clearKey];
            SGLog(@"web player tunnel: engine ended while backgrounded (%@)", reason);
            [self notifyChange];
            return;
        }
        if (_desired && _everActive) {
            [self cancelHealth];
            [self cancelStartWatchdog];
            _baseURL = nil;
            _publicURL = nil;
            [self clearKey];
            SGLog(@"web player tunnel: engine failed; scheduling replacement (%@)", reason);
            [self scheduleReplacementWithReason:reason];
            return;
        }
        [self failFromEngine:detail];
    }
}

#pragma mark - health check

- (void)validateHealthWithAttempts:(NSInteger)attempts delay:(NSTimeInterval)delay restartOnFailure:(BOOL)restart {
    [self cancelHealth];
    NSString *base = [_baseURL copy];
    NSString *key = [_accessKey copy];
    if (!base.length || !key.length) return;
    [self attemptHealth:1 of:MAX(1, attempts) delay:MAX(0, delay) restart:restart base:base key:key
       healthGeneration:_healthGeneration generation:_generation];
}

- (void)attemptHealth:(NSInteger)attempt of:(NSInteger)attempts delay:(NSTimeInterval)delay restart:(BOOL)restart
                 base:(NSString *)base key:(NSString *)key healthGeneration:(NSUInteger)healthGeneration
           generation:(NSUInteger)generation {
    if (healthGeneration != _healthGeneration || generation != _generation) return;
    if (_state == SGWebPlayerTunnelStateStopping || _state == SGWebPlayerTunnelStateBackgrounded
        || _stopping || _aborting || _restartPending || _awaitingTerminal) return;
    __weak typeof(self) weakSelf = self;
    void (^check)(void) = ^{
        SGWebPlayerTunnel *strong = weakSelf;
        if (!strong || healthGeneration != strong->_healthGeneration || generation != strong->_generation) return;
        void (^done)(NSString *) = ^(NSString *error) {
            dispatch_async(dispatch_get_main_queue(), ^{
                SGWebPlayerTunnel *inner = weakSelf;
                if (!inner || healthGeneration != inner->_healthGeneration || generation != inner->_generation) return;
                if (inner->_state == SGWebPlayerTunnelStateStopping || inner->_state == SGWebPlayerTunnelStateBackgrounded
                    || inner->_stopping || inner->_aborting || inner->_restartPending || inner->_awaitingTerminal) return;
                if (!error.length) {
                    inner->_errorMessage = nil;
                    inner->_state = SGWebPlayerTunnelStateActive;
                    inner->_recoveryAttempts = 0;
                    inner->_everActive = YES;
                    [inner logEvent:@"public route verified with session key"];
                    [inner notifyChange];
                    return;
                }
                if (attempt < attempts) {
                    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(delay * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                        [inner attemptHealth:attempt + 1 of:attempts delay:delay restart:restart base:base key:key
                            healthGeneration:healthGeneration generation:generation];
                    });
                    return;
                }
                SGLog(@"web player tunnel: health check failed (%@)", error);
                if (restart) [inner scheduleReplacementWithReason:error];
                else [inner abortWithMessage:error];
            });
        };
        if (strong.healthCheck) strong.healthCheck(base, key, done);
        else done(@"The public URL did not answer.");
    };
    check();
}

- (void)checkPublicStateAtBaseURL:(NSString *)base key:(NSString *)key done:(void (^)(NSString *error))done {
    NSURL *address = [NSURL URLWithString:[base stringByAppendingString:@"/state"]];
    if (!address || !key.length) {
        if (done) done(@"The public URL is not valid.");
        return;
    }
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:address cachePolicy:NSURLRequestReloadIgnoringLocalAndRemoteCacheData timeoutInterval:5];
    request.HTTPMethod = @"GET";
    [request setValue:key forHTTPHeaderField:@"X-Spotium-Key"];
    [request setValue:@"no-store" forHTTPHeaderField:@"Cache-Control"];
    __weak typeof(self) weakSelf = self;
    NSURLSessionDataTask *task = [_session dataTaskWithRequest:request completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        NSInteger status = [response isKindOfClass:NSHTTPURLResponse.class] ? ((NSHTTPURLResponse *)response).statusCode : 0;
        NSString *reason = nil;
        if (error || !response) {
            reason = @"The public URL did not answer.";
        } else if (status != 200) {
            reason = [NSString stringWithFormat:@"The public URL returned HTTP %ld.", (long)status];
        } else {
            id root = data.length ? [NSJSONSerialization JSONObjectWithData:data options:0 error:nil] : nil;
            if (![root isKindOfClass:NSDictionary.class] || (!root[@"now"] && !root[@"waiting"])) {
                reason = @"The public URL returned an unexpected answer.";
            }
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            (void)weakSelf;
            if (done) done(reason);
        });
    }];
    [task resume];
}

#pragma mark - lifecycle and network changes

- (void)handleBackground {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ [self handleBackground]; });
        return;
    }
    if (_state == SGWebPlayerTunnelStateOff || _state == SGWebPlayerTunnelStateStopping
        || _state == SGWebPlayerTunnelStateUnavailable) return;
    [self cancelHealth];
    [self cancelStartWatchdog];
    if (_state != SGWebPlayerTunnelStateBackgrounded) {
        // Keep the known base URL and key privately so a foreground check can verify this route
        // and keep it when it is still healthy. publicURL stays nil outside Active.
        _state = SGWebPlayerTunnelStateBackgrounded;
        SGLog(@"web player tunnel: backgrounded (engine running=%d)", _handle != NULL);
        [self notifyChange];
    }
}

- (void)handleBackgroundExpired {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ [self handleBackgroundExpired]; });
        return;
    }
    if (_state == SGWebPlayerTunnelStateBackgrounded) {
        SGLog(@"web player tunnel: background execution expired (engine running=%d); iOS may suspend", _handle != NULL);
    }
}

- (void)handleForeground {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ [self handleForeground]; });
        return;
    }
    switch (_state) {
        case SGWebPlayerTunnelStateOff:
        case SGWebPlayerTunnelStateStopping:
        case SGWebPlayerTunnelStateUnavailable:
            return;
        case SGWebPlayerTunnelStateBackgrounded: {
            if (_restartPending) return;
            _recoveryAttempts = 0;
            if (_handle && !_awaitingTerminal && _baseURL.length && _accessKey.length) {
                _state = SGWebPlayerTunnelStateReconnecting;
                [self notifyChange];
                SGLog(@"web player tunnel: foreground, verifying previous route");
                [self validateHealthWithAttempts:_resumeAttempts delay:_resumeRetryDelay restartOnFailure:YES];
            } else {
                [self scheduleReplacementWithReason:@"returned to foreground without a live route"];
            }
            return;
        }
        case SGWebPlayerTunnelStateStarting:
        case SGWebPlayerTunnelStateReconnecting: {
            if (_restartPending || _awaitingTerminal) return;
            _recoveryAttempts = 0;
            if (_handle && _baseURL.length && _accessKey.length) {
                _state = SGWebPlayerTunnelStateReconnecting;
                [self notifyChange];
                SGLog(@"web player tunnel: foreground, verifying existing tunnel");
                [self validateHealthWithAttempts:_resumeAttempts delay:_resumeRetryDelay restartOnFailure:YES];
            } else {
                [self scheduleReplacementWithReason:@"returned to foreground before the tunnel was ready"];
            }
            return;
        }
        case SGWebPlayerTunnelStateActive: {
            _recoveryAttempts = 0;
            if (_handle && _baseURL.length && _accessKey.length) {
                _state = SGWebPlayerTunnelStateReconnecting;
                [self notifyChange];
                SGLog(@"web player tunnel: foreground, verifying existing route");
                [self validateHealthWithAttempts:_resumeAttempts delay:_resumeRetryDelay restartOnFailure:YES];
            } else {
                [self scheduleReplacementWithReason:@"returned to foreground without a live route"];
            }
            return;
        }
    }
}

- (void)handlePathUnavailable {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ [self handlePathUnavailable]; });
        return;
    }
    if (_state == SGWebPlayerTunnelStateBackgrounded || _state == SGWebPlayerTunnelStateOff
        || _state == SGWebPlayerTunnelStateStopping || _state == SGWebPlayerTunnelStateUnavailable) return;
    [self cancelHealth];
    if (_state == SGWebPlayerTunnelStateActive || _state == SGWebPlayerTunnelStateStarting) {
        _state = SGWebPlayerTunnelStateReconnecting;
        [self logEvent:@"network path lost"];
        [self notifyChange];
    }
}

- (void)handlePathChange {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ [self handlePathChange]; });
        return;
    }
    if (_state == SGWebPlayerTunnelStateBackgrounded || _state == SGWebPlayerTunnelStateOff
        || _state == SGWebPlayerTunnelStateStopping || _state == SGWebPlayerTunnelStateUnavailable) return;
    if (!_baseURL.length || !_accessKey.length || _restartPending || _awaitingTerminal) return;
    [self cancelHealth];
    if (_state == SGWebPlayerTunnelStateActive) {
        _state = SGWebPlayerTunnelStateReconnecting;
        [self notifyChange];
    }
    NSUInteger token = _pathToken;
    __weak typeof(self) weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        SGWebPlayerTunnel *strong = weakSelf;
        if (!strong || token != strong->_pathToken) return;
        if (strong->_state == SGWebPlayerTunnelStateBackgrounded || strong->_state == SGWebPlayerTunnelStateOff
            || strong->_state == SGWebPlayerTunnelStateStopping || strong->_state == SGWebPlayerTunnelStateUnavailable) return;
        if (!strong->_baseURL.length || !strong->_accessKey.length || strong->_restartPending || strong->_awaitingTerminal) return;
        SGLog(@"web player tunnel: network path usable; verifying public route");
        [strong validateHealthWithAttempts:strong->_resumeAttempts delay:strong->_resumeRetryDelay restartOnFailure:YES];
    });
}

@end
