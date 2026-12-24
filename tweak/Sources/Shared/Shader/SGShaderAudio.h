// Audio analysis for shaders. Real audio data comes from the existing authorized RemoteIO render
// notify in Shared/Haptics/MusicHaptics.x, which already receives Spotify's own output samples
// (mono-mixed on the render thread). This is an approximation of level, bass, treble and beat, not
// Spotify's internal beat grid, and it never touches playback or allocates on the render thread.
#import <Foundation/Foundation.h>
#import <stdint.h>
#import "Shared/Shader/SGShaderTypes.h"

#ifdef __cplusplus
extern "C" {
#endif

typedef struct {
    float level;      // smoothed RMS level, 0..1
    float bass;       // smoothed low band (< ~140 Hz), 0..1
    float treble;     // smoothed high band (> ~2.5 kHz), 0..1
    float beat;       // transient envelope, 0..1 (decays after a low-band onset)
    float energy;     // slower overall energy, 0..1
    float bassRaw;    // unsmoothed low band for the current buffer, 0..1
    uint64_t hostTime; // mach_absolute_time of the last real audio buffer
} SGShaderAudioSnapshot;

// Reference count of active shader views that need audio. MusicHaptics.x checks this before its
// haptics-only gate, so shader audio works with Music Haptics switched off.
void SGShaderAudioRetainWanted(void);
void SGShaderAudioReleaseWanted(void);
BOOL SGShaderAudioWanted(void);

// Render-thread feed of mono float samples in -1..1. Lock-free and allocation-free. Safe to call
// for every render buffer; it ignores invalid sizes and resets its filters when the rate changes.
void SGShaderAudioFeed(const float *mono, uint32_t frames, double sampleRate);
// Feed silence without reading an audio buffer (e.g. the render callback reported silence).
void SGShaderAudioFeedSilence(uint32_t frames, double sampleRate);

// Reads the latest snapshot and applies idle decay to `values` on the consumer side. `dt` is the
// time since the caller's last call, in seconds. If no fresh buffer arrived for a while, the values
// fall toward zero so a paused player settles calmly.
SGShaderAudioSnapshot SGShaderAudioReadDecayed(SGShaderAudioSnapshot previous, double dt, uint64_t now);

// Clears filters and snapshot; used by tests and when a shader view starts fresh.
void SGShaderAudioReset(void);

#ifdef __cplusplus
}
#endif
