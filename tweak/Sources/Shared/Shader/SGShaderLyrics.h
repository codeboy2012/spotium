// Lyric-awareness adapter. It reads the existing lyrics pipeline (Shared/Lyrics: playing track,
// cached timed lines, player position, lyric delay, lead line) and exposes only normalized
// progress to the renderer. It does not fetch lyrics, guess timing, or duplicate the lyrics view.
#import <Foundation/Foundation.h>
#import "Shared/Shader/SGShaderTypes.h"

@class SGKaraokeLine;

#ifdef __cplusplus
extern "C" {
#endif

typedef struct {
    BOOL available;          // timed lines exist for the playing track
    float lineProgress;      // 0..1 through the current line, clamped
    float wordProgress;      // 0..1 through the current word (falls back to the line)
    float lineEnergy;        // 0..1 envelope: 1 at a line change, decays in the view
    NSInteger lineIndex;     // lead line index; -1 before the first line
    NSInteger lineCount;
    NSInteger positionMs;    // adjusted position used for progress
    NSInteger lineStartMs;
    NSInteger lineEndMs;
    BOOL hasWords;           // current line has timed words from the source/estimator
} SGShaderLyricSnapshot;

// Pure progress math over lines the existing lyrics subsystem supplied. Exposed for tests.
SGShaderLyricSnapshot SGShaderLyricsProgress(NSArray<SGKaraokeLine *> *lines, NSInteger lineIndex, NSInteger positionMs);

// Reads live state through SGKaraokePlayingTrack, SGKaraokeLinesForTrack, SGKaraokePositionMs,
// SGKaraokeDelayMs and SGKaraokeLeadLine. Returns a zero snapshot when nothing is available.
SGShaderLyricSnapshot SGShaderLyricsRead(void);

#ifdef __cplusplus
}
#endif
