#import "SGEnvironment.h"

BOOL SGLiveContainerBundle(NSString *bundlePath, NSDictionary<NSString *, NSString *> *environment) {
    id tweaks = environment[@"LC_GLOBAL_TWEAKS_FOLDER"];
    if ([tweaks isKindOfClass:NSString.class] && [(NSString *)tweaks length]) return YES;
    if (![bundlePath isKindOfClass:NSString.class] || ![(NSString *)bundlePath length]) return NO;
    return [(NSString *)bundlePath rangeOfString:@"/Documents/Applications/"].location != NSNotFound;
}

BOOL SGLiveActivityExtensionInPlugIns(NSString *pluginsPath) {
    if (![pluginsPath isKindOfClass:NSString.class] || ![(NSString *)pluginsPath length]) return NO;
    NSFileManager *files = NSFileManager.defaultManager;
    NSArray<NSString *> *entries = [files contentsOfDirectoryAtPath:pluginsPath error:nil];
    for (NSString *name in entries) {
        if (![name.pathExtension isEqualToString:@"appex"]) continue;
        NSString *appex = [pluginsPath stringByAppendingPathComponent:name];
        NSDictionary *info = [NSDictionary dictionaryWithContentsOfFile:[appex stringByAppendingPathComponent:@"Info.plist"]];
        if (![info isKindOfClass:NSDictionary.class]) continue;
        NSString *identifier = info[@"CFBundleIdentifier"];
        id extension = info[@"NSExtension"];
        NSString *point = [extension isKindOfClass:NSDictionary.class] ? extension[@"NSExtensionPointIdentifier"] : nil;
        if (![identifier isKindOfClass:NSString.class] || ![point isKindOfClass:NSString.class]) continue;
        if (![identifier hasSuffix:@".liveactivity"] || ![point isEqualToString:@"com.apple.widgetkit-extension"]) continue;
        NSString *executableName = info[@"CFBundleExecutable"];
        if (![executableName isKindOfClass:NSString.class] || !executableName.length) continue;
        if ([files isExecutableFileAtPath:[appex stringByAppendingPathComponent:executableName]]) return YES;
    }
    return NO;
}
