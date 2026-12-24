// Per-output audio presets (Phase 7; feature CH-MP-06, partial): which preset each audio output
// keeps. Foundation only so the Mac harness (harness/phase7) builds the store as the tweak does.
//
// Stored outside the dsp. prefix, like AutoEq's per-output corrections (AudioEffectsPresets.h), so
// saving or loading a user preset never copies the per-output choices into the preset. One entry
// per output UID: {name, preset}.
#import <Foundation/Foundation.h>

#define SGKeyDSPOutputPresets @"spotifyglass.audioOutputPresets"

// Pure table helpers, so the harness can test the rules without touching NSUserDefaults.
// A stored table value is normalized to uid -> {name, preset}, dropping malformed entries.
NSDictionary<NSString *, NSDictionary *> *SGDSPOutputPresetTableFrom(id value);
// The table with `preset` remembered for `uid`; an empty or nil preset removes the entry.
NSDictionary<NSString *, NSDictionary *> *SGDSPOutputPresetTableBySetting(NSDictionary *table, NSString *uid,
                                                                          NSString *name, NSString *preset);

// The whole stored table, uid -> {name, preset}; empty when nothing is remembered.
NSDictionary<NSString *, NSDictionary *> *SGDSPOutputPresetTable(void);
// The preset remembered for `uid`, nil when none.
NSString *SGDSPOutputPresetForUID(NSString *uid);
// The remembered outputs, sorted by output name: {uid, name, preset}.
NSArray<NSDictionary<NSString *, NSString *> *> *SGDSPRememberedOutputPresets(void);
// Remembers `preset` for `uid`; an empty or nil preset forgets the output.
void SGDSPRememberOutputPreset(NSString *uid, NSString *name, NSString *preset);
void SGDSPForgetOutputPreset(NSString *uid);
void SGDSPResetOutputPresets(void);
