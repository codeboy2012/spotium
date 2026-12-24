#pragma once
#import <Foundation/Foundation.h>

// Spotify version compatibility helper.
// Adapted for Spotium from Vitrine's Core/SGSpotifyBuild.h (GPL-3.0; Vitrine contributors; audited at
// commit 25deb9a6c40ed23696f982c8744a3b7daf0757a8; see docs/research/vitrine/vitrine-porting-status.md).
// Spotium uses this to keep 9.2-only network rewrites off 9.1.x builds.
static inline BOOL SGSpotifyUses92Architecture(void) {
    static BOOL uses92;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        // 9.2.0 and every version after it: product state comes from nebula and the settings from the
        // remote config resolver. A version that cannot be read is treated as 9.1.x (the conservative
        // side: 9.2-only rewrites stay off).
        NSString *version = [NSBundle.mainBundle objectForInfoDictionaryKey:@"CFBundleShortVersionString"];
        uses92 = [version isKindOfClass:NSString.class] && version.length > 0
            && [version compare:@"9.2.0" options:NSNumericSearch] != NSOrderedAscending;
    });
    return uses92;
}
