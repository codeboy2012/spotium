// Environment warnings (Phase 7; feature CH-EI-11).
#import <mach-o/dyld.h>
#import <string.h>
#import "Core/SGCore.h"
#import "Core/SGUIMode.h"
#import "Core/SGEnvironment.h"
#import "Core/SGSpotifySupport.h"
#import "Settings/SGPageStyle.h"
#import "Shared/LiveActivity/LiveActivity.h"
#import "App/Onboarding/EnvironmentWarning.h"

// Another tweak that also changes lyrics, lock screen lyrics or the audio session can fight Spotium's
// hooks. The image name and the class name are both checked; either one means it is injected.
static BOOL eeveeLoaded(void) {
    if (NSClassFromString(@"_TtC12EeveeSpotify27EeveeSettingsViewController")) return YES;
    uint32_t count = _dyld_image_count();
    for (uint32_t i = 0; i < count; i++) {
        const char *path = _dyld_get_image_name(i);
        if (!path) continue;
        const char *slash = strrchr(path, '/');
        const char *base = slash ? slash + 1 : path;
        if (strstr(base, "EeveeSpotify") != NULL) return YES;
    }
    return NO;
}

// LiveContainer re-hosts a guest app inside its own sandbox: the launcher sets a tweaks folder
// variable for the injected tweaks and the guest's bundle sits under Documents/Applications. Its
// launcher class, when present, is a third sign.
static BOOL liveContainerLoaded(void) {
    if (NSClassFromString(@"LCSharedUtils") || NSClassFromString(@"LCAppInfo")) return YES;
    return SGLiveContainerBundle(NSBundle.mainBundle.bundlePath, NSProcessInfo.processInfo.environment);
}

static void showNotice(NSString *title, NSString *message) {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:title message:message preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
    [SGTopController() presentViewController:alert animated:YES completion:nil];
}

static SGModRow *warning(NSString *title, NSString *subtitle, NSString *detail) {
    return SGWarningRow(title, subtitle, ^{ showNotice(title, detail); });
}

static NSString *infoString(NSDictionary *info, NSString *key) {
    id value = info[key];
    return [value isKindOfClass:NSString.class] && [value length] ? value : nil;
}

static BOOL infoTrue(NSDictionary *info, NSString *key) {
    id value = info[key];
    return [value isKindOfClass:NSNumber.class] && [value boolValue];
}

NSArray<SGModRow *> *SGEnvironmentWarningRows(void) {
    NSMutableArray<SGModRow *> *rows = [NSMutableArray array];
    NSDictionary *info = NSBundle.mainBundle.infoDictionary ?: @{};
    NSString *version = infoString(info, @"CFBundleShortVersionString");
    SGSpotifySupportKind kind = SGSpotiumSpotifySupportForVersion(version);

    if (kind == SGSpotifySupportUnsupported) {
        NSString *title = @"Made for Spotify 9.2.4";
        NSString *detail = [NSString stringWithFormat:@"This build is running in Spotify %@. Spotium v4 is made for Spotify 9.2.4; other versions are not supported, so features can be missing or behave differently. Builds for other versions are not provided.", version];
        [rows addObject:warning(title, [NSString stringWithFormat:@"This is Spotify %@. Tap to see what that means", version], detail)];
    }

    if (eeveeLoaded()) {
        NSString *title = @"Another lyrics tweak is loaded";
        NSString *detail = @"EeveeSpotify is injected in this build too. Both mods hook lyrics, lock screen lyrics and the audio session, so turning features of the same kind on in both can duplicate or break them. Use one of the two mods for those features.";
        [rows addObject:warning(title, @"EeveeSpotify is injected too. Tap for what to do", detail)];
    }

    if (liveContainerLoaded()) {
        NSString *title = @"Running inside LiveContainer";
        NSString *detail = @"Live Activity and Sing do not work inside LiveContainer. Playback and other features can behave differently too. For Live Activity, use a build installed normally on the phone.";
        [rows addObject:warning(title, @"LiveContainer: Live Activity and Sing do not work here", detail)];
    }

    // Live Activities are intentionally disabled on Mac, so do not warn about iOS Settings there.
    if (@available(iOS 17.0, *)) {
        if (!SGDesignedForIPadOnMac()) {
            if (!infoTrue(info, @"NSSupportsLiveActivities")) {
                NSString *title = @"Live Activity is not enabled";
                NSString *detail = @"Spotify's Info.plist has no NSSupportsLiveActivities key, so iOS will not start Spotium's Live Activity. Rebuild with the current pipeline and plist/liquid-glass.plist.";
                [rows addObject:warning(title, @"Spotify's Info.plist does not allow Live Activities", detail)];
            }
            if (!SGLiveActivityExtensionInPlugIns(NSBundle.mainBundle.builtInPlugInsPath)) {
                NSString *title = @"This copy has no Live Activity";
                NSString *detail = @"This copy of Spotify has no Spotium Live Activity widget extension in its PlugIns folder, so the Live Activity cannot start. Use a build made by the release pipeline, which includes the extension.";
                [rows addObject:warning(title, @"The Live Activity extension is missing from this copy", detail)];
            } else if (!SGLiveActivitySystemEnabled()) {
                NSString *title = @"Live Activities are off for Spotify";
                NSString *detail = @"Live Activities are turned off for Spotify in iOS Settings, so Spotium's Live Activity cannot start. Turn them on in Settings > Spotify > Live Activities.";
                [rows addObject:warning(title, @"Turn Live Activities on in iOS Settings for Spotify", detail)];
            }
        }
    }

    if (!infoTrue(info, @"MusicHapticsSupported")) {
        NSString *title = @"Music haptics is not declared";
        NSString *detail = @"Spotify's Info.plist has no MusicHapticsSupported key, so iOS may not give Spotify's audio engine the music haptics it asks for. Rebuild with the current pipeline and plist/liquid-glass.plist.";
        [rows addObject:warning(title, @"Spotify's Info.plist does not declare MusicHapticsSupported", detail)];
    }

    // UIDesignRequiresCompatibility only affects iOS 26+'s Liquid Glass controls; on iOS 18 the
    // redesign draws with system materials, so this warning is not shown there.
    if (SGLiquidGlassAvailable() && SGRedesignedUIStored() && infoTrue(info, @"UIDesignRequiresCompatibility")) {
        NSString *title = @"The new look is limited by Spotify's Info.plist";
        NSString *detail = @"Spotify's Info.plist has UIDesignRequiresCompatibility set to true, so iOS draws the old controls: on iOS 26 and newer the redesign's Liquid Glass controls and tab bar cannot appear as designed. Rebuild with the current pipeline and plist/liquid-glass.plist.";
        [rows addObject:warning(title, @"Spotify's Info.plist asks for the old design", detail)];
    }

    return rows;
}

void SGLogEnvironmentState(void) {
    NSDictionary *info = NSBundle.mainBundle.infoDictionary ?: @{};
    NSString *version = infoString(info, @"CFBundleShortVersionString") ?: @"unknown";
    SGSpotifySupportKind kind = SGSpotiumSpotifySupportForVersion(version);
    NSString *support = kind == SGSpotifySupportSupported ? @"supported"
        : kind == SGSpotifySupportLikely ? @"likely" : kind == SGSpotifySupportUnsupported ? @"unsupported" : @"unknown";
    SGLog(@"environment: Spotify %@ (%@), EeveeSpotify %@, LiveContainer %@, Live Activities plist %@, extension %@, allowed %@",
          version, support, eeveeLoaded() ? @"loaded" : @"absent",
          liveContainerLoaded() ? @"yes" : @"no",
          infoTrue(info, @"NSSupportsLiveActivities") ? @"yes" : @"no",
          SGLiveActivityExtensionInPlugIns(NSBundle.mainBundle.builtInPlugInsPath) ? @"present" : @"missing",
          SGLiveActivitySystemEnabled() ? @"yes" : @"no");
}
