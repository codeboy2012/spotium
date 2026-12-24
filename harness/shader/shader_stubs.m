// Shader harness stand-ins for the existing lyrics pipeline. The real SGShaderLyrics adapter is
// compiled and exercised; only the Spotify-facing lyric getters are replaced with deterministic
// sample lines so progress and word timing can be checked without the Spotify app.
#import <UIKit/UIKit.h>
#import "Shared/Lyrics/Lyrics.h"

@implementation SGKaraokeWord
@end
@implementation SGKaraokeLine
@end

static NSString *sg_stubTrack;
static NSArray<SGKaraokeLine *> *sg_stubLines;
static NSInteger sg_stubPosition;
static NSInteger sg_stubDelay;

void SGShaderHarnessSetLyrics(NSString *track, NSArray<SGKaraokeLine *> *lines, NSInteger positionMs, NSInteger delayMs) {
    sg_stubTrack = [track copy];
    sg_stubLines = [lines copy];
    sg_stubPosition = positionMs;
    sg_stubDelay = delayMs;
}

NSString *SGKaraokePlayingTrack(void) { return sg_stubTrack; }
NSArray<SGKaraokeLine *> *SGKaraokeLinesForTrack(NSString *trackID) {
    return sg_stubTrack && [trackID isEqualToString:sg_stubTrack] ? sg_stubLines : nil;
}
NSInteger SGKaraokePositionMs(void) { return sg_stubPosition; }
NSInteger SGKaraokeDelayMs(void) { return sg_stubDelay; }

NSInteger SGKaraokeLeadLine(NSArray<SGKaraokeLine *> *lines, NSInteger ms) {
    NSInteger last = -1;
    while (last + 1 < (NSInteger)lines.count && lines[(NSUInteger)last + 1].start <= ms) last++;
    for (NSInteger i = 0; i < last; i++) {
        SGKaraokeLine *line = lines[(NSUInteger)i];
        NSInteger end = line.backing ? MAX(line.end, line.backing.end) : line.end;
        if (end > ms) return i;
    }
    return last;
}
