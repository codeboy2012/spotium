// Internal wiring shared by Web Player's runtime, HTTP server, settings page and the compiled page.
#import <UIKit/UIKit.h>
#import "WebPlayer.h"
#import "WebPlayerModel.h"
#import "WebPlayerHTTP.h"
#import "WebPlayerTunnel.h"

// The original browser page, compiled in from WebPlayerPage.html.
NSString *SGWebPlayerHTMLPage(void);

@interface SGWebPlayerRuntime : NSObject
+ (instancetype)shared;
@property (nonatomic, readonly) SGWebPlayerModel *model;
@property (nonatomic, readonly) SGWebPlayerHTTPServer *server;
@property (nonatomic, readonly) SGWebPlayerTunnel *tunnel;
@property (nonatomic, readonly, getter=isActive) BOOL active;
// Test seams for the background task assertion. Defaults call UIApplication.
@property (nonatomic, copy) UIBackgroundTaskIdentifier (^backgroundTaskBegin)(NSString *name, void (^expiration)(void));
@property (nonatomic, copy) void (^backgroundTaskEnd)(UIBackgroundTaskIdentifier task);
- (void)applyEnabled:(BOOL)on;
- (void)applyTunnelEnabled:(BOOL)on;
- (void)startIfEnabled;
- (NSString *)tunnelStatusText;
- (NSString *)publicURLString;
- (BOOL)tunnelIsActive;
- (BOOL)tunnelStatusVisible;
- (void)handleForeground;
- (NSString *)joinURLString;
- (NSString *)statusText;
- (NSData *)stateData;
- (NSDictionary *)artworkForToken:(NSString *)token;
- (NSDictionary *)performControl:(NSString *)action value:(id)value;
@end
