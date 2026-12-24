#import "UpdateChannel.h"

#ifndef SG_UPDATE_CHANNEL
#define SG_UPDATE_CHANNEL "production"
#endif
#ifndef SG_ENABLE_TESTING_RESOURCES
#define SG_ENABLE_TESTING_RESOURCES 0
#endif
#ifndef SG_DEVELOPMENT_PREVIEW
#define SG_DEVELOPMENT_PREVIEW 0
#endif

NSString *const SGUpdateChannelProduction = @"production";
NSString *const SGUpdateChannelTesting = @"testing";
NSString *const SGUpdateChannelUnknown = @"unknown";
NSString *const SGUpdateChannelDevelopmentPreview = @"development-preview";

#if SG_ENABLE_TESTING_RESOURCES
static NSString *const kTestingResourcesBase = @"https://raw.githubusercontent.com/codeboy2012/spotium/main/";
#endif

NSString *SGUpdateChannelCompiled(void) {
    NSString *value = [@(SG_UPDATE_CHANNEL) lowercaseString];
    if ([value isEqualToString:SGUpdateChannelTesting]) return SGUpdateChannelTesting;
    if ([value isEqualToString:SGUpdateChannelProduction]) return SGUpdateChannelProduction;
    return SGUpdateChannelUnknown;
}

BOOL SGUpdateChannelIsTesting(void) {
    return [SGUpdateChannelCompiled() isEqualToString:SGUpdateChannelTesting];
}

BOOL SGUpdateChannelIsDevelopmentPreview(void) {
    return SG_DEVELOPMENT_PREVIEW != 0;
}

BOOL SGUpdateChannelAllowsUpdateChecks(void) {
    // Fail closed: only the explicit production channel may query release metadata. A development
    // preview uses that channel against the temporary repository, never PwEevee.
    return [SGUpdateChannelCompiled() isEqualToString:SGUpdateChannelProduction];
}

NSString *SGUpdateChannelUpdateURL(void) {
    if (!SGUpdateChannelAllowsUpdateChecks()) return nil;
#if SG_DEVELOPMENT_PREVIEW
    return SG_UPDATE_DEVELOPMENT_PREVIEW_URL;
#else
    return SG_UPDATE_CHANNEL_PRODUCTION_URL;
#endif
}

NSString *SGUpdateChannelTestingResourceBaseURL(void) {
    if (!SGUpdateChannelIsTesting()) return nil;
#if SG_ENABLE_TESTING_RESOURCES
    return kTestingResourcesBase;
#else
    return nil;
#endif
}
