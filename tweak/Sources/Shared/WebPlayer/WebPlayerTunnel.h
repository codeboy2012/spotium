// The Cloudflare Quick Tunnel behind Web Player's optional public link. It starts the on-device
// Rust engine, keeps a random per-session access key, validates the public URL over the edge before
// reporting Active, follows backgrounds, reconnects and turns unrecoverable failures into an
// Unavailable state. Main thread.
#import <Foundation/Foundation.h>

typedef NS_ENUM(NSInteger, SGWebPlayerTunnelState) {
    SGWebPlayerTunnelStateOff = 0,          // Stopped (no engine, no key)
    SGWebPlayerTunnelStateStarting,
    SGWebPlayerTunnelStateActive,           // Connected and verified with the session key
    SGWebPlayerTunnelStateReconnecting,
    SGWebPlayerTunnelStateBackgrounded,     // App is in the background; not verified Active
    SGWebPlayerTunnelStateStopping,
    SGWebPlayerTunnelStateUnavailable,
};

@interface SGWebPlayerTunnel : NSObject
@property (nonatomic, readonly) SGWebPlayerTunnelState state;
@property (nonatomic, readonly, copy) NSString *baseURL;    // https://<name>.trycloudflare.com while known
@property (nonatomic, readonly, copy) NSString *publicURL;  // baseURL + /#k=<accessKey> only while Active
@property (nonatomic, readonly, copy) NSString *accessKey;  // non-empty while the engine may be reachable
@property (nonatomic, readonly, copy) NSString *errorMessage;
// Called on the main thread when state, URL, key or error changes.
@property (nonatomic, copy) void (^onChange)(void);
// Called on the main thread when the key is made or cleared, before requests can reach the server.
@property (nonatomic, copy) void (^onAccessKeyChanged)(NSString *key);
// Test seam: returns nil when the public URL reaches /state with the key, or a short safe reason.
@property (nonatomic, copy) void (^healthCheck)(NSString *baseURL, NSString *accessKey, void (^done)(NSString *error));
@property (nonatomic) NSInteger healthAttempts;
@property (nonatomic) NSTimeInterval healthRetryDelay;
@property (nonatomic) NSInteger resumeAttempts;
@property (nonatomic) NSTimeInterval resumeRetryDelay;

- (instancetype)initWithPort:(uint16_t)port;
- (NSString *)statusText;
// Returns NO only when a start could not be requested.
- (BOOL)start;
- (void)stop;
// Turns a running or starting tunnel off and reports this reason as Unavailable.
- (void)abortWithMessage:(NSString *)message;
// Call from UIApplicationDidEnterBackgroundNotification. Keeps the engine only while iOS lets
// the process run, hides the URL from Active, and never claims the route is healthy.
- (void)handleBackground;
// Call from the background task expiration handler: records that iOS may suspend the process.
- (void)handleBackgroundExpired;
// Call after returning to the foreground and after the local HTTP server is ready. Revalidates
// the existing route and replaces the tunnel with a new key and URL if it is dead.
- (void)handleForeground;
// Call after a network path change becomes usable again.
- (void)handlePathChange;
// Call when the network path stops being satisfied.
- (void)handlePathUnavailable;
@end
