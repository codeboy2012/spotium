// Privacy: telemetry blocking (Privacy.x), an NSURLProtocol that answers the analytics endpoints
// itself and counts what it stopped. On unless switched off.
#import <UIKit/UIKit.h>

#define SGKeyBlockTelemetry @"spotifyglass.blockTelemetry"
// Social proof in Search (Clutter.m); off unless switched on. The Search video switch lives in AdBlock.h.
#define SGKeyHideSocialProof @"spotifyglass.adblock.socialProof"
// Shake the phone in Spotify to open the local problem reports; off unless switched on (PrivacyShake.x).
#define SGKeyShakeToReport @"spotifyglass.shakeToReport"
// Clean tracking parameters from copied/shared open.spotify.com links; on unless switched off
// (CleanLinks.x, CleanLinks.m).
#define SGKeyCleanLinks @"spotifyglass.cleanLinks"


// The destinations it knows in the order it lists them, and how many requests to one of them it
// has answered instead of letting out (nil label for all of them).
NSArray<NSString *> *SGBlockedLabels(void);
NSUInteger SGBlockedCount(NSString *label);
void SGResetBlocked(void);

@class SGModSection;
// The telemetry switch and what it has stopped, shown on the Premium, ads & privacy page.
SGModSection *SGPrivacySection(void);
SGModSection *SGPrivacyCountersSection(void);

@class UIViewController;
// Privacy & tips: what Spotium blocks, stores locally and never sends (PrivacySettings.m).
UIViewController *SGPrivacyTipsPage(void);
