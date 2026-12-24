// Build-time boundary between the production update channel and temporary testing infrastructure.
//
// Production builds (the default when SG_UPDATE_CHANNEL is undefined) check the historical PwEevee
// GitHub Releases endpoint. Testing builds compile with SG_UPDATE_CHANNEL=testing: update checks
// fail closed, so a development build never looks for or displays test metadata as an official
// release. Raw testing resources are available only when the testing channel AND
// SG_ENABLE_TESTING_RESOURCES=1 are both set; production code never builds that URL in.
#import <Foundation/Foundation.h>

extern NSString *const SGUpdateChannelProduction;
extern NSString *const SGUpdateChannelTesting;
extern NSString *const SGUpdateChannelUnknown;
// Policy name of a development-preview build (SG_DEVELOPMENT_PREVIEW=1 on the production channel).
// The build policy selection itself lives in UpdateParser (SGUpdatePolicyForBuild).
extern NSString *const SGUpdateChannelDevelopmentPreview;

// Single owner for the production Releases endpoint shared by Update.m and the channel boundary.
// SG_DEVELOPMENT_PREVIEW=1 redirects development builds to the temporary public repository; the
// default (0) keeps the historical endpoint so the temporary repository is never a permanent
// supported update channel.
#define SG_UPDATE_CHANNEL_PRODUCTION_URL @"https://api.github.com/repos/codeboy2012/PwEevee/releases?per_page=20"
#define SG_UPDATE_DEVELOPMENT_PREVIEW_URL @"https://api.github.com/repos/codeboy2012/spotium/releases?per_page=20"

// "production", "testing" or "unknown" from the build. Unknown/mistyped channel values fail
// closed: update checks are disabled and no endpoint or testing resource base is returned.
NSString *SGUpdateChannelCompiled(void);
BOOL SGUpdateChannelIsTesting(void);
// YES only in production builds. Production update checking is the only path that may contact
// GitHub releases; testing and unknown channels never check.
BOOL SGUpdateChannelAllowsUpdateChecks(void);
// The Releases API URL for this build: the temporary Spotium repository in a development preview,
// the production endpoint otherwise, or nil when this build must not check for updates.
NSString *SGUpdateChannelUpdateURL(void);
// YES only when compiled with SG_DEVELOPMENT_PREVIEW=1.
BOOL SGUpdateChannelIsDevelopmentPreview(void);
// Base URL for raw testing resources under the temporary public repository, or nil in production
// builds and in testing builds built without SG_ENABLE_TESTING_RESOURCES=1.
NSString *SGUpdateChannelTestingResourceBaseURL(void);
