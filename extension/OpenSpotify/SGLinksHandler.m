// Native half of the Safari web extension. All routing is done by content.js; no native messaging
// or network access is needed, so every request completes with no items.
#import <Foundation/Foundation.h>
#import <SafariServices/SafariServices.h>

@interface SGLinksHandler : NSObject <NSExtensionRequestHandling>
@end

@implementation SGLinksHandler

- (void)beginRequestWithExtensionContext:(NSExtensionContext *)context {
    [context completeRequestReturningItems:@[] completionHandler:nil];
}

@end
