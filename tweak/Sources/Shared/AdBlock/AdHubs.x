// Home, Search and other HUB pages built from Spotify's JSON component trees: remove ad and upsell
// components before the builder sees them. The matching rules live in AdBlock.m and are unit-tested.
#import "Core/SGCore.h"
#import "AdBlock.h"

%hook HUBViewModelBuilderImplementation
- (void)addJSONDictionary:(NSDictionary *)dictionary {
    if (![dictionary isKindOfClass:NSDictionary.class]) {
        %orig;
        return;
    }
    NSUInteger checked = 0, stopped = 0;
    NSDictionary *filtered = SGAdBlockFilteredPage(dictionary, &checked, &stopped);
    for (NSUInteger i = 0; i < checked; i++) SGAdBlockSawOne(@"Page components");
    for (NSUInteger i = 0; i < stopped; i++) SGAdBlockCountOne(@"Page components");
    %orig(filtered);
}
%end

%ctor {
    if (!SGFlag(SGKeyHideAds, YES) && !SGFlag(SGKeyHideUpsells, YES)) return;
    %init;
    SGRequireClasses(@[@"HUBViewModelBuilderImplementation"]);
}
