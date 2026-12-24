// Shake to report a problem (CH-AS-05): with the switch on, shaking the phone while Spotify is up
// opens Spotium's own local problem reports page (Shared/Diagnostics and App/About). Nothing leaves
// the device; the page's report actions are local files and the iOS share sheet.
#import <UIKit/UIKit.h>
#import "Core/SGCore.h"
#import "Settings/SGPageStyle.h"
#import "Settings/SGPage.h"
#import "Shared/Diagnostics/SGProblemReportStore.h"
#import "PrivacyGuard.h"
#import "Privacy.h"

static NSTimeInterval sg_lastShakeReport;

%hook UIWindow

- (void)motionEnded:(UIEventSubtype)motion withEvent:(UIEvent *)event {
    if (motion == UIEventSubtypeMotionShake && SGFlag(SGKeyShakeToReport, NO)) {
        NSTimeInterval now = NSDate.date.timeIntervalSinceReferenceDate;
        UIViewController *top = SGTopController();
        BOOL busy = !top || top.presentedViewController != nil || [top isKindOfClass:UIAlertController.class];
        if (SGShakeToReportShouldOpen(YES, busy, now, sg_lastShakeReport)) {
            sg_lastShakeReport = now;
            SGShowPage(top, SGProblemReportsPage());
            SGLog(@"privacy: shake opened the local problem reports");
        }
    }
    %orig;
}

%end

%ctor {
    %init;
}
