#import "Shared/Workshop/SGWorkshopManifest.h"
#import <CoreFoundation/CoreFoundation.h>

static NSSet<NSString *> *sgEnvelopeKeys(void) {
    static NSSet *keys;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        keys = [NSSet setWithArray:@[@"format", @"version", @"id", @"name", @"description", @"type",
                                     @"contentVersion", @"requires", @"author", @"license", @"provenance",
                                     @"assets", @"payload"]];
    });
    return keys;
}

static NSSet<NSString *> *sgFieldKeys(void) {
    static NSSet *keys;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        keys = [NSSet setWithArray:@[@"id", @"name", @"description", @"type", @"contentVersion", @"requires",
                                     @"author", @"license", @"provenance", @"assets", @"payload"]];
    });
    return keys;
}

static NSSet<NSString *> *sgAssetKeys(void) {
    static NSSet *keys;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ keys = [NSSet setWithArray:@[@"path", @"kind", @"sha256", @"size"]]; });
    return keys;
}

static BOOL sgJSONInteger(id value, long long minimum, long long maximum, long long *out) {
    if (![value isKindOfClass:NSNumber.class]) return NO;
    if (CFGetTypeID((__bridge CFTypeRef)value) == CFBooleanGetTypeID()) return NO;
    if (CFNumberIsFloatType((__bridge CFNumberRef)value)) return NO;
    long long number = [value longLongValue];
    if (number < minimum || number > maximum) return NO;
    if (out) *out = number;
    return YES;
}

static NSString *sgBoundedString(id value, NSUInteger maxLength, NSString *field, BOOL required, NSError **error) {
    if (value == nil && !required) return @"";
    if (![value isKindOfClass:NSString.class] || (required && [(NSString *)value length] == 0)
        || [(NSString *)value length] > maxLength) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidManifest,
            [NSString stringWithFormat:@"%@ must be a %@string of at most %lu characters.", field,
                required ? @"non-empty " : @"", (unsigned long)maxLength]);
        return nil;
    }
    return value;
}

static NSArray<SGWorkshopAssetReference *> *sgValidatedAssets(id value, NSError **error) {
    if (value == nil) return @[];
    if (![value isKindOfClass:NSArray.class]) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidManifest, @"assets must be an array.");
        return nil;
    }
    NSArray *raw = value;
    if (raw.count > SGWorkshopMaxAssets) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidAsset,
            [NSString stringWithFormat:@"assets may list at most %d files.", SGWorkshopMaxAssets]);
        return nil;
    }
    NSMutableArray<SGWorkshopAssetReference *> *assets = [NSMutableArray array];
    NSMutableSet<NSString *> *paths = [NSMutableSet set];
    NSSet<NSString *> *kinds = [NSSet setWithArray:@[@"image", @"text", @"binary", SGWorkshopUnknownValue]];
    for (id item in raw) {
        if (![item isKindOfClass:NSDictionary.class]) {
            if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidAsset, @"Each asset reference must be an object.");
            return nil;
        }
        NSDictionary *entry = item;
        for (NSString *key in entry.allKeys) {
            if (![sgAssetKeys() containsObject:key]) {
                if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidAsset,
                    [NSString stringWithFormat:@"Unknown asset reference key '%@'.", key]);
                return nil;
            }
        }
        NSString *path = entry[@"path"];
        if (!SGWorkshopAssetPathIsSafe(path)) {
            if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidAsset,
                @"An asset path must be a relative path of letters, digits, '.', '_' and '-' only without '..'.");
            return nil;
        }
        if ([paths containsObject:path]) {
            if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidAsset,
                [NSString stringWithFormat:@"Asset path '%@' is listed twice.", path]);
            return nil;
        }
        [paths addObject:path];
        NSString *kind = entry[@"kind"] ?: SGWorkshopUnknownValue;
        if (![kind isKindOfClass:NSString.class] || ![kinds containsObject:kind]) {
            if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidAsset,
                @"An asset kind must be image, text, binary or unknown.");
            return nil;
        }
        NSString *sha256 = entry[@"sha256"];
        if (sha256 != nil) {
            if (![sha256 isKindOfClass:NSString.class] || sha256.length != 64) {
                if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidAsset,
                    @"An asset sha256 must be 64 lowercase hex characters.");
                return nil;
            }
            NSCharacterSet *nonHex = [[NSCharacterSet characterSetWithCharactersInString:@"0123456789abcdef"] invertedSet];
            if ([sha256 rangeOfCharacterFromSet:nonHex].location != NSNotFound) {
                if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidAsset,
                    @"An asset sha256 must be 64 lowercase hex characters.");
                return nil;
            }
        }
        unsigned long long size = 0;
        if (entry[@"size"] != nil) {
            long long number = 0;
            if (!sgJSONInteger(entry[@"size"], 0, (long long)SGWorkshopMaxAssetBytes, &number)) {
                if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidAsset,
                    @"An asset size must be a whole number of bytes within the asset limit.");
                return nil;
            }
            size = (unsigned long long)number;
        }
        SGWorkshopAssetReference *reference = [SGWorkshopAssetReference new];
        reference.path = path;
        reference.kind = kind;
        reference.sha256 = sha256;
        reference.size = size;
        [assets addObject:reference];
    }
    return [assets copy];
}

SGWorkshopContent *SGWorkshopContentFromFields(NSDictionary<NSString *, id> *fields, BOOL builtIn, NSError **error) {
    if (![fields isKindOfClass:NSDictionary.class]) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidManifest, @"Content fields must be an object.");
        return nil;
    }
    for (NSString *key in fields.allKeys) {
        if (![key isKindOfClass:NSString.class] || ![sgFieldKeys() containsObject:key]) {
            if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidManifest,
                [NSString stringWithFormat:@"Unknown content field '%@'.", key]);
            return nil;
        }
    }
    NSString *identifier = sgBoundedString(fields[@"id"], 64, @"id", YES, error);
    if (!identifier) return nil;
    if (!SGWorkshopIdentifierIsValid(identifier)) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidManifest,
            @"The id must use lowercase letters, digits, '.', '_' or '-' only and must not escape its folder.");
        return nil;
    }
    NSString *name = sgBoundedString(fields[@"name"], 80, @"name", YES, error);
    if (!name) return nil;
    NSString *description = sgBoundedString(fields[@"description"], 500, @"description", NO, error);
    if (!description) return nil;
    NSString *typeIdentifier = sgBoundedString(fields[@"type"], 48, @"type", YES, error);
    if (!typeIdentifier) return nil;
    if (!SGWorkshopTypeIdentifierSyntaxIsValid(typeIdentifier)) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidManifest,
            @"The type must use lowercase letters, digits and '-' only.");
        return nil;
    }
    NSString *contentVersion = sgBoundedString(fields[@"contentVersion"], 32, @"contentVersion", YES, error);
    if (!contentVersion) return nil;
    if (!SGWorkshopVersionStringIsValid(contentVersion)) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidManifest,
            @"contentVersion must be a version such as 1.0.0.");
        return nil;
    }
    NSString *requires = sgBoundedString(fields[@"requires"], 120, @"requires", YES, error);
    if (!requires) return nil;
    if (!SGWorkshopCompatibilityRequirementIsValid(requires)) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidManifest,
            @"requires must name Spotium versions with operators such as >=3.6.2.");
        return nil;
    }
    NSString *author = SGWorkshopUnknownValue, *license = SGWorkshopUnknownValue, *provenance = SGWorkshopUnknownValue;
    for (NSString *field in @[@"author", @"license", @"provenance"]) {
        id raw = fields[field];
        if (raw == nil) continue;
        NSString *text = sgBoundedString(raw, 120, field, NO, error);
        if (!text) return nil;
        NSString *normalized = SGWorkshopNormalizeAttribution(text);
        if ([field isEqualToString:@"author"]) author = normalized;
        else if ([field isEqualToString:@"license"]) license = normalized;
        else provenance = normalized;
    }
    NSArray<SGWorkshopAssetReference *> *assets = sgValidatedAssets(fields[@"assets"], error);
    if (!assets) return nil;
    id payload = fields[@"payload"];
    if (![payload isKindOfClass:NSDictionary.class]) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidPayload, @"payload must be a JSON object.");
        return nil;
    }
    if (![NSJSONSerialization isValidJSONObject:payload]) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidPayload, @"payload must contain JSON values only.");
        return nil;
    }
    NSData *payloadData = [NSJSONSerialization dataWithJSONObject:payload options:0 error:nil];
    if (!payloadData || payloadData.length > SGWorkshopMaxManifestBytes) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorTooLarge, @"payload is larger than the manifest limit.");
        return nil;
    }

    SGWorkshopContent *content = [SGWorkshopContent new];
    content.identifier = identifier;
    content.typeIdentifier = typeIdentifier;
    content.type = SGWorkshopContentTypeFromIdentifier(typeIdentifier);
    content.name = name;
    content.summary = description;
    content.contentVersion = contentVersion;
    content.requiredSpotium = requires;
    content.author = author;
    content.license = license;
    content.provenance = provenance;
    content.assets = assets;
    content.payload = payload;
    content.builtIn = builtIn;
    content.validationStatus = SGWorkshopValidationStatusValid;
    content.validationMessage = @"";
    if (!content.compatibilityRequirementMet) {
        content.validationStatus = SGWorkshopValidationStatusIncompatible;
        content.validationMessage = [NSString stringWithFormat:@"Requires Spotium %@; this build is %@.",
            requires, SGWorkshopCurrentVersionString()];
    }
    return content;
}

@interface SGWorkshopManifest ()
@property (nonatomic, readwrite) SGWorkshopContent *content;
@property (nonatomic, readwrite) NSDictionary<NSString *, id> *dictionary;
@end

@implementation SGWorkshopManifest

+ (instancetype)manifestWithData:(NSData *)data error:(NSError **)error {
    if (![data isKindOfClass:NSData.class] || data.length == 0) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidJSON, @"The content file is empty.");
        return nil;
    }
    if (data.length > SGWorkshopMaxManifestBytes) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorTooLarge, @"The content file is larger than 64 KB.");
        return nil;
    }
    id top = nil;
    @try {
        top = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
    } @catch (__unused NSException *exception) {
        top = nil;
    }
    if (![top isKindOfClass:NSDictionary.class]) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidJSON, @"The content file is not a JSON object.");
        return nil;
    }
    NSDictionary *json = top;
    for (NSString *key in json.allKeys) {
        if (![key isKindOfClass:NSString.class] || ![sgEnvelopeKeys() containsObject:key]) {
            if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidManifest,
                [NSString stringWithFormat:@"Unknown manifest key '%@'.", key]);
            return nil;
        }
    }
    if (![json[@"format"] isEqual: SGWorkshopManifestFormat]) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorUnsupportedFormat,
            [NSString stringWithFormat:@"The file is not a Spotium Workshop manifest (format must be %@).", SGWorkshopManifestFormat]);
        return nil;
    }
    long long version = 0;
    if (!sgJSONInteger(json[@"version"], 0, NSIntegerMax, &version) || version != SGWorkshopManifestVersion) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorUnsupportedVersion,
            [NSString stringWithFormat:@"Unsupported manifest version. This build reads version %ld.", (long)SGWorkshopManifestVersion]);
        return nil;
    }
    NSMutableDictionary<NSString *, id> *fields = [NSMutableDictionary dictionary];
    for (NSString *key in @[@"id", @"name", @"description", @"type", @"contentVersion", @"requires",
                            @"author", @"license", @"provenance", @"assets", @"payload"]) {
        if (json[key] != nil) fields[key] = json[key];
    }
    NSError *fieldError = nil;
    SGWorkshopContent *content = SGWorkshopContentFromFields(fields, NO, &fieldError);
    if (!content) {
        if (error) *error = fieldError ?: SGWorkshopMakeError(SGWorkshopErrorInvalidManifest, @"Invalid content manifest.");
        return nil;
    }
    SGWorkshopManifest *manifest = [SGWorkshopManifest new];
    manifest.content = content;
    manifest.dictionary = [json copy];
    return manifest;
}

@end

NSData *SGWorkshopEnvelopeDataForContent(SGWorkshopContent *content, NSError **error) {
    if (![content isKindOfClass:SGWorkshopContent.class]) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorNotFound, @"No content to encode.");
        return nil;
    }
    NSMutableDictionary<NSString *, id> *json = [NSMutableDictionary dictionary];
    json[@"format"] = SGWorkshopManifestFormat;
    json[@"version"] = @(SGWorkshopManifestVersion);
    json[@"id"] = content.identifier ?: @"";
    json[@"name"] = content.name ?: @"";
    json[@"description"] = content.summary ?: @"";
    json[@"type"] = content.typeIdentifier ?: @"";
    json[@"contentVersion"] = content.contentVersion ?: @"1.0.0";
    json[@"requires"] = content.requiredSpotium ?: [@">=" stringByAppendingString:SGWorkshopCurrentVersionString()];
    json[@"author"] = SGWorkshopNormalizeAttribution(content.author);
    json[@"license"] = SGWorkshopNormalizeAttribution(content.license);
    json[@"provenance"] = SGWorkshopNormalizeAttribution(content.provenance);
    json[@"payload"] = content.payload ?: @{};
    if (content.assets.count) {
        NSMutableArray<NSDictionary *> *assets = [NSMutableArray array];
        for (SGWorkshopAssetReference *asset in content.assets) {
            NSMutableDictionary *entry = [NSMutableDictionary dictionary];
            entry[@"path"] = asset.path ?: @"";
            entry[@"kind"] = asset.kind ?: SGWorkshopUnknownValue;
            if (asset.sha256) entry[@"sha256"] = asset.sha256;
            if (asset.size > 0) entry[@"size"] = @(asset.size);
            [assets addObject:entry];
        }
        json[@"assets"] = assets;
    }
    if (![NSJSONSerialization isValidJSONObject:json]) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidPayload, @"The content cannot be encoded as JSON.");
        return nil;
    }
    NSData *data = [NSJSONSerialization dataWithJSONObject:json options:NSJSONWritingPrettyPrinted | NSJSONWritingSortedKeys error:error];
    if (!data) return nil;
    if (data.length > SGWorkshopMaxManifestBytes) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorTooLarge, @"The content is larger than 64 KB.");
        return nil;
    }
    if (![SGWorkshopManifest manifestWithData:data error:error]) return nil;
    return data;
}
