// Fade under the tab bar (CH-MI-06): a dark gradient underlay behind the system tab bar so content
// scrolling behind it fades out. It sits inside Spotify's own tab bar view below the system bar and
// never takes touches. Off by default.
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface SGRTabBarFadeView : UIView
@end

// Syncs the fade underlay on `stockBar` from `enabled`. `host` is the system-bar host view inside
// `stockBar`; the fade covers its frame when laid out, otherwise `stockBar.bounds`.
void SGRSyncTabBarFade(UIView *stockBar, BOOL enabled, UIView * _Nullable host);

NS_ASSUME_NONNULL_END
