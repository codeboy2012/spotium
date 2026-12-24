#import "Shared/Shader/SGShaderLyrics.h"
#import "Shared/Lyrics/Lyrics.h"

static float clamp01(double value) {
    if (!isfinite(value)) return 0;
    return (float)(value < 0 ? 0 : (value > 1 ? 1 : value));
}

static float progressBetween(double position, double start, double end) {
    if (end <= start) return 0;
    return clamp01((position - start) / (end - start));
}

SGShaderLyricSnapshot SGShaderLyricsProgress(NSArray<SGKaraokeLine *> *lines, NSInteger lineIndex, NSInteger positionMs) {
    SGShaderLyricSnapshot snapshot = {0};
    snapshot.lineIndex = -1;
    snapshot.lineCount = (NSInteger)lines.count;
    snapshot.positionMs = positionMs;
    if (![lines isKindOfClass:NSArray.class] || lines.count == 0) return snapshot;
    snapshot.available = YES;
    if (lineIndex < 0 || lineIndex >= (NSInteger)lines.count) {
        // Before the first line (or after a bad index): stay available but at rest.
        snapshot.lineProgress = 0;
        snapshot.wordProgress = 0;
        return snapshot;
    }
    SGKaraokeLine *line = lines[(NSUInteger)lineIndex];
    snapshot.lineIndex = lineIndex;
    snapshot.lineStartMs = line.start;
    snapshot.lineEndMs = line.end;
    snapshot.lineProgress = progressBetween(positionMs, line.start, line.end);

    // Words come from the existing lyrics pipeline with their own timing when the source gave it;
    // otherwise the line's progress is the only timing we use. Never invent word boundaries here.
    SGKaraokeWord *currentWord = nil;
    if ([line.words isKindOfClass:NSArray.class] && line.words.count) {
        for (SGKaraokeWord *word in line.words) {
            if (word.end <= word.start) continue;
            if (positionMs >= word.start) {
                currentWord = word;
                if (positionMs < word.end) break;
            }
        }
    }
    if (currentWord && currentWord.end > currentWord.start) {
        snapshot.hasWords = YES;
        snapshot.wordProgress = progressBetween(positionMs, currentWord.start, currentWord.end);
    } else {
        snapshot.wordProgress = snapshot.lineProgress;
    }
    return snapshot;
}

SGShaderLyricSnapshot SGShaderLyricsRead(void) {
    SGShaderLyricSnapshot none = {0};
    none.lineIndex = -1;
    NSString *track = SGKaraokePlayingTrack();
    if (track.length == 0) return none;
    NSInteger position = SGKaraokePositionMs();
    if (position < 0) return none;
    NSArray<SGKaraokeLine *> *lines = SGKaraokeLinesForTrack(track);
    if (![lines isKindOfClass:NSArray.class] || lines.count == 0) return none;
    NSInteger adjusted = position - SGKaraokeDelayMs();
    NSInteger index = SGKaraokeLeadLine(lines, adjusted);
    return SGShaderLyricsProgress(lines, index, adjusted);
}
