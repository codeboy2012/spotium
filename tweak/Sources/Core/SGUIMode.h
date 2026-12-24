// Which of the two looks runs: Spotify's own screens with the mod's tweaks on them (Native/), or the
// redesign (Redesigned/), picked by Redesigned UI in Appearance. What does not draw on Spotify's
// screens (Shared/) runs under both. The switch is read once, the first time anything asks, so the
// hooks, the flags and the pages see one answer for the whole launch and a change waits for the restart.
//
// Every hook file of Native/ starts its %ctor with `if (!SGNativeUI()) return;`, every one of
// Redesigned/ with `if (!SGRedesignedUI()) return;`: the two never run together, which is what lets
// each hook the same Spotify class in its own way.
// Threading: safe from any thread.
#import <Foundation/Foundation.h>

#define SGKeyRedesign @"spotifyglass.redesign"
// Written by PwEevee v1.0.2 with the switch when the redesign was turned on below iOS 26. The
// redesign now supports iOS 18 directly, so the obsolete acknowledgement is removed at launch.
#define SGKeyRedesignUntested @"spotifyglass.redesign.untested"

// The redesign runs on iOS 18 and newer. Liquid Glass is optional and detected separately in
// Core/SGCapabilities.h; on iOS 18 the redesign draws with dark system materials and solid accents.
// Below iOS 18 the native look is the whole mod: everything this answers NO to leaves the switch, the
// tour's card and the redesign's settings pages out, whatever is stored.
BOOL SGRedesignAvailable(void);

BOOL SGRedesignedUI(void);
BOOL SGNativeUI(void);
// The stored switch rather than the launch's, for settings pages opened after it was flipped: they
// show what the restart will bring.
BOOL SGRedesignedUIStored(void);
