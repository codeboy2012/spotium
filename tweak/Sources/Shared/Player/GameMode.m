// Game Mode pure helper, clean-room implementation for Spotium.
#import "GameMode.h"

AVAudioSessionCategoryOptions SGGameModeAdjustedOptions(BOOL enabled, AVAudioSessionCategoryOptions options) {
    if (!enabled) return options;
    return (options | AVAudioSessionCategoryOptionMixWithOthers) & ~AVAudioSessionCategoryOptionDuckOthers;
}
