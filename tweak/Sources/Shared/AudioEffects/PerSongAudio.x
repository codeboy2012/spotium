// Connects the per-song store to the player. The watcher saves the current track's speed, pitch
// and reverb when the track changes (and when the app goes to the background or is terminated),
// then restores the next track's own snapshot when it has one. A track never played before keeps
// the current settings, so the global Audio effects configuration is not overwritten.
//
// Threading: the player state observer is delivered on the main thread (PlayerState.h); the
// NSUserDefaults store is main-thread only here as well.
#import "Core/SGCore.h"
#import "Shared/Player/PlayerState.h"
#import "Shared/Player/SpeedPitch.h"
#import "AudioEffects.h"
#import "PerSongAudio.h"

@interface SGPerSongAudioWatcher : NSObject <SGPlayerStateObserver>
@end

@implementation SGPerSongAudioWatcher {
    NSString *_uri;
    NSDictionary<NSString *, NSNumber *> *_pending;
    BOOL _appliedSpeed, _appliedPitch, _appliedReverb;
}

- (void)captureCurrent {
    if (!SGPerSongAudioEnabled() || !_uri.length) return;
    SGPerSongAudioStore(_uri, SGPlayerSpeed(), SGPlayerPitch(),
                        SGDSPSwitch(SGKeyDSPReverb), SGDSPNumber(SGKeyDSPReverbAmount),
                        (NSInteger)lround(SGDSPNumber(SGKeyDSPReverbPreset)));
}

- (void)applyPending {
    if (!_pending) return;
    if (!_appliedReverb) {
        BOOL on = [_pending[@"reverbOn"] boolValue];
        double amount = [_pending[@"reverbAmount"] doubleValue];
        SGDSPSetReverbRestore(on, amount);
        NSNumber *preset = _pending[@"reverbPreset"];
        // Legacy snapshots have no room preset; restoring them leaves the current room alone.
        if ([preset isKindOfClass:NSNumber.class]) SGDSPSetReverbPresetRestore(preset.integerValue);
        _appliedReverb = YES;
    }
    if (!_appliedPitch && SGPlayerPitchAvailable()) {
        SGSetPlayerPitch((float)[_pending[@"pitch"] doubleValue]);
        _appliedPitch = YES;
    }
    if (!_appliedSpeed && SGPlayerSpeedAllowed()) {
        SGSetPlayerSpeed([_pending[@"speed"] doubleValue]);
        _appliedSpeed = YES;
    }
    if (_appliedReverb && _appliedPitch && _appliedSpeed) _pending = nil;
}

- (void)beginTrack:(NSString *)uri {
    _uri = [uri copy];
    _pending = SGPerSongAudioEnabled() ? SGPerSongAudioSnapshot(uri) : nil;
    _appliedSpeed = _appliedPitch = _appliedReverb = NO;
    [self applyPending];
}

- (void)playerStateDidChange:(SPTPlayerState *)state {
    NSString *uri = SGURIString(state.track.URI);
    if (!uri.length) return;
    if (!_uri.length) {
        [self beginTrack:uri];
        return;
    }
    if (![uri isEqualToString:_uri]) {
        [self captureCurrent];
        [self beginTrack:uri];
        return;
    }
    // The first state can arrive before Spotify has wired its audio output; retry the restore as
    // later states arrive until speed, pitch and reverb have all been applied.
    [self applyPending];
}

- (void)captureCurrentNotification:(NSNotification *)note {
    [self captureCurrent];
}

@end

static SGPerSongAudioWatcher *sg_perSongWatcher;

%ctor {
    %init;
    sg_perSongWatcher = [SGPerSongAudioWatcher new];
    SGAddPlayerStateObserver(sg_perSongWatcher);
    for (NSString *name in @[UIApplicationWillResignActiveNotification,
                             UIApplicationDidEnterBackgroundNotification,
                             UIApplicationWillTerminateNotification]) {
        [NSNotificationCenter.defaultCenter addObserver:sg_perSongWatcher
                                               selector:@selector(captureCurrentNotification:)
                                                   name:name object:nil];
    }
}
