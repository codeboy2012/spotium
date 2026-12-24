// A small HTTP/1.1 server on Network.framework for Web Player. Routes are supplied as blocks, so
// the server knows nothing about the player or the page:
//   GET  /              pageHandler() -> HTML
//   GET  /state         stateHandler() -> JSON
//   GET  /artwork?v=    artworkHandler(token) -> {data, contentType}, or nil for 404
//   POST /control       controlHandler(action, value) -> {ok, error?, status?}
// All blocks and properties are used on the main thread. Connections are handled one request each
// and closed after the response.
#import <Foundation/Foundation.h>

@interface SGWebPlayerHTTPServer : NSObject
// Requested port; 0 asks the system for a free one. After listening begins, `port` returns the actual port.
@property (nonatomic, readonly) uint16_t port;
@property (nonatomic, readonly, getter=isListening) BOOL listening;
@property (nonatomic, readonly, getter=hasFailed) BOOL failed;
// YES after stop was called while the listener was up (distinct from a transient waiting state).
@property (nonatomic, readonly, getter=isStoppedByUser) BOOL stoppedByUser;
@property (nonatomic, copy) NSString *(^pageHandler)(void);
@property (nonatomic, copy) NSData *(^stateHandler)(void);
@property (nonatomic, copy) NSDictionary *(^artworkHandler)(NSString *token);
@property (nonatomic, copy) NSDictionary *(^controlHandler)(NSString *action, id value);
// When non-empty, loopback requests (the Quick Tunnel proxy) to /state, /artwork and /control
// must send X-Spotium-Key with this value. The page at / stays readable so its script can read
// the key from the URL fragment and send it in the header. LAN clients keep their existing access.
@property (nonatomic, copy) NSString *accessKey;
// Called on the main thread when listening, failed or the bound port changes.
@property (nonatomic, copy) void (^stateChanged)(void);

- (instancetype)initWithPort:(uint16_t)port;
// Starts listening; replaces any previous listener. Returns NO if a listener could not be made.
- (BOOL)start;
// Replaces the listener without reporting a user stop. Used by foreground recovery when a
// suspended listener appears up but does not answer its loopback check.
- (BOOL)restart;
- (void)stop;
@end
