// Commands sent to Spotify's player on behalf of features of the mod (Web Player, Local Files).
// The player itself is found by PlayerState.x; every private selector is looked up at call time
// and checked, so a Spotify build without it fails quietly instead of taking the app down.
#import <Foundation/Foundation.h>

// Starts playing `uri` as Spotify's current context: a track, playlist, album or local file URI.
// Returns YES when the command was sent; the player reports the result through PlayerState.
BOOL SGPlayerPlayURI(NSString *uri);

// Remote transport controls for the second-screen Web Player. They act on the phone's own
// player, never on the browser; YES means the command was sent.
BOOL SGPlayerTogglePlayPause(void);
BOOL SGPlayerSkipToNext(void);
BOOL SGPlayerSkipToPrevious(void);
BOOL SGPlayerSeekTo(double seconds);
BOOL SGPlayerSetShuffle(BOOL on);
// mode is "off", "context" or "track".
BOOL SGPlayerSetRepeatMode(NSString *mode);
// Which remote controls the phone's player answers to. Keys: supported, toggle, previous, next,
// seek, shuffle and repeat. Shared by the Web Player runtime and its settings/tests.
NSDictionary<NSString *, NSNumber *> *SGPlayerControlCapabilities(void);
