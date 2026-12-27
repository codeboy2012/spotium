// About: where the build points its user, and whether GitHub has a newer release (Update.m,
// UpdatePage.m). The status is a string for the Updates row; the page's ticker reads it, so the
// check needs no callback, and a check that lands posts SGUpdateCheckedNotification for the page
// that is open at the time. SGCheckForUpdate(NO) respects a six hour cache, SGCheckForUpdate(YES)
// always asks.
#import <UIKit/UIKit.h>
#import "Settings/SGModPage.h"

extern NSString *const SGUpdateCheckedNotification;   // on the main thread, after a check ends either way

// One line of a release's changelog: what changed, under the heading Release Please put it under,
// and the commit it came from.
@interface SGUpdateChange : NSObject
@property (nonatomic, copy) NSString *kind;   // "Features", "Fixes", ... as the release names it
@property (nonatomic, copy) NSString *text;
@property (nonatomic, copy) NSString *url;    // the commit, nil for a line written by hand
@end

// One GitHub release, as the last check stored it.
@interface SGUpdateRelease : NSObject
@property (nonatomic, copy) NSString *version;   // without the tag's v
@property (nonatomic, copy) NSString *date;      // ISO 8601, as GitHub publishes it
@property (nonatomic, copy) NSString *url;       // the release page, where the .deb is
@property (nonatomic, copy) NSString *downloadURL; // first usable release asset, or empty when absent
@property (nonatomic, copy) NSArray<SGUpdateChange *> *changes;
@property (nonatomic) BOOL developmentPreview;   // YES only for a development-preview (alpha) update
@end

NSArray<SGUpdateRelease *> *SGUpdateReleases(void);   // newest first, empty until a check lands
SGUpdateRelease *SGUpdateNewestRelease(void);
NSString *SGUpdateVersion(void);  // nil unless GitHub has a release newer than this build
NSString *SGUpdateDisplayVersion(void);  // nil or the newer version labelled as a development preview (alpha) when applicable
BOOL SGUpdateHasChecked(void);    // YES after at least one successful check, even with no stable releases
BOOL SGUpdateIsNewer(NSString *version);   // whether that release is newer than the build running
NSString *SGUpdateStatus(void);
void SGCheckForUpdate(BOOL force);
UIViewController *SGUpdatePage(void);   // UpdatePage.m: the state and the changelog
UIViewController *SGLicensesPage(void); // Licenses.m: the mod's license and the third-party ones it ships

// Usage.m: schedules the daily check and keeps the install report body for a future Spotium update
// service. The GitHub check does not send it. The key sits outside "spotifyglass." so that Reset all
// settings neither switches the daily check off nor undoes an opt-out.
#define SGKeyUsage @"spotipw.usage"
NSData *SGUsageBody(void);
BOOL SGUsageOwed(void);        // on, and not yet checked this UTC day
void SGUsageNoteAsked(void);

// UpdateNotice.m: the sheet a release newer than this build brings on its own, a few seconds after
// Spotify comes up, once per release. Watched from the settings %ctor; the switch is on the Updates
// page and takes effect at once.
#define SGKeyUpdateNotice @"spotifyglass.update.notice"
void SGWatchForUpdates(void);


// Whether the now playing card on the lock screen can open this build. It depends on the signature,
// not on the mod: iOS launches by the App ID of the application-identifier entitlement, so a build
// whose bundle id is not that App ID cannot be opened from the card. Signing.m says so once.
extern NSString *const SGSigningHelpURL;
NSString *SGSigningAppIdentifier(void);      // App ID without the team prefix, nil if unreadable
BOOL SGSigningOpensFromLockScreen(void);     // YES when unreadable, so a build that works stays quiet
SGModRow *SGSigningWarningRow(void);          // nil while the signature is sound
void SGCheckSigningOnce(void);
void SGShowSigningFixIfPending(void);   // the sheet the tour held back, if any

// Backup.m: the settings out to a JSON file through the share sheet, and back in from one, replacing
// what is set and restarting. SGConfirmResetSettings asks first, then resets every Spotium setting and
// restarts Spotify (AboutSettings.m).
void SGExportSettings(void);
void SGImportSettings(void);
void SGConfirmResetSettings(void);

UIViewController *SGAboutPage(void);   // the Mod Info page
UIViewController *SGProblemReportsPage(void);
UIViewController *SGAppLanguagePage(void);
// Reports.m: offer a local report captured after an uncaught exception on the next usable launch.
void SGWatchForProblemReports(void);
// AppIcon.m: the picker for the alternate icons scripts/app-icons.py adds to the IPA; nil when the build has none.
SGModRow *SGAppIconRow(void);
