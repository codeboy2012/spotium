#import "PerSongAudio.h"

static NSUserDefaults *store(void) {
    return NSUserDefaults.standardUserDefaults;
}

static double clamp(double value, double low, double high) {
    return value < low ? low : value > high ? high : value;
}

static BOOL validURI(NSString *uri) {
    return [uri isKindOfClass:NSString.class] && uri.length > 0 && uri.length <= 512;
}

static NSNumber *sequenceFrom(id entry) {
    if (![entry isKindOfClass:NSDictionary.class]) return @0;
    NSNumber *sequence = ((NSDictionary *)entry)[@"sequence"];
    return [sequence isKindOfClass:NSNumber.class] ? sequence : @0;
}

static NSDictionary<NSString *, NSNumber *> *snapshotFrom(id entry) {
    if (![entry isKindOfClass:NSDictionary.class]) return nil;
    NSDictionary *dict = entry;
    NSNumber *speed = [dict[@"speed"] isKindOfClass:NSNumber.class] ? dict[@"speed"] : nil;
    NSNumber *pitch = [dict[@"pitch"] isKindOfClass:NSNumber.class] ? dict[@"pitch"] : nil;
    NSNumber *on = [dict[@"reverbOn"] isKindOfClass:NSNumber.class] ? dict[@"reverbOn"] : nil;
    NSNumber *amount = [dict[@"reverbAmount"] isKindOfClass:NSNumber.class] ? dict[@"reverbAmount"] : nil;
    if (!speed || !pitch || !on || !amount) return nil;
    return @{
        @"speed": @(clamp(speed.doubleValue, 0.5, 2.0)),
        @"pitch": @(clamp(pitch.doubleValue, -12.0, 12.0)),
        @"reverbOn": @(on.boolValue),
        @"reverbAmount": @(clamp(amount.doubleValue, 0.0, 100.0)),
    };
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

void SGPerSongAudioStore(NSString *uri, double speed, float pitch, BOOL reverbOn, double reverbAmount) {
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
        @"speed": @(clamp(speed, 0.5, 2.0)),
        @"pitch": @(clamp(pitch, -12.0, 12.0)),
        @"reverbOn": @(reverbOn),
        @"reverbAmount": @(clamp(reverbAmount, 0.0, 100.0)),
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
