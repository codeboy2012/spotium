// PlayerState.h names the hooks and why they are the ones.
#import <os/lock.h>
#import "Core/SGCore.h"
#import "PlayerState.h"

NSString *SGURIString(id uri) {
    if ([uri isKindOfClass:NSString.class]) return uri;
    if ([uri isKindOfClass:NSURL.class]) return ((NSURL *)uri).absoluteString;
    return nil;
}

static NSHashTable<id<SGPlayerStateObserver>> *sg_stateObservers;
static SPTPlayerState *sg_playerState;
static os_unfair_lock sg_stateLock = OS_UNFAIR_LOCK_INIT;
// The player whose reports these are; weak because the app owns it, and read on the main thread.
static __weak id sg_player;
static NSString *sg_stateKey;
// Set once the now playing platform has reported; the mod's own observer on the player stands down.
static BOOL sg_platformReported = NO;

void SGAddPlayerStateObserver(id<SGPlayerStateObserver> observer) {
    if (!observer) return;
    os_unfair_lock_lock(&sg_stateLock);
    if (!sg_stateObservers) sg_stateObservers = [NSHashTable weakObjectsHashTable];
    [sg_stateObservers addObject:observer];
    os_unfair_lock_unlock(&sg_stateLock);
}

SPTPlayerState *SGPlayerState(void) {
    os_unfair_lock_lock(&sg_stateLock);
    SPTPlayerState *state = sg_playerState;
    os_unfair_lock_unlock(&sg_stateLock);
    return state;
}

id SGPlayerInstance(void) {
    return sg_player;
}

// The player reports from whatever thread it likes; the reference is kept on the main one.
static void notePlayer(id player) {
    if (!player) return;
    if (NSThread.isMainThread) {
        sg_player = player;
        return;
    }
    dispatch_async(dispatch_get_main_queue(), ^{ sg_player = player; });
}

static void publish(SPTPlayerState *state) {
    // The state object itself is new with every position report; the key is what observers hear
    // about, including repeat-only changes (PlayerControl.m).
    NSString *key = SGPlayerStateChangeKey(state);
    NSMutableArray<id<SGPlayerStateObserver>> *observers = nil;
    os_unfair_lock_lock(&sg_stateLock);
    sg_playerState = state;
    if (![key isEqualToString:sg_stateKey]) {
        sg_stateKey = key;
        NSArray *all = sg_stateObservers.allObjects;
        observers = [NSMutableArray arrayWithCapacity:all.count];
        for (id observer in all) if (observer) [observers addObject:observer];
    }
    os_unfair_lock_unlock(&sg_stateLock);
    for (id<SGPlayerStateObserver> observer in observers) [observer playerStateDidChange:state];
}

static void report(id state, BOOL platform) {
    if (![state isKindOfClass:objc_getClass("SPTPlayerState")]) return;
    dispatch_block_t apply = ^{
        if (platform) sg_platformReported = YES;
        else if (sg_platformReported) return;
        publish(state);
    };
    if (NSThread.isMainThread) apply();
    else dispatch_async(dispatch_get_main_queue(), apply);
}

@interface SGPlayerObserver : NSObject
@end

@implementation SGPlayerObserver
- (void)player:(id)player stateDidChange:(id)state {
    notePlayer(player);
    report(state, NO);
}
@end

static SGPlayerObserver *sg_ownObserver;

%hook _TtC23NowPlaying_PlatformImpl28StatefulPlayerImplementation
- (void)player:(id)player stateDidChange:(id)state {
    %orig;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        SGLog(@"player state: from %@, a %@, on the main thread %d", [player class], [state class], NSThread.isMainThread);
    });
    notePlayer(player);
    report(state, YES);
}
%end

// Observers are added from several threads as the app starts; the first player seen is the one
// watched, the way KaraokeSource.x takes the first player the app asks.
%hook SPTEsperantoPlayer
- (void)addPlayerObserver:(id)observer {
    %orig;
    id player = self;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        dispatch_async(dispatch_get_main_queue(), ^{
            sg_player = player;
            sg_ownObserver = [SGPlayerObserver new];
            [(id<SPTPlayer>)player addPlayerObserver:sg_ownObserver];
            id state = [player respondsToSelector:@selector(state)] ? [(id<SPTPlayer>)player state] : nil;
            if (state) report(state, NO);
        });
    });
}
%end

%ctor {
    %init;
    SGRequireClasses(@[@"_TtC23NowPlaying_PlatformImpl28StatefulPlayerImplementation", @"SPTEsperantoPlayer", @"SPTPlayerState"]);
}
