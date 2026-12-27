// Hold the left or right side of the player cover to play at 2x until the finger lifts. The
// previous speed is restored on release, cancellation, or when the app leaves the foreground.
// Optional and off by default.
#import <UIKit/UIKit.h>

#define SGKeyHoldSpeed @"spotifyglass.player.holdSpeed"

typedef NS_ENUM(NSInteger, SGHoldSpeedZone) {
    SGHoldSpeedZoneNone = 0,
    SGHoldSpeedZoneLeft,
    SGHoldSpeedZoneRight,
};

// The hold zone for a point in a host of `size`: the outer 30% on either side.
SGHoldSpeedZone SGHoldSpeedZoneAt(CGPoint point, CGSize size);
// Adds one long-press recognizer to the player artwork host (idempotent per host).
void SGHoldSpeedAttach(UIView *host);
// Restores the speed saved before the hold, if one is active.
void SGHoldSpeedCancel(void);
