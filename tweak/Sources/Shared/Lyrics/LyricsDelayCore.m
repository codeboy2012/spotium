#import "LyricsDelayCore.h"

static NSInteger clampMs(NSInteger ms) {
    return MIN(MAX(ms, 0), 1000);
}

NSInteger SGLyricsDelayForOutput(BOOL perOutput, NSString *uid, NSDictionary *delays, NSInteger globalMs) {
    if (perOutput && [uid isKindOfClass:NSString.class] && uid.length && [delays isKindOfClass:NSDictionary.class]) {
        id value = delays[uid];
        if ([value isKindOfClass:NSNumber.class]) return clampMs([value integerValue]);
    }
    return clampMs(globalMs);
}

NSDictionary<NSString *, NSNumber *> *SGLyricsDelaysSetting(NSDictionary *delays, NSString *uid, NSInteger ms) {
    NSMutableDictionary<NSString *, NSNumber *> *updated = [NSMutableDictionary dictionary];
    if ([delays isKindOfClass:NSDictionary.class]) {
        [delays enumerateKeysAndObjectsUsingBlock:^(id key, id value, BOOL *stop) {
            if ([key isKindOfClass:NSString.class] && [(NSString *)key length] && [value isKindOfClass:NSNumber.class]) {
                updated[key] = value;
            }
        }];
    }
    if ([uid isKindOfClass:NSString.class] && uid.length) updated[uid] = @(clampMs(ms));
    return updated;
}
