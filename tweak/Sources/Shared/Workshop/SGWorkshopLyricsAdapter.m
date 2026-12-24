#import "Shared/Workshop/SGWorkshopLyricsAdapter.h"
#import "Shared/Workshop/SGWorkshopManifest.h"
#import "Shared/LookExtras/SGLookPrefs.h"
#import "Core/SGPrefs.h"

static NSArray<NSString *> *sgLyricsStyleNames(void) { return @[@"default", @"pillars", @"neon"]; }

static NSInteger sgLyricsStyleIndex(NSString *name) {
    NSUInteger index = [sgLyricsStyleNames() indexOfObject:name ?: @""];
    return index == NSNotFound ? -1 : (NSInteger)index;
}

static NSString *sgLyricsStyleName(NSInteger index) {
    if (index < 0 || index > 2) return nil;
    return sgLyricsStyleNames()[(NSUInteger)index];
}

@implementation SGWorkshopLyricsAdapter

- (NSString *)contentTypeIdentifier { return @"lyrics-shaders"; }
- (NSString *)typeDisplayName { return @"Lyrics shaders"; }

- (NSArray<SGWorkshopContent *> *)builtInContent {
    NSArray<NSDictionary *> *styles = @[
        @{@"id": @"default", @"name": @"Default", @"description": @"Bold, clean lyric look"},
        @{@"id": @"pillars", @"name": @"Pillars", @"description": @"Wide lettering lyric look"},
        @{@"id": @"neon", @"name": @"Neon", @"description": @"Accent glow lyric look"},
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
            @"provenance": @"spotium-lyrics-style",
            @"payload": @{@"style": style[@"id"]},
        };
        SGWorkshopContent *content = SGWorkshopContentFromFields(fields, YES, NULL);
        if (content) [items addObject:content];
    }
    return items;
}

- (BOOL)validateContent:(SGWorkshopContent *)content error:(NSError **)error {
    if (![content.typeIdentifier isEqualToString:self.contentTypeIdentifier]) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidPayload, @"The content is not a lyrics style.");
        return NO;
    }
    NSDictionary *payload = content.payload;
    for (id key in payload.allKeys) {
        if (![key isKindOfClass:NSString.class] || ![key isEqualToString:@"style"]) {
            if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidPayload,
                [NSString stringWithFormat:@"Unsupported lyrics style field '%@'.", key]);
            return NO;
        }
    }
    NSString *style = payload[@"style"];
    if (![style isKindOfClass:NSString.class] || sgLyricsStyleIndex(style) < 0) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidPayload,
            @"A lyrics style must be default, pillars or neon.");
        return NO;
    }
    content.requiresRestart = NO;
    return YES;
}

- (BOOL)applyContent:(SGWorkshopContent *)content error:(NSError **)error {
    if (![self validateContent:content error:error]) return NO;
    NSInteger index = sgLyricsStyleIndex(content.payload[@"style"]);
    if (index < 0) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidPayload, @"The lyrics style is not supported.");
        return NO;
    }
    SGSetInt(SGKeyLyricsStyle, index);
    return YES;
}

- (NSString *)currentSelectedIdentifierAmongContent:(NSArray<SGWorkshopContent *> *)content {
    NSInteger current = SGInt(SGKeyLyricsStyle, 0);
    if (current < 0 || current > 2) current = 0;
    NSString *name = sgLyricsStyleName(current);
    for (SGWorkshopContent *item in content) {
        if ([item.payload[@"style"] isEqual:name]) return item.identifier;
    }
    return nil;
}

@end
