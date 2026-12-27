// The line being sung in place of the artist in the system's now playing: lock screen, Dynamic Island,
// Control Center, CarPlay. There is a Live Activity for it too (Shared/LiveActivity). The
// lines and the clock come from Karaoke.
#import <Foundation/Foundation.h>

#define SGKeyLockScreenLyrics @"spotifyglass.lockScreenLyrics"

// Re-reads the lock-screen keys at once, from any thread: refreshes the shown line or puts Spotify's
// own now-playing info back when the switch was turned off.
void SGLockScreenLyricsSettingsChanged(void);
