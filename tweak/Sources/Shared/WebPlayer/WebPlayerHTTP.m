// WebPlayerHTTP.h says what the server serves. Requests are read on the main queue (small local
// pages, no streaming uploads) so handlers can touch the player and lyrics state without locks;
// only the listener callback runs on its own queue.
#import <Network/Network.h>
#import <arpa/inet.h>
#import <netinet/in.h>
#import "Core/SGCore.h"
#import "WebPlayerHTTP.h"
#import "WebPlayerModel.h"

static NSString *const kSGWebPlayerCSP =
    @"default-src 'none'; style-src 'unsafe-inline'; script-src 'unsafe-inline'; "
    @"img-src 'self' data: blob:; connect-src 'self'; media-src 'none'; "
    @"base-uri 'none'; form-action 'none'; frame-ancestors 'none'";
// Connections are short lived, but a LAN peer could still try to keep many open at once.
static const NSUInteger kSGWebPlayerMaxConnections = 32;

static NSString *reasonForStatus(NSInteger status) {
    switch (status) {
        case 200: return @"OK";
        case 204: return @"No Content";
        case 400: return @"Bad Request";
        case 403: return @"Forbidden";
        case 404: return @"Not Found";
        case 405: return @"Method Not Allowed";
        case 413: return @"Payload Too Large";
        case 415: return @"Unsupported Media Type";
        case 431: return @"Request Header Fields Too Large";
        case 500: return @"Internal Server Error";
        case 503: return @"Service Unavailable";
        default: return @"Error";
    }
}

static NSData *jsonData(id object) {
    if (!object || ![NSJSONSerialization isValidJSONObject:object]) return nil;
    return [NSJSONSerialization dataWithJSONObject:object options:0 error:nil];
}

static BOOL isArtworkToken(NSString *token) {
    if (![token isKindOfClass:NSString.class] || !token.length || token.length > 64) return NO;
    for (NSUInteger i = 0; i < token.length; i++) {
        unichar c = [token characterAtIndex:i];
        if (!((c >= '0' && c <= '9') || (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || c == '_' || c == '-')) return NO;
    }
    return YES;
}

@interface SGWebPlayerHTTPConnection : NSObject
@property (nonatomic, weak) SGWebPlayerHTTPServer *server;
@property (nonatomic, strong) nw_connection_t connection;
@property (nonatomic, strong) NSMutableData *buffer;
@property (nonatomic, copy) void (^onClose)(SGWebPlayerHTTPConnection *connection);
@property (nonatomic) BOOL handled, closed;
@property (nonatomic) BOOL loopbackPeer;
- (instancetype)initWithConnection:(nw_connection_t)connection server:(SGWebPlayerHTTPServer *)server;
- (void)begin;
- (void)close;
@end

@implementation SGWebPlayerHTTPConnection

- (instancetype)initWithConnection:(nw_connection_t)connection server:(SGWebPlayerHTTPServer *)server {
    if (!(self = [super init])) return nil;
    _connection = connection;
    _server = server;
    _buffer = [NSMutableData data];
    nw_endpoint_t remote = connection ? nw_connection_copy_endpoint(connection) : nil;
    const struct sockaddr *address = remote ? nw_endpoint_get_address(remote) : NULL;
    if (address && address->sa_family == AF_INET) {
        _loopbackPeer = ((const struct sockaddr_in *)address)->sin_addr.s_addr == htonl(INADDR_LOOPBACK);
    } else if (address && address->sa_family == AF_INET6) {
        _loopbackPeer = IN6_IS_ADDR_LOOPBACK(&((const struct sockaddr_in6 *)address)->sin6_addr);
    }
    return self;
}

- (void)begin {
    nw_connection_set_queue(self.connection, dispatch_get_main_queue());
    __weak typeof(self) weakSelf = self;
    nw_connection_set_state_changed_handler(self.connection, ^(nw_connection_state_t state, nw_error_t error) {
        if (state == nw_connection_state_failed || state == nw_connection_state_cancelled) [weakSelf close];
    });
    nw_connection_start(self.connection);
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(10 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{ [weakSelf close]; });
    [self receiveMore];
}

- (void)close {
    if (self.closed) return;
    self.closed = YES;
    if (self.connection) nw_connection_cancel(self.connection);
    self.connection = nil;
    void (^done)(SGWebPlayerHTTPConnection *) = self.onClose;
    self.onClose = nil;
    if (done) done(self);
}

- (void)receiveMore {
    if (self.closed || self.handled || !self.connection) return;
    __weak typeof(self) weakSelf = self;
    nw_connection_receive(self.connection, 1, 65536, ^(dispatch_data_t content, nw_content_context_t context, bool isComplete, nw_error_t error) {
        SGWebPlayerHTTPConnection *strong = weakSelf;
        if (!strong || strong.closed) return;
        if (content) {
            size_t size = 0;
            const void *bytes = NULL;
            dispatch_data_t mapped = dispatch_data_create_map(content, &bytes, &size);
            if (mapped && bytes && size) [strong.buffer appendBytes:bytes length:size];
        }
        if (error) {
            [strong close];
            return;
        }
        if ([strong tryHandle]) return;
        if (isComplete) {
            [strong sendStatus:400 contentType:@"application/json" body:jsonData(@{@"error": @"Incomplete request."})];
            return;
        }
        [strong receiveMore];
    });
}

// Returns YES once the request is being handled (a response was sent or is on its way).
- (BOOL)tryHandle {
    NSData *separator = [@"\r\n\r\n" dataUsingEncoding:NSASCIIStringEncoding];
    NSRange end = [self.buffer rangeOfData:separator options:0 range:NSMakeRange(0, self.buffer.length)];
    if (end.location == NSNotFound) {
        if (self.buffer.length > 16384) [self sendStatus:431 contentType:@"application/json" body:jsonData(@{@"error": @"Request headers are too large."})];
        return self.handled;
    }
    NSUInteger headerLength = end.location;
    NSString *headerText = [[NSString alloc] initWithData:[self.buffer subdataWithRange:NSMakeRange(0, headerLength)] encoding:NSUTF8StringEncoding];
    if (!headerText.length) {
        [self sendStatus:400 contentType:@"application/json" body:jsonData(@{@"error": @"Bad request."})];
        return YES;
    }
    NSArray<NSString *> *lines = [headerText componentsSeparatedByString:@"\r\n"];
    NSArray<NSString *> *requestLine = [lines.firstObject componentsSeparatedByString:@" "];
    if (requestLine.count != 3) {
        [self sendStatus:400 contentType:@"application/json" body:jsonData(@{@"error": @"Bad request."})];
        return YES;
    }
    NSString *method = requestLine[0].uppercaseString;
    NSString *target = requestLine[1];
    NSMutableDictionary<NSString *, NSString *> *headers = [NSMutableDictionary dictionary];
    for (NSUInteger i = 1; i < lines.count; i++) {
        NSRange colon = [lines[i] rangeOfString:@":"];
        if (colon.location == NSNotFound) continue;
        NSString *key = [[lines[i] substringToIndex:colon.location] stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceCharacterSet].lowercaseString;
        NSString *value = [[lines[i] substringFromIndex:NSMaxRange(colon)] stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceCharacterSet];
        if (key.length) headers[key] = value;
    }
    NSInteger contentLength = [headers[@"content-length"] integerValue];
    if (contentLength < 0) contentLength = 0;
    if (contentLength > 8192) {
        [self sendStatus:413 contentType:@"application/json" body:jsonData(@{@"error": @"Request body is too large."})];
        return YES;
    }
    NSUInteger bodyStart = NSMaxRange(end);
    if (self.buffer.length < bodyStart + (NSUInteger)contentLength) return NO;
    NSData *body = contentLength ? [self.buffer subdataWithRange:NSMakeRange(bodyStart, (NSUInteger)contentLength)] : [NSData data];
    [self routeMethod:method target:target headers:headers body:body];
    return YES;
}

static BOOL constantTimeEqual(NSString *a, NSString *b) {
    NSData *left = [a dataUsingEncoding:NSUTF8StringEncoding];
    NSData *right = [b dataUsingEncoding:NSUTF8StringEncoding];
    if (!left || !right || left.length != right.length) return NO;
    const uint8_t *x = left.bytes, *y = right.bytes;
    uint8_t diff = 0;
    for (NSUInteger i = 0; i < left.length; i++) diff |= (uint8_t)(x[i] ^ y[i]);
    return diff == 0;
}

static NSDictionary<NSString *, NSString *> *parseQuery(NSString *query) {
    NSMutableDictionary<NSString *, NSString *> *result = [NSMutableDictionary dictionary];
    for (NSString *pair in [query componentsSeparatedByString:@"&"]) {
        if (!pair.length) continue;
        NSRange equals = [pair rangeOfString:@"="];
        NSString *rawKey = equals.location == NSNotFound ? pair : [pair substringToIndex:equals.location];
        NSString *rawValue = equals.location == NSNotFound ? @"" : [pair substringFromIndex:NSMaxRange(equals)];
        NSString *key = [rawKey stringByRemovingPercentEncoding] ?: rawKey;
        NSString *value = [rawValue stringByReplacingOccurrencesOfString:@"+" withString:@" "];
        value = [value stringByRemovingPercentEncoding] ?: value;
        if (key.length) result[key] = value;
    }
    return result;
}

- (BOOL)originAllowedWithHeaders:(NSDictionary<NSString *, NSString *> *)headers {
    NSString *origin = headers[@"origin"];
    if (!origin.length) return YES;
    NSURLComponents *components = [NSURLComponents componentsWithString:origin];
    NSString *hostHeader = headers[@"host"].lowercaseString;
    if (!components.host || !hostHeader.length) return NO;
    NSString *authority = components.host.lowercaseString;
    NSNumber *port = components.port;
    if (port) authority = [authority stringByAppendingFormat:@":%@", port];
    else if ([components.scheme.lowercaseString isEqualToString:@"https"]) authority = [authority stringByAppendingString:@":443"];
    else authority = [authority stringByAppendingString:@":80"];
    if ([hostHeader rangeOfString:@":"].location == NSNotFound) {
        if ([authority hasSuffix:@":80"]) authority = [authority substringToIndex:authority.length - 3];
        else if ([authority hasSuffix:@":443"]) authority = [authority substringToIndex:authority.length - 4];
    }
    return [authority isEqualToString:hostHeader];
}

- (void)routeMethod:(NSString *)method target:(NSString *)target headers:(NSDictionary<NSString *, NSString *> *)headers body:(NSData *)body {
    NSString *path = target, *queryString = @"";
    NSRange question = [target rangeOfString:@"?"];
    if (question.location != NSNotFound) {
        path = [target substringToIndex:question.location];
        queryString = [target substringFromIndex:NSMaxRange(question)];
    }
    NSDictionary<NSString *, NSString *> *query = parseQuery(queryString);

    // The Quick Tunnel proxy connects to this server from loopback. While a tunnel is active,
    // require its per-session key on every route that reads player data, artwork or controls.
    // The page shell at / stays public so its script can read the key from the URL fragment.
    NSString *requiredKey = self.server.accessKey;
    if (requiredKey.length && self.loopbackPeer
        && ([path isEqualToString:@"/state"] || [path isEqualToString:@"/artwork"] || [path isEqualToString:@"/control"])) {
        NSString *provided = headers[@"x-spotium-key"] ?: @"";
        if (!constantTimeEqual(provided, requiredKey)) {
            [self sendStatus:403 contentType:@"application/json" body:jsonData(@{@"ok": @NO, @"error": @"Access key required."})];
            return;
        }
    }

    if ([path isEqualToString:@"/control"]) {
        if (![method isEqualToString:@"POST"]) {
            [self sendStatus:405 contentType:@"application/json" body:jsonData(@{@"ok": @NO, @"error": @"Method not allowed."})];
            return;
        }
        if (![headers[@"content-type"].lowercaseString hasPrefix:@"application/json"]) {
            [self sendStatus:415 contentType:@"application/json" body:jsonData(@{@"ok": @NO, @"error": @"Send JSON."})];
            return;
        }
        if (![self originAllowedWithHeaders:headers]) {
            [self sendStatus:403 contentType:@"application/json" body:jsonData(@{@"ok": @NO, @"error": @"Controls must come from the Web Player page."})];
            return;
        }
        id root = body.length ? [NSJSONSerialization JSONObjectWithData:body options:0 error:nil] : nil;
        if (![root isKindOfClass:NSDictionary.class]) {
            [self sendStatus:400 contentType:@"application/json" body:jsonData(@{@"ok": @NO, @"error": @"Send JSON with a control action."})];
            return;
        }
        NSString *action = [root[@"action"] isKindOfClass:NSString.class] ? root[@"action"] : @"";
        if (!action.length) {
            [self sendStatus:400 contentType:@"application/json" body:jsonData(@{@"ok": @NO, @"error": @"Send a control action."})];
            return;
        }
        NSDictionary *(^control)(NSString *, id) = self.server.controlHandler;
        if (!control) {
            [self sendStatus:503 contentType:@"application/json" body:jsonData(@{@"ok": @NO, @"error": @"Web Player is not ready."})];
            return;
        }
        NSDictionary *result = control(action, root[@"value"]);
        BOOL ok = [result isKindOfClass:NSDictionary.class] && [result[@"ok"] boolValue];
        NSInteger status = 200;
        if (!ok) {
            status = [result[@"status"] integerValue] ?: 400;
            if (status < 400 || status > 599) status = 400;
        }
        NSDictionary *payload = result ?: @{@"ok": @NO, @"error": @"Could not control playback."};
        if (!ok && !payload[@"error"]) {
            NSMutableDictionary *withError = [payload mutableCopy];
            withError[@"error"] = @"Could not control playback.";
            payload = withError;
        }
        [self sendStatus:status contentType:@"application/json; charset=utf-8" body:jsonData(payload)];
        return;
    }

    if ([method isEqualToString:@"HEAD"]) method = @"GET";
    if (![method isEqualToString:@"GET"]) {
        [self sendStatus:405 contentType:@"application/json" body:jsonData(@{@"error": @"Method not allowed."})];
        return;
    }
    if ([path isEqualToString:@"/"]) {
        NSString *page = self.server.pageHandler ? self.server.pageHandler() : nil;
        if (!page) {
            [self sendStatus:503 contentType:@"text/plain; charset=utf-8" body:[@"Web Player is not ready." dataUsingEncoding:NSUTF8StringEncoding]];
            return;
        }
        [self sendStatus:200 contentType:@"text/html; charset=utf-8" body:[page dataUsingEncoding:NSUTF8StringEncoding]];
        return;
    }
    if ([path isEqualToString:@"/state"]) {
        NSData *data = self.server.stateHandler ? self.server.stateHandler() : nil;
        if (!data) {
            [self sendStatus:500 contentType:@"application/json" body:jsonData(@{@"error": @"Could not read player state."})];
            return;
        }
        [self sendStatus:200 contentType:@"application/json; charset=utf-8" body:data];
        return;
    }
    if ([path isEqualToString:@"/artwork"]) {
        NSString *token = query[@"v"];
        NSDictionary *(^artwork)(NSString *) = self.server.artworkHandler;
        NSDictionary *entry = isArtworkToken(token) && artwork ? artwork(token) : nil;
        NSData *image = [entry isKindOfClass:NSDictionary.class] && [entry[@"data"] isKindOfClass:NSData.class] ? entry[@"data"] : nil;
        if (!image.length) {
            [self sendStatus:404 contentType:@"application/json" body:jsonData(@{@"error": @"Artwork not found."})];
            return;
        }
        id rawType = entry[@"contentType"];
        NSString *mime = [rawType isKindOfClass:NSString.class] ? ((NSString *)rawType).lowercaseString : nil;
        NSString *type = SGWebPlayerImageType(mime);
        [self sendStatus:200 contentType:type body:image cacheControl:@"private, max-age=86400, immutable"];
        return;
    }
    [self sendStatus:404 contentType:@"application/json" body:jsonData(@{@"error": @"Not found."})];
}

- (void)sendStatus:(NSInteger)status contentType:(NSString *)contentType body:(NSData *)body {
    [self sendStatus:status contentType:contentType body:body cacheControl:@"no-store"];
}

- (void)sendStatus:(NSInteger)status contentType:(NSString *)contentType body:(NSData *)body cacheControl:(NSString *)cacheControl {
    if (self.handled && self.closed) return;
    self.handled = YES;
    NSData *payload = status == 204 ? [NSData data] : (body ?: [NSData data]);
    NSMutableString *head = [NSMutableString stringWithFormat:@"HTTP/1.1 %ld %@\r\n", (long)status, reasonForStatus(status)];
    if (contentType.length) [head appendFormat:@"Content-Type: %@\r\n", contentType];
    [head appendFormat:@"Content-Length: %lu\r\n", (unsigned long)payload.length];
    [head appendString:@"Connection: close\r\n"];
    [head appendFormat:@"Cache-Control: %@\r\n", cacheControl.length ? cacheControl : @"no-store"];
    [head appendString:@"X-Content-Type-Options: nosniff\r\n"];
    [head appendString:@"X-Frame-Options: DENY\r\n"];
    [head appendString:@"Referrer-Policy: no-referrer\r\n"];
    [head appendString:@"Cross-Origin-Resource-Policy: same-origin\r\n"];
    [head appendString:@"Permissions-Policy: camera=(), microphone=(), geolocation=()\r\n"];
    [head appendFormat:@"Content-Security-Policy: %@\r\n\r\n", kSGWebPlayerCSP];
    NSMutableData *wire = [[head dataUsingEncoding:NSUTF8StringEncoding] mutableCopy];
    [wire appendData:payload];
    if (!self.connection) {
        [self close];
        return;
    }
    NSData *immutable = [wire copy];
    __weak typeof(self) weakSelf = self;
    nw_connection_send(self.connection, dispatch_data_create(immutable.bytes, immutable.length, dispatch_get_main_queue(), DISPATCH_DATA_DESTRUCTOR_DEFAULT),
                       NW_CONNECTION_DEFAULT_MESSAGE_CONTEXT, true, ^(nw_error_t error) {
        [weakSelf close];
    });
}

@end

@implementation SGWebPlayerHTTPServer {
    uint16_t _requestedPort, _actualPort;
    nw_listener_t _listener;
    dispatch_queue_t _queue;
    NSMutableSet<SGWebPlayerHTTPConnection *> *_connections;
    NSUInteger _generation;
    BOOL _listening, _failed, _stoppedByUser;
    BOOL _restarting;
    NSInteger _restartAttempts;
}

- (instancetype)initWithPort:(uint16_t)port {
    if (!(self = [super init])) return nil;
    _requestedPort = port;
    _actualPort = port;
    _queue = dispatch_queue_create("spotifyglass.webplayer.listener", DISPATCH_QUEUE_SERIAL);
    _connections = [NSMutableSet set];
    return self;
}

- (void)removeConnection:(SGWebPlayerHTTPConnection *)connection {
    if (connection) [_connections removeObject:connection];
}

- (uint16_t)port {
    return _requestedPort ? _requestedPort : _actualPort;
}

- (BOOL)isListening {
    return _listening;
}

- (BOOL)hasFailed {
    return _failed;
}

- (BOOL)isStoppedByUser {
    return _stoppedByUser;
}

- (void)cancelCurrentListener {
    if (!_listener) return;
    nw_listener_set_new_connection_handler(_listener, nil);
    nw_listener_set_state_changed_handler(_listener, nil);
    nw_listener_cancel(_listener);
    _listener = nil;
}

- (void)stopListenerNotifyingUser:(BOOL)userStop {
    _generation++;
    _restarting = NO;
    _restartAttempts = 0;
    for (SGWebPlayerHTTPConnection *handler in [_connections copy]) [handler close];
    [_connections removeAllObjects];
    [self cancelCurrentListener];
    BOOL wasListening = _listening;
    _listening = NO;
    _failed = NO;
    _stoppedByUser = userStop ? wasListening : NO;
    _actualPort = _requestedPort;
    if (userStop && wasListening && self.stateChanged) self.stateChanged();
}

- (BOOL)restart {
    // Cancelling a listener releases its port asynchronously. Retry a failed re-bind a few times
    // in the background without reporting a user stop or a transient failure to the runtime.
    [self stopListenerNotifyingUser:NO];
    _restarting = YES;
    _restartAttempts = 0;
    return [self startListener];
}

- (BOOL)start {
    [self stop];
    return [self startListener];
}

- (BOOL)startListener {
    _generation++;
    NSUInteger generation = _generation;
    _failed = NO;
    _stoppedByUser = NO;
    nw_parameters_t parameters = nw_parameters_create_secure_tcp(NW_PARAMETERS_DISABLE_PROTOCOL, NW_PARAMETERS_DEFAULT_CONFIGURATION);
    NSString *portString = [NSString stringWithFormat:@"%u", (unsigned)_requestedPort];
    nw_listener_t listener = nw_listener_create_with_port(portString.UTF8String, parameters);
    if (!listener) {
        _failed = YES;
        SGLog(@"web player: could not create listener on port %u", (unsigned)_requestedPort);
        if (self.stateChanged) self.stateChanged();
        return NO;
    }
    _listener = listener;
    nw_listener_set_queue(listener, _queue);
    __weak typeof(self) weakSelf = self;
    nw_listener_set_new_connection_handler(listener, ^(nw_connection_t connection) {
        dispatch_async(dispatch_get_main_queue(), ^{
            SGWebPlayerHTTPServer *strong = weakSelf;
            if (!strong || strong->_generation != generation) {
                nw_connection_cancel(connection);
                return;
            }
            if (strong->_connections.count >= kSGWebPlayerMaxConnections) {
                nw_connection_cancel(connection);
                return;
            }
            SGWebPlayerHTTPConnection *handler = [[SGWebPlayerHTTPConnection alloc] initWithConnection:connection server:strong];
            __weak SGWebPlayerHTTPServer *weakServer = strong;
            handler.onClose = ^(SGWebPlayerHTTPConnection *closed) {
                [weakServer removeConnection:closed];
            };
            [strong->_connections addObject:handler];
            [handler begin];
        });
    });
    nw_listener_set_state_changed_handler(listener, ^(nw_listener_state_t state, nw_error_t error) {
        uint16_t boundPort = state == nw_listener_state_ready ? nw_listener_get_port(listener) : 0;
        dispatch_async(dispatch_get_main_queue(), ^{
            SGWebPlayerHTTPServer *strong = weakSelf;
            if (!strong || strong->_generation != generation) return;
            BOOL changed = NO;
            if (state == nw_listener_state_ready) {
                if (boundPort) strong->_actualPort = boundPort;
                strong->_listening = YES;
                strong->_failed = NO;
                strong->_restarting = NO;
                strong->_restartAttempts = 0;
                changed = YES;
            } else if (state == nw_listener_state_failed) {
                if (strong->_restarting) {
                    strong->_listening = NO;
                    [strong cancelCurrentListener];
                    if (strong->_restartAttempts < 5) {
                        strong->_restartAttempts++;
                        SGLog(@"web player: listener restart retry %ld", (long)strong->_restartAttempts);
                        NSUInteger retryGeneration = strong->_generation;
                        __weak typeof(strong) weakRetry = strong;
                        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.15 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                            SGWebPlayerHTTPServer *retry = weakRetry;
                            if (!retry || !retry->_restarting || retry->_generation != retryGeneration) return;
                            [retry startListener];
                        });
                        return;
                    }
                    strong->_restarting = NO;
                    strong->_restartAttempts = 0;
                }
                changed = strong->_listening || !strong->_failed;
                strong->_listening = NO;
                strong->_failed = YES;
                if (error) SGLog(@"web player: listener failed: %@", error);
            } else if (state == nw_listener_state_waiting) {
                changed = strong->_listening;
                strong->_listening = NO;
                strong->_failed = NO;
            } else if (state == nw_listener_state_cancelled) {
                changed = strong->_listening;
                strong->_listening = NO;
            }
            if (changed && strong.stateChanged) strong.stateChanged();
        });
    });
    nw_listener_start(listener);
    return YES;
}

- (void)stop {
    [self stopListenerNotifyingUser:YES];
}

@end
