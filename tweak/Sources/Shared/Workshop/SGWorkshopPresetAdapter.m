#import "Shared/Workshop/SGWorkshopPresetAdapter.h"
#import "Shared/Workshop/SGWorkshopManifest.h"
#import "Shared/Workshop/SGWorkshopPreset.h"
#import "Shared/LookExtras/SGLookPrefs.h"
#import "Shared/Shader/SGShaderTypes.h"
#import "Shared/LockScreenLyrics/LockScreenLyrics.h"
#import "Shared/Shader/SGShaderCatalog.h"

@interface SGWorkshopPresetAdapter ()
@property (nonatomic, strong) SGShaderCatalog *shaderCatalog;
@end

@implementation SGWorkshopPresetAdapter

- (instancetype)initWithShaderCatalog:(SGShaderCatalog *)shaderCatalog {
    self = [super init];
    if (!self) return nil;
    _shaderCatalog = shaderCatalog ?: SGShaderCatalog.sharedCatalog;
    return self;
}

- (instancetype)init {
    return [self initWithShaderCatalog:SGShaderCatalog.sharedCatalog];
}

+ (BOOL)validatePayload:(NSDictionary<NSString *, id> *)payload error:(NSError **)error {
    return SGWorkshopPresetValidatePayload(payload, error);
}

- (NSString *)contentTypeIdentifier { return @"presets"; }
- (NSString *)typeDisplayName { return @"Presets"; }

- (NSArray<SGWorkshopContent *> *)builtInContent {
    NSArray<NSDictionary *> *presets = @[
        @{@"id": @"aurora-neon", @"name": @"Aurora Neon",
          @"description": @"Aurora player shader with Neon lyric glow and Apple tab icons",
          @"payload": @{
              @"settings": @{
                  SGKeyShaderEnabled: @YES,
                  SGKeyShaderSelected: @"aurora",
                  SGKeyLyricsStyle: @2,
                  SGKeyTabBarAppleIcons: @YES,
              },
          }},
        @{@"id": @"focus-pillars", @"name": @"Focus Pillars",
          @"description": @"Pillars lyrics, icons-only tab bar and split lock-screen lines",
          @"payload": @{
              @"settings": @{
                  SGKeyLyricsStyle: @1,
                  SGKeyTabBarIconsOnly: @YES,
                  SGKeyLockScreenLyricsSplit: @YES,
                  SGKeyLockScreenLyricsGap: @4,
              },
          }},
        @{@"id": @"bass-boost", @"name": @"Bass Boost",
          @"description": @"Bass boost audio preset with icons-only tab bar",
          @"payload": @{
              @"settings": @{SGKeyTabBarIconsOnly: @YES},
              @"audioPreset": @{@"kind": @"built-in", @"name": @"Bass boost"},
          }},
    ];
    NSMutableArray<SGWorkshopContent *> *items = [NSMutableArray array];
    for (NSDictionary *preset in presets) {
        NSDictionary *fields = @{
            @"id": preset[@"id"],
            @"name": preset[@"name"],
            @"description": preset[@"description"],
            @"type": self.contentTypeIdentifier,
            @"contentVersion": @"1.0.0",
            @"requires": [@">=" stringByAppendingString:SGWorkshopCurrentVersionString()],
            @"author": @"Spotium",
            @"license": @"GPL-3.0-or-later",
            @"provenance": @"spotium-native-preset",
            @"payload": preset[@"payload"],
        };
        SGWorkshopContent *content = SGWorkshopContentFromFields(fields, YES, NULL);
        if (content) [items addObject:content];
    }
    return items;
}

- (BOOL)validateContent:(SGWorkshopContent *)content error:(NSError **)error {
    if (![content.typeIdentifier isEqualToString:self.contentTypeIdentifier]) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidPayload, @"The content is not a preset.");
        return NO;
    }
    if (!SGWorkshopPresetValidatePayloadWithShaderCatalog(content.payload, self.shaderCatalog, error)) return NO;
    NSDictionary *settings = content.payload[SGWorkshopPresetKeySettings];
    id lockScreen = settings[SGKeyLockScreenLyrics];
    content.requiresRestart = lockScreen ? [lockScreen boolValue] : NO;
    return YES;
}

- (BOOL)applyContent:(SGWorkshopContent *)content error:(NSError **)error {
    if (![self validateContent:content error:error]) return NO;
    return SGWorkshopPresetApplyPayloadWithShaderCatalog(content.payload, self.shaderCatalog, error);
}

@end
