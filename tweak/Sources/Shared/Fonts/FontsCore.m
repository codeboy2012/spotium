// Pure Foundation helpers for the app-wide font setting.
// Adapted for Spotium from Vitrine's Shared/Fonts/FontImport.m (GPL-3.0; Vitrine contributors;
// audited at commit 25deb9a6c40ed23696f982c8744a3b7daf0757a8; see docs/research/vitrine/vitrine-porting-status.md).
#import "FontsCore.h"

NSString *SGFontSingleFamily(NSArray<NSString *> *names) {
    NSSet<NSString *> *distinct = [NSSet setWithArray:names ?: @[]];
    return distinct.count == 1 && distinct.anyObject.length ? distinct.anyObject : nil;
}
