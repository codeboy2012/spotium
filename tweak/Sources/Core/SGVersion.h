// Spotium's public identity and build metadata, shared by every layer.
//
// The public app identity is Spotium v4, derived from the major component of SG_VERSION (4.x).
// Development-preview builds may show their build number ("Spotium v4 · Development Build N"),
// taken from the compiled preview metadata
// (SG_DEVELOPMENT_PREVIEW / SG_DEVELOPMENT_PREVIEW_BUILD, set by tweak/Makefile from the pipeline's
// SG_DEV_BUILD). A public build compiles SG_DEVELOPMENT_PREVIEW=0 and never carries a build number:
// the number is not a preference or a debug switch.
//
// The internal version (SG_VERSION, from version.txt: 4.0.0) stays the build/update identifier used
// by packages, update tags (v4.0.0-dev.N-preview) and asset names (Spotium-4.0.0-dev.N-unstable.ipa).
#import <Foundation/Foundation.h>

#ifndef SG_DEVELOPMENT_PREVIEW
#define SG_DEVELOPMENT_PREVIEW 0
#endif
#ifndef SG_DEVELOPMENT_PREVIEW_BUILD
#define SG_DEVELOPMENT_PREVIEW_BUILD 174
#endif

// 0 for a public build; the compiled preview build number (at least 1) for a development preview.
static inline NSInteger SGSpotiumDevelopmentBuild(void) {
#if SG_DEVELOPMENT_PREVIEW
    return SG_DEVELOPMENT_PREVIEW_BUILD > 0 ? SG_DEVELOPMENT_PREVIEW_BUILD : 174;
#else
    return 0;
#endif
}

#ifndef SG_VERSION
#define SG_VERSION "4.0.0"
#endif

// "Spotium v4": the public-facing name, with no build number. The major component comes from the
// internal version, so 4.x stays "Spotium v4" and a future major is not mislabelled.
static inline NSString *SGSpotiumIdentity(void) {
    NSString *major = [@SG_VERSION componentsSeparatedByString:@"."].firstObject ?: @"";
    if (major.length && [major rangeOfCharacterFromSet:NSCharacterSet.decimalDigitCharacterSet.invertedSet].location == NSNotFound) {
        return [major isEqualToString:@"4"] ? @"Spotium v4" : [NSString stringWithFormat:@"Spotium v%@", major];
    }
    return @"Spotium v4";
}

// "Spotium v4" in a public build; "Spotium v4 · Development Build N" in a development preview.
static inline NSString *SGSpotiumVersionDisplay(void) {
    NSInteger build = SGSpotiumDevelopmentBuild();
    if (build <= 0) return SGSpotiumIdentity();
    return [NSString stringWithFormat:@"%@ · Development Build %ld", SGSpotiumIdentity(), (long)build];
}
