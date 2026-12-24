#import "Shared/Workshop/SGWorkshopTabBarAdapter.h"
#import "Shared/Workshop/SGWorkshopManifest.h"
#import "Shared/LookExtras/SGLookPrefs.h"
#import "Core/SGPrefs.h"
#import <CoreFoundation/CoreFoundation.h>

static NSArray<NSString *> *sgTabBarPayloadKeys(void) { return @[@"appleIcons", @"iconsOnly"]; }

static BOOL sgIsBoolean(id value) {
    return [value isKindOfClass:NSNumber.class] && CFGetTypeID((__bridge CFTypeRef)value) == CFBooleanGetTypeID();
}

@implementation SGWorkshopTabBarAdapter

- (NSString *)contentTypeIdentifier { return @"tab-bar-styles"; }
- (NSString *)typeDisplayName { return @"Tab-bar styles"; }

- (NSArray<SGWorkshopContent *> *)builtInContent {
    NSArray<NSDictionary *> *styles = @[
        @{@"id": @"standard", @"name": @"Spotify style", @"description": @"Spotify's own tab icons with labels",
          @"payload": @{@"appleIcons": @NO, @"iconsOnly": @NO}},
        @{@"id": @"apple-icons", @"name": @"Apple icons", @"description": @"SF Symbols for Spotify's tab glyphs",
          @"payload": @{@"appleIcons": @YES, @"iconsOnly": @NO}},
        @{@"id": @"icons-only", @"name": @"Icons only", @"description": @"Hide the labels under the tab bar icons",
          @"payload": @{@"appleIcons": @NO, @"iconsOnly": @YES}},
        @{@"id": @"apple-icons-only", @"name": @"Apple icons, icons only", @"description": @"SF Symbols and no labels",
          @"payload": @{@"appleIcons": @YES, @"iconsOnly": @YES}},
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
            @"provenance": @"spotium-tabbar-style",
            @"payload": style[@"payload"],
        };
        SGWorkshopContent *content = SGWorkshopContentFromFields(fields, YES, NULL);
        if (content) [items addObject:content];
    }
    return items;
}

- (BOOL)validateContent:(SGWorkshopContent *)content error:(NSError **)error {
    if (![content.typeIdentifier isEqualToString:self.contentTypeIdentifier]) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidPayload, @"The content is not a tab-bar style.");
        return NO;
    }
    NSDictionary *payload = content.payload;
    if (payload.count == 0) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidPayload, @"A tab-bar style has no options.");
        return NO;
    }
    for (id key in payload.allKeys) {
        if (![key isKindOfClass:NSString.class] || ![sgTabBarPayloadKeys() containsObject:key]) {
            if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidPayload,
                [NSString stringWithFormat:@"Unsupported tab-bar style field '%@'.", key]);
            return NO;
        }
        if (!sgIsBoolean(payload[key])) {
            if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidPayload,
                [NSString stringWithFormat:@"Tab-bar style option '%@' must be true or false.", key]);
            return NO;
        }
    }
    content.requiresRestart = NO;
    return YES;
}

- (BOOL)applyContent:(SGWorkshopContent *)content error:(NSError **)error {
    if (![self validateContent:content error:error]) return NO;
    NSDictionary *payload = content.payload;
    if (payload[@"appleIcons"]) SGSetEnabled(SGKeyTabBarAppleIcons, [payload[@"appleIcons"] boolValue]);
    if (payload[@"iconsOnly"]) SGSetEnabled(SGKeyTabBarIconsOnly, [payload[@"iconsOnly"] boolValue]);
    return YES;
}

- (NSString *)currentSelectedIdentifierAmongContent:(NSArray<SGWorkshopContent *> *)content {
    BOOL apple = SGFlag(SGKeyTabBarAppleIcons, NO);
    BOOL iconsOnly = SGHidden(SGKeyTabBarIconsOnly);
    for (SGWorkshopContent *item in content) {
        NSDictionary *payload = item.payload;
        BOOL matches = YES;
        if (payload[@"appleIcons"] && [payload[@"appleIcons"] boolValue] != apple) matches = NO;
        if (payload[@"iconsOnly"] && [payload[@"iconsOnly"] boolValue] != iconsOnly) matches = NO;
        if (matches) return item.identifier;
    }
    return nil;
}

@end
