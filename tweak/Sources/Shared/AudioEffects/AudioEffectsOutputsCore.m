#import "AudioEffectsOutputsCore.h"

static NSUserDefaults *store(void) {
    return NSUserDefaults.standardUserDefaults;
}

static NSString *stringIn(id value) {
    return [value isKindOfClass:NSString.class] && [value length] ? value : nil;
}

NSDictionary<NSString *, NSDictionary *> *SGDSPOutputPresetTableFrom(id value) {
    if (![value isKindOfClass:NSDictionary.class]) return @{};
    NSMutableDictionary<NSString *, NSDictionary *> *table = [NSMutableDictionary dictionary];
    [value enumerateKeysAndObjectsUsingBlock:^(NSString *uid, id entry, BOOL *stop) {
        if (![uid isKindOfClass:NSString.class] || !uid.length || ![entry isKindOfClass:NSDictionary.class]) return;
        NSString *name = stringIn(entry[@"name"]) ?: uid;
        NSString *preset = stringIn(entry[@"preset"]);
        if (preset.length) table[uid] = @{@"name": name, @"preset": preset};
    }];
    return table;
}

NSDictionary<NSString *, NSDictionary *> *SGDSPOutputPresetTableBySetting(NSDictionary *table, NSString *uid,
                                                                          NSString *name, NSString *preset) {
    NSMutableDictionary *next = [SGDSPOutputPresetTableFrom(table) mutableCopy];
    if ([uid isKindOfClass:NSString.class] && uid.length) {
        if ([preset isKindOfClass:NSString.class] && preset.length) {
            next[uid] = @{@"name": stringIn(name) ?: uid, @"preset": preset};
        } else {
            [next removeObjectForKey:uid];
        }
    }
    return next;
}

NSDictionary<NSString *, NSDictionary *> *SGDSPOutputPresetTable(void) {
    return SGDSPOutputPresetTableFrom([store() objectForKey:SGKeyDSPOutputPresets]);
}

NSString *SGDSPOutputPresetForUID(NSString *uid) {
    if (![uid isKindOfClass:NSString.class] || !uid.length) return nil;
    return stringIn(SGDSPOutputPresetTable()[uid][@"preset"]);
}

NSArray<NSDictionary<NSString *, NSString *> *> *SGDSPRememberedOutputPresets(void) {
    NSMutableArray<NSDictionary<NSString *, NSString *> *> *list = [NSMutableArray array];
    [SGDSPOutputPresetTable() enumerateKeysAndObjectsUsingBlock:^(NSString *uid, NSDictionary *entry, BOOL *stop) {
        [list addObject:@{@"uid": uid, @"name": entry[@"name"] ?: uid, @"preset": entry[@"preset"] ?: @""}];
    }];
    [list sortUsingDescriptors:@[[NSSortDescriptor sortDescriptorWithKey:@"name" ascending:YES selector:@selector(localizedCaseInsensitiveCompare:)]]];
    return list;
}

void SGDSPRememberOutputPreset(NSString *uid, NSString *name, NSString *preset) {
    if (![uid isKindOfClass:NSString.class] || !uid.length) return;
    NSDictionary *next = SGDSPOutputPresetTableBySetting(SGDSPOutputPresetTable(), uid, name, preset);
    [store() setObject:next forKey:SGKeyDSPOutputPresets];
}

void SGDSPForgetOutputPreset(NSString *uid) {
    SGDSPRememberOutputPreset(uid, nil, nil);
}

void SGDSPResetOutputPresets(void) {
    [store() removeObjectForKey:SGKeyDSPOutputPresets];
}
