// Client for the public Spotium website API (/api/v1). It is read-only, never sends account,
// device or Spotify data, and never blocks startup or the main thread.
//
// Base URLs are fixed and HTTPS-only: the canonical domain first, the backup domain only after a
// transport failure, HTTP 429 or HTTP 5xx. An invalid 200 response or another 4xx is a legitimate
// answer from the main domain and is not hidden by the backup domain. Cached responses are kept
// separately for production and development-preview builds through SGUpdateCacheKey.
#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

typedef NS_ENUM(NSInteger, SGWebsiteAPIOutcome) {
    SGWebsiteAPIOutcomeSuccess = 0,       // valid production API answer (may list zero releases)
    SGWebsiteAPIOutcomeUnavailable = 1,   // both domains failed at transport/429/5xx level
    SGWebsiteAPIOutcomeInvalid = 2,       // server answered, but not with a valid v1 payload
};

extern NSString *const SGWebsiteAPIDidUpdateNotification;   // posted on the main thread
extern NSString *const SGWebsiteAPIMainBaseURL;
extern NSString *const SGWebsiteAPIBackupBaseURL;

// Production update source only: the production channel keeps its canonical PwEevee releases and
// maps the API answer into GitHub-shaped JSON so SGUpdateHandleResponse applies the existing
// production validation. Development-preview builds keep their strict GitHub preview check and
// never call this (they get SGWebsiteAPIOutcomeInvalid).
void SGWebsiteAPIFetchProductionReleases(void (^done)(NSData *data, SGWebsiteAPIOutcome outcome, NSString *failure));

// Background refresh of /status and /notices, at most once per TTL unless `force` is YES. Duplicate
// simultaneous refreshes are coalesced. Never called in testing builds.
void SGWebsiteAPIRefresh(BOOL force);
BOOL SGWebsiteAPIHasCachedData(void);

// Cached, validated, unexpired and non-dismissed notices for this build's channel, in server order.
NSArray<NSDictionary<NSString *, id> *> *SGWebsiteAPIVisibleNotices(void);
// Remembers one notice dismissal by its server-provided dismissId (bounded to the last 200).
void SGWebsiteAPIDismissNotice(NSString *dismissId);
// Active maintenance or offline message from the cached /status answer, or nil.
NSString *SGWebsiteAPIMaintenanceMessage(void);
// Short status for the Mod Info row ("maintenance", "2 announcements", "no announcements", ...).
NSString *SGWebsiteAPIStatusSummary(void);

// Announcements page (WebsitePages.m).
UIViewController *SGWebsiteNoticesPage(void);
