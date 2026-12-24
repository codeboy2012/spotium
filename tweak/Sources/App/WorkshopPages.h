// Workshop pages in Mod Settings: the entry point's value and the Workshop, category and preset
// surfaces. The pages read and write through SGWorkshopCatalog and the existing Spotium settings
// keys; they are a view over the shared model, not a second store.
#import <UIKit/UIKit.h>

// "N available" for the Workshop row in Mod Settings.
NSString *SGWorkshopSummary(void);
// The Workshop root page: the six categories, local content status, reload and problem reports.
UIViewController *SGWorkshopPage(void);
