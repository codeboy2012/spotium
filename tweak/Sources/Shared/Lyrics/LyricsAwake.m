#import "Core/SGCore.h"
#import "LyricsAwake.h"
#import "Shared/Player/PlayerState.h"

@interface SGLyricsAwakeWatcher : NSObject <SGPlayerStateObserver>
@end

@implementation SGLyricsAwakeWatcher
- (void)playerStateDidChange:(SPTPlayerState *)state {
    SGLyricsAwakeRefresh();
}
@end

static NSHashTable *sg_awakeOwners;
static BOOL sg_awakeHolding;
static BOOL sg_awakePrior;
static id sg_awakeWatcher;
static BOOL sg_awakeInstalled;

static void SGSetupLyricsAwake(void) {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        sg_awakeOwners = [NSHashTable weakObjectsHashTable];
    });
}

BOOL SGLyricsAwakeWanted(BOOL enabled, BOOL visible, BOOL playing, BOOL active) {
    return enabled && visible && playing && active;
}

static BOOL SGAppIsActive(void) {
    UIApplication *app = UIApplication.sharedApplication;
    return app && app.applicationState == UIApplicationStateActive;
}

static BOOL SGPlayerIsPlaying(void) {
    SPTPlayerState *state = SGPlayerState();
    return state && state.isPlaying && !state.isPaused;
}

static void SGApplyLyricsAwake(BOOL wanted) {
    UIApplication *app = UIApplication.sharedApplication;
    if (!app) return;
    if (wanted) {
        if (!sg_awakeHolding) {
            sg_awakePrior = app.idleTimerDisabled;
            sg_awakeHolding = YES;
        }
        if (!app.idleTimerDisabled) app.idleTimerDisabled = YES;
    } else if (sg_awakeHolding) {
        sg_awakeHolding = NO;
        app.idleTimerDisabled = sg_awakePrior;
    }
}

void SGLyricsAwakeRefresh(void) {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ SGLyricsAwakeRefresh(); });
        return;
    }
    SGSetupLyricsAwake();
    if (!sg_awakeInstalled) {
        sg_awakeInstalled = YES;
        sg_awakeWatcher = [SGLyricsAwakeWatcher new];
        SGAddPlayerStateObserver((id<SGPlayerStateObserver>)sg_awakeWatcher);
        NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
        NSOperationQueue *main = NSOperationQueue.mainQueue;
        for (NSString *name in @[UIApplicationDidBecomeActiveNotification,
                                 UIApplicationWillResignActiveNotification,
                                 UIApplicationDidEnterBackgroundNotification]) {
            [center addObserverForName:name object:nil queue:main usingBlock:^(NSNotification *note) {
                SGLyricsAwakeRefresh();
            }];
        }
    }
    BOOL visible = sg_awakeOwners.count > 0;
    BOOL wanted = SGLyricsAwakeWanted(SGFlag(SGKeyLyricsKeepAwake, YES), visible,
                                      SGPlayerIsPlaying(), SGAppIsActive());
    SGApplyLyricsAwake(wanted);
}

void SGLyricsAwakeSetOwner(id owner, BOOL open) {
    if (!owner) return;
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ SGLyricsAwakeSetOwner(owner, open); });
        return;
    }
    SGSetupLyricsAwake();
    if (open) [sg_awakeOwners addObject:owner];
    else [sg_awakeOwners removeObject:owner];
    SGLyricsAwakeRefresh();
}

// Installing on the first refresh (and listening for lifecycle changes from then on) avoids work
// at launch for users who never open lyrics.
