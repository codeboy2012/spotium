// Host checks for the audio effects' settings, snapshots, presets and per-output route rules.
// Compiled by test_phase7.py against the production AudioEffectsSettings.m, AudioEffectsPresets.m,
// AudioEffectsOutputsCore.m and AudioEffectsOutputs.m with the real Core/SGPrefs.m. The engine side
// (SGDSPApply) and AutoEq's current output (SGAutoEqOutputUID) are the only stubs: the engine and
// route observer need UIKit/Core Audio and are covered by harness/audio-effects and device tests.
#import <Foundation/Foundation.h>
#import "Shared/AudioEffects/AudioEffects.h"
#import "Shared/AudioEffects/AudioEffectsApply.h"
#import "Shared/AudioEffects/AudioEffectsPresets.h"
#import "Shared/AudioEffects/AudioEffectsOutputsCore.h"
#import "Shared/AudioEffects/AudioEffectsOutputs.h"

static int failures = 0;
#define CHECK(cond, ...) do { if (cond) printf("ok    "); else { printf("FAIL  "); failures++; } printf(__VA_ARGS__); printf("\n"); } while (0)

static int applyCount;
static NSString *currentOutputUID;

void SGDSPApply(NSString *effect) {
    (void)effect;
    applyCount++;
}

NSString *SGAutoEqOutputUID(void) {
    return currentOutputUID;
}

void SGLog(NSString *format, ...) {
    (void)format;
}

static void clearStore(void) {
    NSUserDefaults *store = NSUserDefaults.standardUserDefaults;
    for (NSString *key in store.dictionaryRepresentation.allKeys) {
        if ([key hasPrefix:@"spotifyglass."]) [store removeObjectForKey:key];
    }
    applyCount = 0;
    currentOutputUID = nil;
}

static void setRoute(NSString *uid, NSString *name) {
    currentOutputUID = uid;
    SGDSPOutputChanged(uid, name);
}

static void checkSnapshot(void) {
    clearStore();
    SGDSPSetNumber(SGKeyDSPPostGain, 3.5);
    SGDSPSetGains(SGKeyDSPEqualizerGains, @[@1, @2, @3, @4, @5, @6, @7, @8, @9, @10, @11, @12, @-1, @-2, @-3]);
    SGDSPSetSwitch(SGKeyDSPEqualizer, YES);
    SGDSPSetSwitch(SGKeyDSP, YES);
    NSDictionary<NSString *, id> *snapshot = SGDSPValuesSnapshot();
    CHECK([snapshot[SGKeyDSP] boolValue] == YES, "snapshot includes the master switch when it is on");
    CHECK([snapshot[SGKeyDSPPostGain] doubleValue] == 3.5, "snapshot holds numeric settings");
    CHECK([snapshot[SGKeyDSPEqualizer] boolValue] == YES, "snapshot holds effect switches");
    CHECK([snapshot[SGKeyDSPEqualizerGains] isKindOfClass:NSString.class], "snapshot holds gain lists");

    SGDSPResetAll();
    CHECK(SGDSPSwitch(SGKeyDSP) == YES, "Reset all leaves the master switch as it is");
    CHECK(SGDSPNumber(SGKeyDSPPostGain) == 0, "Reset all puts numeric settings back to their defaults");
    CHECK(SGDSPSwitch(SGKeyDSPEqualizer) == NO, "Reset all turns effects off");

    SGDSPRestoreValues(snapshot);
    CHECK(SGDSPNumber(SGKeyDSPPostGain) == 3.5, "restoring puts numeric settings back");
    CHECK(SGDSPSwitch(SGKeyDSPEqualizer) == YES, "restoring puts effect switches back");
    CHECK([SGDSPGains(SGKeyDSPEqualizerGains)[14] doubleValue] == -3, "restoring puts gain lists back");
    CHECK(SGDSPSwitch(SGKeyDSP) == YES, "restoring puts the master switch back as it was in the snapshot");

    SGDSPSetSwitch(SGKeyDSP, NO);
    SGDSPRestoreValues(snapshot);
    CHECK(SGDSPSwitch(SGKeyDSP) == YES, "restoring a snapshot taken while on turns the master switch on again");
    snapshot = nil;
    SGDSPSetSwitch(SGKeyDSP, NO);
    NSDictionary<NSString *, id> *offSnapshot = SGDSPValuesSnapshot();
    SGDSPSetSwitch(SGKeyDSP, YES);
    SGDSPRestoreValues(offSnapshot);
    CHECK(SGDSPSwitch(SGKeyDSP) == NO, "restoring a snapshot taken while off turns the master switch off again");
    SGDSPRestoreValues(nil);
    CHECK(SGDSPSwitch(SGKeyDSP) == NO, "restoring nil changes nothing");
}

static void checkPresets(void) {
    clearStore();
    NSArray<NSString *> *builtIn = SGDSPBuiltInPresetNames();
    CHECK(builtIn.count > 10 && [builtIn containsObject:@"Bass boost"], "built-in presets are listed");
    NSInteger bassIndex = (NSInteger)[builtIn indexOfObject:@"Bass boost"];
    CHECK(SGDSPBuiltInPresetDetail(bassIndex).length > 0, "a built-in preset has a detail line");
    CHECK(SGDSPBuiltInPresetDetail(-1) == nil && SGDSPBuiltInPresetDetail((NSInteger)builtIn.count) == nil,
          "out-of-range built-in detail is nil");

    // A built-in preset leaves the Graphic EQ (the headphones' correction) alone and turns effects on.
    SGDSPSetSwitch(SGKeyDSP, NO);
    SGDSPSetString(SGKeyDSPGraphicEqNodes, @"GraphicEQ: 20 -1; 20000 -1;");
    SGDSPSetGraphicEqPath(@"crinacle/711 in-ear/Test");
    SGDSPSetSwitch(SGKeyDSPGraphicEq, YES);
    SGDSPLoadBuiltInPreset(bassIndex);
    CHECK(SGDSPSwitch(SGKeyDSP) == YES, "loading a built-in preset turns the master switch on");
    CHECK(SGDSPSwitch(SGKeyDSPBass) == YES && SGDSPNumber(SGKeyDSPBassGain) == 8, "Bass boost applies its settings");
    CHECK(SGDSPSwitch(SGKeyDSPGraphicEq) == YES && [SGDSPGraphicEqPath() isEqualToString:@"crinacle/711 in-ear/Test"] &&
          [SGDSPString(SGKeyDSPGraphicEqNodes) hasPrefix:@"GraphicEQ: 20 -1"],
          "a built-in preset keeps the Graphic EQ curve, path and switch");

    // A user preset is every setting, Graphic EQ included, and loading it turns effects on.
    SGDSPSetNumber(SGKeyDSPPostGain, 4.5);
    SGDSPSetGains(SGKeyDSPEqualizerGains, @[@0, @1, @2, @3, @4, @5, @6, @7, @8, @9, @10, @11, @0, @0, @0]);
    SGDSPSetSwitch(SGKeyDSPEqualizer, YES);
    SGDSPSetString(SGKeyDSPGraphicEqNodes, @"GraphicEQ: 100 -4; 1000 2;");
    SGDSPSetGraphicEqPath(@"mine");
    SGDSPSetSwitch(SGKeyDSPGraphicEq, YES);
    SGDSPSaveUserPreset(@"Mine");
    CHECK([SGDSPUserPresetNames() containsObject:@"Mine"], "a saved user preset is listed");
    SGDSPSetNumber(SGKeyDSPPostGain, -5);
    SGDSPSetSwitch(SGKeyDSPEqualizer, NO);
    SGDSPSetSwitch(SGKeyDSPGraphicEq, NO);
    SGDSPSetSwitch(SGKeyDSP, NO);
    CHECK(SGDSPLoadUserPreset(@"Mine"), "a saved user preset loads");
    CHECK(SGDSPSwitch(SGKeyDSP) == YES, "loading a user preset turns the master switch on");
    CHECK(SGDSPNumber(SGKeyDSPPostGain) == 4.5 && SGDSPSwitch(SGKeyDSPEqualizer) == YES, "a user preset restores its settings");
    CHECK(SGDSPSwitch(SGKeyDSPGraphicEq) == YES && [SGDSPGraphicEqPath() isEqualToString:@"mine"], "a user preset restores the Graphic EQ");
    CHECK(!SGDSPLoadUserPreset(@"Missing"), "an unknown user preset does not load");
    SGDSPSaveUserPreset(@"");
    CHECK(SGDSPUserPresetNames().count == 1, "an empty preset name is not saved");
    SGDSPDeleteUserPreset(@"Mine");
    CHECK(![SGDSPUserPresetNames() containsObject:@"Mine"], "a deleted user preset is gone");
    CHECK(!SGDSPLoadUserPreset(@"Mine"), "a deleted user preset cannot load");
}

static void checkOutputRoutes(void) {
    clearStore();
    // One user preset with a distinctive setting, and one built-in.
    SGDSPSetNumber(SGKeyDSPPostGain, 6);
    SGDSPSetSwitch(SGKeyDSPEqualizer, YES);
    SGDSPSaveUserPreset(@"Mine");
    SGDSPDeleteUserPreset(@"Before presets");
    SGDSPSetSwitch(SGKeyDSP, NO);

    // Manual settings before any output with a preset connects.
    SGDSPResetAll();
    SGDSPSetNumber(SGKeyDSPPostGain, -2);
    SGDSPSetSwitch(SGKeyDSPBass, YES);
    SGDSPSetNumber(SGKeyDSPBassGain, 5);
    SGDSPSetSwitch(SGKeyDSP, NO);

    SGDSPRememberOutputPreset(@"A", @"AirPods", @"Bass boost");
    CHECK([SGDSPOutputPresetForUID(@"A") isEqualToString:@"Bass boost"], "a remembered output keeps its preset name");
    CHECK([SGDSPOutputPresetsSummary() isEqualToString:@"Bass boost"], "the summary names a single remembered preset");
    setRoute(@"A", @"AirPods");
    CHECK(SGDSPSwitch(SGKeyDSPBass) == YES && SGDSPNumber(SGKeyDSPBassGain) == 8, "a remembered output applies its preset");
    CHECK(SGDSPSwitch(SGKeyDSP) == NO, "a route change does not turn effects on");
    CHECK(SGDSPNumber(SGKeyDSPPostGain) == 0, "the preset replaced the manual post gain");

    // Same output again: the preset stays, nothing else is forgotten.
    setRoute(@"A", @"AirPods");
    CHECK(SGDSPSwitch(SGKeyDSPBass) == YES && SGDSPSwitch(SGKeyDSP) == NO, "a repeated route keeps the preset and master state");

    // Unremembered output: the user's own settings come back, master unchanged.
    setRoute(@"B", @"Speaker");
    CHECK(SGDSPNumber(SGKeyDSPPostGain) == -2 && SGDSPSwitch(SGKeyDSPBass) == YES && SGDSPNumber(SGKeyDSPBassGain) == 5,
          "an unremembered output restores the settings from before the first preset");
    CHECK(SGDSPSwitch(SGKeyDSP) == NO, "restoring manual settings keeps the master switch as it was");

    // With the master switch on, a remembered output still keeps it on.
    SGDSPSetSwitch(SGKeyDSP, YES);
    setRoute(@"A", @"AirPods");
    CHECK(SGDSPSwitch(SGKeyDSPBass) == YES && SGDSPSwitch(SGKeyDSP) == YES, "with effects on, the preset applies and stays on");

    // Choosing Off for the current output forgets it and restores the manual settings.
    SGDSPChooseOutputPreset(@"A", @"AirPods", nil);
    CHECK(SGDSPOutputPresetForUID(@"A") == nil && [SGDSPOutputPresetsSummary() isEqualToString:@"Off"],
          "choosing Off forgets the current output's preset");
    CHECK(SGDSPNumber(SGKeyDSPPostGain) == -2 && SGDSPSwitch(SGKeyDSPBass) == YES, "choosing Off restores the manual settings");

    // Choosing a preset for another output only remembers it.
    SGDSPSetSwitch(SGKeyDSP, NO);
    SGDSPChooseOutputPreset(@"C", @"Car", @"Mine");
    CHECK([SGDSPOutputPresetForUID(@"C") isEqualToString:@"Mine"], "choosing a preset for another output remembers it");
    CHECK(SGDSPNumber(SGKeyDSPPostGain) == -2 && SGDSPSwitch(SGKeyDSP) == NO, "choosing for another output leaves the sound alone");

    // Connecting that output applies the user preset but keeps the master switch off.
    setRoute(@"C", @"Car");
    CHECK(SGDSPNumber(SGKeyDSPPostGain) == 6 && SGDSPSwitch(SGKeyDSPEqualizer) == YES, "a remembered user preset applies on its output");
    CHECK(SGDSPSwitch(SGKeyDSP) == NO, "a remembered user preset does not turn effects on at a route change");

    // Choosing a preset for the output playing now is asking to hear it.
    SGDSPChooseOutputPreset(@"C", @"Car", @"Bass boost");
    CHECK(SGDSPSwitch(SGKeyDSP) == YES && SGDSPSwitch(SGKeyDSPBass) == YES && SGDSPNumber(SGKeyDSPBassGain) == 8,
          "choosing a preset for the current output turns effects on and applies it");
    CHECK([SGDSPOutputPresetForUID(@"C") isEqualToString:@"Bass boost"], "choosing a preset for the current output remembers it");

    // Unknown presets and empty outputs are refused.
    SGDSPChooseOutputPreset(@"C", @"Car", @"No such preset");
    CHECK([SGDSPOutputPresetForUID(@"C") isEqualToString:@"Bass boost"], "an unknown preset name changes nothing");
    SGDSPChooseOutputPreset(@"", @"", @"Mine");
    SGDSPChooseOutputPreset(nil, nil, @"Mine");
    setRoute(@"", @"");
    setRoute(nil, nil);
    CHECK(SGDSPRememberedOutputPresets().count == 1, "empty outputs are ignored");

    // A deleted user preset is not applied on its output; the manual settings come back.
    SGDSPChooseOutputPreset(@"C", @"Car", @"Mine");
    SGDSPDeleteUserPreset(@"Mine");
    setRoute(@"B", @"Speaker");
    setRoute(@"C", @"Car");
    CHECK(SGDSPNumber(SGKeyDSPPostGain) == -2 && SGDSPSwitch(SGKeyDSPBass) == YES,
          "an output whose user preset was deleted falls back to the manual settings");

    // Remembered outputs are listed sorted by name, and Reset all puts the manual settings back.
    SGDSPRememberOutputPreset(@"Z", @"Zed", @"Bass boost");
    SGDSPRememberOutputPreset(@"a", @"alpha", @"Bass boost");
    NSArray<NSDictionary<NSString *, NSString *> *> *list = SGDSPRememberedOutputPresets();
    CHECK(list.count == 3 && [list.firstObject[@"name"] isEqualToString:@"alpha"], "remembered outputs are sorted by name");
    CHECK([SGDSPOutputPresetsSummary() isEqualToString:@"3 outputs"], "the summary counts multiple remembered outputs");
    SGDSPResetAllOutputPresets();
    CHECK(SGDSPRememberedOutputPresets().count == 0 && [SGDSPOutputPresetsSummary() isEqualToString:@"Off"],
          "Reset all outputs forgets every output");
    CHECK(SGDSPNumber(SGKeyDSPPostGain) == -2 && SGDSPSwitch(SGKeyDSPBass) == YES, "Reset all outputs restores the manual settings");
}

int main(void) {
    @autoreleasepool {
        checkSnapshot();
        checkPresets();
        checkOutputRoutes();
        printf(failures ? "\n%d FAILED\n" : "\nall passed\n", failures);
        return failures ? 1 : 0;
    }
}
