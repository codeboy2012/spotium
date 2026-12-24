// Environment warnings (Phase 7; feature CH-EI-11). Mod Settings shows a red warning row when the
// running Spotify build differs from what Spotium is made for, when another lyrics tweak is
// injected, or when Spotify's Info.plist lacks a key one of Spotium's features needs. Tapping a row
// explains what it means. There is no launch alert.
#import <UIKit/UIKit.h>
#import "Settings/SGModPage.h"

// The warning rows to show now, empty when the environment is as expected. Main thread.
NSArray<SGModRow *> *SGEnvironmentWarningRows(void);
// Logs the same state once at launch, so a device log records the environment without a UI visit.
void SGLogEnvironmentState(void);
