// Hardware keyboard shortcuts (Phase 7; feature CH-EI-09), under either look.
// Adapted for Spotium from Vitrine's Shared/KeyCommands/KeyCommands.x (GPL-3.0; Vitrine
// contributors; audited at commit 25deb9a6c40ed23696f982c8744a3b7daf0757a8; see
// docs/research/vitrine/vitrine-porting-status.md).
//
// Space plays or pauses, Cmd+Right skips to the next track and Cmd+Left to the previous one. The
// commands are added to the root controller's own list so they also show in the iPad keyboard
// shortcut list. They are refused while a text field is typing, so the field keeps Space and the
// cursor moves. KeyCommands.x hooks ContainerUI_RootUIInternalImpl.RootViewController, looked up at
// runtime; the class is present in Spotify 9.2.4, 9.1.90 and 9.2.8.
#import <UIKit/UIKit.h>

// The existing commands plus the three shortcuts this module adds. A shortcut Spotify already
// defines with the same key and modifiers is not added twice.
NSArray<UIKeyCommand *> *SGKeyCommandsAddingTo(NSArray<UIKeyCommand *> *existing);
// Whether `action` is one of the three shortcuts above.
BOOL SGKeyCommandIsOurs(SEL action);
// Whether the window's first responder accepts text input, the guard that gives keys back to a field.
BOOL SGKeyCommandTypingIn(UIWindow *window);
