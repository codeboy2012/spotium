#import "Shared/Shader/SGShaderMetalView.h"
#import "Shared/Shader/SGShaderCatalog.h"
#import "Core/SGLog.h"
#import <QuartzCore/QuartzCore.h>
#import <os/lock.h>
#import <mach/mach_time.h>

@interface SGShaderMetalView ()
- (void)frameTimerFired:(NSTimer *)timer;
@end

@interface SGShaderMetalView () {
    CAMetalLayer *_metalLayer;
    SGShaderRenderer *_renderer;
    dispatch_queue_t _renderQueue;
    // A run-loop timer, not CADisplayLink: the existing lifecycle, thermal and paused/Reduce
    // Motion rate policy is timer-based, and there is no device measurement showing a display
    // link is better for this deployment target. The timer only schedules shader frames on the
    // render queue.
    NSTimer *_frameTimer;
    SGShaderDefinition *_definition;
    NSMutableArray<id> *_observers;

    BOOL _preparing;
    BOOL _ready;
    BOOL _failed;
    BOOL _inWindow;
    BOOL _appActive;
    BOOL _lowPower;
    BOOL _thermalHot;
    BOOL _reduceMotion;
    BOOL _audioWanted;
    BOOL _renderInFlight;
    BOOL _forcePreview;
    os_unfair_lock _inFlightLock;

    NSTimeInterval _time;
    NSTimeInterval _lastTickTime;
    NSTimeInterval _lastAudioTick;
    SGShaderAudioSnapshot _audioSnapshot;
    double _lyricEnergy;
    NSInteger _lastLyricLineIndex;
    NSInteger _lastLyricPositionMs;

    double _renderScale;
    NSUInteger _ticksSinceAdapt;
    NSUInteger _skipsSinceAdapt;
    NSString *_statusMessage;
    BOOL _lastNotifiedReady;
    NSString *_lastNotifiedStatus;

    // The last frame handed to the renderer. A tick whose full inputs are identical to it is
    // skipped before any GPU work (static reduce-motion frames and a held preview cost nothing).
    BOOL _hasSubmittedFrame;
    SGShaderFrameState _lastSubmittedState;
    CGSize _lastSubmittedPixels;
    NSDictionary *_lastSubmittedDefinition;
}
@end

@implementation SGShaderMetalView

+ (Class)layerClass { return CAMetalLayer.class; }

- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    [self commonInit];
    return self;
}

- (instancetype)initWithCoder:(NSCoder *)coder {
    if (!(self = [super initWithCoder:coder])) return nil;
    [self commonInit];
    return self;
}

- (void)commonInit {
    _inFlightLock = OS_UNFAIR_LOCK_INIT;
    _renderQueue = dispatch_queue_create("spotium.shader.render", DISPATCH_QUEUE_SERIAL);
    dispatch_set_target_queue(_renderQueue, dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0));
    _observers = [NSMutableArray array];
    _metalLayer = (CAMetalLayer *)self.layer;
    _metalLayer.opaque = YES;
    _metalLayer.backgroundColor = UIColor.blackColor.CGColor;
    _metalLayer.contentsGravity = kCAGravityResize;
    _renderer = [[SGShaderRenderer alloc] initWithLayer:_metalLayer];
    __weak SGShaderMetalView *weakSelfInit = self;
    _renderer.failureHandler = ^(NSError *error) {
        SGShaderMetalView *strong = weakSelfInit;
        if (strong) [strong handleRenderFailure:error];
    };

    self.backgroundColor = UIColor.clearColor;
    self.userInteractionEnabled = NO;
    self.accessibilityElementsHidden = YES;
    self.isAccessibilityElement = NO;
    self.hidden = YES;

    _randomOnTrackChange = YES;
    _previewTime = -1;
    _renderScale = 0.75;
    _lyricEnergy = 0;
    _lastLyricLineIndex = -1;
    _lastLyricPositionMs = -1;
    _lowPower = NSProcessInfo.processInfo.isLowPowerModeEnabled;
    _reduceMotion = UIAccessibilityIsReduceMotionEnabled();
    NSProcessInfoThermalState thermal = NSProcessInfo.processInfo.thermalState;
    _thermalHot = thermal >= NSProcessInfoThermalStateSerious;
    UIApplication *app = UIApplication.sharedApplication;
    _appActive = app.applicationState != UIApplicationStateBackground;
    _inWindow = self.window != nil;

    [self registerObservers];
    [self refreshShader];
}

- (void)dealloc {
    [self stopFrameTimer];
    for (id observer in _observers) [NSNotificationCenter.defaultCenter removeObserver:observer];
    [_observers removeAllObjects];
    if (_audioWanted) {
        _audioWanted = NO;
        SGShaderAudioReleaseWanted();
    }
    SGShaderRenderer *renderer = _renderer;
    dispatch_queue_t queue = _renderQueue;
    if (renderer && queue) dispatch_async(queue, ^{ [renderer teardown]; });
    _renderer = nil;
}

#pragma mark - notifications

- (void)registerObservers {
    __weak SGShaderMetalView *weakSelf = self;
    void (^add)(NSNotificationName, void (^)(void)) = ^(NSNotificationName name, void (^handler)(void)) {
        id token = [NSNotificationCenter.defaultCenter addObserverForName:name object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) {
            SGShaderMetalView *strong = weakSelf;
            if (strong) handler();
        }];
        if (token) [self->_observers addObject:token];
    };
    add(SGShaderDidChangeNotification, ^{ [weakSelf refreshShader]; });
    add(UIApplicationDidEnterBackgroundNotification, ^{
        SGShaderMetalView *strong = weakSelf;
        if (!strong) return;
        strong->_appActive = NO;
        [strong syncRunState];
    });
    add(UIApplicationWillEnterForegroundNotification, ^{
        SGShaderMetalView *strong = weakSelf;
        if (!strong) return;
        strong->_appActive = YES;
        [strong refreshShader];
    });
    add(NSProcessInfoThermalStateDidChangeNotification, ^{
        SGShaderMetalView *strong = weakSelf;
        if (!strong) return;
        strong->_thermalHot = NSProcessInfo.processInfo.thermalState >= NSProcessInfoThermalStateSerious;
        [strong updateFrameTimerRate];
    });
    add(NSProcessInfoPowerStateDidChangeNotification, ^{
        SGShaderMetalView *strong = weakSelf;
        if (!strong) return;
        strong->_lowPower = NSProcessInfo.processInfo.isLowPowerModeEnabled;
        [strong updateFrameTimerRate];
    });
    add(UIAccessibilityReduceMotionStatusDidChangeNotification, ^{
        SGShaderMetalView *strong = weakSelf;
        if (!strong) return;
        strong->_reduceMotion = UIAccessibilityIsReduceMotionEnabled();
        [strong updateFrameTimerRate];
        [strong updateAudioWanted];
    });
}

- (void)notifyStatusIfNeeded {
    if (!NSThread.isMainThread) {
        __weak SGShaderMetalView *weakSelf = self;
        dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf notifyStatusIfNeeded]; });
        return;
    }
    BOOL ready = _ready && !_failed;
    NSString *message = _statusMessage ?: @"";
    if (ready == _lastNotifiedReady && [message isEqualToString:_lastNotifiedStatus ?: @""]) return;
    _lastNotifiedReady = ready;
    _lastNotifiedStatus = message;
    if (_statusChanged) _statusChanged(self);
}

- (void)setStatusMessage:(NSString *)message {
    if (message.length == 0) return;
    if ([_statusMessage isEqualToString:message]) return;
    _statusMessage = [message copy];
    SGLog(@"shader: %@", _statusMessage);
    [self notifyStatusIfNeeded];
}

#pragma mark - public properties

- (BOOL)isReady { return _ready && !_failed; }
- (NSString *)statusMessage { return _statusMessage ?: @""; }
- (SGShaderRenderStats)stats { return [_renderer stats]; }

- (void)setPaused:(BOOL)paused {
    if (!NSThread.isMainThread) {
        __weak SGShaderMetalView *weakSelf = self;
        dispatch_async(dispatch_get_main_queue(), ^{ weakSelf.paused = paused; });
        return;
    }
    if (_paused == paused) return;
    _paused = paused;
    [self updateFrameTimerRate];
    [self updateAudioWanted];
}

- (void)setTrackIdentifier:(NSString *)trackIdentifier {
    if (!NSThread.isMainThread) {
        __weak SGShaderMetalView *weakSelf = self;
        dispatch_async(dispatch_get_main_queue(), ^{ weakSelf.trackIdentifier = trackIdentifier; });
        return;
    }
    if (_trackIdentifier == trackIdentifier || [_trackIdentifier isEqualToString:trackIdentifier]) return;
    _trackIdentifier = [trackIdentifier copy];
    _lastLyricLineIndex = -1;
    _lastLyricPositionMs = -1;
    _lyricEnergy = 0;
    if (_randomOnTrackChange && trackIdentifier.length > 0 && SGShaderCatalog.sharedCatalog.isShuffleOnTrackChange) {
        [SGShaderCatalog.sharedCatalog selectRandomShader];
    }
}

- (void)setPreviewTime:(NSTimeInterval)previewTime {
    if (_previewTime == previewTime) return;
    _previewTime = previewTime;
    [self refreshShader];
}

- (void)setForcePreview:(BOOL)forcePreview {
    if (_forcePreview == forcePreview) return;
    if (!NSThread.isMainThread) {
        __weak SGShaderMetalView *weakSelf = self;
        dispatch_async(dispatch_get_main_queue(), ^{ weakSelf.forcePreview = forcePreview; });
        return;
    }
    _forcePreview = forcePreview;
    [self refreshShader];
}

- (BOOL)isEffectivelyEnabled {
    return _forcePreview || SGShaderCatalog.sharedCatalog.isEnabled;
}

- (void)setArtworkImage:(UIImage *)image {
    CGImageRef cg = image.CGImage;
    if (!cg && image) {
        // Unusual image sources (CIImage-backed) are rasterized once so the shader still gets a
        // texture; ordinary album art already has a CGImage and takes the direct path.
        CGSize size = CGSizeMake(512, 512);
        UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:size];
        UIImage *rendered = [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
            [image drawInRect:CGRectMake(0, 0, size.width, size.height)];
        }];
        cg = rendered.CGImage;
    }
    [_renderer setArtworkImage:cg];
    // Artwork is a renderer input: force the next frame past the unchanged-frame skip even when
    // the preview time/frame state is otherwise static (Reduce Motion or a fixed preview time).
    if (NSThread.isMainThread) {
        _hasSubmittedFrame = NO;
    } else {
        __weak SGShaderMetalView *weakSelf = self;
        dispatch_async(dispatch_get_main_queue(), ^{
            SGShaderMetalView *strong = weakSelf;
            if (strong) strong->_hasSubmittedFrame = NO;
        });
    }
}

#pragma mark - lifecycle and selection

- (void)didMoveToWindow {
    [super didMoveToWindow];
    _inWindow = self.window != nil;
    if (!_inWindow) {
        [self stopFrameTimer];
        self.hidden = YES;
    }
    [self refreshShader];
}

- (void)refreshShader {
    if (!NSThread.isMainThread) {
        __weak SGShaderMetalView *weakSelf = self;
        dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf refreshShader]; });
        return;
    }
    SGShaderCatalog *catalog = SGShaderCatalog.sharedCatalog;
    BOOL enabled = [self isEffectivelyEnabled];
    SGShaderDefinition *effective = [catalog selectedEffectiveDefinition];
    BOOL changed = NO;
    if (effective) {
        NSDictionary *old = _definition.manifestDictionary;
        NSDictionary *now = effective.manifestDictionary;
        changed = ![old isEqualToDictionary:now];
        _definition = [effective copy];
    } else {
        changed = _definition != nil;
        _definition = nil;
    }
    if (changed) {
        _lastLyricLineIndex = -1;
        _lastLyricPositionMs = -1;
        _lyricEnergy = 0;
    }
    // A refreshed shader, artwork, switch or lifecycle state always gets a fresh frame.
    _hasSubmittedFrame = NO;
    if (!enabled) _statusMessage = @"Shaders are off";
    else if (!effective) _statusMessage = @"No shader is selected";
    else if (_failed) { /* keep the failure message */ }
    else if (_ready) _statusMessage = _renderer.status;
    else _statusMessage = @"Preparing Metal shader";

    [self updateFrameTimerRate];
    [self syncRunState];
    [self updateAudioWanted];
    [self notifyStatusIfNeeded];
}

- (NSTimeInterval)frameInterval {
    if (_reduceMotion) return 1.0;               // static frame, refreshed only if state changes
    if (_paused) return 1.0 / 6.0;               // calm drift while playback is paused
    if (_lowPower || _thermalHot) return 1.0 / 15.0;
    return 1.0 / 30.0;                           // target frame rate for the soft background
}

- (void)updateFrameTimerRate {
    if (!_frameTimer) return;
    if (fabs(_frameTimer.timeInterval - [self frameInterval]) > 0.001) {
        [self stopFrameTimer];
        [self startFrameTimer];
    }
}

- (void)startFrameTimer {
    if (_frameTimer) return;
    NSTimeInterval interval = [self frameInterval];
    __weak SGShaderMetalView *weakSelf = self;
    NSTimer *timer = [NSTimer timerWithTimeInterval:interval repeats:YES block:^(NSTimer *t) {
        SGShaderMetalView *strong = weakSelf;
        if (strong) [strong frameTimerFired:t];
    }];
    timer.tolerance = interval * 0.12;
    [NSRunLoop.mainRunLoop addTimer:timer forMode:NSRunLoopCommonModes];
    _frameTimer = timer;
    _lastTickTime = CACurrentMediaTime();
    _lastAudioTick = 0;
}

- (void)stopFrameTimer {
    [_frameTimer invalidate];
    _frameTimer = nil;
}

- (void)syncRunState {
    BOOL enabled = [self isEffectivelyEnabled];
    BOOL active = enabled && _inWindow && _appActive && _definition != nil && !_failed;
    if (active) {
        if (!_ready && !_preparing) [self prepareAsync];
        if (_ready) {
            self.hidden = NO;
            [self startFrameTimer];
        } else {
            self.hidden = YES;
            [self stopFrameTimer];
        }
    } else {
        self.hidden = YES;
        [self stopFrameTimer];
    }
    [self updateAudioWanted];
}

- (void)prepareAsync {
    if (_preparing || _ready || _failed) return;
    if (_renderer.prepared) {
        _ready = _renderer.available;
        _failed = !_ready;
        if (!_ready) _statusMessage = _renderer.failureReason ?: @"Metal renderer is unavailable";
        [self syncRunState];
        [self updateAudioWanted];
        [self notifyStatusIfNeeded];
        return;
    }
    _preparing = YES;
    _statusMessage = @"Preparing Metal shader";
    [self notifyStatusIfNeeded];
    SGShaderRenderer *renderer = _renderer;
    __weak SGShaderMetalView *weakSelf = self;
    dispatch_async(_renderQueue, ^{
        @autoreleasepool {
            BOOL ok = [renderer prepare];
            NSString *status = renderer.status;
            NSString *failure = renderer.failureReason;
            dispatch_async(dispatch_get_main_queue(), ^{
                SGShaderMetalView *strong = weakSelf;
                if (!strong) return;
                strong->_preparing = NO;
                strong->_ready = ok;
                strong->_failed = !ok;
                if (ok) {
                    strong->_statusMessage = status ?: @"Metal ready";
                    SGLog(@"shader: %@", strong->_statusMessage);
                } else {
                    strong->_statusMessage = [NSString stringWithFormat:@"Shader unavailable: %@", failure ?: @"Metal could not start"];
                    SGLog(@"shader: %@", strong->_statusMessage);
                }
                [strong syncRunState];
                [strong updateAudioWanted];
                [strong notifyStatusIfNeeded];
            });
        }
    });
}

- (void)handleRenderFailure:(NSError *)error {
    if (!NSThread.isMainThread) {
        __weak SGShaderMetalView *weakSelf = self;
        dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf handleRenderFailure:error]; });
        return;
    }
    if (_failed) return;
    _failed = YES;
    _ready = NO;
    self.hidden = YES;
    [self stopFrameTimer];
    _statusMessage = [NSString stringWithFormat:@"Shader stopped: %@", error.localizedDescription ?: @"renderer error"];
    SGLog(@"shader: %@", _statusMessage);
    [self updateAudioWanted];
    [self notifyStatusIfNeeded];
}

- (void)updateAudioWanted {
    BOOL target = _ready && !_failed && !self.hidden && _inWindow && _appActive && _definition.audioReactive && !_paused && !_reduceMotion;
    if (target == _audioWanted) return;
    _audioWanted = target;
    if (target) {
        SGShaderAudioReset();
        SGShaderAudioRetainWanted();
        _lastAudioTick = 0;
        _audioSnapshot = (SGShaderAudioSnapshot){0};
    } else {
        SGShaderAudioReleaseWanted();
    }
}

#pragma mark - frame loop

- (void)frameTimerFired:(NSTimer *)timer {
    if (!NSThread.isMainThread) return;
    if (!_ready || _failed || self.hidden) return;
    double hostNow = CACurrentMediaTime();
    double dt = _lastTickTime > 0 ? hostNow - _lastTickTime : 1.0 / 30.0;
    _lastTickTime = hostNow;
    if (dt < 0) dt = 0;
    if (dt > 0.12) dt = 0.12;

    BOOL motionOff = _reduceMotion;
    if (_previewTime >= 0) _time = _previewTime;
    else if (!motionOff) _time += dt;

    SGShaderDefinition *definition = [_definition copy] ?: [SGShaderCatalog.sharedCatalog selectedEffectiveDefinition];
    if (!definition) return;

    // Lyrics are read on the main thread through the existing lyrics pipeline; the view only
    // keeps the short line-change envelope itself.
    SGShaderLyricSnapshot lyric = {0};
    lyric.lineIndex = -1;
    if (definition.lyricsReactive && !motionOff) {
        lyric = _lyricProvider ? _lyricProvider() : SGShaderLyricsRead();
        if (lyric.available && lyric.lineIndex >= 0) {
            if (lyric.lineIndex != _lastLyricLineIndex || (_lastLyricPositionMs >= 0 && lyric.positionMs < _lastLyricPositionMs - 250)) {
                _lyricEnergy = 1.0;
            }
            _lyricEnergy *= exp(-dt / 0.45);
            if (_lyricEnergy < 0.001) _lyricEnergy = 0;
            _lastLyricLineIndex = lyric.lineIndex;
        } else {
            _lyricEnergy = 0;
            _lastLyricLineIndex = lyric.lineIndex;
        }
        _lastLyricPositionMs = lyric.positionMs;
    } else {
        _lyricEnergy = 0;
        _lastLyricLineIndex = -1;
        _lastLyricPositionMs = -1;
        lyric.available = NO;
    }
    lyric.lineEnergy = (float)_lyricEnergy;

    // Audio: the analyzer lives in Shared/Shader/SGShaderAudio and is fed by MusicHaptics.x's
    // RemoteIO hook. It is read here and decays when no fresh buffers arrive (pause/background).
    SGShaderAudioSnapshot audio = {0};
    if (definition.audioReactive && !motionOff) {
        double adt = _lastAudioTick > 0 ? hostNow - _lastAudioTick : dt;
        _lastAudioTick = hostNow;
        if (adt < 0) adt = 0;
        if (adt > 0.5) adt = 0.5;
        uint64_t now = mach_absolute_time();
        audio = _audioProvider ? _audioProvider(_audioSnapshot, adt, now) : SGShaderAudioReadDecayed(_audioSnapshot, adt, now);
        _audioSnapshot = audio;
    } else {
        _audioSnapshot = (SGShaderAudioSnapshot){0};
        _lastAudioTick = 0;
    }
    if (!definition.audioReactive || motionOff || _paused) audio = (SGShaderAudioSnapshot){0};

    CGSize bounds = self.bounds.size;
    if (bounds.width < 1 || bounds.height < 1) return;
    CGFloat screenScale = self.window.windowScene.screen.scale;
    if (screenScale <= 0) screenScale = UIScreen.mainScreen.scale;
    CGFloat nativeScale = MIN(MAX(screenScale, 1.0), 2.0);
    double scale = _renderScale;
    if (_lowPower || _thermalHot) scale = MIN(scale, 0.65);
    if (motionOff) scale = MIN(scale, 0.5);
    CGSize pixels = CGSizeMake(MAX(1.0, floor(bounds.width * nativeScale * scale)),
                               MAX(1.0, floor(bounds.height * nativeScale * scale)));

    SGShaderFrameState state;
    memset(&state, 0, sizeof state);
    state.time = (float)_time;
    state.aspect = (float)(bounds.width / MAX(bounds.height, 1.0));
    if (!motionOff) {
        state.audioLevel = audio.level;
        state.audioBass = audio.bass;
        state.audioTreble = audio.treble;
        state.audioBeat = audio.beat;
        state.lyricLineProgress = lyric.available ? lyric.lineProgress : 0;
        state.lyricWordProgress = lyric.available ? lyric.wordProgress : 0;
        state.lyricEnergy = lyric.available ? lyric.lineEnergy : 0;
        state.lyricAvailable = lyric.available ? 1 : 0;
    }

    // Nothing changed since the frame already submitted: do no GPU work. This is the common case
    // for reduce-motion's single static frame and for a preview held at a fixed time.
    if (_hasSubmittedFrame && CGSizeEqualToSize(pixels, _lastSubmittedPixels)
        && memcmp(&state, &_lastSubmittedState, sizeof state) == 0
        && [_lastSubmittedDefinition isEqualToDictionary:definition.manifestDictionary]) {
        return;
    }

    os_unfair_lock_lock(&_inFlightLock);
    BOOL busy = _renderInFlight;
    if (!busy) _renderInFlight = YES;
    os_unfair_lock_unlock(&_inFlightLock);
    if (busy) {
        [_renderer noteSkippedFrame];
        _skipsSinceAdapt++;
        _ticksSinceAdapt++;
        return;
    }
    _ticksSinceAdapt++;
    _hasSubmittedFrame = YES;
    _lastSubmittedState = state;
    _lastSubmittedPixels = pixels;
    _lastSubmittedDefinition = definition.manifestDictionary;

    double scaleCopy = scale;
    CGSize pixelsCopy = pixels;
    SGShaderRenderer *renderer = _renderer;
    __weak SGShaderMetalView *weakSelf = self;
    dispatch_async(_renderQueue, ^{
        @autoreleasepool {
            NSError *error = nil;
            BOOL ok = [renderer renderWithDefinition:definition state:state drawableSize:pixelsCopy renderScale:scaleCopy error:&error];
            SGShaderMetalView *strong = weakSelf;
            if (strong) {
                os_unfair_lock_lock(&strong->_inFlightLock);
                strong->_renderInFlight = NO;
                os_unfair_lock_unlock(&strong->_inFlightLock);
            }
            if (!ok) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    SGShaderMetalView *mainSelf = weakSelf;
                    if (mainSelf) [mainSelf handleRenderFailure:error ?: [NSError errorWithDomain:SGShaderErrorDomain code:SGShaderErrorIO userInfo:@{NSLocalizedDescriptionKey: @"Shader render failed"}]];
                });
            }
        }
    });

    // Adaptive drawable resolution: if the render queue drops frames, lower the internal pixel
    // size before the display link falls behind; when frames are never dropped, raise it back.
    if (_ticksSinceAdapt >= 60) {
        if (_skipsSinceAdapt > 10 && _renderScale > 0.4) _renderScale = MAX(0.4, _renderScale - 0.12);
        else if (_skipsSinceAdapt == 0 && _renderScale < 1.0) _renderScale = MIN(1.0, _renderScale + 0.08);
        _ticksSinceAdapt = 0;
        _skipsSinceAdapt = 0;
    }
}

@end
