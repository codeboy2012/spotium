#import "SGPrefs.h"

// Preferences can be edited by an imported backup or a previous version. Read only scalar values
// as switches and numbers, and treat anything else as unset so a corrupt value cannot crash a hook
// or silently turn a default-off option on.
static BOOL SGScalarBool(id value, BOOL *out) {
    if ([value isKindOfClass:NSNumber.class]) {
        *out = [value boolValue];
        return YES;
    }
    if (![value isKindOfClass:NSString.class]) return NO;
    NSString *word = [(NSString *)value stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet].lowercaseString;
    if (!word.length) return NO;
    if ([word isEqualToString:@"true"] || [word isEqualToString:@"yes"] || [word isEqualToString:@"on"]) {
        *out = YES;
        return YES;
    }
    if ([word isEqualToString:@"false"] || [word isEqualToString:@"no"] || [word isEqualToString:@"off"]) {
        *out = NO;
        return YES;
    }
    NSInteger number = 0;
    NSScanner *scanner = [NSScanner scannerWithString:word];
    if ([scanner scanInteger:&number] && scanner.isAtEnd) {
        *out = number != 0;
        return YES;
    }
    return NO;
}

static BOOL SGScalarInteger(id value, NSInteger *out) {
    if ([value isKindOfClass:NSNumber.class]) {
        *out = [value integerValue];
        return YES;
    }
    if (![value isKindOfClass:NSString.class]) return NO;
    NSString *text = [(NSString *)value stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    if (!text.length) return NO;
    NSInteger number = 0;
    NSScanner *scanner = [NSScanner scannerWithString:text];
    if ([scanner scanInteger:&number] && scanner.isAtEnd) {
        *out = number;
        return YES;
    }
    return NO;
}

BOOL SGFlag(NSString *key, BOOL fallback) {
    NSUserDefaults *store = NSUserDefaults.standardUserDefaults;
    id value = [store objectForKey:key];
    BOOL on = NO;
    if (value && SGScalarBool(value, &on)) return on;
    return fallback && ![store boolForKey:SGKeyStock];
}

BOOL SGEnabled(NSString *key) {
    return SGFlag(key, YES);
}

BOOL SGHidden(NSString *key) {
    return SGFlag(key, NO);
}

void SGSetEnabled(NSString *key, BOOL on) {
    [NSUserDefaults.standardUserDefaults setBool:on forKey:key];
}

NSInteger SGInt(NSString *key, NSInteger fallback) {
    id value = [NSUserDefaults.standardUserDefaults objectForKey:key];
    NSInteger number = 0;
    return value && SGScalarInteger(value, &number) ? number : fallback;
}

void SGSetInt(NSString *key, NSInteger value) {
    [NSUserDefaults.standardUserDefaults setInteger:value forKey:key];
}

NSString *const SGFlagOverridePrefix = @"spotifyglass.flag.";

id SGFlagOverride(NSString *key) {
    id value = [NSUserDefaults.standardUserDefaults objectForKey:[SGFlagOverridePrefix stringByAppendingString:key]];
    if ([value isKindOfClass:NSNumber.class] || [value isKindOfClass:NSString.class]) return value;
    return nil;
}

void SGSetFlagOverride(NSString *key, id value) {
    key = [SGFlagOverridePrefix stringByAppendingString:key];
    if (value) [NSUserDefaults.standardUserDefaults setObject:value forKey:key];
    else [NSUserDefaults.standardUserDefaults removeObjectForKey:key];
}

void SGMigrateKey(NSString *from, NSString *to) {
    NSUserDefaults *store = NSUserDefaults.standardUserDefaults;
    id value = [store objectForKey:from];
    if (!value || [store objectForKey:to]) return;
    [store setObject:value forKey:to];
    [store removeObjectForKey:from];
}

void SGRestartSpotify(void) {
    [NSUserDefaults.standardUserDefaults synchronize];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.3 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{ exit(0); });
}
