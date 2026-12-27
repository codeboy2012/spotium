#import "Shared/Workshop/SGWorkshopPreset.h"
#import "Shared/Workshop/SGWorkshopContent.h"
#import "Shared/Shader/SGShaderCatalog.h"
#import "Shared/Shader/SGShaderDefinition.h"
#import "Shared/Shader/SGShaderTypes.h"
#import "Shared/LookExtras/SGLookPrefs.h"
#import "Shared/LockScreenLyrics/LockScreenLyrics.h"
#import "Shared/AudioEffects/AudioEffectsPresets.h"
#import "Core/SGPrefs.h"
#import <CoreFoundation/CoreFoundation.h>

NSString *const SGWorkshopPresetKeySettings = @"settings";
NSString *const SGWorkshopPresetKeyAudio = @"audioPreset";

static NSArray<NSString *> *sgBoolKeyList(void) {
    return @[SGKeyShaderEnabled, SGKeyShaderShuffleOnTrack, SGKeyLyricsFurigana, SGKeyLockScreenLyrics,
             SGKeyLockScreenLyricsSplit, SGKeyTabBarAppleIcons, SGKeyTabBarIconsOnly, SGKeyMiniSquareCover];
}

static NSArray<NSString *> *sgIntKeyList(void) {
    return @[SGKeyLyricsStyle, SGKeyLockScreenLyricsGap, SGKeyMiniControls];
}

NSArray<NSString *> *SGWorkshopPresetSupportedSettingKeys(void) {
    NSMutableArray<NSString *> *keys = [NSMutableArray array];
    [keys addObjectsFromArray:sgBoolKeyList()];
    [keys addObjectsFromArray:sgIntKeyList()];
    [keys addObject:SGKeyShaderSelected];
    return [keys sortedArrayUsingSelector:@selector(compare:)];
}

static BOOL sgIsBoolNumber(id value) {
    return [value isKindOfClass:NSNumber.class] && CFGetTypeID((__bridge CFTypeRef)value) == CFBooleanGetTypeID();
}

static BOOL sgIsIntegerNumber(id value, NSInteger minimum, NSInteger maximum, NSInteger *out) {
    if (![value isKindOfClass:NSNumber.class]) return NO;
    if (CFGetTypeID((__bridge CFTypeRef)value) == CFBooleanGetTypeID()) return NO;
    if (CFNumberIsFloatType((__bridge CFNumberRef)value)) return NO;
    NSInteger number = [value integerValue];
    if (number < minimum || number > maximum) return NO;
    if (out) *out = number;
    return YES;
}

static BOOL sgValidateSettingValue(NSString *key, id value, SGShaderCatalog *shaderCatalog, NSError **error) {
    if ([sgBoolKeyList() containsObject:key]) {
        if (sgIsBoolNumber(value)) return YES;
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidPayload,
            [NSString stringWithFormat:@"Setting '%@' must be true or false.", key]);
        return NO;
    }
    if ([key isEqualToString:SGKeyLyricsStyle]) {
        if (sgIsIntegerNumber(value, 0, 2, NULL)) return YES;
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidPayload,
            @"The lyrics style setting must be 0 (Default), 1 (Pillars) or 2 (Neon).");
        return NO;
    }
    if ([key isEqualToString:SGKeyLockScreenLyricsGap]) {
        if (sgIsIntegerNumber(value, 0, 10, NULL)) return YES;
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidPayload,
            @"The lock-screen line gap setting must be a whole number from 0 to 10.");
        return NO;
    }
    if ([key isEqualToString:SGKeyMiniControls]) {
        if (sgIsIntegerNumber(value, 0, 1, NULL)) return YES;
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidPayload,
            @"The mini-player controls setting must be 0 or 1.");
        return NO;
    }
    if ([key isEqualToString:SGKeyShaderSelected]) {
        SGShaderCatalog *catalog = shaderCatalog ?: SGShaderCatalog.sharedCatalog;
        if ([value isKindOfClass:NSString.class] && [SGShaderDefinition isValidIdentifier:value]
            && [catalog definitionForIdentifier:value] != nil) return YES;
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidPayload,
            [NSString stringWithFormat:@"Shader '%@' is not installed, so the preset cannot select it.", value ?: @""]);
        return NO;
    }
    if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidPayload,
        [NSString stringWithFormat:@"Setting '%@' is not supported in a preset.", key]);
    return NO;
}

static BOOL sgValidateSettingsWithCatalog(NSDictionary<NSString *, id> *settings, SGShaderCatalog *shaderCatalog,
                                          NSError **error) {
    if (![settings isKindOfClass:NSDictionary.class]) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidPayload, @"Preset settings must be an object.");
        return NO;
    }
    if (settings.count == 0) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidPayload, @"Preset settings are empty.");
        return NO;
    }
    for (id rawKey in settings) {
        if (![rawKey isKindOfClass:NSString.class]) {
            if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidPayload, @"Preset setting names must be strings.");
            return NO;
        }
        NSString *key = rawKey;
        if (![SGWorkshopPresetSupportedSettingKeys() containsObject:key]) {
            if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidPayload,
                [NSString stringWithFormat:@"Setting '%@' is not supported in a preset.", key]);
            return NO;
        }
        if (!sgValidateSettingValue(key, settings[key], shaderCatalog, error)) return NO;
    }
    return YES;
}

BOOL SGWorkshopPresetValidateSettings(NSDictionary<NSString *, id> *settings, NSError **error) {
    return sgValidateSettingsWithCatalog(settings, SGShaderCatalog.sharedCatalog, error);
}

static BOOL sgValidateAudioEntry(id entry, NSError **error) {
    if (![entry isKindOfClass:NSDictionary.class]) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidPayload, @"The preset's audioPreset must be an object.");
        return NO;
    }
    NSDictionary *audio = entry;
    NSSet *allowed = [NSSet setWithArray:@[@"kind", @"name"]];
    for (id key in audio.allKeys) {
        if (![key isKindOfClass:NSString.class] || ![allowed containsObject:key]) {
            if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidPayload,
                [NSString stringWithFormat:@"Unsupported audio preset field '%@'.", key]);
            return NO;
        }
    }
    NSString *kind = audio[@"kind"];
    NSString *name = audio[@"name"];
    if (![kind isKindOfClass:NSString.class] || !([kind isEqualToString:@"built-in"] || [kind isEqualToString:@"user"])) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidPayload, @"An audio preset kind must be built-in or user.");
        return NO;
    }
    if (![name isKindOfClass:NSString.class] || name.length == 0 || name.length > 80) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidPayload, @"An audio preset name must be a non-empty string.");
        return NO;
    }
    NSArray<NSString *> *names = [kind isEqualToString:@"built-in"] ? SGDSPBuiltInPresetNames() : SGDSPUserPresetNames();
    if (![names isKindOfClass:NSArray.class] || ![names containsObject:name]) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidPayload,
            [NSString stringWithFormat:@"Audio preset '%@' is not available.", name]);
        return NO;
    }
    return YES;
}

BOOL SGWorkshopPresetValidatePayloadWithShaderCatalog(NSDictionary<NSString *, id> *payload,
                                                       SGShaderCatalog *shaderCatalog, NSError **error) {
    if (![payload isKindOfClass:NSDictionary.class]) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidPayload, @"A preset payload must be an object.");
        return NO;
    }
    NSSet *allowed = [NSSet setWithArray:@[SGWorkshopPresetKeySettings, SGWorkshopPresetKeyAudio]];
    for (id key in payload.allKeys) {
        if (![key isKindOfClass:NSString.class] || ![allowed containsObject:key]) {
            if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidPayload,
                [NSString stringWithFormat:@"Unsupported preset field '%@'.", key]);
            return NO;
        }
    }
    BOOL hasSettings = payload[SGWorkshopPresetKeySettings] != nil;
    BOOL hasAudio = payload[SGWorkshopPresetKeyAudio] != nil;
    if (!hasSettings && !hasAudio) {
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorInvalidPayload,
            @"The preset has no settings and no audio preset.");
        return NO;
    }
    if (hasSettings && !sgValidateSettingsWithCatalog(payload[SGWorkshopPresetKeySettings], shaderCatalog, error)) return NO;
    if (hasAudio && !sgValidateAudioEntry(payload[SGWorkshopPresetKeyAudio], error)) return NO;
    return YES;
}

BOOL SGWorkshopPresetValidatePayload(NSDictionary<NSString *, id> *payload, NSError **error) {
    return SGWorkshopPresetValidatePayloadWithShaderCatalog(payload, SGShaderCatalog.sharedCatalog, error);
}

static void sgRestoreSettingKey(NSString *key, id oldValue) {
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    if ([oldValue isKindOfClass:NSNull.class]) [defaults removeObjectForKey:key];
    else if (oldValue) [defaults setObject:oldValue forKey:key];
}

static void sgPostPresetNotifications(BOOL touchedShader, BOOL touchedLockScreen) {
    if (touchedShader) [[NSNotificationCenter defaultCenter] postNotificationName:SGShaderDidChangeNotification object:nil];
    [[NSNotificationCenter defaultCenter] postNotificationName:SGWorkshopDidChangeNotification object:nil];
    if (touchedLockScreen) SGLockScreenLyricsSettingsChanged();
}

BOOL SGWorkshopPresetApplyPayloadWithShaderCatalog(NSDictionary<NSString *, id> *payload,
                                                   SGShaderCatalog *shaderCatalog, NSError **error) {
    NSError *validationError = nil;
    if (!SGWorkshopPresetValidatePayloadWithShaderCatalog(payload, shaderCatalog, &validationError)) {
        if (error) *error = validationError;
        return NO;
    }
    NSDictionary<NSString *, id> *settings = payload[SGWorkshopPresetKeySettings] ?: @{};
    NSDictionary<NSString *, id> *audio = payload[SGWorkshopPresetKeyAudio];
    BOOL touchedLockScreen = settings[SGKeyLockScreenLyrics] != nil ||
                             settings[SGKeyLockScreenLyricsSplit] != nil ||
                             settings[SGKeyLockScreenLyricsGap] != nil;
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    NSMutableDictionary<NSString *, id> *snapshot = [NSMutableDictionary dictionary];
    BOOL touchedShader = NO;
    for (NSString *key in settings) {
        id old = [defaults objectForKey:key];
        snapshot[key] = old ?: NSNull.null;
        if ([key hasPrefix:@"spotifyglass.shader"]) touchedShader = YES;
    }
    NSDictionary<NSString *, id> *dspSnapshot = audio ? SGDSPValuesSnapshot() : nil;

    BOOL ok = YES;
    NSString *failure = nil;
    for (NSString *key in settings) {
        [defaults setObject:settings[key] forKey:key];
    }
    if (audio) {
        NSString *kind = audio[@"kind"];
        NSString *name = audio[@"name"];
        if ([kind isEqualToString:@"built-in"]) {
            NSArray<NSString *> *names = SGDSPBuiltInPresetNames();
            NSUInteger index = [names indexOfObject:name];
            if (index == NSNotFound) {
                ok = NO;
                failure = [NSString stringWithFormat:@"Audio preset '%@' is not available.", name];
            } else {
                SGDSPLoadBuiltInPreset((NSInteger)index);
            }
        } else {
            if (!SGDSPLoadUserPreset(name)) {
                ok = NO;
                failure = [NSString stringWithFormat:@"Audio preset '%@' could not be loaded.", name];
            }
        }
    }
    if (ok) {
        for (NSString *key in settings) {
            id now = [defaults objectForKey:key];
            if (![now isEqual:settings[key]]) {
                ok = NO;
                failure = [NSString stringWithFormat:@"Setting '%@' did not keep its value.", key];
                break;
            }
        }
    }
    if (!ok) {
        for (NSString *key in snapshot) sgRestoreSettingKey(key, snapshot[key]);
        if (audio && dspSnapshot) SGDSPRestoreValues(dspSnapshot);
        sgPostPresetNotifications(touchedShader, touchedLockScreen);
        if (error) *error = SGWorkshopMakeError(SGWorkshopErrorApplyFailed, failure ?: @"The preset could not be applied.");
        return NO;
    }
    sgPostPresetNotifications(touchedShader, touchedLockScreen);
    return YES;
}

BOOL SGWorkshopPresetApplyPayload(NSDictionary<NSString *, id> *payload, NSError **error) {
    return SGWorkshopPresetApplyPayloadWithShaderCatalog(payload, SGShaderCatalog.sharedCatalog, error);
}

NSDictionary<NSString *, id> *SGWorkshopPresetCaptureCurrentSettings(void) {
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    NSMutableDictionary<NSString *, id> *settings = [NSMutableDictionary dictionary];
    for (NSString *key in SGWorkshopPresetSupportedSettingKeys()) {
        id value = [defaults objectForKey:key];
        if (!value) continue;
        if (sgValidateSettingValue(key, value, SGShaderCatalog.sharedCatalog, NULL)) settings[key] = value;
    }
    return [settings copy];
}

NSDictionary<NSString *, id> *SGWorkshopPresetCurrentPayload(void) {
    return @{SGWorkshopPresetKeySettings: SGWorkshopPresetCaptureCurrentSettings()};
}
