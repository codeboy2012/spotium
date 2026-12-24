// AI content markers (Phase 7; feature CH-DA-07).
// Maps Spotium's two switches to Spotify's own remote-config flags for AI artist labels. Spotify's
// creator page and search rows read these flags. Foundation only so the Mac harness
// (harness/phase7) builds the mapper as the tweak does.
#import <Foundation/Foundation.h>

// "AI badge": mark artists Spotify labels as AI artists.
#define SGKeyAIBadge @"spotifyglass.ai.artistBadge"
// "Include likely AI": also mark artists Spotify believes are probably AI. Only consulted while
// SGKeyAIBadge is on, so the second switch can never show badges with the first one off.
#define SGKeyAILikely @"spotifyglass.ai.likelyBadge"

// Every Spotify flag this module can force, whether or not it is on now.
NSArray<NSString *> *SGAIContentAllFlags(void);
// The flag values to force for the two switches: @YES for the flags that are on. Flags not in the
// dictionary are left to Spotify.
NSDictionary<NSString *, NSNumber *> *SGAIContentFlagsFor(BOOL badge, BOOL likely);
