#import "Core/SGCore.h"
#import "Privacy.h"

static NSString *const socialProofFlags[] = {
    @"ios-feature-search.social_proof_playlist_enabled",
    @"ios-feature-search.social_proof_plays_in_search_enabled",
};

static BOOL forcedOff(NSString *key) {
    if (SGHidden(SGKeyHideSocialProof)) {
        for (size_t i = 0; i < sizeof(socialProofFlags) / sizeof(socialProofFlags[0]); i++) {
            if ([key isEqualToString:socialProofFlags[i]]) return YES;
        }
    }
    return NO;
}

// The Search video switch is owned by Shared/AdBlock; this forcer only covers social proof.
__attribute__((constructor)) static void registerForcer(void) {
    SGFlagForcer off = ^id(NSString *key) { return forcedOff(key) ? @NO : nil; };
    SGRegisterFlagForcer(NO, off, off);
}
