// Game Mode: asks Spotify's audio session to mix with other apps instead of automatically ducking
// them, when iOS permits it. Off unless switched on (SGKeyGameMode). It cannot override another
// app's exclusive audio session or iOS routing decisions. Pure helper exposed for host checks.
#import <AVFoundation/AVFoundation.h>

#define SGKeyGameMode @"spotifyglass.gamemode"

// The category options Spotify should request: when enabled, MixWithOthers is set and DuckOthers
// is cleared; every other option is left as it was. When disabled, options are unchanged.
AVAudioSessionCategoryOptions SGGameModeAdjustedOptions(BOOL enabled, AVAudioSessionCategoryOptions options);
// Re-applies the stored session category after the switch changes. Main thread; safe from any queue.
void SGGameModeSettingsChanged(void);
