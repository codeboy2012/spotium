// Per-song speed, pitch and reverb memory (roadmap requirement CH-MP-06, independent Spotium implementation).
// The per-output half lives in AudioEffectsOutputs.{h,m}; this store keeps the values a track had
// when it was last left, so returning to the track restores its own speed, pitch and reverb.
// Foundation only so the host harness can test the store without UIKit or Spotify.
#import <Foundation/Foundation.h>

#define SGKeyPerSongAudio @"spotifyglass.audio.perSong.enabled"
#define SGKeyPerSongAudioTable @"spotifyglass.audio.perSong"
#define SGPerSongAudioMaxEntries 500

// On by default; the Audio effects page has a switch for it.
BOOL SGPerSongAudioEnabled(void);
void SGSetPerSongAudioEnabled(BOOL on);

// A stored snapshot with speed, pitch, reverbOn and reverbAmount keys, or nil when none exists.
NSDictionary<NSString *, NSNumber *> *SGPerSongAudioSnapshot(NSString *uri);
// Stores clamped values for a non-empty track URI. The oldest stored entry (by last store/update order) is pruned above the cap.
void SGPerSongAudioStore(NSString *uri, double speed, float pitch, BOOL reverbOn, double reverbAmount);
NSUInteger SGPerSongAudioCount(void);
void SGPerSongAudioForget(NSString *uri);
void SGPerSongAudioForgetAll(void);
