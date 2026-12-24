#import "PerSongAudio.h"
#include <limits.h>

static NSUserDefaults *store(void) {
    return NSUserDefaults.standardUserDefaults;
}

static double clamp(double value, double low, double high) {
    return value < low ? low : value > high ? high : value;
}

static BOOL numberFrom(id value, double *out) {
    if (![value isKindOfClass:NSNumber.class]) return NO;
    if (CFGetTypeID((__bridge CFTypeRef)value) == CFBooleanGetTypeID()) return NO;
    double number = [value doubleValue];
    if (!isfinite(number)) return NO;
    if (out) *out = number;
    return YES;
}

static double finiteNumber(id value, double low, double high, double fallback) {
    double number = 0;
    if (!numberFrom(value, &number)) return fallback;
    return clamp(number, low, high);
}

static BOOL validURI(NSString *uri) {
    return [uri isKindOfClass:NSString.class] && uri.length > 0 && uri.length <= 512;
}

static NSNumber *presetFrom(id entry) {
    if (![entry isKindOfClass:NSDictionary.class]) return nil;
    id raw = ((NSDictionary *)entry)[@"reverbPreset"];
    double number = 0;
    if (!numberFrom(raw, &number)) return nil;   // absent or malformed: keep the current room
    return @((long long)lround(clamp(number, 0, SGPerSongAudioMaxReverbPreset)));
}

static NSNumber *sequenceFrom(id entry) {
    if (![entry isKindOfClass:NSDictionary.class]) return @0;
    NSNumber *sequence = ((NSDictionary *)entry)[@"sequence"];
    return [sequence isKindOfClass:NSNumber.class] ? sequence : @0;
}

static NSDictionary<NSString *, NSNumber *> *snapshotFrom(id entry) {
    if (![entry isKindOfClass:NSDictionary.class]) return nil;
    NSDictionary *dict = entry;
    id speed = dict[@"speed"], pitch = dict[@"pitch"], amount = dict[@"reverbAmount"], on = dict[@"reverbOn"];
    // Legacy entries carry all four original keys. A malformed entry is dropped, never guessed.
    if (![speed isKindOfClass:NSNumber.class] || ![pitch isKindOfClass:NSNumber.class] ||
        ![on isKindOfClass:NSNumber.class] || ![amount isKindOfClass:NSNumber.class]) return nil;
    if (CFGetTypeID((__bridge CFTypeRef)speed) == CFBooleanGetTypeID() ||
        CFGetTypeID((__bridge CFTypeRef)pitch) == CFBooleanGetTypeID() ||
        CFGetTypeID((__bridge CFTypeRef)amount) == CFBooleanGetTypeID()) return nil;
    NSMutableDictionary<NSString *, NSNumber *> *snapshot = [@{
        @"speed": @(finiteNumber(speed, 0.5, 2.0, 1.0)),
        @"pitch": @(finiteNumber(pitch, -12.0, 12.0, 0.0)),
        @"reverbOn": @([on boolValue]),
        @"reverbAmount": @(finiteNumber(amount, 0.0, 100.0, 100.0)),
    } mutableCopy];
    NSNumber *preset = presetFrom(dict);
    if (preset) snapshot[@"reverbPreset"] = preset;
    return snapshot;
}

BOOL SGPerSongAudioEnabled(void) {
    id value = [store() objectForKey:SGKeyPerSongAudio];
    return value == nil ? YES : [value boolValue];
}

void SGSetPerSongAudioEnabled(BOOL on) {
    [store() setBool:on forKey:SGKeyPerSongAudio];
}

NSDictionary<NSString *, NSNumber *> *SGPerSongAudioSnapshot(NSString *uri) {
    if (!validURI(uri)) return nil;
    id table = [store() dictionaryForKey:SGKeyPerSongAudioTable];
    if (![table isKindOfClass:NSDictionary.class]) return nil;
    return snapshotFrom(((NSDictionary *)table)[uri]);
}

void SGPerSongAudioStore(NSString *uri, double speed, float pitch, BOOL reverbOn, double reverbAmount, NSInteger reverbPreset) {
    if (!validURI(uri)) return;
    NSMutableDictionary *table = [NSMutableDictionary dictionary];
    __block unsigned long long highest = 0;
    id existing = [store() dictionaryForKey:SGKeyPerSongAudioTable];
    if ([existing isKindOfClass:NSDictionary.class]) {
        [(NSDictionary *)existing enumerateKeysAndObjectsUsingBlock:^(id key, id value, BOOL *stop) {
            (void)stop;
            if (!validURI(key)) return;
            NSDictionary *snapshot = snapshotFrom(value);
            if (!snapshot) return;
            NSMutableDictionary *entry = [snapshot mutableCopy];
            unsigned long long sequence = sequenceFrom(value).unsignedLongLongValue;
            entry[@"sequence"] = @(sequence);
            table[key] = entry;
            if (sequence > highest) highest = sequence;
        }];
    }
    BOOL isNew = table[uri] == nil;
    if (highest == ULLONG_MAX) {
        // Renumber deterministically before the monotonic sequence would wrap.
        NSArray<NSString *> *keys = [table.allKeys sortedArrayUsingComparator:^NSComparisonResult(NSString *a, NSString *b) {
            unsigned long long left = [table[a][@"sequence"] unsignedLongLongValue];
            unsigned long long right = [table[b][@"sequence"] unsignedLongLongValue];
            if (left < right) return NSOrderedAscending;
            if (left > right) return NSOrderedDescending;
            return [a compare:b];
        }];
        highest = 0;
        for (NSString *key in keys) {
            table[key][@"sequence"] = @(++highest);
        }
    }
    if (isNew && table.count >= SGPerSongAudioMaxEntries) {
        NSArray<NSString *> *keys = [table.allKeys sortedArrayUsingComparator:^NSComparisonResult(NSString *a, NSString *b) {
            unsigned long long left = [table[a][@"sequence"] unsignedLongLongValue];
            unsigned long long right = [table[b][@"sequence"] unsignedLongLongValue];
            if (left < right) return NSOrderedAscending;
            if (left > right) return NSOrderedDescending;
            return [a compare:b];
        }];
        for (NSUInteger i = 0; i < keys.count && table.count >= SGPerSongAudioMaxEntries; i++) {
            [table removeObjectForKey:keys[i]];
        }
    }
    NSMutableDictionary *entry = [@{
        @"speed": @(clamp(isfinite(speed) ? speed : 1.0, 0.5, 2.0)),
        @"pitch": @(clamp(isfinite(pitch) ? pitch : 0.0, -12.0, 12.0)),
        @"reverbOn": @(reverbOn),
        @"reverbAmount": @(clamp(isfinite(reverbAmount) ? reverbAmount : 100.0, 0.0, 100.0)),
        @"reverbPreset": @(MAX(0, MIN(SGPerSongAudioMaxReverbPreset, (long)reverbPreset))),
    } mutableCopy];
    entry[@"sequence"] = @(highest + 1);
    table[uri] = entry;
    [store() setObject:table forKey:SGKeyPerSongAudioTable];
}

NSUInteger SGPerSongAudioCount(void) {
    id table = [store() dictionaryForKey:SGKeyPerSongAudioTable];
    return [table isKindOfClass:NSDictionary.class] ? [(NSDictionary *)table count] : 0;
}

void SGPerSongAudioForget(NSString *uri) {
    if (!validURI(uri)) return;
    id existing = [store() dictionaryForKey:SGKeyPerSongAudioTable];
    if (![existing isKindOfClass:NSDictionary.class]) return;
    NSMutableDictionary *table = [(NSDictionary *)existing mutableCopy];
    [table removeObjectForKey:uri];
    if (table.count) [store() setObject:table forKey:SGKeyPerSongAudioTable];
    else [store() removeObjectForKey:SGKeyPerSongAudioTable];
}

void SGPerSongAudioForgetAll(void) {
    [store() removeObjectForKey:SGKeyPerSongAudioTable];
}
