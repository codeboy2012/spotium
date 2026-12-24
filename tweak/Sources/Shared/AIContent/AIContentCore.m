#import "AIContentCore.h"

// The four base AI badge flags and the two "likely AI" flags, taken from the 9.2.4 executable's
// flag names (all six are present in the 9.2.4 binary; static check in harness/phase7).
static NSArray<NSString *> *badgeFlags(void) {
    return @[
        @"ios-creator-impl.is_ai_persona_badge_enabled",
        @"ios-creator-impl.is_ai_attribution_enabled",
        @"ios-feature-search.ai_persona_badge_enabled",
        @"ios-listuxplatformconsumers-defaultrowslotplugins.ai_persona_badge_enabled",
    ];
}

static NSArray<NSString *> *likelyFlags(void) {
    return @[
        @"ios-creator-impl.is_likely_ai_persona_badge_enabled",
        @"ios-feature-search.likely_ai_persona_badge_enabled",
    ];
}

NSArray<NSString *> *SGAIContentAllFlags(void) {
    return [badgeFlags() arrayByAddingObjectsFromArray:likelyFlags()];
}

NSDictionary<NSString *, NSNumber *> *SGAIContentFlagsFor(BOOL badge, BOOL likely) {
    if (!badge) return @{};
    NSMutableDictionary<NSString *, NSNumber *> *flags = [NSMutableDictionary dictionary];
    for (NSString *key in badgeFlags()) flags[key] = @YES;
    if (likely) for (NSString *key in likelyFlags()) flags[key] = @YES;
    return flags;
}
