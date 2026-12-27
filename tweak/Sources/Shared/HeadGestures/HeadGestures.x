// AirPods gestures backend (HeadGestures.h), written for Spotium. The single CMHeadphoneMotionManager
// feeds SGHeadDetector on a serial queue; gestures run player actions on the main queue. The cue is
// generated as a small WAV and played through Spotify's audio session so it works with the silent
// switch on. Like uses Spotify's collection platform, captured through stateProvider hooks.
#import <AudioToolbox/AudioToolbox.h>
#import <AVFoundation/AVFoundation.h>
#import <CoreMotion/CoreMotion.h>
#import "Core/SGCore.h"
#import "Shared/Lyrics/Lyrics.h"
#import "Shared/Player/PlayerState.h"
#import "HeadGestures.h"

@protocol SGCollectionPlatformLike <NSObject>
- (void)addURL:(NSURL *)url showUIConfirmation:(BOOL)show completion:(id)completion;
@end

static const SystemSoundID kFallbackCue = 1057;
static const double kToneLength = 0.09;
static const double kToneAmplitude = 0.5;
static const double kSeekStep = 15;
static const double kPerMille = 1000;

static __weak id sg_collection;

#pragma mark - collection platform

static void captureCollection(id platform) {
    if (platform == sg_collection || ![platform respondsToSelector:@selector(addURL:showUIConfirmation:completion:)]) return;
    static NSMutableSet<NSString *> *seenClasses;
    @synchronized (NSObject.class) {
        sg_collection = platform;
        if (!seenClasses) seenClasses = [NSMutableSet set];
        NSString *name = NSStringFromClass([platform class]);
        if ([seenClasses containsObject:name]) return;
        [seenClasses addObject:name];
    }
    SGLog(@"head gestures: collection platform %@", NSStringFromClass([platform class]));
}

// Each host class gets its own group, initialised only when the class exists in this Spotify
// build: Logos does not nil-check objc_getClass, and only two of these classes exist on 9.2.4.
%group SGHeadCollectionSPT
%hook SPTCollectionPlatformImplementation
- (id)stateProvider {
    captureCollection(self);
    return %orig;
}
%end
%end

%group SGHeadCollectionImpl
%hook _TtC23Collection_PlatformImpl22CollectionPlatformImpl
- (id)stateProvider {
    captureCollection(self);
    return %orig;
}
%end
%end

%group SGHeadCollectionMigration
%hook _TtC23Collection_PlatformImpl27CollectionPlatformMigration
- (id)stateProvider {
    captureCollection(self);
    return %orig;
}
%end
%end

%group SGHeadCollectionACU
%hook _TtC26AlignedCuration_CommonImpl21ACUCollectionPlatform
- (id)stateProvider {
    captureCollection(self);
    return %orig;
}
%end
%end

#pragma mark - cue tones

static void appendLE16(NSMutableData *data, uint16_t value) {
    uint8_t bytes[2] = {(uint8_t)value, (uint8_t)(value >> 8)};
    [data appendBytes:bytes length:sizeof bytes];
}

static void appendLE32(NSMutableData *data, uint32_t value) {
    uint8_t bytes[4] = {(uint8_t)value, (uint8_t)(value >> 8), (uint8_t)(value >> 16), (uint8_t)(value >> 24)};
    [data appendBytes:bytes length:sizeof bytes];
}

// A 44.1 kHz mono 16-bit WAV whose tones are sine waves with a half-sine envelope, so they start and
// end without a click.
static NSData *cueWav(NSArray<NSNumber *> *frequencies) {
    const uint32_t rate = 44100;
    uint32_t framesPerTone = (uint32_t)(rate * kToneLength);
    uint32_t totalFrames = framesPerTone * (uint32_t)frequencies.count;
    NSMutableData *wav = [NSMutableData dataWithCapacity:44 + totalFrames * 2];
    [wav appendBytes:"RIFF" length:4];
    appendLE32(wav, 36 + totalFrames * 2);
    [wav appendBytes:"WAVE" length:4];
    [wav appendBytes:"fmt " length:4];
    appendLE32(wav, 16);
    appendLE16(wav, 1);        // PCM
    appendLE16(wav, 1);        // mono
    appendLE32(wav, rate);
    appendLE32(wav, rate * 2);
    appendLE16(wav, 2);
    appendLE16(wav, 16);
    [wav appendBytes:"data" length:4];
    appendLE32(wav, totalFrames * 2);
    for (NSNumber *frequency in frequencies) {
        for (uint32_t i = 0; i < framesPerTone; i++) {
            double envelope = sin(M_PI * i / framesPerTone);
            double sample = kToneAmplitude * envelope * sin(2 * M_PI * frequency.doubleValue * i / rate);
            int16_t pcm = (int16_t)(sample * INT16_MAX);
            appendLE16(wav, (uint16_t)pcm);
        }
    }
    return wav;
}

static dispatch_queue_t cueQueue(void) {
    static dispatch_queue_t queue;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ queue = dispatch_queue_create("spotifyglass.headgestures.cue", DISPATCH_QUEUE_SERIAL); });
    return queue;
}

static AVAudioPlayer *playerForCue(SGHeadCue cue) {
    static AVAudioPlayer *players[3];
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        NSArray<NSArray<NSNumber *> *> *tones = @[@[@660], @[@880, @1320], @[@330]];
        for (NSUInteger i = 0; i < tones.count; i++) {
            NSError *error = nil;
            players[i] = [[AVAudioPlayer alloc] initWithData:cueWav(tones[i]) error:&error];
            if (!players[i]) SGLog(@"head gestures: cue player failed: %@", error);
            [players[i] prepareToPlay];
        }
    });
    return players[cue];
}

void SGHeadGesturesCue(SGHeadCue cue) {
    if (SGDesignedForIPadOnMac()) return;
    if (cue < SGHeadCueReady || cue > SGHeadCueFailed) return;
    if (SGFlag(SGKeyHeadChime, YES)) {
        dispatch_async(cueQueue(), ^{
            AVAudioPlayer *player = playerForCue(cue);
            if (!player) {
                AudioServicesPlaySystemSound(kFallbackCue);
                return;
            }
            player.currentTime = 0;
            if (![player play]) AudioServicesPlaySystemSound(kFallbackCue);
        });
    }
    if (UIApplication.sharedApplication.applicationState != UIApplicationStateActive) return;
    if (cue == SGHeadCueReady) {
        [[[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleMedium] impactOccurred];
    } else {
        UINotificationFeedbackGenerator *feedback = [UINotificationFeedbackGenerator new];
        [feedback notificationOccurred:cue == SGHeadCueWorked ? UINotificationFeedbackTypeSuccess : UINotificationFeedbackTypeError];
    }
}

#pragma mark - actions and thresholds

static BOOL actionKeyValid(SGHeadGesture gesture) {
    return gesture == SGHeadGestureDoubleNod || gesture == SGHeadGestureShake;
}

SGHeadAction SGHeadGestureAction(SGHeadGesture gesture) {
    if (!actionKeyValid(gesture)) return SGHeadActionNothing;
    BOOL nod = gesture == SGHeadGestureDoubleNod;
    NSInteger fallback = nod ? SGHeadActionLike : SGHeadActionNext;
    NSInteger stored = SGInt(nod ? SGKeyHeadNodAction : SGKeyHeadShakeAction, fallback);
    return stored >= 0 && stored < SGHeadActionCount ? (SGHeadAction)stored : (SGHeadAction)fallback;
}

void SGSetHeadGestureAction(SGHeadGesture gesture, SGHeadAction action) {
    if (!actionKeyValid(gesture)) return;
    if ((NSInteger)action < 0 || (NSInteger)action >= SGHeadActionCount) return;
    SGSetInt(gesture == SGHeadGestureDoubleNod ? SGKeyHeadNodAction : SGKeyHeadShakeAction, action);
    SGHeadGesturesSettingsChanged();
}

BOOL SGLikePlayingTrack(void) {
    NSString *uri = SGURIString(SGPlayerState().track.URI);
    id platform = sg_collection;
    if (![uri hasPrefix:@"spotify:track:"] || !platform) {
        SGLog(@"head gestures: cannot like the track (platform %@)", platform);
        return NO;
    }
    BOOL inFront = UIApplication.sharedApplication.applicationState == UIApplicationStateActive;
    [(id<SGCollectionPlatformLike>)platform addURL:[NSURL URLWithString:uri] showUIConfirmation:inFront completion:^{
        SGLog(@"head gestures: liked the track");
    }];
    return YES;
}

static BOOL runAction(SGHeadAction action) {
    if (action == SGHeadActionLike) return SGLikePlayingTrack();
    id<SPTPlayer> player = SGKaraokePlayer();
    SPTPlayerState *state = [player respondsToSelector:@selector(state)] ? player.state : nil;
    if (!state) {
        SGLog(@"head gestures: no player for action %ld", (long)action);
        return NO;
    }
    switch (action) {
        case SGHeadActionSeekBack:
        case SGHeadActionSeekForward: {
            double position = state.isPaused ? state.positionAsOfTimestamp : state.position;
            double target = position + (action == SGHeadActionSeekBack ? -kSeekStep : kSeekStep);
            if (state.duration > 0) target = MIN(target, state.duration);
            [player seekTo:MAX(0, target)];
            return YES;
        }
        case SGHeadActionPlayPause:
            if (state.isPaused) [player resume:nil];
            else [player pause:nil];
            return YES;
        case SGHeadActionNext:
            [player skipToNextTrackWithOptions:nil];
            return YES;
        case SGHeadActionPrevious:
            [player skipToPreviousTrackWithOptions:nil];
            return YES;
        case SGHeadActionShuffle:
            [player setShufflingContext:!state.options.shufflingContext];
            return YES;
        case SGHeadActionRepeat:
            if (state.options.repeatingTrack) {
                [player setRepeatingTrack:NO];
                [player setRepeatingContext:NO];
            } else if (state.options.repeatingContext) {
                [player setRepeatingTrack:YES];
            } else {
                [player setRepeatingContext:YES];
            }
            return YES;
        default:
            return NO;
    }
}

static NSInteger sensitivityPercent(void) {
    return MAX(SGHeadSensitivityMin, MIN(SGHeadSensitivityMax, SGInt(SGKeyHeadSensitivity, 100)));
}

static double learnedSpeed(NSString *key, double fallback) {
    NSInteger stored = SGInt(key, 0);
    return stored > 0 ? stored / kPerMille : fallback;
}

static double thresholdFor(NSString *key, double fallback) {
    return learnedSpeed(key, fallback) / (sensitivityPercent() / 100.0);
}

static double otherAxisSpeed(SGHeadAxis axis) {
    return axis == SGHeadAxisPitch ? learnedSpeed(SGKeyHeadShake, SGHeadDefaultShake) : learnedSpeed(SGKeyHeadNod, SGHeadDefaultNod);
}

#pragma mark - motion and listening

static CMHeadphoneMotionManager *sg_manager;
static NSOperationQueue *sg_motionQueue;
static SGHeadDetector sg_detector;
static NSMutableData *sg_recordingData;
static NSInteger sg_heardSamples;
static BOOL sg_recording, sg_trying, sg_held;
static void (^sg_tryDone)(SGHeadGesture gesture, BOOL heard);
static NSUInteger sg_generation;
static BOOL sg_shouldDetect, sg_queueDetect;
static BOOL sg_updatesRunning;
static NSMutableDictionary<NSString *, void (^)(CMDeviceMotion *)> *sg_listeners;
static NSArray<void (^)(CMDeviceMotion *)> *sg_queueListeners;

@interface SGHeadPhoneDelegate : NSObject <CMHeadphoneMotionManagerDelegate>
@end

@implementation SGHeadPhoneDelegate
- (void)headphoneMotionManagerDidDisconnect:(CMHeadphoneMotionManager *)manager {
    [sg_motionQueue addOperationWithBlock:^{
        for (void (^handler)(CMDeviceMotion *) in sg_queueListeners) handler(nil);
    }];
}
@end

static CMHeadphoneMotionManager *headManager(void) {
    if (SGDesignedForIPadOnMac()) return nil;
    static SGHeadPhoneDelegate *delegate;
    if (!sg_manager) {
        sg_manager = [CMHeadphoneMotionManager new];
        sg_motionQueue = [NSOperationQueue new];
        sg_motionQueue.maxConcurrentOperationCount = 1;
        sg_motionQueue.qualityOfService = NSQualityOfServiceUserInitiated;
        delegate = [SGHeadPhoneDelegate new];
        sg_manager.delegate = delegate;
    }
    return sg_manager;
}

static void reloadDetector(void) {
    double nod = thresholdFor(SGKeyHeadNod, SGHeadDefaultNod);
    double shake = thresholdFor(SGKeyHeadShake, SGHeadDefaultShake);
    [sg_motionQueue addOperationWithBlock:^{ SGHeadDetectorReset(&sg_detector, nod, shake); }];
}

static void completeTry(SGHeadGesture gesture, BOOL heard) {
    if (!sg_trying) return;
    void (^done)(SGHeadGesture, BOOL) = sg_tryDone;
    sg_trying = NO;
    sg_tryDone = nil;
    sg_generation++;
    SGHeadGesturesSettingsChanged();
    if (done) done(gesture, heard);
}

static void processSample(CMDeviceMotion *motion) {
    for (void (^handler)(CMDeviceMotion *) in sg_queueListeners) handler(motion);
    double time = motion.timestamp, pitch = motion.attitude.pitch, yaw = motion.attitude.yaw;
    if (sg_recordingData) {
        double values[3] = {time, pitch, yaw};
        [sg_recordingData appendBytes:values length:sizeof values];
        return;
    }
    if (!sg_queueDetect) return;
    sg_heardSamples++;
    SGHeadGesture gesture = SGHeadDetectorFeed(&sg_detector, time, pitch, yaw);
    if (gesture == SGHeadGestureNone) return;
    dispatch_async(dispatch_get_main_queue(), ^{
        SGLog(@"head gestures: %@", gesture == SGHeadGestureDoubleNod ? @"double nod" : @"shake");
        if (sg_trying) {
            completeTry(gesture, YES);
            return;
        }
        if (sg_recording || sg_held || !SGFlag(SGKeyHeadGestures, NO)) return;
        SGHeadAction action = SGHeadGestureAction(gesture);
        if (action == SGHeadActionNothing) return;
        SGHeadGesturesCue(runAction(action) ? SGHeadCueWorked : SGHeadCueFailed);
    });
}

// Runs the manager while gestures should listen, or while another feature listens.
static void refreshListening(void) {
    if (SGDesignedForIPadOnMac()) return;
    SPTPlayerState *state = SGPlayerState();
    BOOL canResume = SGHeadGestureAction(SGHeadGestureDoubleNod) == SGHeadActionPlayPause
                  || SGHeadGestureAction(SGHeadGestureShake) == SGHeadActionPlayPause;
    BOOL playing = state && state.track && state.isPlaying && (!state.isPaused || canResume);
    BOOL detect = sg_recording || sg_trying || sg_held || (SGFlag(SGKeyHeadGestures, NO) && playing);
    if (detect != sg_shouldDetect) {
        sg_shouldDetect = detect;
        headManager();
        if (detect) {
            reloadDetector();
            dispatch_async(cueQueue(), ^{ playerForCue(SGHeadCueWorked); });
        }
        [sg_motionQueue addOperationWithBlock:^{ sg_queueDetect = detect; }];
    }
    BOOL shouldRun = detect || sg_listeners.count > 0;
    if (shouldRun == sg_updatesRunning) return;
    sg_updatesRunning = shouldRun;
    SGLog(@"head gestures: %@", shouldRun ? @"listening" : @"stopped");
    if (!shouldRun) {
        [sg_manager stopDeviceMotionUpdates];
        return;
    }
    [sg_manager startDeviceMotionUpdatesToQueue:sg_motionQueue withHandler:^(CMDeviceMotion *motion, NSError *error) {
        if (motion) processSample(motion);
    }];
}

void SGHeadMotionListen(NSString *name, void (^handler)(CMDeviceMotion *motion)) {
    if (SGDesignedForIPadOnMac() || !name.length) return;
    if (!sg_listeners) sg_listeners = [NSMutableDictionary dictionary];
    void (^previous)(CMDeviceMotion *) = [sg_listeners[name] copy];
    if (!previous && !handler) return;
    if (handler) sg_listeners[name] = [handler copy];
    else [sg_listeners removeObjectForKey:name];
    headManager();
    NSArray<void (^)(CMDeviceMotion *)> *handlers = sg_listeners.allValues;
    [sg_motionQueue addOperationWithBlock:^{
        sg_queueListeners = handlers;
        if (previous) previous(nil);
    }];
    refreshListening();
}

void SGHeadMotionAskPermission(void) {
    if (SGDesignedForIPadOnMac() || sg_updatesRunning || CMHeadphoneMotionManager.authorizationStatus != CMAuthorizationStatusNotDetermined) return;
    [headManager() startDeviceMotionUpdates];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        if (!sg_updatesRunning) [sg_manager stopDeviceMotionUpdates];
    });
}

void SGHeadGesturesSettingsChanged(void) {
    if (SGDesignedForIPadOnMac()) return;
    if (sg_manager) reloadDetector();
    refreshListening();
    if (SGFlag(SGKeyHeadGestures, NO)) SGHeadMotionAskPermission();
}

BOOL SGHeadGesturesAvailable(void) {
    if (SGDesignedForIPadOnMac()) return NO;
    CMHeadphoneMotionManager *manager = headManager();
    return manager ? manager.deviceMotionAvailable : NO;
}

NSString *SGHeadGestureStatus(void) {
    if (SGDesignedForIPadOnMac()) return @"Not available on Mac";
    if (!SGFlag(SGKeyHeadGestures, NO)) return @"Off";
    if (!SGHeadGesturesAvailable()) return @"This device cannot track AirPods motion";
    switch (CMHeadphoneMotionManager.authorizationStatus) {
        case CMAuthorizationStatusDenied: return @"Turn on Motion & Fitness for Spotify in Settings";
        case CMAuthorizationStatusRestricted: return @"Motion & Fitness is restricted on this device";
        case CMAuthorizationStatusNotDetermined: return @"Waiting for Motion & Fitness access";
        case CMAuthorizationStatusAuthorized: break;
    }
    return @"Listening for a nod or a shake";
}

#pragma mark - page listening

void SGHeadGesturesStopListening(void) {
    if (SGDesignedForIPadOnMac() || (!sg_recording && !sg_trying)) return;
    sg_recording = NO;
    sg_trying = NO;
    sg_tryDone = nil;
    sg_generation++;
    [sg_motionQueue addOperationWithBlock:^{ sg_recordingData = nil; }];
    SGLog(@"head gestures: page listening stopped");
    SGHeadGesturesSettingsChanged();
}

void SGHeadGesturesHold(BOOL hold) {
    if (SGDesignedForIPadOnMac() || hold == sg_held) return;
    sg_held = hold;
    headManager();
    SGHeadGesturesSettingsChanged();
}

void SGHeadGesturesRecord(double seconds, void (^done)(NSData *motion)) {
    if (SGDesignedForIPadOnMac()) {
        if (done) done([NSData data]);
        return;
    }
    SGHeadGesturesStopListening();
    sg_recording = YES;
    NSUInteger ticket = ++sg_generation;
    headManager();
    [sg_motionQueue addOperationWithBlock:^{ sg_recordingData = [NSMutableData data]; }];
    SGHeadGesturesSettingsChanged();
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(MAX(0, seconds) * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (ticket != sg_generation) return;
        [sg_motionQueue addOperationWithBlock:^{
            NSData *motion = sg_recordingData ? [sg_recordingData copy] : [NSData data];
            sg_recordingData = nil;
            dispatch_async(dispatch_get_main_queue(), ^{
                if (ticket != sg_generation) return;
                sg_recording = NO;
                SGHeadGesturesSettingsChanged();
                if (done) done(motion);
            });
        }];
    });
}

void SGHeadGesturesTry(double seconds, void (^done)(SGHeadGesture gesture, BOOL heard)) {
    if (SGDesignedForIPadOnMac()) {
        if (done) done(SGHeadGestureNone, NO);
        return;
    }
    SGHeadGesturesStopListening();
    sg_trying = YES;
    sg_tryDone = [done copy];
    NSUInteger ticket = ++sg_generation;
    headManager();
    [sg_motionQueue addOperationWithBlock:^{ sg_heardSamples = 0; }];
    SGHeadGesturesSettingsChanged();
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(MAX(0, seconds) * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (ticket != sg_generation) return;
        [sg_motionQueue addOperationWithBlock:^{
            BOOL heard = sg_heardSamples > 0;
            dispatch_async(dispatch_get_main_queue(), ^{
                if (ticket != sg_generation) return;
                completeTry(SGHeadGestureNone, heard);
            });
        }];
    });
}

#pragma mark - learning

static SGHeadRecording unpackRecording(NSData *motion) {
    int count = (int)(motion.length / (3 * sizeof(double)));
    const double *values = motion.bytes;
    double *buffer = malloc(sizeof(double) * 3 * (size_t)MAX(count, 1));
    for (int i = 0; i < count; i++) {
        buffer[i] = values[3 * i];
        buffer[count + i] = values[3 * i + 1];
        buffer[2 * count + i] = values[3 * i + 2];
    }
    return (SGHeadRecording){buffer, buffer + count, buffer + 2 * count, count};
}

double SGHeadGesturesSampleThreshold(NSData *motion, SGHeadAxis axis) {
    SGHeadRecording recording = unpackRecording(motion);
    double learned = SGHeadLearn(recording.time, recording.pitch, recording.yaw, recording.count, axis, otherAxisSpeed(axis));
    free((void *)recording.time);
    return learned;
}

double SGHeadGesturesLearnFrom(NSArray<NSData *> *motions, SGHeadAxis axis) {
    int count = (int)motions.count;
    SGHeadRecording *recordings = calloc((size_t)MAX(count, 1), sizeof *recordings);
    for (int i = 0; i < count; i++) recordings[i] = unpackRecording(motions[i]);
    double learned = SGHeadLearnSamples(recordings, count, axis, otherAxisSpeed(axis), MAX(1, count - 1));
    for (int i = 0; i < count; i++) free((void *)recordings[i].time);
    free(recordings);
    SGLog(@"head gestures: learned %.2f rad/s for %@ from %d recordings", learned, axis == SGHeadAxisPitch ? @"nod" : @"shake", count);
    if (learned > 0) {
        SGSetInt(axis == SGHeadAxisPitch ? SGKeyHeadNod : SGKeyHeadShake, lround(learned * kPerMille));
        SGHeadGesturesSettingsChanged();
    }
    return learned;
}

@interface SGHeadGestureObserver : NSObject <SGPlayerStateObserver>
@end

@implementation SGHeadGestureObserver
- (void)playerStateDidChange:(SPTPlayerState *)state {
    refreshListening();
}
@end

%ctor {
    if (SGDesignedForIPadOnMac()) return;
    %init;
    if (NSClassFromString(@"SPTCollectionPlatformImplementation")) %init(SGHeadCollectionSPT);
    if (NSClassFromString(@"_TtC23Collection_PlatformImpl22CollectionPlatformImpl")) %init(SGHeadCollectionImpl);
    if (NSClassFromString(@"_TtC23Collection_PlatformImpl27CollectionPlatformMigration")) %init(SGHeadCollectionMigration);
    if (NSClassFromString(@"_TtC26AlignedCuration_CommonImpl21ACUCollectionPlatform")) %init(SGHeadCollectionACU);
    SGRequireClasses(@[@"SPTCollectionPlatformImplementation", @"_TtC23Collection_PlatformImpl22CollectionPlatformImpl",
                       @"_TtC23Collection_PlatformImpl27CollectionPlatformMigration",
                       @"_TtC26AlignedCuration_CommonImpl21ACUCollectionPlatform"]);
    static SGHeadGestureObserver *observer;
    observer = [SGHeadGestureObserver new];
    SGAddPlayerStateObserver(observer);
}
