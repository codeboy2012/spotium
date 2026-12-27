#import <objc/runtime.h>
#import "Core/SGCore.h"
#import "HoldSpeed.h"
#import "SpeedPitch.h"

static const double kSGHoldSpeedRate = 2.0;
static char kSGHoldRecognizerKey;

@interface SGHoldSpeedTarget : NSObject <UIGestureRecognizerDelegate>
@property (nonatomic) BOOL active;
@property (nonatomic) double previousSpeed;
- (void)handlePress:(UILongPressGestureRecognizer *)press;
- (void)restore;
@end

@implementation SGHoldSpeedTarget

+ (instancetype)shared {
    static SGHoldSpeedTarget *shared;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ shared = [SGHoldSpeedTarget new]; });
    return shared;
}

- (instancetype)init {
    if (!(self = [super init])) return nil;
    for (NSString *name in @[UIApplicationWillResignActiveNotification,
                             UIApplicationDidEnterBackgroundNotification]) {
        [NSNotificationCenter.defaultCenter addObserverForName:name object:nil queue:NSOperationQueue.mainQueue
                                                     usingBlock:^(NSNotification *note) {
            [[SGHoldSpeedTarget shared] restore];
        }];
    }
    return self;
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer
shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)other {
    return YES;
}

- (void)handlePress:(UILongPressGestureRecognizer *)press {
    if (press.state == UIGestureRecognizerStateBegan) {
        if (self.active || !SGFlag(SGKeyHoldSpeed, NO)) return;
        UIView *host = press.view;
        if (!host) return;
        SGHoldSpeedZone zone = SGHoldSpeedZoneAt([press locationInView:host], host.bounds.size);
        if (zone == SGHoldSpeedZoneNone || !SGPlayerSpeedAllowed()) return;
        self.previousSpeed = SGPlayerSpeed();
        self.active = YES;
        SGSetPlayerSpeed(kSGHoldSpeedRate);
    } else if (press.state == UIGestureRecognizerStateEnded ||
               press.state == UIGestureRecognizerStateCancelled ||
               press.state == UIGestureRecognizerStateFailed) {
        [self restore];
    }
}

- (void)restore {
    if (!self.active) return;
    self.active = NO;
    SGSetPlayerSpeed(self.previousSpeed);
}

@end

SGHoldSpeedZone SGHoldSpeedZoneAt(CGPoint point, CGSize size) {
    if (!(size.width > 0) || !(size.height > 0)) return SGHoldSpeedZoneNone;
    if (point.x < 0 || point.x > size.width || point.y < 0 || point.y > size.height) return SGHoldSpeedZoneNone;
    if (point.x <= size.width * 0.30) return SGHoldSpeedZoneLeft;
    if (point.x >= size.width * 0.70) return SGHoldSpeedZoneRight;
    return SGHoldSpeedZoneNone;
}

void SGHoldSpeedAttach(UIView *host) {
    if (!host || objc_getAssociatedObject(host, &kSGHoldRecognizerKey)) return;
    SGHoldSpeedTarget *target = [SGHoldSpeedTarget shared];
    UILongPressGestureRecognizer *press = [[UILongPressGestureRecognizer alloc] initWithTarget:target
                                                                                          action:@selector(handlePress:)];
    press.minimumPressDuration = 0.35;
    press.allowableMovement = 24;
    press.cancelsTouchesInView = NO;
    press.delegate = target;
    [host addGestureRecognizer:press];
    objc_setAssociatedObject(host, &kSGHoldRecognizerKey, press, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

void SGHoldSpeedCancel(void) {
    [[SGHoldSpeedTarget shared] restore];
}
