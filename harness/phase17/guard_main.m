// Phase 17 host checks: the pure environment rules behind the compatibility guards and the shake
// reporting rule. No UIKit, no device.
#import <Foundation/Foundation.h>
#import <sys/stat.h>
#import "Core/SGEnvironment.h"
#import "Shared/Privacy/PrivacyGuard.h"

static int failures = 0;
#define CHECK(condition, ...) do { \
    if (condition) { printf("ok: "); } else { failures++; printf("FAIL: "); } \
    printf(__VA_ARGS__); printf("\n"); \
} while (0)

int main(void) {
    @autoreleasepool {
        // LiveContainer: the tweak environment variable and the guest bundle location.
        CHECK(SGLiveContainerBundle(@"/private/var/mobile/Containers/Data/Application/ABC/Documents/Applications/Spotify.app", @{}),
              "a guest app under Documents/Applications is LiveContainer");
        CHECK(SGLiveContainerBundle(@"/var/containers/Bundle/Application/ABC/Spotify.app", @{@"LC_GLOBAL_TWEAKS_FOLDER": @"/tmp/Tweaks"}),
              "LiveContainer's tweaks variable marks it");
        CHECK(!SGLiveContainerBundle(@"/var/containers/Bundle/Application/ABC/Spotify.app", @{}),
              "a normal installed bundle is not LiveContainer");
        CHECK(!SGLiveContainerBundle(nil, @{}), "nil bundle path is not LiveContainer");
        CHECK(!SGLiveContainerBundle(@"/var/containers/Bundle/Application/ABC/Spotify.app", @{@"LC_GLOBAL_TWEAKS_FOLDER": @""}),
              "an empty tweaks variable is ignored");

        // The Live Activity extension is present only with its signed executable in PlugIns.
        NSString *root = [NSTemporaryDirectory() stringByAppendingPathComponent:
                          [NSString stringWithFormat:@"phase17-guard-%@", NSUUID.UUID.UUIDString]];
        NSString *plugins = [root stringByAppendingPathComponent:@"PlugIns"];
        NSFileManager *files = NSFileManager.defaultManager;
        CHECK(!SGLiveActivityExtensionInPlugIns(nil) && !SGLiveActivityExtensionInPlugIns(@""),
              "no PlugIns path means no extension");
        CHECK(!SGLiveActivityExtensionInPlugIns(plugins), "a missing PlugIns folder means no extension");
        [files createDirectoryAtPath:plugins withIntermediateDirectories:YES attributes:nil error:nil];
        NSString *appex = [plugins stringByAppendingPathComponent:@"LiveWidget.appex"];
        [files createDirectoryAtPath:appex withIntermediateDirectories:YES attributes:nil error:nil];
        NSString *executable = [appex stringByAppendingPathComponent:@"LiveWidget"];
        NSDictionary *plist = @{@"CFBundleIdentifier": @"com.spotify.client.liveactivity",
                                @"CFBundleExecutable": @"LiveWidget",
                                @"NSExtension": @{@"NSExtensionPointIdentifier": @"com.apple.widgetkit-extension"}};
        [plist writeToFile:[appex stringByAppendingPathComponent:@"Info.plist"] atomically:YES];
        CHECK(!SGLiveActivityExtensionInPlugIns(plugins), "an appex without its executable is not the extension");
        [files createFileAtPath:executable contents:[NSData data] attributes:nil];
        chmod(executable.fileSystemRepresentation, 0755);
        CHECK(SGLiveActivityExtensionInPlugIns(plugins), "a widgetkit appex for .liveactivity is found");
        chmod(executable.fileSystemRepresentation, 0644);
        CHECK(!SGLiveActivityExtensionInPlugIns(plugins), "an appex without executable permission is not found");
        NSDictionary *other = @{@"CFBundleIdentifier": @"com.spotify.client.other",
                                @"CFBundleExecutable": @"LiveWidget",
                                @"NSExtension": @{@"NSExtensionPointIdentifier": @"com.apple.widgetkit-extension"}};
        [other writeToFile:[appex stringByAppendingPathComponent:@"Info.plist"] atomically:YES];
        chmod(executable.fileSystemRepresentation, 0755);
        CHECK(!SGLiveActivityExtensionInPlugIns(plugins), "another widget extension is not the Live Activity");
        NSDictionary *wrong = @{@"CFBundleIdentifier": @"com.spotify.client.liveactivity",
                                @"CFBundleExecutable": @"LiveWidget",
                                @"NSExtension": @{@"NSExtensionPointIdentifier": @"com.apple.share-services"}};
        [wrong writeToFile:[appex stringByAppendingPathComponent:@"Info.plist"] atomically:YES];
        CHECK(!SGLiveActivityExtensionInPlugIns(plugins), "a non-widget extension point is not the Live Activity");
        [files removeItemAtPath:root error:nil];

        // Shake to report: only when on, clear of other screens, and outside the cooldown.
        CHECK(SGShakeToReportShouldOpen(YES, NO, 100, 0), "an enabled shake opens the first report");
        CHECK(!SGShakeToReportShouldOpen(NO, NO, 100, 0), "the switch off does not open reports");
        CHECK(!SGShakeToReportShouldOpen(YES, YES, 100, 0), "a busy screen does not open reports");
        CHECK(!SGShakeToReportShouldOpen(YES, NO, 100.5, 100), "a second shake inside the cooldown is ignored");
        CHECK(SGShakeToReportShouldOpen(YES, NO, 102, 100), "a shake after the cooldown opens reports");
        CHECK(SGShakeToReportShouldOpen(YES, NO, 100, 200), "a clock that went backwards does not block reports");

        printf("Phase 17 guard tests: %d failures\n", failures);
        return failures ? 1 : 0;
    }
}
