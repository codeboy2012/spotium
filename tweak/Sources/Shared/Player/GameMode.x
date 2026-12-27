// Game Mode hooks: wraps Spotify's AVAudioSession category requests with MixWithOthers while
// SGKeyGameMode is on (off by default), and re-applies the stored category when the switch changes.
// Spotium only changes Spotify's own audio-session request; iOS can still let a game take exclusive
// audio focus or interrupt playback. Clean-room implementation from observed behavior.
#import <AVFoundation/AVFoundation.h>
#import "Core/SGCore.h"
#import "GameMode.h"

static BOOL sgGameModeApplying;
static BOOL sgGameModeHasSession;
static AVAudioSessionCategory sgGameModeCategory;
static AVAudioSessionMode sgGameModeMode;
static AVAudioSessionCategoryOptions sgGameModeOriginalOptions;

static BOOL SGGameModeSwitchOn(void) {
    return SGFlag(SGKeyGameMode, NO);
}

static void SGGameModeReapplyStoredSession(void) {
    if (!sgGameModeHasSession) return;
    AVAudioSession *session = AVAudioSession.sharedInstance;
    sgGameModeApplying = YES;
    [session setCategory:sgGameModeCategory
                    mode:sgGameModeMode
                 options:SGGameModeAdjustedOptions(SGGameModeSwitchOn(), sgGameModeOriginalOptions)
                   error:nil];
    sgGameModeApplying = NO;
}

void SGGameModeSettingsChanged(void) {
    if (SGDesignedForIPadOnMac()) return;
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ SGGameModeSettingsChanged(); });
        return;
    }
    SGGameModeReapplyStoredSession();
}

%hook AVAudioSession
- (BOOL)setCategory:(AVAudioSessionCategory)category
               mode:(AVAudioSessionMode)mode
            options:(AVAudioSessionCategoryOptions)options
              error:(NSError **)outError {
    if (!sgGameModeApplying) {
        sgGameModeCategory = category;
        sgGameModeMode = mode;
        sgGameModeOriginalOptions = options;
        sgGameModeHasSession = YES;
    }
    return %orig(category, mode, SGGameModeAdjustedOptions(SGGameModeSwitchOn(), options), outError);
}

- (BOOL)setCategory:(AVAudioSessionCategory)category
        withOptions:(AVAudioSessionCategoryOptions)options
              error:(NSError **)outError {
    if (!sgGameModeApplying) {
        sgGameModeCategory = category;
        sgGameModeMode = self.mode;
        sgGameModeOriginalOptions = options;
        sgGameModeHasSession = YES;
    }
    return %orig(category, SGGameModeAdjustedOptions(SGGameModeSwitchOn(), options), outError);
}
%end

%ctor {
    if (SGDesignedForIPadOnMac()) {
        SGLog(@"game mode: unavailable on Mac");
        return;
    }
    %init;
    SGLog(@"game mode: audio-session mixing hook ready");
}
