#import "Shared/Workshop/SGWorkshopAudioPresetAdapter.h"
#import "Shared/Workshop/SGWorkshopManifest.h"
#import "Shared/AudioEffects/AudioEffectsPresets.h"

static NSString *sgAudioSlug(NSString *name) {
    NSMutableString *slug = [NSMutableString string];
    NSString *lower = [name lowercaseString];
    BOOL lastDash = NO;
    for (NSUInteger i = 0; i < lower.length && slug.length < 24; i++) {
        unichar c = [lower characterAtIndex:i];
        if ((c >= 'a' && c <= 'z') || (c >= '0' && c <= '9')) {
            [slug appendFormat:@"%C", c];
            lastDash = NO;
        } else if (!lastDash && slug.length > 0) {
            [slug appendString:@"-"];
            lastDash = YES;
        }
    }
    while ([slug hasSuffix:@"-"]) [slug deleteCharactersInRange:NSMakeRange(slug.length - 1, 1)];
    uint32_t hash = 2166136261u;
    NSData *bytes = [name dataUsingEncoding:NSUTF8StringEncoding] ?: [NSData data];
    const uint8_t *raw = bytes.bytes;
    for (NSUInteger i = 0; i < bytes.length; i++) {
        hash ^= raw[i];
        hash *= 16777619u;
    }
    if (slug.length == 0) [slug appendString:@"preset"];
    return [NSString stringWithFormat:@"%@-%08x", slug, hash];
}

@implementation SGWorkshopAudioPresetAdapter

- (NSString *)contentTypeIdentifier { return @"audio-presets"; }
- (NSString *)typeDisplayName { return @"Audio presets"; }

- (NSArray<SGWorkshopContent *> *)builtInContent {
    NSMutableArray<SGWorkshopContent *> *items = [NSMutableArray array];
    NSArray<NSString *> *builtIns = SGDSPBuiltInPresetNames() ?: @[];
    for (NSUInteger i = 0; i < builtIns.count; i++) {
        NSString *name = builtIns[i];
        if (![name isKindOfClass:NSString.class] || name.length == 0) continue;
        NSString *detail = SGDSPBuiltInPresetDetail((NSInteger)i);
        NSDictionary *fields = @{
            @"id": [@"builtin-" stringByAppendingString:sgAudioSlug(name)],
            @"name": name,
            @"description": detail.length ? detail : @"Audio effect preset",
            @"type": self.contentTypeIdentifier,
            @"contentVersion": @"1.0.0",
            @"requires": [@">=" stringByAppendingString:SGWorkshopCurrentVersionString()],
            @"author": @"Spotium",
            @"license": @"GPL-3.0-or-later",
            @"provenance": @"spotium-audio-preset",
            @"payload": @{@"kind": @"built-in", @"name": name},
        };
        SGWorkshopContent *content = SGWorkshopContentFromFields(fields, YES, NULL);
        if (content) [items addObject:content];
    }
    NSArray<NSString *> *users = SGDSPUserPresetNames() ?: @[];
    for (NSString *name in users) {
        if (![name isKindOfClass:NSString.class] || name.length == 0) continue;
        NSDictionary *fields = @{
            @"id": [@"user-" stringByAppendingString:sgAudioSlug(name)],
            @"name": name.length > 80 ? [name substringToIndex:80] : name,
            @"description": @"Saved audio effects preset",
            @"type": self.contentTypeIdentifier,
            @"contentVersion": @"1.0.0",
            @"requires": [@">=" stringByAppendingString:SGWorkshopCurrentVersionString()],
            @"author": SGWorkshopUnknownValue,
            @"license": SGWorkshopUnknownValue,
            @"provenance": @"local-user-audio-preset",
            @"payload": @{@"kind": @"user", @"name": name},
        };
        SGWorkshopContent *content = SGWorkshopContentFromFields(fields, NO, NULL);
        if (content) [items addObject:content];
    }
    return items;
}

- (BOOL)validateContent:(SGWorkshopContent *)content error:(NSError **)error {
    if (![content.typeIdentifier isEqualToString:self.contentTypeIdentifier]) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidPayload, @"The content is not an audio preset.");
        return NO;
    }
    NSDictionary *payload = content.payload;
    NSSet *allowed = [NSSet setWithArray:@[@"kind", @"name"]];
    for (id key in payload.allKeys) {
        if (![key isKindOfClass:NSString.class] || ![allowed containsObject:key]) {
            if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidPayload,
                [NSString stringWithFormat:@"Unsupported audio preset field '%@'.", key]);
            return NO;
        }
    }
    NSString *kind = payload[@"kind"];
    NSString *name = payload[@"name"];
    if (![kind isKindOfClass:NSString.class] || !([kind isEqualToString:@"built-in"] || [kind isEqualToString:@"user"])) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidPayload, @"An audio preset kind must be built-in or user.");
        return NO;
    }
    if (![name isKindOfClass:NSString.class] || name.length == 0 || name.length > 80) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidPayload, @"An audio preset name must be a non-empty string.");
        return NO;
    }
    NSArray<NSString *> *names = [kind isEqualToString:@"built-in"] ? SGDSPBuiltInPresetNames() : SGDSPUserPresetNames();
    if (![names containsObject:name]) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidPayload,
            [NSString stringWithFormat:@"Audio preset '%@' is not available.", name]);
        return NO;
    }
    content.requiresRestart = NO;
    return YES;
}

- (BOOL)applyContent:(SGWorkshopContent *)content error:(NSError **)error {
    if (![self validateContent:content error:error]) return NO;
    NSString *kind = content.payload[@"kind"];
    NSString *name = content.payload[@"name"];
    NSDictionary<NSString *, id> *snapshot = SGDSPValuesSnapshot();
    if ([kind isEqualToString:@"built-in"]) {
        NSUInteger index = [SGDSPBuiltInPresetNames() indexOfObject:name];
        if (index == NSNotFound) {
            if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidPayload,
                [NSString stringWithFormat:@"Audio preset '%@' is not available.", name]);
            return NO;
        }
        SGDSPLoadBuiltInPreset((NSInteger)index);
        return YES;
    }
    if (!SGDSPLoadUserPreset(name)) {
        if (snapshot) SGDSPRestoreValues(snapshot);
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorApplyFailed,
            [NSString stringWithFormat:@"Audio preset '%@' could not be loaded.", name]);
        return NO;
    }
    return YES;
}

@end
