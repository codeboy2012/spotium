// Artist under the title (CH-MI-06): the now playing bar's own title and subtitle stay owned by
// Spotify. This helper adds one non-interactive secondary label under the title when enabled, and
// moves the title a few points with a transform so Auto Layout keeps its position. It never
// duplicates an artist label Spotify already shows and it excludes its own overlay from label scans.
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

// The title label for `card`: an exact match for `titleText` when one is given; otherwise, only
// when there is exactly one wide non-overlay label that is not the artist label. The overlay is
// always excluded.
UILabel * _Nullable SGRMiniArtistTitleLabel(UIView *card, NSString * _Nullable titleText, NSString * _Nullable artistName);

// Applies or clears the artist line. Safe to call repeatedly on every layout pass or track change.
// `artistColor` is the secondary text colour (SGRSecondary() in the tweak).
void SGRApplyMiniArtistOverlay(UIView *card, BOOL enabled, NSString * _Nullable titleText,
                               NSString * _Nullable artistName, UIColor * _Nullable artistColor);

NS_ASSUME_NONNULL_END
