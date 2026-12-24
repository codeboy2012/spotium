// Host check for the build-time update channel boundary. Built twice by harness/phase14/test.sh:
// once as a default production build and once with SG_UPDATE_CHANNEL=testing. Exits non-zero when
// a production build could reach testing resources or a testing build could query releases.
#import <Foundation/Foundation.h>
#import "App/About/UpdateChannel.h"

static int failures = 0;
static void expect(BOOL condition, NSString *what) {
    if (!condition) {
        fprintf(stderr, "FAIL: %s\n", what.UTF8String);
        failures++;
    }
}

int main(int argc, char *argv[]) {
    @autoreleasepool {
        NSString *mode = argc > 1 ? @(argv[1]) : @"production";
        BOOL testing = [mode isEqualToString:@"testing"];
        BOOL unknown = [mode isEqualToString:@"unknown"];
        BOOL preview = [mode isEqualToString:@"preview"];
        BOOL resources = argc > 2 && [@(argv[2]) isEqualToString:@"resources"];
        NSString *channel = SGUpdateChannelCompiled();
        printf("channel=%s allowsUpdates=%d updateURL=%s testingBase=%s\n",
               channel.UTF8String, SGUpdateChannelAllowsUpdateChecks(),
               SGUpdateChannelUpdateURL().UTF8String ?: "(nil)",
               SGUpdateChannelTestingResourceBaseURL().UTF8String ?: "(nil)");
        if (testing) {
            expect([channel isEqualToString:SGUpdateChannelTesting], @"testing build reports testing channel");
            expect(!SGUpdateChannelAllowsUpdateChecks(), @"testing build never checks for updates");
            expect(SGUpdateChannelUpdateURL() == nil, @"testing build has no releases endpoint");
            if (resources) {
                expect([SGUpdateChannelTestingResourceBaseURL() isEqualToString:@"https://raw.githubusercontent.com/codeboy2012/spotium/main/"],
                       @"explicit testing resource build gets the raw testing base");
            } else {
                expect(SGUpdateChannelTestingResourceBaseURL() == nil, @"testing build without resource flag gets no testing URL");
            }
        } else if (unknown) {
            expect([channel isEqualToString:SGUpdateChannelUnknown], @"unknown build reports unknown channel");
            expect(!SGUpdateChannelIsTesting(), @"unknown channel is not a testing build");
            expect(!SGUpdateChannelAllowsUpdateChecks(), @"unknown channel fails closed and disables update checks");
            expect(SGUpdateChannelUpdateURL() == nil, @"unknown channel has no releases endpoint");
            expect(SGUpdateChannelTestingResourceBaseURL() == nil, @"unknown channel never resolves the testing repository");
        } else if (preview) {
            expect([channel isEqualToString:SGUpdateChannelProduction], @"preview build keeps the explicit production channel");
            expect(SGUpdateChannelIsDevelopmentPreview(), @"preview build reports development-preview mode");
            expect(SGUpdateChannelAllowsUpdateChecks(), @"development preview may test update checks against the temporary repository");
            NSString *url = SGUpdateChannelUpdateURL();
            expect([url isEqualToString:@"https://api.github.com/repos/codeboy2012/spotium/releases?per_page=20"],
                   @"development preview asks the temporary spotium repository");
            expect([url rangeOfString:@"PwEevee"].location == NSNotFound, @"development preview never asks PwEevee");
            expect(SGUpdateChannelTestingResourceBaseURL() == nil, @"development preview does not expose raw testing resources");
        } else {
            expect([channel isEqualToString:SGUpdateChannelProduction], @"default build reports production channel");
            expect(SGUpdateChannelAllowsUpdateChecks(), @"production build allows update checks");
            expect(!SGUpdateChannelIsDevelopmentPreview(), @"default build is not a development preview");
            expect([SGUpdateChannelUpdateURL() isEqualToString:SG_UPDATE_CHANNEL_PRODUCTION_URL],
                   @"production build keeps the PwEevee releases endpoint");
            expect(SGUpdateChannelTestingResourceBaseURL() == nil, @"production build never resolves the testing repository");
        }
        return failures ? 1 : 0;
    }
}
