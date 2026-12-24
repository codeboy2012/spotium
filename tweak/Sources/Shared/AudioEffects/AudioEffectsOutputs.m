// Per-output audio presets (Phase 7; feature CH-MP-06, partial).
#import "Core/SGCore.h"
#import "AudioEffects.h"
#import "AudioEffectsPresets.h"
#import "AudioEffectsOutputs.h"

// The settings from before the first remembered output took over, kept until an output with no
// preset connects. Nil while the current output owns its preset (or none has taken over yet).
static NSDictionary<NSString *, id> *sgManualValues;

static BOOL loadPreset(NSString *preset) {
    NSUInteger index = [SGDSPBuiltInPresetNames() indexOfObject:preset];
    if (index != NSNotFound) {
        SGDSPLoadBuiltInPreset((NSInteger)index);
        return YES;
    }
    if ([SGDSPUserPresetNames() containsObject:preset]) return SGDSPLoadUserPreset(preset);
    return NO;
}

BOOL SGDSPOutputPresetAvailable(NSString *preset) {
    return [preset isKindOfClass:NSString.class] && preset.length &&
        ([SGDSPBuiltInPresetNames() containsObject:preset] || [SGDSPUserPresetNames() containsObject:preset]);
}

// Puts the saved settings back with the master switch as it is now, not as the preset left it.
static void restoreManual(BOOL master) {
    NSDictionary<NSString *, id> *values = sgManualValues;
    sgManualValues = nil;
    if (!values) return;
    SGDSPRestoreValues(values);
    if (SGDSPSwitch(SGKeyDSP) != master) SGDSPSetSwitch(SGKeyDSP, master);
}

void SGDSPOutputChanged(NSString *uid, NSString *name) {
    if (![uid isKindOfClass:NSString.class] || !uid.length) return;
    NSString *preset = SGDSPOutputPresetForUID(uid);
    if (preset.length && SGDSPOutputPresetAvailable(preset)) {
        if (!sgManualValues) sgManualValues = SGDSPValuesSnapshot();
        BOOL master = SGDSPSwitch(SGKeyDSP);
        loadPreset(preset);
        // A route change never turns the effects on: they stay as the user left them.
        if (SGDSPSwitch(SGKeyDSP) != master) SGDSPSetSwitch(SGKeyDSP, master);
        SGLog(@"audio outputs: %@ connected, preset %@", name.length ? name : uid, preset);
    } else if (sgManualValues) {
        restoreManual(SGDSPSwitch(SGKeyDSP));
    }
}

void SGDSPChooseOutputPreset(NSString *uid, NSString *name, NSString *preset) {
    if (![uid isKindOfClass:NSString.class] || !uid.length) return;
    NSString *chosen = [preset isKindOfClass:NSString.class] && preset.length ? preset : nil;
    if (chosen && !SGDSPOutputPresetAvailable(chosen)) return;
    NSString *current = SGAutoEqOutputUID();
    BOOL isCurrent = [uid isEqualToString:current];
    if (!chosen) {
        SGDSPForgetOutputPreset(uid);
        if (isCurrent) restoreManual(SGDSPSwitch(SGKeyDSP));
        return;
    }
    SGDSPRememberOutputPreset(uid, name, chosen);
    if (!isCurrent) return;
    if (!sgManualValues) sgManualValues = SGDSPValuesSnapshot();
    // Choosing a preset is asking to hear it.
    if (!SGDSPSwitch(SGKeyDSP)) SGDSPSetSwitch(SGKeyDSP, YES);
    loadPreset(chosen);
}

void SGDSPResetAllOutputPresets(void) {
    SGDSPResetOutputPresets();
    restoreManual(SGDSPSwitch(SGKeyDSP));
}

NSString *SGDSPOutputPresetsSummary(void) {
    NSArray<NSDictionary<NSString *, NSString *> *> *all = SGDSPRememberedOutputPresets();
    if (!all.count) return @"Off";
    if (all.count == 1) return all.firstObject[@"preset"] ?: @"On";
    return [NSString stringWithFormat:@"%lu outputs", (unsigned long)all.count];
}
