// Hides Spotify's "Switch to video" chip on the player under either look, and restores it when the
// switch is turned off on a later layout pass. Only views this helper hid are marked and restored.
#import <UIKit/UIKit.h>

#define SGKeyHideSwitchToVideo @"spotifyglass.hide.switchToVideo"

// Returns YES when it hid or restored at least one view.
BOOL SGApplyHideSwitchToVideo(UIView *root, BOOL hide);
