// Environment checks shared by the compatibility warnings (App/Onboarding/EnvironmentWarning.m) and
// their host tests. Foundation only, so the rules can be tested off device.
#import <Foundation/Foundation.h>

// YES when the app runs as a guest inside LiveContainer: its launcher sets LC_GLOBAL_TWEAKS_FOLDER
// for the injected tweaks, and a guest's bundle sits under Documents/Applications.
BOOL SGLiveContainerBundle(NSString *bundlePath, NSDictionary<NSString *, NSString *> *environment);

// YES when Spotify's PlugIns folder carries Spotium's Live Activity extension with its executable.
BOOL SGLiveActivityExtensionInPlugIns(NSString *pluginsPath);
