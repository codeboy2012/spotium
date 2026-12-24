// Runs the App Shortcuts (AppShortcuts.swift) against the player and sleep timer. The intents run
// in Spotify's process, so they post one notification from there to reach the tweak. Main thread only.
#import <UIKit/UIKit.h>
#import "Core/SGCore.h"
#import "Headers/SPTPlayer.h"
#import "Shared/HeadGestures/HeadGestures.h"
#import "Shared/Lyrics/Lyrics.h"
#import "Shared/Player/SleepTimer.h"

static id sg_shortcutObserver;

static void SGShortcutRun(NSString *action) {
    NSArray<NSString *> *parts = [action componentsSeparatedByString:@":"];
    NSString *name = parts.firstObject;
    id<SPTPlayer> player = SGKaraokePlayer();
    if (![player conformsToProtocol:@protocol(SPTPlayer)] && ![player respondsToSelector:@selector(pause:)] && ![player respondsToSelector:@selector(state)]) {
        player = nil;
    }
    SPTPlayerState *state = [player respondsToSelector:@selector(state)] ? player.state : nil;
    id result = nil;
    if ([name isEqualToString:@"like"]) {
        SGLikePlayingTrack();
    } else if ([name isEqualToString:@"toggle"]) {
        if (state) result = state.isPaused ? [player resume:nil] : [player pause:nil];
    } else if ([name isEqualToString:@"next"]) {
        if (state) result = [player skipToNextTrackWithOptions:nil];
    } else if ([name isEqualToString:@"previous"]) {
        if (state) result = [player skipToPreviousTrackWithOptions:nil];
    } else if ([name isEqualToString:@"sleep"]) {
        NSInteger minutes = parts.count > 1 ? parts[1].integerValue : 30;
        if (minutes <= 0) minutes = 30;
        SGSetSleepTimer(SGSleepTimerAtTime, minutes * 60);
    } else {
        SGLog(@"shortcut: unknown action %@", action);
        return;
    }
    SGLog(@"shortcut: %@ -> %@", action, result);
}

__attribute__((constructor)) static void SGShortcutsInit(void) {
    if (@available(iOS 17.0, *)) {
        sg_shortcutObserver = [NSNotificationCenter.defaultCenter addObserverForName:@"SpotiumShortcutCommand"
            object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) {
                NSString *action = [note.object isKindOfClass:NSString.class] ? note.object : nil;
                if (action.length) SGShortcutRun(action);
            }];
    }
}
