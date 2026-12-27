// PlayerControl.h says what these commands do. Every selector is looked up at call time:
// ESPContext and SPTPlayerTrack exist in the app, not in a header, and playContext:... is private.
#import <objc/message.h>
#import "Core/SGCore.h"
#import "Shared/Player/PlayerState.h"
#import "Shared/Player/PlayerControl.h"

static NSString *stateKeyURI(id uri) {
    if ([uri isKindOfClass:NSString.class]) return uri;
    if ([uri isKindOfClass:NSURL.class]) return ((NSURL *)uri).absoluteString;
    return nil;
}

NSString *SGPlayerStateChangeKey(SPTPlayerState *state) {
    if (!state) return nil;
    SPTPlayerOptions *options = [state respondsToSelector:@selector(options)] ? state.options : nil;
    BOOL shuffling = [options respondsToSelector:@selector(shufflingContext)] && options.shufflingContext;
    BOOL repeatingContext = [options respondsToSelector:@selector(repeatingContext)] && options.repeatingContext;
    BOOL repeatingTrack = [options respondsToSelector:@selector(repeatingTrack)] && options.repeatingTrack;
    return [NSString stringWithFormat:@"%@|%@|%d%d%d%d%d%d", stateKeyURI(state.track.URI), stateKeyURI(state.contextURI),
            state.isPaused, state.isPlaying, [state respondsToSelector:@selector(isLoading)] && state.isLoading,
            shuffling, repeatingContext, repeatingTrack];
}

static BOOL callObject(id target, NSString *name, id argument) {
    SEL selector = NSSelectorFromString(name);
    if (![target respondsToSelector:selector]) return NO;
    @try {
        ((void (*)(id, SEL, id))objc_msgSend)(target, selector, argument);
        return YES;
    } @catch (NSException *exception) {
        SGLog(@"player control: %@ threw %@", name, exception.reason);
        return NO;
    }
}

static BOOL callBool(id target, NSString *name, BOOL value) {
    SEL selector = NSSelectorFromString(name);
    if (![target respondsToSelector:selector]) return NO;
    @try {
        ((void (*)(id, SEL, BOOL))objc_msgSend)(target, selector, value);
        return YES;
    } @catch (NSException *exception) {
        SGLog(@"player control: %@ threw %@", name, exception.reason);
        return NO;
    }
}

static BOOL callNoArgument(id target, NSString *name) {
    SEL selector = NSSelectorFromString(name);
    if (![target respondsToSelector:selector]) return NO;
    @try {
        ((void (*)(id, SEL))objc_msgSend)(target, selector);
        return YES;
    } @catch (NSException *exception) {
        SGLog(@"player control: %@ threw %@", name, exception.reason);
        return NO;
    }
}

BOOL SGPlayerPlayURI(NSString *uri) {
    if (![uri isKindOfClass:NSString.class] || !uri.length) return NO;
    id player = SGPlayerInstance();
    if (!player) return NO;
    Class contextClass = NSClassFromString(@"ESPContext");
    SEL setURI = NSSelectorFromString(@"setUri:");
    SEL play = NSSelectorFromString(@"playContext:options:loggingParams:origin:");
    if (!contextClass || ![player respondsToSelector:play]) return NO;
    @try {
        id context = [[contextClass alloc] init];
        if (![context respondsToSelector:setURI]) return NO;
        ((void (*)(id, SEL, id))objc_msgSend)(context, setURI, uri);
        ((void (*)(id, SEL, id, id, id, id))objc_msgSend)(player, play, context, nil, nil, nil);
        return YES;
    } @catch (NSException *exception) {
        SGLog(@"player control: could not play the track (%@)", exception.name);
        return NO;
    }
}

BOOL SGPlayerTogglePlayPause(void) {
    id player = SGPlayerInstance();
    if (!player) return NO;
    id state = nil;
    if ([player respondsToSelector:@selector(state)]) state = ((id<SPTPlayer>)player).state;
    if (!state) state = SGPlayerState();
    BOOL paused = state && [state respondsToSelector:@selector(isPaused)] && ((SPTPlayerState *)state).isPaused;
    BOOL playing = state && [state respondsToSelector:@selector(isPlaying)] && ((SPTPlayerState *)state).isPlaying;
    NSString *command = paused || !playing ? @"resume:" : @"pause:";
    return callObject(player, command, nil);
}

BOOL SGPlayerSkipToNext(void) {
    id player = SGPlayerInstance();
    if (!player) return NO;
    if ([player respondsToSelector:NSSelectorFromString(@"skipToNextTrackWithOptions:")]) {
        return callObject(player, @"skipToNextTrackWithOptions:", nil);
    }
    return callNoArgument(player, @"skipToNextTrack");
}

BOOL SGPlayerSkipToPrevious(void) {
    id player = SGPlayerInstance();
    if (!player) return NO;
    if ([player respondsToSelector:NSSelectorFromString(@"skipToPreviousTrackWithOptions:")]) {
        return callObject(player, @"skipToPreviousTrackWithOptions:", nil);
    }
    return callNoArgument(player, @"skipToPreviousTrack");
}

BOOL SGPlayerSeekTo(double seconds) {
    if (!isfinite(seconds) || seconds < 0) return NO;
    id player = SGPlayerInstance();
    SEL selector = NSSelectorFromString(@"seekTo:");
    if (!player || ![player respondsToSelector:selector]) return NO;
    @try {
        ((void (*)(id, SEL, double))objc_msgSend)(player, selector, seconds);
        return YES;
    } @catch (NSException *exception) {
        SGLog(@"player control: seekTo: threw %@", exception.reason);
        return NO;
    }
}

BOOL SGPlayerSetShuffle(BOOL on) {
    id player = SGPlayerInstance();
    return player ? callBool(player, @"setShufflingContext:", on) : NO;
}

NSDictionary<NSString *, NSNumber *> *SGPlayerControlCapabilities(void) {
    id player = SGPlayerInstance();
    BOOL exists = player != nil;
    BOOL toggle = exists && [player respondsToSelector:NSSelectorFromString(@"pause:")] && [player respondsToSelector:NSSelectorFromString(@"resume:")];
    BOOL next = exists && ([player respondsToSelector:NSSelectorFromString(@"skipToNextTrackWithOptions:")] || [player respondsToSelector:NSSelectorFromString(@"skipToNextTrack")]);
    BOOL previous = exists && ([player respondsToSelector:NSSelectorFromString(@"skipToPreviousTrackWithOptions:")] || [player respondsToSelector:NSSelectorFromString(@"skipToPreviousTrack")]);
    BOOL seek = exists && [player respondsToSelector:NSSelectorFromString(@"seekTo:")];
    BOOL shuffle = exists && [player respondsToSelector:NSSelectorFromString(@"setShufflingContext:")];
    BOOL repeat = exists && [player respondsToSelector:NSSelectorFromString(@"setRepeatingTrack:")] && [player respondsToSelector:NSSelectorFromString(@"setRepeatingContext:")];
    BOOL supported = toggle || next || previous || seek || shuffle || repeat;
    return @{
        @"supported": @(supported),
        @"toggle": @(toggle),
        @"previous": @(previous),
        @"next": @(next),
        @"seek": @(seek),
        @"shuffle": @(shuffle),
        @"repeat": @(repeat),
    };
}

BOOL SGPlayerSetRepeatMode(NSString *mode) {
    if (![mode isKindOfClass:NSString.class]) return NO;
    id player = SGPlayerInstance();
    if (!player) return NO;
    BOOL off = [mode isEqualToString:@"off"];
    BOOL context = [mode isEqualToString:@"context"];
    BOOL track = [mode isEqualToString:@"track"];
    if (!off && !context && !track) return NO;
    BOOL did = NO;
    SEL contextSelector = NSSelectorFromString(@"setRepeatingContext:");
    SEL trackSelector = NSSelectorFromString(@"setRepeatingTrack:");
    BOOL canContext = [player respondsToSelector:contextSelector];
    BOOL canTrack = [player respondsToSelector:trackSelector];
    if (off || context) {
        if (!canContext && !canTrack) return NO;
        if (canContext) did = callBool(player, @"setRepeatingContext:", context) || did;
        if (canTrack) did = callBool(player, @"setRepeatingTrack:", NO) || did;
        if (context) return did;
    }
    if (track) {
        if (!canTrack) return NO;
        if (canContext) did = callBool(player, @"setRepeatingContext:", NO) || did;
        did = callBool(player, @"setRepeatingTrack:", YES) || did;
    }
    return did;
}
