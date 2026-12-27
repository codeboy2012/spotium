#import "Core/SGCore.h"
#import "Settings/SGLook.h"
#import "Settings/SGModPage.h"
#import "Settings/SGPageStyle.h"
#import "AIContent.h"
#import "AIContentCore.h"

// Forces Spotify's AI badge flags while the switches are on. An override from the All flags page
// still wins (the forcer does not beat overrides), so a single flag can still be tested by hand.
__attribute__((constructor)) static void registerAIContentFlags(void) {
    SGFlagForcer current = ^id(NSString *key) {
        return SGAIContentFlagsFor(SGFlag(SGKeyAIBadge, NO), SGFlag(SGKeyAILikely, NO))[key];
    };
    SGRegisterFlagForcer(NO, current, current);
}

UIViewController *SGAIContentSettingsPage(void) {
    __block __weak SGModPage *weakPage = nil;
    SGModRow *badge = SGLookSwitchRowInfo(@"AI badge", @"Marks AI artists in Search and on their artist pages", ^BOOL{
        return SGFlag(SGKeyAIBadge, NO);
    }, ^(BOOL on) {
        SGSetEnabled(SGKeyAIBadge, on);
        SGLookNoteRestartNeededFor(SGKeyAIBadge);
        [weakPage reloadLook];
    }, @"Uses Spotify's own AI artist markers. Some artists and regions show none.");
    SGModRow *likely = SGOptionRow(@"Include likely AI", @"Also mark artists Spotify thinks may be AI", SGKeyAILikely);
    likely.noRestart = YES;
    likely.visible = ^BOOL { return SGFlag(SGKeyAIBadge, NO); };
    likely.changed = ^(BOOL on) { [weakPage reloadLook]; };
    SGModPage *page = [[SGModPage alloc] initWithTitle:@"AI content" intro:@"Marks AI artists with Spotify's own markers where they exist." sections:@[
        SGSection(nil, @[badge, likely]),
        SGNotedSection(nil, @[SGStatRow(@"Markers", ^NSString *{ return SGAIContentSummary(); })],
                       @"Uses Spotify's own AI artist markers from Spotify 9.2.4 where they exist; some artists and regions show none."),
    ] footer:SGRestartNote];
    weakPage = page;
    page.look = YES;
    return page;
}

NSString *SGAIContentSummary(void) {
    if (!SGFlag(SGKeyAIBadge, NO)) return @"Off";
    return SGFlag(SGKeyAILikely, NO) ? @"AI and likely AI" : @"AI only";
}
