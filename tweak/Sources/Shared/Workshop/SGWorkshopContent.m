#import "Shared/Workshop/SGWorkshopContent.h"
#import <math.h>

#ifndef SG_VERSION
#define SG_VERSION "0.0.0"
#endif

NSErrorDomain const SGWorkshopErrorDomain = @"SGWorkshopErrorDomain";
NSString *const SGWorkshopManifestFormat = @"spotium.workshop";
const NSInteger SGWorkshopManifestVersion = 1;
NSString *const SGWorkshopUnknownValue = @"unknown";
NSNotificationName const SGWorkshopDidChangeNotification = @"spotium.workshop.didChange";

static NSArray<NSString *> *sgKnownTypeIdentifiers(void) {
    return @[@"shaders", @"lyrics-shaders", @"tab-bar-styles", @"lock-screen-styles", @"presets", @"audio-presets"];
}

NSError *SGWorkshopMakeError(SGWorkshopErrorCode code, NSString *message) {
    return [NSError errorWithDomain:SGWorkshopErrorDomain code:code
                           userInfo:@{NSLocalizedDescriptionKey: message ?: @"Workshop content error"}];
}

NSString *SGWorkshopContentTypeIdentifier(SGWorkshopContentType type) {
    switch (type) {
        case SGWorkshopContentTypeShader: return @"shaders";
        case SGWorkshopContentTypeLyricsShader: return @"lyrics-shaders";
        case SGWorkshopContentTypeTabBarStyle: return @"tab-bar-styles";
        case SGWorkshopContentTypeLockScreenStyle: return @"lock-screen-styles";
        case SGWorkshopContentTypePreset: return @"presets";
        case SGWorkshopContentTypeAudioPreset: return @"audio-presets";
        default: return @"";
    }
}

SGWorkshopContentType SGWorkshopContentTypeFromIdentifier(NSString *identifier) {
    if (![identifier isKindOfClass:NSString.class]) return SGWorkshopContentTypeUnknown;
    NSUInteger index = [sgKnownTypeIdentifiers() indexOfObject:identifier];
    if (index == NSNotFound || index >= (NSUInteger)SGWorkshopContentTypeCount) return SGWorkshopContentTypeUnknown;
    return (SGWorkshopContentType)index;
}

BOOL SGWorkshopContentTypeIdentifierIsKnown(NSString *identifier) {
    return SGWorkshopContentTypeFromIdentifier(identifier) != SGWorkshopContentTypeUnknown;
}

BOOL SGWorkshopTypeIdentifierSyntaxIsValid(NSString *identifier) {
    if (![identifier isKindOfClass:NSString.class] || identifier.length == 0 || identifier.length > 48) return NO;
    static NSRegularExpression *regex;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        regex = [NSRegularExpression regularExpressionWithPattern:@"^[a-z0-9][a-z0-9-]*$" options:0 error:nil];
    });
    NSTextCheckingResult *match = [regex firstMatchInString:identifier options:0 range:NSMakeRange(0, identifier.length)];
    return match != nil && match.range.location != NSNotFound && match.range.length == identifier.length;
}

NSString *SGWorkshopCurrentVersionString(void) {
    return @(SG_VERSION);
}

NSString *SGWorkshopNormalizeAttribution(NSString *value) {
    if (![value isKindOfClass:NSString.class]) return SGWorkshopUnknownValue;
    NSString *trimmed = [value stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    if (trimmed.length == 0 || [trimmed caseInsensitiveCompare:SGWorkshopUnknownValue] == NSOrderedSame) {
        return SGWorkshopUnknownValue;
    }
    return trimmed;
}

NSString *SGWorkshopContentDisplayText(SGWorkshopContent *content) {
    if (!content) return @"";
    BOOL redundantSpotiumLicence = content.author.length > 0 && content.license.length > 0
        && [content.author caseInsensitiveCompare:@"Spotium"] == NSOrderedSame
        && [content.license caseInsensitiveCompare:@"GPL-3.0-or-later"] == NSOrderedSame;
    NSMutableArray<NSString *> *parts = [NSMutableArray array];
    if (content.summary.length) [parts addObject:content.summary];
    if (!redundantSpotiumLicence) {
        if (content.author.length) [parts addObject:content.author];
        if (content.license.length) [parts addObject:content.license];
    }
    return [parts componentsJoinedByString:@" · "];
}

BOOL SGWorkshopIdentifierIsValid(NSString *identifier) {
    if (![identifier isKindOfClass:NSString.class] || identifier.length == 0 || identifier.length > 64) return NO;
    if ([identifier containsString:@".."] || [identifier containsString:@"/"] || [identifier containsString:@"\\"]) return NO;
    static NSRegularExpression *regex;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        regex = [NSRegularExpression regularExpressionWithPattern:@"^[a-z0-9][a-z0-9._-]*$" options:0 error:nil];
    });
    NSTextCheckingResult *match = [regex firstMatchInString:identifier options:0 range:NSMakeRange(0, identifier.length)];
    return match != nil && match.range.location != NSNotFound && match.range.length == identifier.length;
}

static BOOL sgParseVersion(NSString *version, long long parts[3]) {
    if (![version isKindOfClass:NSString.class] || version.length == 0 || version.length > 32) return NO;
    NSArray<NSString *> *components = [version componentsSeparatedByString:@"."];
    if (components.count < 1 || components.count > 3) return NO;
    long long values[3] = {0, 0, 0};
    for (NSUInteger i = 0; i < components.count; i++) {
        NSString *part = components[i];
        if (part.length == 0 || part.length > 9) return NO;
        long long value = 0;
        for (NSUInteger j = 0; j < part.length; j++) {
            unichar c = [part characterAtIndex:j];
            if (c < '0' || c > '9') return NO;
            value = value * 10 + (long long)(c - '0');
        }
        values[i] = value;
    }
    if (parts) {
        parts[0] = values[0];
        parts[1] = values[1];
        parts[2] = values[2];
    }
    return YES;
}

BOOL SGWorkshopVersionStringIsValid(NSString *version) {
    return sgParseVersion(version, NULL);
}

int SGWorkshopCompareVersions(NSString *a, NSString *b) {
    long long left[3] = {0, 0, 0}, right[3] = {0, 0, 0};
    if (!sgParseVersion(a, left) || !sgParseVersion(b, right)) return 0;
    for (int i = 0; i < 3; i++) {
        if (left[i] < right[i]) return -1;
        if (left[i] > right[i]) return 1;
    }
    return 0;
}

static BOOL sgTokenAllows(NSString *token, NSString *version) {
    NSString *text = [token stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    if (text.length == 0) return NO;
    NSString *operatorText = nil;
    for (NSString *candidate in @[@">=", @"<=", @"==", @">", @"<", @"="]) {
        if ([text hasPrefix:candidate]) { operatorText = candidate; break; }
    }
    if (!operatorText) return NO;
    NSString *value = [[text substringFromIndex:operatorText.length]
        stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    if (!SGWorkshopVersionStringIsValid(value)) return NO;
    int comparison = SGWorkshopCompareVersions(version, value);
    if ([operatorText isEqualToString:@">="]) return comparison >= 0;
    if ([operatorText isEqualToString:@">"]) return comparison > 0;
    if ([operatorText isEqualToString:@"<="]) return comparison <= 0;
    if ([operatorText isEqualToString:@"<"]) return comparison < 0;
    return comparison == 0;
}

BOOL SGWorkshopCompatibilityRequirementIsValid(NSString *requirement) {
    if (![requirement isKindOfClass:NSString.class] || requirement.length == 0 || requirement.length > 120) return NO;
    NSArray<NSString *> *tokens = [requirement componentsSeparatedByString:@","];
    if (tokens.count == 0) return NO;
    for (NSString *token in tokens) {
        if (!sgTokenAllows(token, @"0.0.0")) {
            // Validate syntax only: a token that parses against any version is structurally valid.
            NSString *trimmed = [token stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
            NSString *operatorText = nil;
            for (NSString *candidate in @[@">=", @"<=", @"==", @">", @"<", @"="]) {
                if ([trimmed hasPrefix:candidate]) { operatorText = candidate; break; }
            }
            if (!operatorText) return NO;
            NSString *value = [[trimmed substringFromIndex:operatorText.length]
                stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
            if (!SGWorkshopVersionStringIsValid(value)) return NO;
        }
    }
    return YES;
}

BOOL SGWorkshopCompatibilityAllowsVersion(NSString *requirement, NSString *version) {
    if (!SGWorkshopCompatibilityRequirementIsValid(requirement)) return NO;
    if (!SGWorkshopVersionStringIsValid(version)) return NO;
    for (NSString *token in [requirement componentsSeparatedByString:@","]) {
        if (!sgTokenAllows(token, version)) return NO;
    }
    return YES;
}

BOOL SGWorkshopAssetPathIsSafe(NSString *path) {
    if (![path isKindOfClass:NSString.class] || path.length == 0 || path.length > 255) return NO;
    if ([path hasPrefix:@"/"] || [path containsString:@"\\"] || [path containsString:@":"] || [path containsString:@".."]) return NO;
    for (NSString *component in [path componentsSeparatedByString:@"/"]) {
        if (component.length == 0 || [component isEqualToString:@"."] || [component isEqualToString:@".."]) return NO;
        for (NSUInteger i = 0; i < component.length; i++) {
            unichar c = [component characterAtIndex:i];
            BOOL safe = (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9')
                || c == '.' || c == '_' || c == '-';
            if (!safe) return NO;
        }
    }
    return YES;
}

@implementation SGWorkshopAssetReference
@end

@implementation SGWorkshopContent

- (NSString *)stableIdentifier {
    return [NSString stringWithFormat:@"%@/%@", self.typeIdentifier ?: @"", self.identifier ?: @""];
}

- (BOOL)compatibilityRequirementMet {
    return SGWorkshopCompatibilityAllowsVersion(self.requiredSpotium, SGWorkshopCurrentVersionString());
}

- (BOOL)isUsable {
    return self.validationStatus == SGWorkshopValidationStatusValid && self.compatibilityRequirementMet;
}

@end
