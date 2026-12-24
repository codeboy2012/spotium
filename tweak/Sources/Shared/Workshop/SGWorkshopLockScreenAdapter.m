#import "Shared/Workshop/SGWorkshopLockScreenAdapter.h"
#import "Shared/Workshop/SGWorkshopManifest.h"
#import "Shared/LookExtras/SGLookPrefs.h"
#import "Shared/LockScreenLyrics/LockScreenLyrics.h"
#import "Core/SGPrefs.h"

static NSArray<NSString *> *sgLockScreenPayloadKeys(void) {
    return @[@"showLyrics", @"splitLines", @"lineGapSeconds"];
}

static BOOL sgLockBool(id value) {
    return [value isKindOfClass:NSNumber.class] && CFGetTypeID((__bridge CFTypeRef)value) == CFBooleanGetTypeID();
}

static BOOL sgLockInteger(id value, NSInteger *out) {
    if (![value isKindOfClass:NSNumber.class]) return NO;
    if (CFGetTypeID((__bridge CFTypeRef)value) == CFBooleanGetTypeID()) return NO;
    if (CFNumberIsFloatType((__bridge CFNumberRef)value)) return NO;
    NSInteger number = [value integerValue];
    if (number < 0 || number > 10) return NO;
    if (out) *out = number;
    return YES;
}

@implementation SGWorkshopLockScreenAdapter

- (NSString *)contentTypeIdentifier { return @"lock-screen-styles"; }
- (NSString *)typeDisplayName { return @"Lock-screen styles"; }

- (NSArray<SGWorkshopContent *> *)builtInContent {
    NSArray<NSDictionary *> *styles = @[
        @{@"id": @"off", @"name": @"Off", @"description": @"Keep the artist on the lock screen",
          @"payload": @{@"showLyrics": @NO, @"splitLines": @YES, @"lineGapSeconds": @4}},
        @{@"id": @"classic", @"name": @"Classic lines", @"description": @"Lyrics on, full lines, 4 s gap",
          @"payload": @{@"showLyrics": @YES, @"splitLines": @NO, @"lineGapSeconds": @4}},
        @{@"id": @"split", @"name": @"Split lines", @"description": @"Break long lines to fit the artist row",
          @"payload": @{@"showLyrics": @YES, @"splitLines": @YES, @"lineGapSeconds": @4}},
        @{@"id": @"calm-gaps", @"name": @"Calm gaps", @"description": @"Split lines with an 8 s pause between them",
          @"payload": @{@"showLyrics": @YES, @"splitLines": @YES, @"lineGapSeconds": @8}},
    ];
    NSMutableArray<SGWorkshopContent *> *items = [NSMutableArray array];
    for (NSDictionary *style in styles) {
        NSDictionary *fields = @{
            @"id": style[@"id"],
            @"name": style[@"name"],
            @"description": style[@"description"],
            @"type": self.contentTypeIdentifier,
            @"contentVersion": @"1.0.0",
            @"requires": [@">=" stringByAppendingString:SGWorkshopCurrentVersionString()],
            @"author": @"Spotium",
            @"license": @"GPL-3.0-or-later",
            @"provenance": @"spotium-lockscreen-style",
            @"payload": style[@"payload"],
        };
        SGWorkshopContent *content = SGWorkshopContentFromFields(fields, YES, NULL);
        if (content) [items addObject:content];
    }
    return items;
}

- (BOOL)validateContent:(SGWorkshopContent *)content error:(NSError **)error {
    if (![content.typeIdentifier isEqualToString:self.contentTypeIdentifier]) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidPayload, @"The content is not a lock-screen style.");
        return NO;
    }
    NSDictionary *payload = content.payload;
    if (payload.count == 0) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidPayload, @"A lock-screen style has no options.");
        return NO;
    }
    for (id key in payload.allKeys) {
        if (![key isKindOfClass:NSString.class] || ![sgLockScreenPayloadKeys() containsObject:key]) {
            if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidPayload,
                [NSString stringWithFormat:@"Unsupported lock-screen style field '%@'.", key]);
            return NO;
        }
    }
    if (payload[@"showLyrics"] && !sgLockBool(payload[@"showLyrics"])) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidPayload, @"showLyrics must be true or false.");
        return NO;
    }
    if (payload[@"splitLines"] && !sgLockBool(payload[@"splitLines"])) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidPayload, @"splitLines must be true or false.");
        return NO;
    }
    if (payload[@"lineGapSeconds"] && !sgLockInteger(payload[@"lineGapSeconds"], NULL)) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidPayload,
            @"lineGapSeconds must be a whole number from 0 to 10.");
        return NO;
    }
    // Turning lock-screen lyrics on is read by a hook when Spotify launches; the other options
    // apply while the feature is on.
    content.requiresRestart = payload[@"showLyrics"] ? [payload[@"showLyrics"] boolValue] : NO;
    return YES;
}

- (BOOL)applyContent:(SGWorkshopContent *)content error:(NSError **)error {
    if (![self validateContent:content error:error]) return NO;
    NSDictionary *payload = content.payload;
    if (payload[@"showLyrics"]) SGSetEnabled(SGKeyLockScreenLyrics, [payload[@"showLyrics"] boolValue]);
    if (payload[@"splitLines"]) SGSetEnabled(SGKeyLockScreenLyricsSplit, [payload[@"splitLines"] boolValue]);
    if (payload[@"lineGapSeconds"]) SGSetInt(SGKeyLockScreenLyricsGap, [payload[@"lineGapSeconds"] integerValue]);
    return YES;
}

- (NSString *)currentSelectedIdentifierAmongContent:(NSArray<SGWorkshopContent *> *)content {
    BOOL show = SGFlag(SGKeyLockScreenLyrics, NO);
    BOOL split = SGFlag(SGKeyLockScreenLyricsSplit, YES);
    NSInteger gap = SGInt(SGKeyLockScreenLyricsGap, 4);
    for (SGWorkshopContent *item in content) {
        NSDictionary *payload = item.payload;
        BOOL matches = YES;
        if (payload[@"showLyrics"] && [payload[@"showLyrics"] boolValue] != show) matches = NO;
        if (payload[@"splitLines"] && [payload[@"splitLines"] boolValue] != split) matches = NO;
        if (payload[@"lineGapSeconds"] && [payload[@"lineGapSeconds"] integerValue] != gap) matches = NO;
        if (matches) return item.identifier;
    }
    return nil;
}

@end
