// Hardware keyboard shortcuts (Phase 7; feature CH-EI-09), under either look.
// Adapted for Spotium from Vitrine's Shared/KeyCommands/KeyCommands.x (GPL-3.0; Vitrine
// contributors; audited at commit 25deb9a6c40ed23696f982c8744a3b7daf0757a8; see
// docs/research/vitrine/vitrine-porting-status.md).
#import <objc/runtime.h>
#import "KeyCommands.h"

static NSString *const kPlayPauseName = @"sg_playPause";
static NSString *const kNextName = @"sg_next";
static NSString *const kPreviousName = @"sg_previous";

static BOOL hasCommand(NSArray<UIKeyCommand *> *commands, NSString *input, UIKeyModifierFlags flags) {
    for (UIKeyCommand *command in commands) {
        if ([command.input isEqualToString:input] && command.modifierFlags == flags) return YES;
    }
    return NO;
}

NSArray<UIKeyCommand *> *SGKeyCommandsAddingTo(NSArray<UIKeyCommand *> *existing) {
    NSArray<UIKeyCommand *> *theirs = [existing isKindOfClass:NSArray.class] ? existing : @[];
    NSMutableArray<UIKeyCommand *> *commands = [theirs mutableCopy];
    void (^add)(NSString *, NSString *, NSString *, UIKeyModifierFlags) =
        ^(NSString *title, NSString *input, NSString *name, UIKeyModifierFlags flags) {
        if (hasCommand(theirs, input, flags)) return;
        UIKeyCommand *command = [UIKeyCommand commandWithTitle:title image:nil action:NSSelectorFromString(name)
                                                         input:input modifierFlags:flags propertyList:nil];
        if (command) [commands addObject:command];
    };
    add(@"Play/Pause", @" ", kPlayPauseName, 0);
    add(@"Next Track", UIKeyInputRightArrow, kNextName, UIKeyModifierCommand);
    add(@"Previous Track", UIKeyInputLeftArrow, kPreviousName, UIKeyModifierCommand);
    return commands;
}

BOOL SGKeyCommandIsOurs(SEL action) {
    return sel_isEqual(action, NSSelectorFromString(kPlayPauseName)) ||
           sel_isEqual(action, NSSelectorFromString(kNextName)) ||
           sel_isEqual(action, NSSelectorFromString(kPreviousName));
}

BOOL SGKeyCommandTypingIn(UIWindow *window) {
    if (![window isKindOfClass:UIWindow.class]) return NO;
    @try {
        id responder = [window valueForKey:@"firstResponder"];
        return [responder conformsToProtocol:@protocol(UITextInput)];
    } @catch (__unused NSException *exception) {
        return NO;
    }
}
