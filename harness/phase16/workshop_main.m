// Phase 16 host checks for the Spotium-native Workshop foundation: typed content model, manifest
// validation, catalogue registration and discovery, adapters (shaders, lyrics, tab bar, lock
// screen, presets, audio presets), compatibility, asset references, preset apply/rollback,
// persistence and extension adapters. Foundation only; no simulator or Spotify runtime is involved.
#import <Foundation/Foundation.h>
#import <CommonCrypto/CommonDigest.h>
#import "Core/SGPrefs.h"
#import "Shared/Workshop/SGWorkshopContent.h"
#import "Shared/Workshop/SGWorkshopManifest.h"
#import "Shared/Workshop/SGWorkshopAdapter.h"
#import "Shared/Workshop/SGWorkshopCatalog.h"
#import "Shared/Workshop/SGWorkshopPreset.h"
#import "Shared/Shader/SGShaderCatalog.h"
#import "Shared/Shader/SGShaderDefinition.h"
#import "Shared/Shader/SGShaderTypes.h"
#import "Shared/LookExtras/SGLookPrefs.h"
#import "Shared/LockScreenLyrics/LockScreenLyrics.h"
#import "audio_stubs.h"

static int failures = 0;
static int checks = 0;
static int sgLockScreenRefreshes = 0;

void SGLockScreenLyricsSettingsChanged(void) { sgLockScreenRefreshes++; }

static void check(BOOL condition, NSString *label, NSString *detail) {
    checks++;
    if (condition) {
        printf("PASS %s\n", label.UTF8String);
    } else {
        failures++;
        printf("FAIL %s%s%s\n", label.UTF8String, detail.length ? " -- " : "", detail.UTF8String ?: "");
    }
}

static NSURL *sgTempRoot(void) {
    static NSURL *root;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        root = [[NSURL fileURLWithPath:NSTemporaryDirectory() isDirectory:YES]
            URLByAppendingPathComponent:[NSString stringWithFormat:@"spotium-workshop16-%@", NSUUID.UUID.UUIDString] isDirectory:YES];
        [NSFileManager.defaultManager createDirectoryAtURL:root withIntermediateDirectories:YES attributes:nil error:nil];
    });
    return root;
}

static NSURL *sgTempDir(NSString *name) {
    NSURL *dir = [sgTempRoot() URLByAppendingPathComponent:name isDirectory:YES];
    [NSFileManager.defaultManager createDirectoryAtURL:dir withIntermediateDirectories:YES attributes:nil error:nil];
    return dir;
}

static void sgCleanDefaults(void) {
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    NSArray<NSString *> *keys = @[
        SGKeyShaderEnabled, SGKeyShaderSelected, SGKeyShaderShuffleOnTrack,
        SGKeyLyricsStyle, SGKeyLyricsFurigana, SGKeyLockScreenLyrics, SGKeyLockScreenLyricsSplit,
        SGKeyLockScreenLyricsGap, SGKeyTabBarAppleIcons, SGKeyTabBarIconsOnly, SGKeyMiniSquareCover,
        SGKeyMiniControls, @"spotifyglass.workshop.selected.shaders",
        @"spotifyglass.workshop.selected.lyrics-shaders", @"spotifyglass.workshop.selected.tab-bar-styles",
        @"spotifyglass.workshop.selected.lock-screen-styles", @"spotifyglass.workshop.selected.presets",
        @"spotifyglass.workshop.selected.audio-presets", @"spotifyglass.workshop.selected.test-things",
        @"spotium.workshop.test.value", @"spotifyglass.shader.favorites", @"spotifyglass.shader.overrides",
    ];
    for (NSString *key in keys) [defaults removeObjectForKey:key];
}

static NSString *sgHexSHA256(NSData *data) {
    unsigned char digest[CC_SHA256_DIGEST_LENGTH] = {0};
    CC_SHA256(data.bytes, (CC_LONG)data.length, digest);
    NSMutableString *hex = [NSMutableString string];
    for (int i = 0; i < CC_SHA256_DIGEST_LENGTH; i++) [hex appendFormat:@"%02x", digest[i]];
    return hex;
}

static NSURL *sgWriteData(NSURL *dir, NSString *relative, NSData *data) {
    NSURL *url = [dir URLByAppendingPathComponent:relative isDirectory:NO];
    [NSFileManager.defaultManager createDirectoryAtURL:url.URLByDeletingLastPathComponent
                           withIntermediateDirectories:YES attributes:nil error:nil];
    [data writeToURL:url atomically:YES];
    return url;
}

static NSURL *sgWriteJSON(NSURL *dir, NSString *relative, id object) {
    NSData *data = [NSJSONSerialization dataWithJSONObject:object options:NSJSONWritingPrettyPrinted error:nil];
    return sgWriteData(dir, relative, data ?: [NSData data]);
}

static NSMutableDictionary *sgEnvelope(NSString *identifier, NSString *type, NSDictionary *payload) {
    return [@{
        @"format": SGWorkshopManifestFormat,
        @"version": @(SGWorkshopManifestVersion),
        @"id": identifier,
        @"name": [NSString stringWithFormat:@"Test %@", identifier],
        @"description": @"A test content item",
        @"type": type,
        @"contentVersion": @"1.0.0",
        @"requires": [@">=" stringByAppendingString:SGWorkshopCurrentVersionString()],
        @"payload": payload ?: @{},
    } mutableCopy];
}

static NSDictionary *sgShaderManifest(NSString *identifier) {
    return @{
        @"format": @"spotium.shader",
        @"version": @1,
        @"id": identifier,
        @"name": @"Local Glow",
        @"author": @"Local Author",
        @"summary": @"A local shader",
        @"template": @"prism",
        @"palette": @[@0xFF375F, @0x5E5CE6, @0x32D7E8],
        @"speed": @1.0,
        @"intensity": @1.0,
        @"artworkMix": @0.5,
        @"audioReactive": @YES,
        @"lyricsReactive": @YES,
    };
}

static NSData *sgManifestData(NSDictionary *json) {
    return [NSJSONSerialization dataWithJSONObject:json options:NSJSONWritingPrettyPrinted error:nil];
}

static SGWorkshopContent *sgFindContent(NSArray<SGWorkshopContent *> *items, NSString *identifier) {
    for (SGWorkshopContent *item in items) if ([item.identifier isEqualToString:identifier]) return item;
    return nil;
}

static BOOL sgIssueContains(NSArray<NSDictionary *> *issues, NSString *file, NSInteger code, NSString *fragment) {
    for (NSDictionary *issue in issues) {
        if (![issue[@"file"] isEqualToString:file]) continue;
        if (code && [issue[@"code"] integerValue] != code) continue;
        if (fragment.length && ![issue[@"message"] containsString:fragment]) continue;
        return YES;
    }
    return NO;
}

#pragma mark - extension adapter fixture

@interface SGTestThingsAdapter : NSObject <SGWorkshopContentAdapter>
@end
@implementation SGTestThingsAdapter
- (NSString *)contentTypeIdentifier { return @"test-things"; }
- (NSString *)typeDisplayName { return @"Test things"; }
- (NSArray<SGWorkshopContent *> *)builtInContent {
    NSDictionary *fields = @{
        @"id": @"builtin", @"name": @"Built-in test thing", @"description": @"Test",
        @"type": self.contentTypeIdentifier, @"contentVersion": @"1.0.0",
        @"requires": [@">=" stringByAppendingString:SGWorkshopCurrentVersionString()],
        @"author": @"Spotium", @"license": @"GPL-3.0-or-later", @"provenance": @"spotium-test",
        @"payload": @{@"value": @"one"},
    };
    SGWorkshopContent *content = SGWorkshopContentFromFields(fields, YES, NULL);
    return content ? @[content] : @[];
}
- (BOOL)validateContent:(SGWorkshopContent *)content error:(NSError **)error {
    NSString *value = content.payload[@"value"];
    if (![value isKindOfClass:NSString.class] || value.length == 0) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidPayload, @"value is required");
        return NO;
    }
    return YES;
}
- (BOOL)applyContent:(SGWorkshopContent *)content error:(NSError **)error {
    if (![self validateContent:content error:error]) return NO;
    [NSUserDefaults.standardUserDefaults setObject:content.payload[@"value"] forKey:@"spotium.workshop.test.value"];
    return YES;
}
@end

int main(void) {
    @autoreleasepool {
        sgCleanDefaults();
        SGAudioStubReset();
        SGWorkshopContent *validContent = nil;

        // ---------------------------------------------------------------- content model helpers
        check([SGWorkshopCurrentVersionString() isEqualToString:@"3.6.2"], @"build version is 3.6.2", SGWorkshopCurrentVersionString());
        check(SGWorkshopCompareVersions(@"3.6.2", @"3.6.2") == 0 && SGWorkshopCompareVersions(@"3.6.2", @"3.6.1") > 0
              && SGWorkshopCompareVersions(@"3.7", @"3.6.9") > 0 && SGWorkshopCompareVersions(@"4.0.0", @"3.99.99") > 0,
              @"version comparison orders releases", nil);
        check(SGWorkshopCompareVersions(@"bad", @"3.6.2") == 0 && !SGWorkshopVersionStringIsValid(@"1.x")
              && !SGWorkshopVersionStringIsValid(@"1.2.3.4") && SGWorkshopVersionStringIsValid(@"1"),
              @"invalid versions are rejected", nil);
        check(SGWorkshopCompatibilityRequirementIsValid(@">=3.6.2") && SGWorkshopCompatibilityRequirementIsValid(@">=3.6.2, <5.0.0")
              && SGWorkshopCompatibilityRequirementIsValid(@">= 3.6.2"), @"valid requirements parse", nil);
        check(!SGWorkshopCompatibilityRequirementIsValid(@"3.6.2") && !SGWorkshopCompatibilityRequirementIsValid(@">=3.6.2,")
              && !SGWorkshopCompatibilityRequirementIsValid(@">=abc") && !SGWorkshopCompatibilityRequirementIsValid(@""),
              @"invalid requirements are rejected", nil);
        check(SGWorkshopCompatibilityAllowsVersion(@">=3.6.2", @"3.6.2")
              && SGWorkshopCompatibilityAllowsVersion(@">=3.0.0,<=3.6.2", @"3.6.2")
              && !SGWorkshopCompatibilityAllowsVersion(@">=3.7.0", @"3.6.2")
              && !SGWorkshopCompatibilityAllowsVersion(@"<3.6.2", @"3.6.2")
              && SGWorkshopCompatibilityAllowsVersion(@"==3.6.2", @"3.6.2"),
              @"compatibility comparisons behave", nil);
        check(SGWorkshopIdentifierIsValid(@"aurora") && SGWorkshopIdentifierIsValid(@"my-preset_1.0")
              && !SGWorkshopIdentifierIsValid(@"Aurora") && !SGWorkshopIdentifierIsValid(@"../evil")
              && !SGWorkshopIdentifierIsValid(@"a/b") && !SGWorkshopIdentifierIsValid(@""),
              @"content identifiers stay local and safe", nil);
        check(SGWorkshopAssetPathIsSafe(@"assets/cover.png") && SGWorkshopAssetPathIsSafe(@"a.png")
              && !SGWorkshopAssetPathIsSafe(@"../x") && !SGWorkshopAssetPathIsSafe(@"/abs")
              && !SGWorkshopAssetPathIsSafe(@"a//b") && !SGWorkshopAssetPathIsSafe(@"a/./b")
              && !SGWorkshopAssetPathIsSafe(@"a\\b") && !SGWorkshopAssetPathIsSafe(@"a b"),
              @"asset paths are relative and safe", nil);
        check([SGWorkshopNormalizeAttribution(nil) isEqualToString:@"unknown"]
              && [SGWorkshopNormalizeAttribution(@"  ") isEqualToString:@"unknown"]
              && [SGWorkshopNormalizeAttribution(@"Unknown") isEqualToString:@"unknown"]
              && [SGWorkshopNormalizeAttribution(@" Spotium ") isEqualToString:@"Spotium"],
              @"unknown provenance stays unknown", nil);
        check(SGWorkshopContentTypeFromIdentifier(@"shaders") == SGWorkshopContentTypeShader
              && SGWorkshopContentTypeFromIdentifier(@"audio-presets") == SGWorkshopContentTypeAudioPreset
              && SGWorkshopContentTypeFromIdentifier(@"other") == SGWorkshopContentTypeUnknown,
              @"known and unknown content types map correctly", nil);

        // ---------------------------------------------------------------- manifest decoding
        NSMutableDictionary *env = sgEnvelope(@"demo", @"lyrics-shaders", @{@"style": @"neon"});
        env[@"author"] = @"A Person";
        env[@"license"] = @"MIT";
        env[@"provenance"] = @"local-test";
        env[@"contentVersion"] = @"2.1.0";
        NSError *error = nil;
        SGWorkshopManifest *manifest = [SGWorkshopManifest manifestWithData:sgManifestData(env) error:&error];
        validContent = manifest.content;
        check(manifest != nil && validContent != nil, @"valid manifest decodes", error.localizedDescription);
        check([validContent.identifier isEqualToString:@"demo"] && [validContent.typeIdentifier isEqualToString:@"lyrics-shaders"]
              && validContent.type == SGWorkshopContentTypeLyricsShader && [validContent.stableIdentifier isEqualToString:@"lyrics-shaders/demo"]
              && [validContent.name isEqualToString:@"Test demo"] && [validContent.summary isEqualToString:@"A test content item"]
              && [validContent.contentVersion isEqualToString:@"2.1.0"] && [validContent.author isEqualToString:@"A Person"]
              && [validContent.license isEqualToString:@"MIT"] && [validContent.provenance isEqualToString:@"local-test"],
              @"decoded content keeps identity and metadata", nil);
        check(validContent.validationStatus == SGWorkshopValidationStatusValid && validContent.isUsable
              && validContent.compatibilityRequirementMet && !validContent.builtIn && validContent.assets.count == 0,
              @"valid content is usable", nil);
        check([validContent.payload[@"style"] isEqualToString:@"neon"], @"payload survives decoding", nil);

        NSMutableDictionary *unknownMeta = sgEnvelope(@"unknown-meta", @"lyrics-shaders", @{@"style": @"default"});
        SGWorkshopManifest *unknownManifest = [SGWorkshopManifest manifestWithData:sgManifestData(unknownMeta) error:nil];
        SGWorkshopContent *unknownContent = unknownManifest.content;
        check([unknownContent.author isEqualToString:@"unknown"] && [unknownContent.license isEqualToString:@"unknown"]
              && [unknownContent.provenance isEqualToString:@"unknown"],
              @"missing attribution normalizes to unknown", nil);
        NSData *encodedUnknown = SGWorkshopEnvelopeDataForContent(unknownContent, &error);
        NSDictionary *encodedUnknownJSON = encodedUnknown ? [NSJSONSerialization JSONObjectWithData:encodedUnknown options:0 error:nil] : nil;
        check([encodedUnknownJSON[@"author"] isEqualToString:@"unknown"] && [encodedUnknownJSON[@"license"] isEqualToString:@"unknown"]
              && [encodedUnknownJSON[@"provenance"] isEqualToString:@"unknown"]
              && [encodedUnknownJSON[@"format"] isEqualToString:SGWorkshopManifestFormat] && [encodedUnknownJSON[@"version"] isEqual:@1],
              @"canonical envelope keeps unknown attribution", error.localizedDescription);

        NSMutableDictionary *badFormat = sgEnvelope(@"fmt", @"lyrics-shaders", @{@"style": @"default"});
        badFormat[@"format"] = @"other.format";
        error = nil;
        check(![SGWorkshopManifest manifestWithData:sgManifestData(badFormat) error:&error] && error.code == SGWorkshopErrorUnsupportedFormat,
              @"wrong format is rejected", error.localizedDescription);
        NSMutableDictionary *v2 = sgEnvelope(@"v2", @"lyrics-shaders", @{@"style": @"default"});
        v2[@"version"] = @2;
        error = nil;
        check(![SGWorkshopManifest manifestWithData:sgManifestData(v2) error:&error] && error.code == SGWorkshopErrorUnsupportedVersion,
              @"unsupported manifest version is rejected", error.localizedDescription);
        NSMutableDictionary *boolVersion = sgEnvelope(@"bv", @"lyrics-shaders", @{@"style": @"default"});
        boolVersion[@"version"] = @YES;
        error = nil;
        check(![SGWorkshopManifest manifestWithData:sgManifestData(boolVersion) error:&error] && error.code == SGWorkshopErrorUnsupportedVersion,
              @"boolean manifest version is rejected", error.localizedDescription);
        NSMutableDictionary *extra = sgEnvelope(@"extra", @"lyrics-shaders", @{@"style": @"default"});
        extra[@"script"] = @"alert(1)";
        error = nil;
        check(![SGWorkshopManifest manifestWithData:sgManifestData(extra) error:&error] && error.code == SGWorkshopErrorInvalidManifest,
              @"unknown manifest keys are rejected", error.localizedDescription);
        NSMutableDictionary *missingName = sgEnvelope(@"noname", @"lyrics-shaders", @{@"style": @"default"});
        [missingName removeObjectForKey:@"name"];
        error = nil;
        check(![SGWorkshopManifest manifestWithData:sgManifestData(missingName) error:&error] && error.code == SGWorkshopErrorInvalidManifest,
              @"missing required fields are rejected", error.localizedDescription);
        NSMutableDictionary *badId = sgEnvelope(@"../escape", @"lyrics-shaders", @{@"style": @"default"});
        error = nil;
        check(![SGWorkshopManifest manifestWithData:sgManifestData(badId) error:&error] && error.code == SGWorkshopErrorInvalidManifest,
              @"unsafe content id is rejected", error.localizedDescription);
        NSMutableDictionary *badType = sgEnvelope(@"badtype", @"Bad Type", @{@"x": @1});
        error = nil;
        check(![SGWorkshopManifest manifestWithData:sgManifestData(badType) error:&error] && error.code == SGWorkshopErrorInvalidManifest,
              @"malformed content type is rejected", error.localizedDescription);
        NSMutableDictionary *badContentVersion = sgEnvelope(@"badcv", @"lyrics-shaders", @{@"style": @"default"});
        badContentVersion[@"contentVersion"] = @"one";
        error = nil;
        check(![SGWorkshopManifest manifestWithData:sgManifestData(badContentVersion) error:&error] && error.code == SGWorkshopErrorInvalidManifest,
              @"invalid contentVersion is rejected", error.localizedDescription);
        NSMutableDictionary *badRequires = sgEnvelope(@"badreq", @"lyrics-shaders", @{@"style": @"default"});
        badRequires[@"requires"] = @"3.6.2";
        error = nil;
        check(![SGWorkshopManifest manifestWithData:sgManifestData(badRequires) error:&error] && error.code == SGWorkshopErrorInvalidManifest,
              @"invalid compatibility requirement is rejected", error.localizedDescription);
        NSMutableDictionary *future = sgEnvelope(@"future", @"lyrics-shaders", @{@"style": @"default"});
        future[@"requires"] = @">=99.0.0";
        error = nil;
        SGWorkshopManifest *futureManifest = [SGWorkshopManifest manifestWithData:sgManifestData(future) error:&error];
        check(futureManifest != nil && futureManifest.content.validationStatus == SGWorkshopValidationStatusIncompatible
              && !futureManifest.content.isUsable && !futureManifest.content.compatibilityRequirementMet
              && [futureManifest.content.validationMessage containsString:@"Requires Spotium"],
              @"incompatible content decodes but is not usable", futureManifest.content.validationMessage);
        NSMutableDictionary *badPayload = sgEnvelope(@"badpayload", @"lyrics-shaders", @{@"style": @"default"});
        badPayload[@"payload"] = @[@"not", @"an", @"object"];
        error = nil;
        check(![SGWorkshopManifest manifestWithData:sgManifestData(badPayload) error:&error] && error.code == SGWorkshopErrorInvalidPayload,
              @"non-object payload is rejected", error.localizedDescription);
        check(![SGWorkshopManifest manifestWithData:[@"{oops" dataUsingEncoding:NSUTF8StringEncoding] error:&error]
              && ![SGWorkshopManifest manifestWithData:[@"[]" dataUsingEncoding:NSUTF8StringEncoding] error:nil]
              && ![SGWorkshopManifest manifestWithData:[NSData data] error:nil],
              @"malformed or empty manifests are rejected", nil);
        NSMutableDictionary *hugePayload = sgEnvelope(@"huge", @"lyrics-shaders", @{@"pad": [@"" stringByPaddingToLength:70000 withString:@"x" startingAtIndex:0]});
        error = nil;
        check(![SGWorkshopManifest manifestWithData:sgManifestData(hugePayload) error:&error] && error.code == SGWorkshopErrorTooLarge,
              @"oversized manifest data is rejected", error.localizedDescription);

        NSMutableDictionary *badAsset = sgEnvelope(@"badasset", @"lyrics-shaders", @{@"style": @"default"});
        badAsset[@"assets"] = @[@{@"path": @"../secret"}];
        error = nil;
        check(![SGWorkshopManifest manifestWithData:sgManifestData(badAsset) error:&error] && error.code == SGWorkshopErrorInvalidAsset,
              @"asset path traversal is rejected", error.localizedDescription);
        badAsset[@"assets"] = @[@{@"path": @"a.png", @"kind": @"executable"}];
        error = nil;
        check(![SGWorkshopManifest manifestWithData:sgManifestData(badAsset) error:&error] && error.code == SGWorkshopErrorInvalidAsset,
              @"unknown asset kind is rejected", error.localizedDescription);
        badAsset[@"assets"] = @[@{@"path": @"a.png", @"sha256": @"xyz"}];
        error = nil;
        check(![SGWorkshopManifest manifestWithData:sgManifestData(badAsset) error:&error] && error.code == SGWorkshopErrorInvalidAsset,
              @"invalid asset sha256 is rejected", error.localizedDescription);
        badAsset[@"assets"] = @[@{@"path": @"a.png"}, @{@"path": @"a.png"}];
        error = nil;
        check(![SGWorkshopManifest manifestWithData:sgManifestData(badAsset) error:&error] && error.code == SGWorkshopErrorInvalidAsset,
              @"duplicate asset paths are rejected", error.localizedDescription);
        NSMutableArray *tooManyAssets = [NSMutableArray array];
        for (int i = 0; i < 9; i++) [tooManyAssets addObject:@{@"path": [NSString stringWithFormat:@"a%d.png", i]}];
        badAsset[@"assets"] = tooManyAssets;
        error = nil;
        check(![SGWorkshopManifest manifestWithData:sgManifestData(badAsset) error:&error] && error.code == SGWorkshopErrorInvalidAsset,
              @"too many asset references are rejected", error.localizedDescription);
        NSMutableDictionary *goodAssets = sgEnvelope(@"goodassets", @"lyrics-shaders", @{@"style": @"default"});
        NSString *sha = sgHexSHA256([@"hello" dataUsingEncoding:NSUTF8StringEncoding]);
        goodAssets[@"assets"] = @[@{@"path": @"assets/cover.txt", @"kind": @"text", @"sha256": sha, @"size": @5}];
        SGWorkshopManifest *assetManifest = [SGWorkshopManifest manifestWithData:sgManifestData(goodAssets) error:&error];
        check(assetManifest != nil && assetManifest.content.assets.count == 1
              && [assetManifest.content.assets[0].path isEqualToString:@"assets/cover.txt"]
              && [assetManifest.content.assets[0].kind isEqualToString:@"text"]
              && [assetManifest.content.assets[0].sha256 isEqualToString:sha] && assetManifest.content.assets[0].size == 5,
              @"asset references decode", error.localizedDescription);
        NSData *exported = SGWorkshopEnvelopeDataForContent(validContent, &error);
        SGWorkshopManifest *roundTrip = exported ? [SGWorkshopManifest manifestWithData:exported error:&error] : nil;
        check(roundTrip != nil && [roundTrip.content.payload isEqualToDictionary:validContent.payload]
              && [roundTrip.content.stableIdentifier isEqualToString:validContent.stableIdentifier]
              && [roundTrip.content.author isEqualToString:@"A Person"],
              @"envelope encode and decode round-trip", error.localizedDescription);
        NSError *fieldError = nil;
        SGWorkshopContent *badFields = SGWorkshopContentFromFields(@{@"id": @"x", @"name": @"X", @"type": @"lyrics-shaders",
            @"contentVersion": @"1.0.0", @"requires": @">=3.6.2", @"payload": @{}, @"script": @"x"}, NO, &fieldError);
        check(badFields == nil && fieldError.code == SGWorkshopErrorInvalidManifest,
              @"field validation rejects unknown fields", fieldError.localizedDescription);
        fieldError = nil;
        SGWorkshopContent *datePayload = SGWorkshopContentFromFields(@{@"id": @"x", @"name": @"X", @"type": @"lyrics-shaders",
            @"contentVersion": @"1.0.0", @"requires": @">=3.6.2", @"payload": @{@"date": [NSDate date]}}, NO, &fieldError);
        check(datePayload == nil && fieldError.code == SGWorkshopErrorInvalidPayload,
              @"payload with non-JSON values is rejected", fieldError.localizedDescription);

        // ---------------------------------------------------------------- catalogue built-ins and adapters
        NSURL *catDir = sgTempDir(@"cat-workshop");
        NSURL *shaderDir = sgTempDir(@"cat-shaders");
        SGShaderCatalog *shaderCatalog = [[SGShaderCatalog alloc] initWithCustomDirectory:shaderDir];
        SGWorkshopCatalog *catalog = [[SGWorkshopCatalog alloc] initWithDirectory:catDir shaderCatalog:shaderCatalog];
        check([catalog.registeredTypeIdentifiers isEqualToArray:@[@"shaders", @"lyrics-shaders", @"tab-bar-styles",
                                                                  @"lock-screen-styles", @"presets", @"audio-presets"]],
              @"default adapters register all six categories", [catalog.registeredTypeIdentifiers description]);
        check(catalog.loadIssues.count == 0, @"empty folder has no load issues", [catalog.loadIssues description]);

        NSArray<SGWorkshopContent *> *shaderItems = [catalog contentsForTypeIdentifier:@"shaders"];
        SGWorkshopContent *prism = sgFindContent(shaderItems, @"prism");
        SGWorkshopContent *aurora = sgFindContent(shaderItems, @"aurora");
        check(shaderItems.count >= 5 && prism && aurora && prism.builtIn && prism.isUsable,
              @"built-in shaders come from the shader catalogue", [NSString stringWithFormat:@"%lu shaders", (unsigned long)shaderItems.count]);
        check([prism.author isEqualToString:@"Spotium"] && [prism.license isEqualToString:@"GPL-3.0-or-later"]
              && [prism.provenance isEqualToString:@"spotium-shader"]
              && [prism.requiredSpotium hasPrefix:@">="], @"built-in provenance is Spotium-native", nil);
        check([catalog contentsForTypeIdentifier:@"lyrics-shaders"].count == 3
              && [catalog contentsForTypeIdentifier:@"tab-bar-styles"].count == 4
              && [catalog contentsForTypeIdentifier:@"lock-screen-styles"].count == 4
              && [catalog contentsForTypeIdentifier:@"presets"].count == 3
              && [catalog contentsForTypeIdentifier:@"audio-presets"].count == 2,
              @"built-in counts cover every category", nil);

        // User-facing descriptions contain the explanatory summary only. The Spotium licence is
        // shown once in Mod Info > Licenses, not repeated after every built-in Workshop item.
        NSUInteger builtInDescriptions = 0;
        for (NSString *type in @[@"shaders", @"lyrics-shaders", @"tab-bar-styles", @"lock-screen-styles",
                                 @"presets", @"audio-presets"]) {
            for (SGWorkshopContent *item in [catalog contentsForTypeIdentifier:type]) {
                if (!item.builtIn) continue;
                builtInDescriptions++;
                NSString *text = SGWorkshopContentDisplayText(item);
                BOOL plain = text.length > 0 && [text isEqualToString:item.summary]
                    && [text rangeOfString:@"Spotium" options:NSCaseInsensitiveSearch].location == NSNotFound
                    && [text rangeOfString:@"GPL-3.0-or-later" options:NSCaseInsensitiveSearch].location == NSNotFound
                    && [text rangeOfString:@"\u2022"].location == NSNotFound;
                check(plain, [NSString stringWithFormat:@"built-in description is plain text: %@", item.stableIdentifier], text);
                check([item.author isEqualToString:@"Spotium"] && [item.license isEqualToString:@"GPL-3.0-or-later"],
                      [NSString stringWithFormat:@"built-in provenance metadata is kept: %@", item.stableIdentifier], nil);
            }
        }
        check(builtInDescriptions == 21, @"all host built-in descriptions checked across six categories",
              [NSString stringWithFormat:@"%lu built-ins", (unsigned long)builtInDescriptions]);
        SGWorkshopContent *otherAuthor = SGWorkshopContentFromFields(@{
            @"id": @"other-author", @"name": @"Other author", @"description": @"A local item",
            @"type": @"lyrics-shaders", @"contentVersion": @"1.0.0",
            @"requires": [@">=" stringByAppendingString:SGWorkshopCurrentVersionString()],
            @"author": @"A Person", @"license": @"MIT", @"provenance": @"local-item",
            @"payload": @{@"style": @"default"},
        }, NO, NULL);
        check(otherAuthor && [SGWorkshopContentDisplayText(otherAuthor) isEqualToString:@"A local item · A Person · MIT"],
              @"non-Spotium attribution and licence still show", SGWorkshopContentDisplayText(otherAuthor));
        SGWorkshopContent *spotiumPair = SGWorkshopContentFromFields(@{
            @"id": @"spotium-pair", @"name": @"Spotium pair", @"description": @"A local item",
            @"type": @"lyrics-shaders", @"contentVersion": @"1.0.0",
            @"requires": [@">=" stringByAppendingString:SGWorkshopCurrentVersionString()],
            @"author": @"Spotium", @"license": @"GPL-3.0-or-later", @"provenance": @"local-item",
            @"payload": @{@"style": @"default"},
        }, NO, NULL);
        check(spotiumPair && [SGWorkshopContentDisplayText(spotiumPair) isEqualToString:@"A local item"],
              @"the redundant Spotium licence pair is omitted from any description",
              SGWorkshopContentDisplayText(spotiumPair));
        check([SGWorkshopContentDisplayText(nil) isEqualToString:@""], @"nil content has an empty description", nil);

        check([[catalog selectedContentForTypeIdentifier:@"shaders"].identifier isEqualToString:@"prism"]
              && [[catalog selectedContentForTypeIdentifier:@"lyrics-shaders"].identifier isEqualToString:@"default"]
              && [[catalog selectedContentForTypeIdentifier:@"tab-bar-styles"].identifier isEqualToString:@"standard"]
              && [[catalog selectedContentForTypeIdentifier:@"lock-screen-styles"].identifier isEqualToString:@"off"]
              && [catalog selectedContentForTypeIdentifier:@"presets"] == nil
              && [catalog selectedContentForTypeIdentifier:@"audio-presets"] == nil,
              @"initial selections reflect live Spotium state", nil);

        // Shader selection through the Workshop adapter and synchronisation with the Shader page.
        error = nil;
        check([catalog selectContent:aurora error:&error], @"select shader through Workshop", error.localizedDescription);
        NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
        check([[defaults stringForKey:SGKeyShaderSelected] isEqualToString:@"aurora"]
              && [[defaults stringForKey:@"spotifyglass.workshop.selected.shaders"] isEqualToString:@"shaders/aurora"]
              && [[shaderCatalog selectedDefinition].identifier isEqualToString:@"aurora"]
              && [[catalog selectedContentForTypeIdentifier:@"shaders"].identifier isEqualToString:@"aurora"],
              @"shader selection persists and stays in sync", nil);
        check([shaderCatalog selectShaderWithIdentifier:@"pulse"] && [[catalog selectedContentForTypeIdentifier:@"shaders"].identifier isEqualToString:@"pulse"],
              @"Shader settings selection is visible to Workshop", nil);
        [defaults setObject:@"missing-shader" forKey:SGKeyShaderSelected];
        [shaderCatalog reload];
        check([[shaderCatalog selectedDefinition].identifier isEqualToString:@"prism"]
              && [[catalog selectedContentForTypeIdentifier:@"shaders"].identifier isEqualToString:@"prism"],
              @"missing shader selection falls back to Prism", [shaderCatalog selectedDefinition].identifier);
        [shaderCatalog setEnabled:NO];

        // Lyrics adapter.
        NSArray<SGWorkshopContent *> *lyricsItems = [catalog contentsForTypeIdentifier:@"lyrics-shaders"];
        SGWorkshopContent *pillars = sgFindContent(lyricsItems, @"pillars");
        SGWorkshopContent *neon = sgFindContent(lyricsItems, @"neon");
        error = nil;
        check([catalog selectContent:pillars error:&error], @"select lyrics style", error.localizedDescription);
        check(SGInt(SGKeyLyricsStyle, -1) == 1
              && [[defaults stringForKey:@"spotifyglass.workshop.selected.lyrics-shaders"] isEqualToString:@"lyrics-shaders/pillars"]
              && [[catalog selectedContentForTypeIdentifier:@"lyrics-shaders"].identifier isEqualToString:@"pillars"],
              @"lyrics style persists", nil);
        SGSetInt(SGKeyLyricsStyle, 2);
        check([[catalog selectedContentForTypeIdentifier:@"lyrics-shaders"].identifier isEqualToString:@"neon"],
              @"lyrics selection follows the stored style", nil);
        check([catalog selectContent:neon error:nil] && SGInt(SGKeyLyricsStyle, 0) == 2, @"select neon lyrics style", nil);

        // Tab-bar adapter.
        NSArray<SGWorkshopContent *> *tabItems = [catalog contentsForTypeIdentifier:@"tab-bar-styles"];
        SGWorkshopContent *iconsOnly = sgFindContent(tabItems, @"icons-only");
        SGWorkshopContent *appleIcons = sgFindContent(tabItems, @"apple-icons");
        check([SGKeyTabBarIconsOnly isEqualToString:@"spotifyglass.redesign.navbar.hideLabels"],
              @"tab-bar icons-only uses the redesign navbar key", nil);
        error = nil;
        check([catalog selectContent:iconsOnly error:&error], @"select icons-only tab bar", error.localizedDescription);
        check(!SGFlag(SGKeyTabBarAppleIcons, YES) && SGHidden(SGKeyTabBarIconsOnly)
              && [[defaults stringForKey:@"spotifyglass.workshop.selected.tab-bar-styles"] isEqualToString:@"tab-bar-styles/icons-only"]
              && [[catalog selectedContentForTypeIdentifier:@"tab-bar-styles"].identifier isEqualToString:@"icons-only"],
              @"tab-bar style persists", nil);
        check([catalog selectContent:appleIcons error:nil] && SGFlag(SGKeyTabBarAppleIcons, NO) && !SGHidden(SGKeyTabBarIconsOnly)
              && [[catalog selectedContentForTypeIdentifier:@"tab-bar-styles"].identifier isEqualToString:@"apple-icons"],
              @"tab-bar style switches back", nil);

        // Lock-screen adapter.
        NSArray<SGWorkshopContent *> *lockItems = [catalog contentsForTypeIdentifier:@"lock-screen-styles"];
        SGWorkshopContent *lockSplit = sgFindContent(lockItems, @"split");
        SGWorkshopContent *lockOff = sgFindContent(lockItems, @"off");
        error = nil;
        int refreshesBefore = sgLockScreenRefreshes;
        check([catalog selectContent:lockSplit error:&error], @"select lock-screen style", error.localizedDescription);
        check(SGFlag(SGKeyLockScreenLyrics, NO) && SGFlag(SGKeyLockScreenLyricsSplit, NO) && SGInt(SGKeyLockScreenLyricsGap, -1) == 4
              && sgLockScreenRefreshes > refreshesBefore
              && [[catalog selectedContentForTypeIdentifier:@"lock-screen-styles"].identifier isEqualToString:@"split"],
              @"lock-screen style persists and refreshes live", nil);
        refreshesBefore = sgLockScreenRefreshes;
        check([catalog selectContent:lockOff error:nil] && !SGFlag(SGKeyLockScreenLyrics, YES)
              && sgLockScreenRefreshes > refreshesBefore
              && [[catalog selectedContentForTypeIdentifier:@"lock-screen-styles"].identifier isEqualToString:@"off"],
              @"lock-screen off style applies live", nil);

        // Preset and audio preset adapters.
        NSArray<SGWorkshopContent *> *presetItems = [catalog contentsForTypeIdentifier:@"presets"];
        SGWorkshopContent *focus = sgFindContent(presetItems, @"focus-pillars");
        SGWorkshopContent *bassBoost = sgFindContent(presetItems, @"bass-boost");
        error = nil;
        check([catalog selectContent:focus error:&error], @"select built-in preset", error.localizedDescription);
        check(SGInt(SGKeyLyricsStyle, -1) == 1 && SGHidden(SGKeyTabBarIconsOnly) && SGFlag(SGKeyLockScreenLyricsSplit, NO)
              && SGInt(SGKeyLockScreenLyricsGap, -1) == 4
              && [[defaults stringForKey:@"spotifyglass.workshop.selected.presets"] isEqualToString:@"presets/focus-pillars"]
              && [[catalog selectedContentForTypeIdentifier:@"presets"].identifier isEqualToString:@"focus-pillars"],
              @"preset applies settings and persists selection", nil);
        error = nil;
        check([catalog selectContent:bassBoost error:&error], @"select preset with audio preset", error.localizedDescription);
        check(SGAudioStubBuiltInLoads() == 1 && SGAudioStubMaster() && [SGAudioStubLoadedPreset() isEqualToString:@"Bass boost"]
              && SGHidden(SGKeyTabBarIconsOnly) && [[defaults stringForKey:@"spotifyglass.workshop.selected.presets"] isEqualToString:@"presets/bass-boost"],
              @"preset audio component loads through the audio preset API", nil);

        NSArray<SGWorkshopContent *> *audioItems = [catalog contentsForTypeIdentifier:@"audio-presets"];
        SGWorkshopContent *bass = nil;
        for (SGWorkshopContent *item in audioItems) if ([item.payload[@"name"] isEqualToString:@"Bass boost"]) bass = item;
        check(bass != nil && [bass.author isEqualToString:@"Spotium"] && [bass.provenance isEqualToString:@"spotium-audio-preset"],
              @"built-in audio presets appear in the catalogue", nil);
        error = nil;
        if (bass) {
            check([catalog selectContent:bass error:&error], @"select built-in audio preset", error.localizedDescription);
            check(SGAudioStubBuiltInLoads() == 2 && [SGAudioStubLoadedPreset() isEqualToString:@"Bass boost"]
                  && [[defaults stringForKey:@"spotifyglass.workshop.selected.audio-presets"] hasPrefix:@"audio-presets/builtin-"],
                  @"audio preset selection persists", nil);
        }
        SGAudioStubSetUserPresets(@[@"My audio"]);
        [catalog reload];
        SGWorkshopContent *userAudio = nil;
        for (SGWorkshopContent *item in [catalog contentsForTypeIdentifier:@"audio-presets"]) {
            if ([item.name isEqualToString:@"My audio"]) userAudio = item;
        }
        check(userAudio != nil && [userAudio.author isEqualToString:@"unknown"] && [userAudio.license isEqualToString:@"unknown"]
              && [userAudio.provenance isEqualToString:@"local-user-audio-preset"]
              && [userAudio.payload[@"kind"] isEqualToString:@"user"],
              @"user audio preset keeps unknown attribution", nil);
        error = nil;
        if (userAudio) {
            check([catalog selectContent:userAudio error:&error] && SGAudioStubUserLoads() == 1
                  && [SGAudioStubLoadedPreset() isEqualToString:@"My audio"],
                  @"select user audio preset through the engine loader", error.localizedDescription);
        }

        // ---------------------------------------------------------------- preset validation
        NSDictionary *validPayload = @{SGWorkshopPresetKeySettings: @{
            SGKeyLyricsStyle: @2, SGKeyShaderEnabled: @YES, SGKeyLockScreenLyricsGap: @6,
            SGKeyShaderSelected: @"pulse", SGKeyTabBarAppleIcons: @NO,
        }};
        check(SGWorkshopPresetValidatePayload(validPayload, NULL), @"valid preset payload is accepted", nil);
        NSArray<NSDictionary *> *invalidPayloads = @[
            @{},
            @{SGWorkshopPresetKeySettings: @{}},
            @{SGWorkshopPresetKeySettings: @{@"spotifyglass.unknown": @YES}},
            @{SGWorkshopPresetKeySettings: @{SGKeyLyricsStyle: @9}},
            @{SGWorkshopPresetKeySettings: @{SGKeyLyricsStyle: @1.5}},
            @{SGWorkshopPresetKeySettings: @{SGKeyLyricsStyle: @YES}},
            @{SGWorkshopPresetKeySettings: @{SGKeyLyricsStyle: @"2"}},
            @{SGWorkshopPresetKeySettings: @{SGKeyLockScreenLyricsGap: @11}},
            @{SGWorkshopPresetKeySettings: @{SGKeyLockScreenLyricsGap: @-1}},
            @{SGWorkshopPresetKeySettings: @{SGKeyShaderEnabled: @1}},
            @{SGWorkshopPresetKeySettings: @{SGKeyShaderSelected: @"not-installed"}},
            @{SGWorkshopPresetKeySettings: @{SGKeyShaderSelected: @5}},
            @{SGWorkshopPresetKeySettings: @{SGKeyLyricsStyle: @1}, @"extra": @YES},
            @{SGWorkshopPresetKeySettings: @{SGKeyLyricsStyle: @1}, SGWorkshopPresetKeyAudio: @{}},
            @{SGWorkshopPresetKeySettings: @{SGKeyLyricsStyle: @1}, SGWorkshopPresetKeyAudio: @{@"kind": @"built-in"}},
            @{SGWorkshopPresetKeySettings: @{SGKeyLyricsStyle: @1}, SGWorkshopPresetKeyAudio: @{@"kind": @"built-in", @"name": @"Missing"}},
            @{SGWorkshopPresetKeySettings: @{SGKeyLyricsStyle: @1}, SGWorkshopPresetKeyAudio: @{@"kind": @"user", @"name": @"Missing"}},
            @{SGWorkshopPresetKeySettings: @{SGKeyLyricsStyle: @1}, SGWorkshopPresetKeyAudio: @{@"kind": @"other", @"name": @"Bass boost"}},
            @{SGWorkshopPresetKeySettings: @{SGKeyLyricsStyle: @1}, SGWorkshopPresetKeyAudio: @{@"kind": @"built-in", @"name": @"Bass boost", @"path": @"/x"}},
        ];
        NSUInteger rejected = 0;
        for (NSDictionary *payload in invalidPayloads) {
            if (!SGWorkshopPresetValidatePayload(payload, NULL)) rejected++;
        }
        check(rejected == invalidPayloads.count, @"invalid, incomplete and unsupported presets are rejected",
              [NSString stringWithFormat:@"%lu of %lu rejected", (unsigned long)rejected, (unsigned long)invalidPayloads.count]);
        error = nil;
        check(!SGWorkshopPresetValidatePayload(@{SGWorkshopPresetKeySettings: @{@"spotifyglass.unknown": @YES}}, &error)
              && [error.localizedDescription containsString:@"not supported"],
              @"unsupported settings fail with a clear error", error.localizedDescription);
        check(SGWorkshopPresetValidatePayload(@{SGWorkshopPresetKeyAudio: @{@"kind": @"built-in", @"name": @"Bass boost"}}, NULL),
              @"audio-only preset is valid", nil);

        // ---------------------------------------------------------------- atomic apply and rollback
        SGSetInt(SGKeyLyricsStyle, 0);
        SGSetEnabled(SGKeyShaderEnabled, NO);
        SGSetEnabled(SGKeyTabBarIconsOnly, NO);
        error = nil;
        check(!SGWorkshopPresetApplyPayload(@{SGWorkshopPresetKeySettings: @{SGKeyShaderEnabled: @YES, SGKeyLyricsStyle: @9}}, &error)
              && error.code == SGWorkshopErrorInvalidPayload && !SGFlag(SGKeyShaderEnabled, YES) && SGInt(SGKeyLyricsStyle, -1) == 0,
              @"invalid preset does not modify any setting", error.localizedDescription);
        error = nil;
        check(!SGWorkshopPresetApplyPayload(@{SGWorkshopPresetKeySettings: @{@"spotifyglass.unknown": @YES}}, &error)
              && [error.localizedDescription containsString:@"not supported"],
              @"unsupported preset key does not modify settings", error.localizedDescription);

        SGAudioStubSetState(YES, @"Old", 0.42);
        SGAudioStubSetUserPresets(@[@"Failing"]);
        SGAudioStubSetFailNextUserLoad(YES);
        NSInteger restoresBefore = SGAudioStubRestoreCount();
        error = nil;
        NSDictionary *failing = @{SGWorkshopPresetKeySettings: @{
            SGKeyShaderEnabled: @YES, SGKeyLyricsStyle: @2, SGKeyTabBarIconsOnly: @YES,
        }, SGWorkshopPresetKeyAudio: @{@"kind": @"user", @"name": @"Failing"}};
        check(!SGWorkshopPresetApplyPayload(failing, &error) && error.code == SGWorkshopErrorApplyFailed,
              @"failed audio load fails the preset", error.localizedDescription);
        check(!SGFlag(SGKeyShaderEnabled, YES) && SGInt(SGKeyLyricsStyle, -1) == 0 && !SGHidden(SGKeyTabBarIconsOnly)
              && SGAudioStubRestoreCount() == restoresBefore + 1 && SGAudioStubMaster()
              && [SGAudioStubLoadedPreset() isEqualToString:@"Old"] && fabs(SGAudioStubGain() - 0.42) < 0.0001,
              @"failed preset restores settings and audio state", [NSString stringWithFormat:@"preset=%@ gain=%.2f", SGAudioStubLoadedPreset(), SGAudioStubGain()]);

        // Selecting the failing local preset through the catalogue keeps the previous selection.
        [defaults setObject:@"presets/focus-pillars" forKey:@"spotifyglass.workshop.selected.presets"];
        NSURL *presetDir = sgTempDir(@"rollback-workshop");
        NSURL *presetShaderDir = sgTempDir(@"rollback-shaders");
        SGShaderCatalog *presetShaderCatalog = [[SGShaderCatalog alloc] initWithCustomDirectory:presetShaderDir];
        NSMutableDictionary *failingEnv = sgEnvelope(@"failing", @"presets", failing);
        sgWriteJSON(presetDir, @"failing.json", failingEnv);
        SGWorkshopCatalog *rollbackCatalog = [[SGWorkshopCatalog alloc] initWithDirectory:presetDir shaderCatalog:presetShaderCatalog];
        SGWorkshopContent *failingContent = sgFindContent([rollbackCatalog contentsForTypeIdentifier:@"presets"], @"failing");
        SGAudioStubSetFailNextUserLoad(YES);
        error = nil;
        check(failingContent && failingContent.isUsable, @"failing-on-load preset still validates structurally", failingContent.validationMessage);
        if (failingContent) {
            check(![rollbackCatalog selectContent:failingContent error:&error] && error.code == SGWorkshopErrorApplyFailed,
                  @"catalogue selection reports apply failure", error.localizedDescription);
        }
        check([[defaults stringForKey:@"spotifyglass.workshop.selected.presets"] isEqualToString:@"presets/focus-pillars"]
              && !SGFlag(SGKeyShaderEnabled, YES) && SGInt(SGKeyLyricsStyle, -1) == 0 && !SGHidden(SGKeyTabBarIconsOnly),
              @"failed catalogue selection keeps the previous selection and values", nil);

        // Outdated/incompatible preset via manifest.
        NSURL *incompatDir = sgTempDir(@"incompat-workshop");
        NSURL *incompatShaderDir = sgTempDir(@"incompat-shaders");
        SGShaderCatalog *incompatShaderCatalog = [[SGShaderCatalog alloc] initWithCustomDirectory:incompatShaderDir];
        NSMutableDictionary *incompatEnv = sgEnvelope(@"future-preset", @"presets", @{SGWorkshopPresetKeySettings: @{SGKeyLyricsStyle: @2}});
        incompatEnv[@"requires"] = @">=99.0.0";
        sgWriteJSON(incompatDir, @"future-preset.json", incompatEnv);
        SGWorkshopCatalog *incompatCatalog = [[SGWorkshopCatalog alloc] initWithDirectory:incompatDir shaderCatalog:incompatShaderCatalog];
        SGWorkshopContent *incompatPreset = sgFindContent([incompatCatalog contentsForTypeIdentifier:@"presets"], @"future-preset");
        SGSetInt(SGKeyLyricsStyle, 0);
        error = nil;
        check(incompatPreset && incompatPreset.validationStatus == SGWorkshopValidationStatusIncompatible
              && incompatPreset.compatibilityRequirementMet == NO,
              @"outdated preset is marked incompatible", incompatPreset.validationMessage);
        if (incompatPreset) {
            check(![incompatCatalog selectContent:incompatPreset error:&error] && error.code == SGWorkshopErrorIncompatible
                  && SGInt(SGKeyLyricsStyle, -1) == 0 && incompatCatalog.loadIssues.count == 0,
                  @"incompatible preset cannot be applied", error.localizedDescription);
        }

        // Capture and save current settings as a local preset.
        SGSetInt(SGKeyLyricsStyle, 2);
        SGSetEnabled(SGKeyTabBarIconsOnly, YES);
        SGSetInt(SGKeyMiniControls, 1);
        [defaults setObject:@99 forKey:SGKeyMiniControls];
        NSDictionary *captured = SGWorkshopPresetCaptureCurrentSettings();
        check([captured[SGKeyLyricsStyle] isEqual:@2] && [captured[SGKeyTabBarIconsOnly] isEqual:@YES]
              && captured[SGKeyMiniControls] == nil, @"capture keeps only valid supported settings",
              [captured description]);
        [defaults removeObjectForKey:SGKeyMiniControls];
        NSDictionary *currentPayload = SGWorkshopPresetCurrentPayload();
        check(SGWorkshopPresetValidatePayload(currentPayload, NULL), @"captured current payload is valid", nil);
        error = nil;
        SGWorkshopCatalog *saveCatalog = catalog;
        [saveCatalog reload];
        check([saveCatalog saveLocalPresetWithName:@"My Mix" payload:currentPayload error:&error],
              @"save current settings as local preset", error.localizedDescription);
        NSURL *savedFile = [catDir URLByAppendingPathComponent:@"presets/my-mix.json"];
        NSData *savedData = [NSData dataWithContentsOfURL:savedFile];
        NSDictionary *savedJSON = savedData ? [NSJSONSerialization JSONObjectWithData:savedData options:0 error:nil] : nil;
        check(savedJSON != nil && [savedJSON[@"format"] isEqualToString:SGWorkshopManifestFormat]
              && [savedJSON[@"type"] isEqualToString:@"presets"] && [savedJSON[@"author"] isEqualToString:@"unknown"]
              && [savedJSON[@"license"] isEqualToString:@"unknown"] && [savedJSON[@"provenance"] isEqualToString:@"local-user"],
              @"saved preset is a Spotium envelope with unknown attribution", nil);
        SGWorkshopContent *savedContent = nil;
        for (SGWorkshopContent *item in [saveCatalog contentsForTypeIdentifier:@"presets"]) {
            if ([item.name isEqualToString:@"My Mix"]) savedContent = item;
        }
        check(savedContent != nil && savedContent.isUsable && !savedContent.builtIn
              && [savedContent.sourceDirectory.lastPathComponent isEqualToString:@"presets"],
              @"saved preset is rediscovered and valid", savedContent.validationMessage);
        SGSetInt(SGKeyLyricsStyle, 0);
        SGSetEnabled(SGKeyTabBarIconsOnly, NO);
        error = nil;
        if (savedContent) {
            check([saveCatalog selectContent:savedContent error:&error] && SGInt(SGKeyLyricsStyle, -1) == 2 && SGHidden(SGKeyTabBarIconsOnly),
                  @"saved preset applies", error.localizedDescription);
        }
        error = nil;
        check([saveCatalog saveLocalPresetWithName:@"My Mix" payload:currentPayload error:&error]
              && [[NSFileManager defaultManager] fileExistsAtPath:[catDir URLByAppendingPathComponent:@"presets/my-mix-2.json"].path],
              @"saving the same name again gets a unique file", error.localizedDescription);
        error = nil;
        check(![saveCatalog saveLocalPresetWithName:@"   " payload:currentPayload error:&error]
              && error.code == SGWorkshopErrorInvalidPayload, @"empty preset name is rejected", error.localizedDescription);
        error = nil;
        check(![saveCatalog saveLocalPresetWithName:@"Bad" payload:@{SGWorkshopPresetKeySettings: @{@"spotifyglass.unknown": @YES}} error:&error]
              && ![[NSFileManager defaultManager] fileExistsAtPath:[catDir URLByAppendingPathComponent:@"presets/bad.json"].path],
              @"invalid preset is not written", error.localizedDescription);
        error = nil;
        check([saveCatalog saveLocalPresetWithName:@"../../Evil" payload:currentPayload error:&error]
              && [[NSFileManager defaultManager] fileExistsAtPath:[catDir URLByAppendingPathComponent:@"presets/evil.json"].path]
              && ![[NSFileManager defaultManager] fileExistsAtPath:[sgTempRoot() URLByAppendingPathComponent:@"Evil"].path],
              @"preset names cannot escape the presets folder", error.localizedDescription);
        NSData *presetExport = [saveCatalog exportDataForContent:focus error:&error];
        NSDictionary *presetExportJSON = presetExport ? [NSJSONSerialization JSONObjectWithData:presetExport options:0 error:nil] : nil;
        check(presetExportJSON != nil && [presetExportJSON[@"format"] isEqualToString:SGWorkshopManifestFormat]
              && [presetExportJSON[@"type"] isEqualToString:@"presets"]
              && [presetExportJSON[@"payload"][@"settings"][SGKeyLyricsStyle] isEqual:@1],
              @"preset exports as canonical envelope data", error.localizedDescription);
        error = nil;
        check([saveCatalog exportDataForContent:validContent error:&error] == nil && error.code == SGWorkshopErrorNotFound,
              @"export refuses content that is not in the catalogue", error.localizedDescription);

        // ---------------------------------------------------------------- local discovery and extension
        NSURL *discoDir = sgTempDir(@"discovery-workshop");
        NSURL *discoShaderDir = sgTempDir(@"discovery-shaders");
        SGShaderCatalog *discoShaderCatalog = [[SGShaderCatalog alloc] initWithCustomDirectory:discoShaderDir];
        NSMutableDictionary *nestedPreset = sgEnvelope(@"nested-local", @"presets", @{SGWorkshopPresetKeySettings: @{SGKeyLyricsStyle: @0}});
        sgWriteJSON(discoDir, @"presets/nested-local.json", nestedPreset);
        sgWriteJSON(discoDir, @"local-glow.json", sgShaderManifest(@"local-glow"));
        sgWriteJSON(discoDir, @"weird.json", sgEnvelope(@"weird", @"unknown-things", @{@"x": @1}));
        sgWriteJSON(discoDir, @"test-thing.json", sgEnvelope(@"hello", @"test-things", @{@"value": @"hello"}));
        sgWriteJSON(discoDir, @"dup.json", sgEnvelope(@"default", @"lyrics-shaders", @{@"style": @"default"}));
        sgWriteData(discoDir, @"bad.json", [@"{oops" dataUsingEncoding:NSUTF8StringEncoding]);
        sgWriteJSON(discoDir, @"fmt.json", @{@"format": @"other.format", @"version": @1});
        sgWriteJSON(discoDir, @"noformat.json", @{@"hello": @1});
        NSMutableDictionary *localV2 = sgEnvelope(@"v2", @"lyrics-shaders", @{@"style": @"default"});
        localV2[@"version"] = @2;
        sgWriteJSON(discoDir, @"v2.json", localV2);
        NSMutableDictionary *bigFile = sgEnvelope(@"big", @"lyrics-shaders", @{@"pad": [@"" stringByPaddingToLength:70000 withString:@"x" startingAtIndex:0]});
        sgWriteData(discoDir, @"big.json", sgManifestData(bigFile));
        NSURL *outsideTarget = sgWriteJSON(discoDir, @"../outside-target.json", sgEnvelope(@"linked", @"lyrics-shaders", @{@"style": @"default"}));
        [[NSFileManager defaultManager] createSymbolicLinkAtURL:[discoDir URLByAppendingPathComponent:@"link.json"]
                                               withDestinationURL:outsideTarget error:nil];
        sgWriteJSON(discoDir, @".hidden.json", sgEnvelope(@"hidden", @"lyrics-shaders", @{@"style": @"default"}));
        sgWriteData(discoDir, @"readme.txt", [@"notes" dataUsingEncoding:NSUTF8StringEncoding]);
        sgWriteJSON(discoDir, @"deep/deeper/deepest.json", sgEnvelope(@"deep", @"lyrics-shaders", @{@"style": @"default"}));
        SGWorkshopCatalog *discoCatalog = [[SGWorkshopCatalog alloc] initWithDirectory:discoDir shaderCatalog:discoShaderCatalog];

        SGWorkshopContent *nestedContent = sgFindContent([discoCatalog contentsForTypeIdentifier:@"presets"], @"nested-local");
        check(nestedContent != nil && nestedContent.isUsable && !nestedContent.builtIn
              && [nestedContent.author isEqualToString:@"unknown"] && [nestedContent.license isEqualToString:@"unknown"]
              && [nestedContent.provenance isEqualToString:@"unknown"]
              && [nestedContent.sourceDirectory.lastPathComponent isEqualToString:@"presets"],
              @"valid local content in a subfolder is discovered", nestedContent.validationMessage);
        SGWorkshopContent *localShader = sgFindContent([discoCatalog contentsForTypeIdentifier:@"shaders"], @"local-glow");
        check(localShader != nil && localShader.isUsable && !localShader.builtIn
              && [localShader.author isEqualToString:@"Local Author"] && [localShader.license isEqualToString:@"unknown"]
              && [localShader.provenance isEqualToString:@"local-shader-manifest"],
              @"local shader manifest is discovered through the shader adapter", localShader.validationMessage);
        error = nil;
        if (localShader) {
            check([discoCatalog selectContent:localShader error:&error]
                  && [[discoShaderCatalog selectedDefinition].identifier isEqualToString:@"local-glow"]
                  && [[NSFileManager defaultManager] fileExistsAtPath:[discoShaderDir URLByAppendingPathComponent:@"local-glow.json"].path]
                  && [[discoCatalog selectedContentForTypeIdentifier:@"shaders"].identifier isEqualToString:@"local-glow"],
                  @"local shader imports and selects through the shader catalogue", error.localizedDescription);
        }
        [discoCatalog reload];
        SGWorkshopContent *reloadedShader = sgFindContent([discoCatalog contentsForTypeIdentifier:@"shaders"], @"local-glow");
        NSUInteger localShaderEntries = 0;
        for (SGWorkshopContent *item in [discoCatalog contentsForTypeIdentifier:@"shaders"]) {
            if ([item.identifier isEqualToString:@"local-glow"]) localShaderEntries++;
        }
        check(reloadedShader != nil && reloadedShader.isUsable && !reloadedShader.builtIn
              && reloadedShader.sourceDirectory != nil && [reloadedShader.author isEqualToString:@"Local Author"]
              && localShaderEntries == 1
              && !sgIssueContains(discoCatalog.loadIssues, @"local-glow.json", SGWorkshopErrorConflict, nil)
              && [[discoCatalog selectedContentForTypeIdentifier:@"shaders"].identifier isEqualToString:@"local-glow"],
              @"local shader stays local and is not duplicated after import reload", [discoCatalog.loadIssues description]);
        // Imported shaders are adapter-provided but not Spotium built-ins.
        SGWorkshopContent *importedAdapterShader = nil;
        for (SGWorkshopContent *item in [discoCatalog contentsForTypeIdentifier:@"shaders"]) {
            if ([item.identifier isEqualToString:@"local-glow"] && item.sourceDirectory == nil) importedAdapterShader = item;
        }
        check(importedAdapterShader == nil, @"reload keeps the local source entry instead of a duplicate adapter entry", nil);
        // The preset adapter must validate shader ids against this catalog's shader catalogue,
        // not the shared shader catalogue (which does not have local-glow).
        error = nil;
        NSDictionary *localShaderPreset = @{SGWorkshopPresetKeySettings: @{SGKeyShaderSelected: @"local-glow", SGKeyLyricsStyle: @1}};
        BOOL savedLocalPreset = [discoCatalog saveLocalPresetWithName:@"With Local Shader" payload:localShaderPreset error:&error];
        SGWorkshopContent *savedLocalPresetContent = nil;
        for (SGWorkshopContent *item in [discoCatalog contentsForTypeIdentifier:@"presets"]) {
            if ([item.name isEqualToString:@"With Local Shader"]) savedLocalPresetContent = item;
        }
        check(savedLocalPreset && savedLocalPresetContent != nil && savedLocalPresetContent.isUsable
              && !savedLocalPresetContent.builtIn,
              @"preset validation uses the owning shader catalogue", error.localizedDescription);
        check(sgIssueContains(discoCatalog.loadIssues, @"weird.json", SGWorkshopErrorUnknownContentType, @"Unknown content type"),
              @"unknown content type is reported as a load issue", [discoCatalog.loadIssues description]);
        check(sgIssueContains(discoCatalog.loadIssues, @"dup.json", SGWorkshopErrorConflict, @"already in use"),
              @"duplicate content id is reported and ignored", nil);
        check(sgIssueContains(discoCatalog.loadIssues, @"bad.json", SGWorkshopErrorInvalidJSON, nil)
              && sgIssueContains(discoCatalog.loadIssues, @"fmt.json", SGWorkshopErrorUnsupportedFormat, nil)
              && sgIssueContains(discoCatalog.loadIssues, @"noformat.json", SGWorkshopErrorUnsupportedFormat, nil)
              && sgIssueContains(discoCatalog.loadIssues, @"v2.json", SGWorkshopErrorUnsupportedVersion, nil)
              && sgIssueContains(discoCatalog.loadIssues, @"big.json", SGWorkshopErrorTooLarge, nil)
              && sgIssueContains(discoCatalog.loadIssues, @"link.json", SGWorkshopErrorInvalidAsset, @"Symbolic links"),
              @"invalid local files are reported with safe errors", [discoCatalog.loadIssues description]);
        check(sgFindContent([discoCatalog contentsForTypeIdentifier:@"lyrics-shaders"], @"hidden") == nil
              && sgFindContent([discoCatalog contentsForTypeIdentifier:@"lyrics-shaders"], @"deep") == nil
              && [discoCatalog contentsForTypeIdentifier:@"lyrics-shaders"].count == 3,
              @"hidden, non-JSON and too-deep files are ignored", nil);

        // Extension adapter: registering it makes its type loadable, including local files.
        [discoCatalog registerAdapter:[SGTestThingsAdapter new]];
        [discoCatalog reload];
        NSArray<SGWorkshopContent *> *things = [discoCatalog contentsForTypeIdentifier:@"test-things"];
        SGWorkshopContent *builtInThing = sgFindContent(things, @"builtin");
        SGWorkshopContent *localThing = sgFindContent(things, @"hello");
        check(builtInThing != nil && localThing != nil && localThing.isUsable,
              @"new content type registers through an adapter", [things description]);
        error = nil;
        if (localThing) {
            check([discoCatalog selectContent:localThing error:&error]
                  && [[defaults stringForKey:@"spotium.workshop.test.value"] isEqualToString:@"hello"]
                  && [[defaults stringForKey:@"spotifyglass.workshop.selected.test-things"] isEqualToString:@"test-things/hello"],
                  @"extension adapter applies and persists selection", error.localizedDescription);
        }
        check(sgIssueContains(discoCatalog.loadIssues, @"weird.json", SGWorkshopErrorUnknownContentType, nil),
              @"unregistered types still remain load issues", nil);
        [discoCatalog registerAdapter:nil];

        // ---------------------------------------------------------------- asset validation
        NSURL *assetDir = sgTempDir(@"asset-workshop");
        NSURL *assetShaderDir = sgTempDir(@"asset-shaders");
        SGShaderCatalog *assetShaderCatalog = [[SGShaderCatalog alloc] initWithCustomDirectory:assetShaderDir];
        NSData *hello = [@"hello" dataUsingEncoding:NSUTF8StringEncoding];
        sgWriteData(assetDir, @"assets/cover.txt", hello);
        [[NSFileManager defaultManager] createSymbolicLinkAtURL:[assetDir URLByAppendingPathComponent:@"assets/link.txt"]
                                               withDestinationURL:[assetDir URLByAppendingPathComponent:@"assets/cover.txt"] error:nil];
        NSMutableDictionary *assetGood = sgEnvelope(@"custom-assets", @"lyrics-shaders", @{@"style": @"neon"});
        assetGood[@"author"] = @"Tester";
        assetGood[@"license"] = @"MIT";
        assetGood[@"provenance"] = @"local-test";
        assetGood[@"assets"] = @[@{@"path": @"assets/cover.txt", @"kind": @"text", @"sha256": sgHexSHA256(hello), @"size": @5}];
        sgWriteJSON(assetDir, @"good.json", assetGood);
        NSMutableDictionary *missingAsset = sgEnvelope(@"missing-asset", @"lyrics-shaders", @{@"style": @"pillars"});
        missingAsset[@"assets"] = @[@{@"path": @"assets/missing.png"}];
        sgWriteJSON(assetDir, @"missing.json", missingAsset);
        NSMutableDictionary *sizeAsset = sgEnvelope(@"size-asset", @"lyrics-shaders", @{@"style": @"pillars"});
        sizeAsset[@"assets"] = @[@{@"path": @"assets/cover.txt", @"size": @99}];
        sgWriteJSON(assetDir, @"size.json", sizeAsset);
        NSMutableDictionary *hashAsset = sgEnvelope(@"hash-asset", @"lyrics-shaders", @{@"style": @"pillars"});
        hashAsset[@"assets"] = @[@{@"path": @"assets/cover.txt", @"sha256": [@"" stringByPaddingToLength:64 withString:@"0" startingAtIndex:0]}];
        sgWriteJSON(assetDir, @"hash.json", hashAsset);
        NSMutableDictionary *linkAsset = sgEnvelope(@"link-asset", @"lyrics-shaders", @{@"style": @"pillars"});
        linkAsset[@"assets"] = @[@{@"path": @"assets/link.txt"}];
        sgWriteJSON(assetDir, @"linkasset.json", linkAsset);
        [[NSFileManager defaultManager] createSymbolicLinkAtURL:[assetDir URLByAppendingPathComponent:@"assets-link"]
                                               withDestinationURL:[assetDir URLByAppendingPathComponent:@"assets"] error:nil];
        NSMutableDictionary *linkDirAsset = sgEnvelope(@"link-dir-asset", @"lyrics-shaders", @{@"style": @"pillars"});
        linkDirAsset[@"assets"] = @[@{@"path": @"assets-link/cover.txt"}];
        sgWriteJSON(assetDir, @"linkdir.json", linkDirAsset);
        NSMutableDictionary *escapeAsset = sgEnvelope(@"escape-asset", @"lyrics-shaders", @{@"style": @"pillars"});
        escapeAsset[@"assets"] = @[@{@"path": @"../cover.txt"}];
        sgWriteJSON(assetDir, @"escape.json", escapeAsset);
        NSMutableDictionary *badLyrics = sgEnvelope(@"bad-style", @"lyrics-shaders", @{@"style": @"rainbow"});
        sgWriteJSON(assetDir, @"bad-lyrics.json", badLyrics);
        NSMutableDictionary *badLock = sgEnvelope(@"css-style", @"lock-screen-styles", @{@"css": @"body {}"});
        sgWriteJSON(assetDir, @"bad-lock.json", badLock);
        NSMutableDictionary *badTab = sgEnvelope(@"bad-tab", @"tab-bar-styles", @{@"appleIcons": @"yes"});
        sgWriteJSON(assetDir, @"bad-tab.json", badTab);
        NSMutableDictionary *badPreset = sgEnvelope(@"bad-preset", @"presets", @{SGWorkshopPresetKeySettings: @{SGKeyLyricsStyle: @9}});
        sgWriteJSON(assetDir, @"bad-preset.json", badPreset);
        SGWorkshopCatalog *assetCatalog = [[SGWorkshopCatalog alloc] initWithDirectory:assetDir shaderCatalog:assetShaderCatalog];
        NSArray<SGWorkshopContent *> *assetLyrics = [assetCatalog contentsForTypeIdentifier:@"lyrics-shaders"];
        SGWorkshopContent *assetGoodContent = sgFindContent(assetLyrics, @"custom-assets");
        check(assetGoodContent != nil && assetGoodContent.isUsable && [assetGoodContent.author isEqualToString:@"Tester"]
              && assetGoodContent.assets.count == 1, @"valid asset reference loads", assetGoodContent.validationMessage);
        SGSetInt(SGKeyLyricsStyle, 0);
        error = nil;
        if (assetGoodContent) {
            check([assetCatalog selectContent:assetGoodContent error:&error] && SGInt(SGKeyLyricsStyle, -1) == 2
                  && [[defaults stringForKey:@"spotifyglass.workshop.selected.lyrics-shaders"] isEqualToString:@"lyrics-shaders/custom-assets"],
                  @"content with valid assets applies", error.localizedDescription);
        }
        SGWorkshopContent *missingContent = sgFindContent(assetLyrics, @"missing-asset");
        SGWorkshopContent *sizeContent = sgFindContent(assetLyrics, @"size-asset");
        SGWorkshopContent *hashContent = sgFindContent(assetLyrics, @"hash-asset");
        SGWorkshopContent *linkContent = sgFindContent(assetLyrics, @"link-asset");
        SGWorkshopContent *linkDirContent = sgFindContent(assetLyrics, @"link-dir-asset");
        check(missingContent.validationStatus == SGWorkshopValidationStatusInvalid && [missingContent.validationMessage containsString:@"missing"]
              && sizeContent.validationStatus == SGWorkshopValidationStatusInvalid && [sizeContent.validationMessage containsString:@"size"]
              && hashContent.validationStatus == SGWorkshopValidationStatusInvalid && [hashContent.validationMessage containsString:@"sha256"]
              && linkContent.validationStatus == SGWorkshopValidationStatusInvalid && [linkContent.validationMessage containsString:@"symbolic link"]
              && linkDirContent.validationStatus == SGWorkshopValidationStatusInvalid && [linkDirContent.validationMessage containsString:@"symbolic link"],
              @"bad asset references mark content invalid", [NSString stringWithFormat:@"%@ | %@ | %@ | %@ | %@",
                  missingContent.validationMessage, sizeContent.validationMessage, hashContent.validationMessage,
                  linkContent.validationMessage, linkDirContent.validationMessage]);
        SGSetInt(SGKeyLyricsStyle, 0);
        error = nil;
        if (missingContent) {
            check(![assetCatalog selectContent:missingContent error:&error] && error.code == SGWorkshopErrorInvalidPayload
                  && SGInt(SGKeyLyricsStyle, -1) == 0, @"invalid asset content cannot be selected", error.localizedDescription);
        }
        check(sgIssueContains(assetCatalog.loadIssues, @"escape.json", SGWorkshopErrorInvalidAsset, nil),
              @"asset path traversal is a load issue", [assetCatalog.loadIssues description]);
        SGWorkshopContent *badLyricsContent = sgFindContent(assetLyrics, @"bad-style");
        SGWorkshopContent *badLockContent = sgFindContent([assetCatalog contentsForTypeIdentifier:@"lock-screen-styles"], @"css-style");
        SGWorkshopContent *badTabContent = sgFindContent([assetCatalog contentsForTypeIdentifier:@"tab-bar-styles"], @"bad-tab");
        SGWorkshopContent *badPresetContent = sgFindContent([assetCatalog contentsForTypeIdentifier:@"presets"], @"bad-preset");
        check(badLyricsContent.validationStatus == SGWorkshopValidationStatusInvalid
              && [badLyricsContent.validationMessage containsString:@"default, pillars or neon"]
              && badLockContent.validationStatus == SGWorkshopValidationStatusInvalid
              && [badLockContent.validationMessage containsString:@"Unsupported lock-screen style field"]
              && badTabContent.validationStatus == SGWorkshopValidationStatusInvalid
              && [badTabContent.validationMessage containsString:@"must be true or false"]
              && badPresetContent.validationStatus == SGWorkshopValidationStatusInvalid
              && [badPresetContent.validationMessage containsString:@"lyrics style"],
              @"adapters validate their own payloads and reject unsupported fields",
              [NSString stringWithFormat:@"%@ | %@ | %@ | %@", badLyricsContent.validationMessage, badLockContent.validationMessage,
                  badTabContent.validationMessage, badPresetContent.validationMessage]);

        // Workshop path safety: a plain file or symlinked folder is rejected without crashing.
        NSURL *fileAsDir = [sgTempRoot() URLByAppendingPathComponent:@"fake-workshop" isDirectory:NO];
        sgWriteData(fileAsDir.URLByDeletingLastPathComponent, @"fake-workshop", [@"file" dataUsingEncoding:NSUTF8StringEncoding]);
        SGWorkshopCatalog *fileCatalog = [[SGWorkshopCatalog alloc] initWithDirectory:fileAsDir shaderCatalog:assetShaderCatalog];
        check(fileCatalog.loadIssues.count == 1 && [fileCatalog.loadIssues.firstObject[@"message"] containsString:@"not a regular directory"]
              && [fileCatalog contentsForTypeIdentifier:@"lyrics-shaders"].count == 3,
              @"a file used as the Workshop folder is reported safely", [fileCatalog.loadIssues description]);
        NSURL *linkDir = [sgTempRoot() URLByAppendingPathComponent:@"linked-workshop" isDirectory:YES];
        [[NSFileManager defaultManager] createSymbolicLinkAtURL:linkDir withDestinationURL:assetDir error:nil];
        SGWorkshopCatalog *linkCatalog = [[SGWorkshopCatalog alloc] initWithDirectory:linkDir shaderCatalog:assetShaderCatalog];
        check(linkCatalog.loadIssues.count == 1 && [linkCatalog.loadIssues.firstObject[@"message"] containsString:@"not a regular directory"],
              @"a symlinked Workshop folder is rejected", [linkCatalog.loadIssues description]);

        // ---------------------------------------------------------------- persistence across instances
        SGSetInt(SGKeyLyricsStyle, 0);
        [defaults removeObjectForKey:@"spotifyglass.workshop.selected.presets"];
        [defaults removeObjectForKey:@"spotifyglass.workshop.selected.audio-presets"];
        SGWorkshopCatalog *persist = [[SGWorkshopCatalog alloc] initWithDirectory:catDir shaderCatalog:shaderCatalog];
        SGWorkshopContent *persistPillars = sgFindContent([persist contentsForTypeIdentifier:@"lyrics-shaders"], @"pillars");
        SGWorkshopContent *persistFocus = sgFindContent([persist contentsForTypeIdentifier:@"presets"], @"focus-pillars");
        error = nil;
        check([persist selectContent:persistPillars error:&error] && [persist selectContent:persistFocus error:&error],
              @"select content for persistence", error.localizedDescription);
        SGWorkshopCatalog *fresh = [[SGWorkshopCatalog alloc] initWithDirectory:catDir shaderCatalog:shaderCatalog];
        check([[fresh selectedContentForTypeIdentifier:@"lyrics-shaders"].identifier isEqualToString:@"pillars"]
              && [[fresh selectedContentForTypeIdentifier:@"presets"].identifier isEqualToString:@"focus-pillars"]
              && SGInt(SGKeyLyricsStyle, -1) == 1 && SGHidden(SGKeyTabBarIconsOnly),
              @"selections and settings persist across catalogue instances", nil);
        [defaults setObject:@"presets/missing" forKey:@"spotifyglass.workshop.selected.presets"];
        check([fresh selectedContentForTypeIdentifier:@"presets"] == nil, @"a stale stored selection is ignored", nil);
        SGWorkshopContent *reloadedPreset = [fresh contentForStableIdentifier:@"presets/focus-pillars"];
        check(reloadedPreset != nil && [[fresh selectedContentForTypeIdentifier:@"lyrics-shaders"].identifier isEqualToString:@"pillars"],
              @"catalogue lookup by stable identifier works", nil);

        // ---------------------------------------------------------------- cleanup
        [NSFileManager.defaultManager removeItemAtURL:sgTempRoot() error:nil];
        sgCleanDefaults();
        SGAudioStubReset();
        printf("workshop checks: %d, failures: %d\n", checks, failures);
    }
    return failures ? 1 : 0;
}
