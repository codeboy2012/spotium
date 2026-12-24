#import "Shared/Workshop/SGWorkshopShaderAdapter.h"
#import "Shared/Workshop/SGWorkshopManifest.h"
#import "Shared/Shader/SGShaderCatalog.h"
#import "Shared/Shader/SGShaderDefinition.h"
#import "Shared/Shader/SGShaderTypes.h"

@interface SGWorkshopShaderAdapter ()
@property (nonatomic, strong) SGShaderCatalog *catalog;
@end

@implementation SGWorkshopShaderAdapter

- (instancetype)initWithShaderCatalog:(SGShaderCatalog *)catalog {
    self = [super init];
    if (self) _catalog = catalog ?: SGShaderCatalog.sharedCatalog;
    return self;
}

- (instancetype)init {
    return [self initWithShaderCatalog:SGShaderCatalog.sharedCatalog];
}

- (NSString *)contentTypeIdentifier { return @"shaders"; }
- (NSString *)typeDisplayName { return @"Shaders"; }

static SGWorkshopContent *sgShaderContentFromDefinition(SGShaderDefinition *definition, BOOL builtIn) {
    NSString *requires = [@">=" stringByAppendingString:SGWorkshopCurrentVersionString()];
    NSDictionary *fields = @{
        @"id": definition.identifier,
        @"name": definition.name,
        @"description": definition.summary ?: @"",
        @"type": @"shaders",
        @"contentVersion": @"1.0.0",
        @"requires": requires,
        @"author": builtIn ? @"Spotium" : SGWorkshopNormalizeAttribution(definition.author),
        @"license": builtIn ? @"GPL-3.0-or-later" : SGWorkshopUnknownValue,
        @"provenance": builtIn ? @"spotium-shader" : @"local-shader-manifest",
        @"payload": [definition manifestDictionary] ?: @{},
    };
    return SGWorkshopContentFromFields(fields, builtIn, NULL);
}

- (NSArray<SGWorkshopContent *> *)builtInContent {
    NSMutableArray<SGWorkshopContent *> *items = [NSMutableArray array];
    for (SGShaderDefinition *definition in self.catalog.shaders) {
        SGWorkshopContent *content = sgShaderContentFromDefinition(definition, definition.builtIn);
        if (content) [items addObject:content];
    }
    return items;
}

- (BOOL)validateContent:(SGWorkshopContent *)content error:(NSError **)error {
    if (![content.typeIdentifier isEqualToString:self.contentTypeIdentifier]) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidPayload, @"The content is not a shader.");
        return NO;
    }
    NSError *jsonError = nil;
    NSData *data = [NSJSONSerialization dataWithJSONObject:content.payload ?: @{} options:0 error:&jsonError];
    if (!data) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidPayload, @"The shader manifest cannot be encoded.");
        return NO;
    }
    SGShaderDefinition *definition = [SGShaderDefinition definitionWithManifestData:data error:&jsonError];
    if (!definition) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidPayload,
            jsonError.localizedDescription ?: @"The shader manifest is invalid.");
        return NO;
    }
    if (![definition.identifier isEqualToString:content.identifier]) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidPayload,
            @"The shader id in the payload does not match the content id.");
        return NO;
    }
    content.requiresRestart = NO;
    return YES;
}

- (BOOL)applyContent:(SGWorkshopContent *)content error:(NSError **)error {
    if (![self validateContent:content error:error]) return NO;
    NSData *data = [NSJSONSerialization dataWithJSONObject:content.payload options:0 error:nil];
    if (!data) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidPayload, @"The shader manifest cannot be encoded.");
        return NO;
    }
    SGShaderDefinition *incoming = [SGShaderDefinition definitionWithManifestData:data error:nil];
    SGShaderDefinition *existing = [self.catalog definitionForIdentifier:content.identifier];
    if (existing) {
        if (![[existing manifestDictionary] isEqualToDictionary:incoming.manifestDictionary]) {
            if (error) *error = SGWorkshopMakeError(SGWorkshopErrorConflict,
                [NSString stringWithFormat:@"A different shader with id '%@' is already installed.", content.identifier]);
            return NO;
        }
    } else {
        NSError *importError = nil;
        if (![self.catalog importShaderData:data error:&importError]) {
            if (error) *error = importError ?: SGWorkshopMakeError(SGWorkshopErrorApplyFailed, @"The shader could not be imported.");
            return NO;
        }
    }
    if (![self.catalog selectShaderWithIdentifier:content.identifier]) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorApplyFailed,
            [NSString stringWithFormat:@"Shader '%@' could not be selected.", content.identifier]);
        return NO;
    }
    return YES;
}

- (SGWorkshopContent *)contentFromData:(NSData *)data format:(NSString *)format
                       sourceDirectory:(NSURL *)directory error:(NSError **)error {
    if (![format isEqualToString:SGShaderManifestFormat]) return nil;
    NSError *parseError = nil;
    SGShaderDefinition *definition = [SGShaderDefinition definitionWithManifestData:data error:&parseError];
    if (!definition) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidPayload,
            parseError.localizedDescription ?: @"The shader manifest is invalid.");
        return nil;
    }
    return sgShaderContentFromDefinition(definition, NO);
}

- (NSString *)currentSelectedIdentifierAmongContent:(NSArray<SGWorkshopContent *> *)content {
    NSString *selected = self.catalog.selectedDefinition.identifier;
    for (SGWorkshopContent *item in content) {
        if ([item.identifier isEqualToString:selected]) return item.identifier;
    }
    return nil;
}

@end
