// Per-output lyrics delay (Phase 7; feature CH-MP-06, partial). Foundation only so the Mac
// harness (harness/phase7) builds the choice as the tweak does.
#import <Foundation/Foundation.h>

#define SGKeyLyricsDelayPerOutput @"spotifyglass.lyricsDelayPerOutput"
#define SGKeyLyricsDelayByOutput  @"spotifyglass.lyrics.output"

// The delay in milliseconds for the output `uid`: when `perOutput` is on and `uid` has a stored
// delay, that one; otherwise `globalMs`. A missing or malformed map falls back to `globalMs`.
NSInteger SGLyricsDelayForOutput(BOOL perOutput, NSString *uid, NSDictionary *delays, NSInteger globalMs);
// `delays` with `uid` set to `ms` (clamped to the slider's 0..1000 ms), as a new dictionary.
NSDictionary<NSString *, NSNumber *> *SGLyricsDelaysSetting(NSDictionary *delays, NSString *uid, NSInteger ms);
