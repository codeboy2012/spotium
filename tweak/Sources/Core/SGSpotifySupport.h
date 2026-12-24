#pragma once
#import <Foundation/Foundation.h>

// Which Spotify versions this build is made for (Phase 7 environment warnings).
// Exact matches only: there is no range fallback, so 9.2.8 stays visibly unsupported and
// fail-closed instead of being treated as a close-enough build.
// The values mirror the build profile and Phase 6 compatibility matrix.

typedef NS_ENUM(NSInteger, SGSpotifySupportKind) {
    SGSpotifySupportUnknown = 0,   // no version readable
    SGSpotifySupportSupported,     // the primary target: full build and tests
    SGSpotifySupportLikely,        // older validated build: warnings may not apply, hooks may differ
    SGSpotifySupportUnsupported,   // not a target: environment warning shows
};

static inline NSArray<NSString *> *SGSpotiumSupportedSpotifyVersions(void) {
    return @[@"9.2.4"];
}

static inline NSArray<NSString *> *SGSpotiumLikelySpotifyVersions(void) {
    return @[@"9.1.90"];
}

static inline SGSpotifySupportKind SGSpotiumSpotifySupportForVersion(NSString *version) {
    if (![version isKindOfClass:NSString.class] || version.length == 0) return SGSpotifySupportUnknown;
    if ([SGSpotiumSupportedSpotifyVersions() containsObject:version]) return SGSpotifySupportSupported;
    if ([SGSpotiumLikelySpotifyVersions() containsObject:version]) return SGSpotifySupportLikely;
    return SGSpotifySupportUnsupported;
}
