// Hardware keyboard shortcuts (Phase 7; feature CH-EI-09), under either look.
// Adapted for Spotium from Vitrine's Shared/KeyCommands/KeyCommands.x (GPL-3.0; Vitrine
// contributors; audited at commit 25deb9a6c40ed23696f982c8744a3b7daf0757a8; see
// docs/research/vitrine/vitrine-porting-status.md).
//
// Spotify's root controller (ContainerUI_RootUIInternalImpl.RootViewController) hands its
// keyCommands to the system. The class name has a dot, so Logos cannot name it directly; the
// constructor resolves it with objc_getClass and hands the class to the group.
#import <objc/runtime.h>
#import "Core/SGCore.h"
#import "Shared/Player/KeyCommands.h"
#import "Shared/Player/PlayerControl.h"
#import "Shared/Player/PlayerState.h"

%hook ContainerUI_RootUIInternalImpl_RootViewController

- (NSArray<UIKeyCommand *> *)keyCommands {
    return SGKeyCommandsAddingTo(%orig);
}

- (BOOL)canPerformAction:(SEL)action withSender:(id)sender {
    if (SGKeyCommandIsOurs(action)) {
        UIWindow *window = ((UIViewController *)self).viewIfLoaded.window;
        return !SGKeyCommandTypingIn(window) && SGPlayerInstance() != nil;
    }
    return %orig;
}

%new
- (void)sg_playPause {
    SGPlayerTogglePlayPause();
}

%new
- (void)sg_next {
    SGPlayerSkipToNext();
}

%new
- (void)sg_previous {
    SGPlayerSkipToPrevious();
}

%end

%ctor {
    Class root = objc_getClass("ContainerUI_RootUIInternalImpl.RootViewController");
    if (!root) {
        SGLog(@"key commands: root view controller class not found, shortcuts skipped");
        return;
    }
    %init(ContainerUI_RootUIInternalImpl_RootViewController = root);
}
