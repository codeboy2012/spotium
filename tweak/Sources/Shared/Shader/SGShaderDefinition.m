#import "Shared/Shader/SGShaderDefinition.h"
#import <math.h>

NSString *const SGShaderManifestFormat = @"spotium.shader";
const NSInteger SGShaderManifestVersion = 1;
NSErrorDomain const SGShaderErrorDomain = @"SGShaderErrorDomain";

static NSString *const kIdentifierPattern = @"^[a-z0-9][a-z0-9._-]{0,63}$";

static NSError *shaderError(SGShaderErrorCode code, NSString *message) {
    return [NSError errorWithDomain:SGShaderErrorDomain code:code
                           userInfo:@{NSLocalizedDescriptionKey: message ?: @"Invalid shader manifest"}];
}

NSArray<NSString *> *SGShaderTemplateNames(void) {
    return @[@"prism", @"caustics", @"pulse", @"aurora", @"liquid"];
}

NSString *SGShaderTemplateDisplayName(SGShaderTemplate kind) {
    switch (kind) {
        case SGShaderTemplatePrism: return @"Prism";
        case SGShaderTemplateCaustics: return @"Caustics";
        case SGShaderTemplatePulse: return @"Pulse";
        case SGShaderTemplateAurora: return @"Aurora";
        case SGShaderTemplateLiquid: return @"Liquid";
        default: return @"Unknown";
    }
}

SGShaderTemplate SGShaderTemplateFromName(NSString *name) {
    if (![name isKindOfClass:NSString.class]) return (SGShaderTemplate)-1;
    NSUInteger index = [SGShaderTemplateNames() indexOfObject:name.lowercaseString];
    if (index == NSNotFound || index >= (NSUInteger)SGShaderTemplateCount) return (SGShaderTemplate)-1;
    return (SGShaderTemplate)index;
}

static BOOL numberInRange(id value, double min, double max, double *out) {
    if (![value isKindOfClass:NSNumber.class]) return NO;
    if ([value isKindOfClass:NSNumber.class] && CFGetTypeID((__bridge CFTypeRef)value) == CFBooleanGetTypeID()) return NO;
    double number = [value doubleValue];
    if (!isfinite(number) || number < min || number > max) return NO;
    if (out) *out = number;
    return YES;
}

static NSArray<NSNumber *> *validatedPalette(id value, NSError **error) {
    if (![value isKindOfClass:NSArray.class] || [value count] < 3 || [value count] > 4) {
        if (error) *error = shaderError(SGShaderErrorOutOfRange, @"palette must contain 3 or 4 0xRRGGBB colours");
        return nil;
    }
    NSMutableArray<NSNumber *> *out = [NSMutableArray arrayWithCapacity:[value count]];
    for (id item in value) {
        BOOL boolValue = CFGetTypeID((__bridge CFTypeRef)item) == CFBooleanGetTypeID();
        if (![item isKindOfClass:NSNumber.class] || boolValue) {
            if (error) *error = shaderError(SGShaderErrorOutOfRange, @"palette entries must be 0xRRGGBB numbers");
            return nil;
        }
        if (CFNumberIsFloatType((__bridge CFNumberRef)item)) {
            if (error) *error = shaderError(SGShaderErrorOutOfRange, @"palette entries must be whole 0xRRGGBB integers");
            return nil;
        }
        long long rgb = [item longLongValue];
        if (rgb < 0 || rgb > 0xFFFFFF) {
            if (error) *error = shaderError(SGShaderErrorOutOfRange, @"palette entries must be between 0x000000 and 0xFFFFFF");
            return nil;
        }
        [out addObject:@(rgb)];
    }
    return out;
}

static NSString *boundedString(id value, NSUInteger maxLength, NSString *field, BOOL required, NSError **error) {
    if (value == nil && !required) return @"";
    if (![value isKindOfClass:NSString.class] || [(NSString *)value length] == 0 || [(NSString *)value length] > maxLength) {
        if (error) *error = shaderError(SGShaderErrorInvalidManifest, [NSString stringWithFormat:@"%@ must be a non-empty string of at most %lu characters", field, (unsigned long)maxLength]);
        return nil;
    }
    return value;
}

@implementation SGShaderDefinition

+ (NSString *)validIdentifierPattern { return kIdentifierPattern; }

+ (BOOL)isValidIdentifier:(NSString *)identifier {
    if (![identifier isKindOfClass:NSString.class] || identifier.length == 0 || identifier.length > 64) return NO;
    if ([identifier containsString:@".."] || [identifier containsString:@"/"] || [identifier containsString:@"\\"]) return NO;
    NSRegularExpression *regex = [NSRegularExpression regularExpressionWithPattern:kIdentifierPattern options:0 error:nil];
    NSTextCheckingResult *match = [regex firstMatchInString:identifier options:0 range:NSMakeRange(0, identifier.length)];
    return match != nil && match.range.location != NSNotFound && match.range.length == identifier.length;
}

+ (NSArray<SGShaderDefinition *> *)builtInDefinitions {
    static NSArray<SGShaderDefinition *> *definitions;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        NSMutableArray *list = [NSMutableArray array];
        struct { NSString *identifier, *name, *summary; SGShaderTemplate kind; NSArray<NSNumber *> *palette; double speed, intensity, mix; BOOL audio, lyrics; } rows[] = {
            {@"prism", @"Prism", @"Flowing refracted colour bands over the cover's palette.", SGShaderTemplatePrism,
                @[@0xFF375F, @0x5E5CE6, @0x32D7E8, @0xFFB340], 0.9, 1.0, 0.55, YES, YES},
            {@"caustics", @"Caustics", @"Water-light caustic interference tinted by the artwork.", SGShaderTemplateCaustics,
                @[@0x1D8FE0, @0x5CF2D6, @0x173A64, @0xE7FBFF], 0.75, 1.0, 0.40, YES, NO},
            {@"pulse", @"Pulse", @"Radial rings that breathe with bass and transients.", SGShaderTemplatePulse,
                @[@0xFF375F, @0x7C4DFF, @0x0A84FF, @0xFF9F0A], 1.0, 1.1, 0.35, YES, YES},
            {@"aurora", @"Aurora", @"Slow curtain bands; lyric progress sweeps their glow.", SGShaderTemplateAurora,
                @[@0x30D158, @0x40C8E0, @0x5E5CE6, @0xBF5AF2], 0.65, 0.95, 0.45, NO, YES},
            {@"liquid", @"Liquid", @"Slow lava-lamp blobs with soft specular highlights.", SGShaderTemplateLiquid,
                @[@0x0B3B34, @0x1ED760, @0xFF5A1F, @0xFFD166], 0.7, 1.0, 0.25, YES, NO},
        };
        for (size_t i = 0; i < sizeof(rows) / sizeof(rows[0]); i++) {
            SGShaderDefinition *definition = [SGShaderDefinition new];
            definition.identifier = rows[i].identifier;
            definition.name = rows[i].name;
            definition.author = @"Spotium";
            definition.summary = rows[i].summary;
            definition.templateKind = rows[i].kind;
            definition.palette = rows[i].palette;
            definition.speed = rows[i].speed;
            definition.intensity = rows[i].intensity;
            definition.artworkMix = rows[i].mix;
            definition.audioReactive = rows[i].audio;
            definition.lyricsReactive = rows[i].lyrics;
            definition.builtIn = YES;
            [list addObject:definition];
        }
        definitions = [list copy];
    });
    return definitions;
}

+ (instancetype)builtInWithIdentifier:(NSString *)identifier {
    for (SGShaderDefinition *definition in [self builtInDefinitions]) {
        if ([definition.identifier isEqualToString:identifier]) return definition;
    }
    return nil;
}

+ (instancetype)definitionWithManifestData:(NSData *)data error:(NSError **)error {
    if (![data isKindOfClass:NSData.class] || data.length == 0) {
        if (error) *error = shaderError(SGShaderErrorInvalidJSON, @"The shader file is empty.");
        return nil;
    }
    if (data.length > SGShaderMaxBytes) {
        if (error) *error = shaderError(SGShaderErrorTooLarge, @"The shader file is larger than 32 KB.");
        return nil;
    }
    id top = nil;
    @try {
        top = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
    } @catch (__unused NSException *exception) {
        top = nil;
    }
    if (![top isKindOfClass:NSDictionary.class]) {
        if (error) *error = shaderError(SGShaderErrorInvalidJSON, @"The shader file is not a JSON object.");
        return nil;
    }
    NSDictionary *json = top;
    NSSet<NSString *> *allowed = [NSSet setWithArray:@[@"format", @"version", @"id", @"name", @"author", @"summary",
                                                       @"template", @"palette", @"speed", @"intensity",
                                                       @"artworkMix", @"audioReactive", @"lyricsReactive"]];
    for (NSString *key in json.allKeys) {
        if (![allowed containsObject:key]) {
            if (error) *error = shaderError(SGShaderErrorInvalidManifest, [NSString stringWithFormat:@"Unknown manifest key '%@'.", key]);
            return nil;
        }
    }
    if (![json[@"format"] isEqual:@"spotium.shader"]) {
        if (error) *error = shaderError(SGShaderErrorUnsupportedFormat, @"The file is not a Spotium shader manifest (format must be spotium.shader).");
        return nil;
    }
    id version = json[@"version"];
    if (![version isKindOfClass:NSNumber.class] || CFGetTypeID((__bridge CFTypeRef)version) == CFBooleanGetTypeID()
        || CFNumberIsFloatType((__bridge CFNumberRef)version) || [version integerValue] != SGShaderManifestVersion) {
        if (error) *error = shaderError(SGShaderErrorUnsupportedVersion, @"Unsupported shader manifest version.");
        return nil;
    }
    NSString *identifier = boundedString(json[@"id"], 64, @"id", YES, error);
    if (!identifier) return nil;
    if (![self isValidIdentifier:identifier]) {
        if (error) *error = shaderError(SGShaderErrorInvalidManifest, @"The shader id must use lowercase letters, digits, '.', '_' or '-' only.");
        return nil;
    }
    NSString *name = boundedString(json[@"name"], 60, @"name", YES, error);
    if (!name) return nil;
    // author is optional; when omitted (or empty) the shader is credited to "Unknown".
    NSString *author = json[@"author"] == nil ? @"Unknown" : boundedString(json[@"author"], 60, @"author", YES, error);
    if (!author) return nil;
    NSString *summary = boundedString(json[@"summary"], 240, @"summary", NO, error);
    if (!summary) return nil;
    if (![json[@"template"] isKindOfClass:NSString.class]) {
        if (error) *error = shaderError(SGShaderErrorUnsupportedTemplate, @"The manifest needs a template name.");
        return nil;
    }
    SGShaderTemplate kind = SGShaderTemplateFromName(json[@"template"]);
    if (kind < 0 || kind >= SGShaderTemplateCount) {
        if (error) *error = shaderError(SGShaderErrorUnsupportedTemplate, [NSString stringWithFormat:@"Unsupported template '%@'. Available: %@.", json[@"template"], [SGShaderTemplateNames() componentsJoinedByString:@", "]]);
        return nil;
    }
    NSArray<NSNumber *> *palette = validatedPalette(json[@"palette"], error);
    if (!palette) return nil;
    double speed = 1, intensity = 1, mix = 0.4;
    if (json[@"speed"] != nil && !numberInRange(json[@"speed"], 0.1, 4.0, &speed)) {
        if (error) *error = shaderError(SGShaderErrorOutOfRange, @"speed must be a number from 0.10 to 4.00.");
        return nil;
    }
    if (json[@"intensity"] != nil && !numberInRange(json[@"intensity"], 0.2, 2.0, &intensity)) {
        if (error) *error = shaderError(SGShaderErrorOutOfRange, @"intensity must be a number from 0.20 to 2.00.");
        return nil;
    }
    if (json[@"artworkMix"] != nil && !numberInRange(json[@"artworkMix"], 0.0, 1.0, &mix)) {
        if (error) *error = shaderError(SGShaderErrorOutOfRange, @"artworkMix must be a number from 0.00 to 1.00.");
        return nil;
    }
    // Reactivity defaults to on when the manifest omits the flag.
    BOOL audio = YES, lyrics = YES;
    for (NSString *flagKey in @[@"audioReactive", @"lyricsReactive"]) {
        id flag = json[flagKey];
        if (flag != nil && ![flag isKindOfClass:NSNumber.class]) {
            if (error) *error = shaderError(SGShaderErrorInvalidManifest, [NSString stringWithFormat:@"%@ must be true or false.", flagKey]);
            return nil;
        }
        if (flag != nil && CFGetTypeID((__bridge CFTypeRef)flag) != CFBooleanGetTypeID()) {
            if (error) *error = shaderError(SGShaderErrorInvalidManifest, [NSString stringWithFormat:@"%@ must be true or false.", flagKey]);
            return nil;
        }
        if ([flagKey isEqualToString:@"audioReactive"]) audio = flag ? [flag boolValue] : YES;
        else lyrics = flag ? [flag boolValue] : YES;
    }
    SGShaderDefinition *definition = [SGShaderDefinition new];
    definition.identifier = identifier;
    definition.name = name;
    definition.author = author;
    definition.summary = summary;
    definition.templateKind = kind;
    definition.palette = palette;
    definition.speed = speed;
    definition.intensity = intensity;
    definition.artworkMix = mix;
    definition.audioReactive = audio;
    definition.lyricsReactive = lyrics;
    definition.builtIn = NO;
    return definition;
}

- (NSDictionary<NSString *, id> *)manifestDictionary {
    return @{
        @"format": SGShaderManifestFormat,
        @"version": @(SGShaderManifestVersion),
        @"id": self.identifier ?: @"custom",
        @"name": self.name ?: @"Shader",
        @"author": self.author ?: @"Unknown",
        @"summary": self.summary ?: @"",
        @"template": SGShaderTemplateNames()[(NSUInteger)MAX(0, MIN((NSInteger)SGShaderTemplateCount - 1, self.templateKind))],
        @"palette": self.palette ?: @[@0xFF375F, @0x5E5CE6, @0x32D7E8],
        @"speed": @(self.speed),
        @"intensity": @(self.intensity),
        @"artworkMix": @(self.artworkMix),
        @"audioReactive": @(self.audioReactive),
        @"lyricsReactive": @(self.lyricsReactive),
    };
}

- (NSData *)manifestDataWithError:(NSError **)error {
    id dictionary = [self manifestDictionary];
    if (![NSJSONSerialization isValidJSONObject:dictionary]) {
        if (error) *error = shaderError(SGShaderErrorInvalidJSON, @"The shader manifest could not be encoded.");
        return nil;
    }
    return [NSJSONSerialization dataWithJSONObject:dictionary options:NSJSONWritingPrettyPrinted | NSJSONWritingSortedKeys error:error];
}

- (id)copyWithZone:(NSZone *)zone {
    SGShaderDefinition *copy = [[[self class] allocWithZone:zone] init];
    copy.identifier = self.identifier;
    copy.name = self.name;
    copy.author = self.author;
    copy.summary = self.summary;
    copy.templateKind = self.templateKind;
    copy.palette = self.palette;
    copy.speed = self.speed;
    copy.intensity = self.intensity;
    copy.artworkMix = self.artworkMix;
    copy.audioReactive = self.audioReactive;
    copy.lyricsReactive = self.lyricsReactive;
    copy.builtIn = self.builtIn;
    return copy;
}

- (SGShaderDefinition *)copyWithOverrides:(NSDictionary<NSString *, id> *)overrides {
    SGShaderDefinition *copy = [self copy];
    if (![overrides isKindOfClass:NSDictionary.class]) return copy;
    double value = 0;
    if (numberInRange(overrides[@"speed"], 0.1, 4.0, &value)) copy.speed = value;
    if (numberInRange(overrides[@"intensity"], 0.0, 2.0, &value)) copy.intensity = value;
    if (numberInRange(overrides[@"artworkMix"], 0.0, 1.0, &value)) copy.artworkMix = value;
    if ([overrides[@"audioReactive"] isKindOfClass:NSNumber.class] && CFGetTypeID((__bridge CFTypeRef)overrides[@"audioReactive"]) == CFBooleanGetTypeID()) {
        copy.audioReactive = [overrides[@"audioReactive"] boolValue];
    }
    if ([overrides[@"lyricsReactive"] isKindOfClass:NSNumber.class] && CFGetTypeID((__bridge CFTypeRef)overrides[@"lyricsReactive"]) == CFBooleanGetTypeID()) {
        copy.lyricsReactive = [overrides[@"lyricsReactive"] boolValue];
    }
    NSArray<NSNumber *> *palette = validatedPalette(overrides[@"palette"], NULL);
    if (palette) copy.palette = palette;
    return copy;
}

@end
