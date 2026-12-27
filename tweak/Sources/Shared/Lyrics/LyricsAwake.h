// Keeps the screen awake while lyrics are open and a song is playing. The hold is released when
// the lyrics close, the track pauses or the app leaves the foreground; no timer or per-frame work
// is used. On by default (Lyrics > Keep screen on), matching Vitrine's keep-screen-on behavior.
#import <UIKit/UIKit.h>

#define SGKeyLyricsKeepAwake @"spotifyglass.lyrics.keepAwake"

// Pure decision rule, also used by the Phase 14 helper checks.
BOOL SGLyricsAwakeWanted(BOOL enabled, BOOL visible, BOOL playing, BOOL active);
// Adds or removes a lyrics surface (a full-screen page, the in-player overlay or the landscape
// window) as an idle-timer owner. Main thread; owners are held weakly and need no balancing call
// after deallocation.
void SGLyricsAwakeSetOwner(id owner, BOOL open);
// Re-reads the setting, player state, owners and foreground state and applies the idle timer.
void SGLyricsAwakeRefresh(void);
