// Workshop adapter for lock-screen lyric styles. These styles map only to the lock-screen lyrics
// options Spotium already supports (on/off, splitting long lines, and the gap between lines).
// Arbitrary lock-screen CSS or layout replacement is not available to this project.
#import "Shared/Workshop/SGWorkshopAdapter.h"

@interface SGWorkshopLockScreenAdapter : NSObject <SGWorkshopContentAdapter>
@end
