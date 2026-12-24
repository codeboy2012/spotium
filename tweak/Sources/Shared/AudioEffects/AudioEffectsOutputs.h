// Per-output audio presets (Phase 7; feature CH-MP-06, partial).
// A remembered output plays its preset while it is connected, for as long as Audio effects are on.
// The settings an output does not own are put back when the route moves to an output with no preset.
// The route observer is AutoEq.m's single AVAudioSession observer, which calls SGDSPOutputChanged.
#import <Foundation/Foundation.h>
#import "AudioEffectsOutputsCore.h"

// Audio moved to `uid` (AutoEq.m calls this from its route observer). Main thread.
void SGDSPOutputChanged(NSString *uid, NSString *name);
// The user picked `preset` (nil or empty for Off) for `uid`. Remembers it and applies it now when
// `uid` is the output playing now; choosing a preset turns Audio effects on. Main thread.
void SGDSPChooseOutputPreset(NSString *uid, NSString *name, NSString *preset);
// Forgets every output and puts back the settings that were there before a preset took over. Main thread.
void SGDSPResetAllOutputPresets(void);
// Whether `preset` names a built-in or a saved user preset.
BOOL SGDSPOutputPresetAvailable(NSString *preset);
// What the Audio effects row reads out: Off, the one preset's name, or "N outputs". Main thread.
NSString *SGDSPOutputPresetsSummary(void);
