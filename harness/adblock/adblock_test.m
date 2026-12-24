#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "Core/SGCore.h"
#import "Shared/Privacy/Privacy.h"
#import "Shared/AdBlock/AdBlock.h"

static int failures = 0;
#define CHECK(cond, fmt, ...) do { \
    if (!(cond)) { failures++; NSLog(@"FAIL: " fmt, ##__VA_ARGS__); } \
    else { NSLog(@"ok: " fmt, ##__VA_ARGS__); } \
} while (0)

static void clearSettings(void) {
    NSUserDefaults *store = NSUserDefaults.standardUserDefaults;
    for (NSString *key in @[@"spotifyglass.stock", SGKeyHideAds, SGKeyHideUpsells, SGKeyHideSearchVideos,
                            SGKeyHideSocialProof, @"spotifyglass.adblock.counts"]) {
        [store removeObjectForKey:key];
    }
    [store synchronize];
}

static NSData *varintBytes(uint64_t value) {
    NSMutableData *data = [NSMutableData data];
    while (value >= 0x80) {
        uint8_t byte = (value & 0x7f) | 0x80;
        [data appendBytes:&byte length:1];
        value >>= 7;
    }
    uint8_t byte = (uint8_t)value;
    [data appendBytes:&byte length:1];
    return data;
}

static NSData *lengthField(uint32_t number, NSData *payload) {
    NSMutableData *data = [NSMutableData data];
    [data appendData:varintBytes(((uint64_t)number << 3) | 2)];
    [data appendData:varintBytes(payload.length)];
    [data appendData:payload];
    return data;
}

static NSData *feedWithSections(NSArray<NSString *> *sections) {
    NSMutableData *inner = [NSMutableData data];
    for (NSString *text in sections) {
        [inner appendData:lengthField(1, [text dataUsingEncoding:NSUTF8StringEncoding])];
    }
    return lengthField(1, inner);
}

static BOOL dataContainsText(NSData *data, NSString *text) {
    return [data rangeOfData:[text dataUsingEncoding:NSUTF8StringEncoding] options:0 range:NSMakeRange(0, data.length)].location != NSNotFound;
}

int main(void) {
    @autoreleasepool {
        NSUserDefaults *store = NSUserDefaults.standardUserDefaults;
        clearSettings();

        CHECK(SGFlag(SGKeyHideAds, YES) && SGFlag(SGKeyHideUpsells, YES) && SGFlag(SGKeyHideSearchVideos, YES),
              "ads, upsells and Search videos default on");
        CHECK(!SGFlag(SGKeyHideSocialProof, NO), "Search social proof stays off by default");
        [store setBool:YES forKey:SGKeyStock];
        CHECK(!SGFlag(SGKeyHideAds, YES) && !SGFlag(SGKeyHideUpsells, YES), "stock reset turns the switches off");
        clearSettings();

        CHECK([SGAdBlockForcedFlag(@"ios-feature-adonappopen.enabled") isEqual:@NO], "Hide ads forces the open ad off");
        CHECK([SGAdBlockForcedFlag(@"ios-adsnowplaying-embeddednpv-impl.render_delay_ms") isEqual:@9999999], "Hide ads sets the render delay");
        CHECK([SGAdBlockForcedFlag(@"ios-adsnowplaying-embeddednpv-impl.car_connection_check_enabled") isEqual:@YES], "Hide ads pins the car check on");
        CHECK([SGAdBlockForcedFlag(@"ios-feature-shuffletoggleupsell.is_enabled_pt2") isEqual:@NO], "Hide upsells forces the shuffle upsell off");
        CHECK([SGAdBlockForcedFlag(@"ios-feature-search.video_carousel_section_enabled") isEqual:@NO], "Search videos forces the carousel flag off");
        CHECK(SGAdBlockForcedFlag(@"ios-feature-unrelated.flag") == nil, "unrelated flags are not forced");

        [store setBool:NO forKey:SGKeyHideAds];
        [store setBool:NO forKey:SGKeyHideUpsells];
        [store setBool:NO forKey:SGKeyHideSearchVideos];
        CHECK(SGAdBlockForcedFlag(@"ios-feature-adonappopen.enabled") == nil, "Hide ads off releases its flags");
        CHECK(SGAdBlockForcedFlag(@"ios-feature-shuffletoggleupsell.is_enabled_pt2") == nil, "Hide upsells off releases its flags");
        CHECK(SGAdBlockForcedFlag(@"ios-feature-search.video_carousel_section_enabled") == nil, "Search videos off releases its flag");
        [store setBool:YES forKey:SGKeyHideAds];
        [store setBool:YES forKey:SGKeyHideUpsells];
        [store setBool:YES forKey:SGKeyHideSearchVideos];
        CHECK([SGForcedFlagValue(@"ios-feature-adonappopen.enabled") isEqual:@NO], "the flag provider sees the forced ad value");
        BOOL beats = NO;
        CHECK([SGLockedFlagValue(@"ios-feature-adonappopen.enabled", &beats) isEqual:@NO] && !beats,
              "the flags page row locks at the forced value");

        CHECK(SGAdBlockActionForURL([NSURL URLWithString:@"https://spclient.wg.spotify.com/ads/v2/config"]) == SGAdBlockURLBlock, "ads config is blocked");
        CHECK(SGAdBlockActionForURL([NSURL URLWithString:@"https://googleads.g.doubleclick.net/pagead"]) == SGAdBlockURLBlock, "doubleclick is blocked");
        CHECK(SGAdBlockActionForURL([NSURL URLWithString:@"https://aet.spotify.com/v1/anything"]) == SGAdBlockURLBlock, "aet host is blocked");
        CHECK(SGAdBlockActionForURL([NSURL URLWithString:@"https://spclient.wg.spotify.com/esperanto/v1/ads/slot"]) == SGAdBlockURLBlock, "esperanto ad slot is blocked");
        CHECK(SGAdBlockActionForURL([NSURL URLWithString:@"https://spclient.wg.spotify.com/esperanto/load/metadata"]) == SGAdBlockURLPass, "load/metadata is not an ad");
        CHECK(SGAdBlockActionForURL([NSURL URLWithString:@"https://spclient.wg.spotify.com/browsita/v1/feed"]) == SGAdBlockURLFilterFeed, "browsita feed is filtered");
        CHECK(SGAdBlockActionForURL([NSURL URLWithString:@"https://spclient.wg.spotify.com/casita/v1/feeds"]) == SGAdBlockURLPass, "tab chips feed is left alone");
        CHECK(SGAdBlockActionForURL([NSURL URLWithString:@"https://spclient.wg.spotify.com/v1/customize"]) == SGAdBlockURLPass, "account customize is never touched");
        CHECK(SGAdBlockActionForURL([NSURL URLWithString:@"https://api.spotify.com/v1/albums/1"]) == SGAdBlockURLPass, "normal API is passed");

        NSDictionary *normal = @{@"id": @"daily-mix", @"component": @{@"namespace": @"home", @"name": @"playlist-card"}};
        NSDictionary *normal2 = @{@"id": @"recent", @"component": @{@"namespace": @"home", @"name": @"recent-card"}};
        NSDictionary *ad = @{@"id": @"card-1", @"component": @{@"namespace": @"home", @"name": @"sponsored-card"}};
        NSDictionary *upsell = @{@"id": @"up-1", @"component": @{@"namespace": @"premium", @"name": @"upsell-card"}};
        NSDictionary *flagged = @{@"id": @"meta-1", @"metadata": @{@"is_ad": @YES}};
        CHECK(!SGAdBlockIsAdComponent(normal), "normal component stays");
        CHECK(SGAdBlockIsAdComponent(ad), "sponsored component is detected");
        CHECK(SGAdBlockIsAdComponent(upsell), "premium upsell component is detected");
        CHECK(SGAdBlockIsAdComponent(flagged), "is_ad metadata is detected");

        NSDictionary *page = @{
            @"body": @[normal, ad, @{@"id": @"section", @"children": @[normal2, upsell]}],
            @"header": @{@"component": @{@"namespace": @"home", @"name": @"sponsored-banner"}},
        };
        NSUInteger checked = 0, stopped = 0;
        NSDictionary *filtered = SGAdBlockFilteredPage(page, &checked, &stopped);
        NSArray *body = filtered[@"body"];
        CHECK(checked == 6 && stopped == 3, "page filter checked %lu and stopped %lu of 6/3", (unsigned long)checked, (unsigned long)stopped);
        CHECK(filtered[@"header"] == nil, "sponsored header is removed");
        CHECK(body.count == 2 && [body[1][@"children"] count] == 1, "normal rows are kept and nested ad is removed");

        [store setBool:NO forKey:SGKeyHideAds];
        [store setBool:NO forKey:SGKeyHideUpsells];
        checked = stopped = 0;
        SGAdBlockFilteredPage(page, &checked, &stopped);
        CHECK(stopped == 0, "switches off stop filtering");
        [store setBool:YES forKey:SGKeyHideAds];
        [store setBool:YES forKey:SGKeyHideUpsells];

        CHECK(SGAdBlockIsSellingText(@"Go Premium today"), "Premium popup text is detected");
        CHECK(SGAdBlockIsSellingText(@"Start premium"), "lower-case premium popup text is detected");
        CHECK(!SGAdBlockIsSellingText(@"Play next"), "ordinary popup text is not selling");

        NSArray<NSString *> *sections = @[@"spotify:ad:123", @"premium card offer", @"daily-mix", @"browse:chips premium filter"];
        NSData *feed = feedWithSections(sections);
        NSUInteger feedSections = 0, feedDropped = 0;
        NSData *out = SGAdBlockFilterFeed(feed, &feedSections, &feedDropped);
        CHECK(out.length > 0 && feedSections == 4 && feedDropped == 2, "feed filter saw 4 sections and dropped 2");
        CHECK(!dataContainsText(out, @"spotify:ad:") && !dataContainsText(out, @"premium card offer"), "ad and upsell sections are gone");
        CHECK(dataContainsText(out, @"daily-mix") && dataContainsText(out, @"browse:chips"), "normal and search-chip sections stay");

        [store setBool:NO forKey:SGKeyHideUpsells];
        feedDropped = 0;
        out = SGAdBlockFilterFeed(feed, &feedSections, &feedDropped);
        CHECK(out.length > 0 && feedSections == 4 && feedDropped == 1, "upsell off keeps intent+surface sections");
        CHECK(dataContainsText(out, @"premium card offer"), "the upsell text survives when Hide upsells is off");
        [store setBool:YES forKey:SGKeyHideUpsells];

        NSData *clean = feedWithSections(@[@"daily-mix", @"browse:chips"]);
        CHECK(SGAdBlockFilterFeed(clean, NULL, NULL) == nil, "a clean feed is not rewritten");
        CHECK(SGAdBlockFilterFeed([@"not protobuf" dataUsingEncoding:NSUTF8StringEncoding], NULL, NULL) == nil, "malformed feed is not rewritten");

        SGResetAdBlock();
        CHECK(SGAdBlockCount(nil) == 0 && SGAdBlockChecked(@"Requests") == 0, "reset clears the counters");
        SGAdBlockCountOne(@"Requests");
        SGAdBlockCountOne(@"Requests");
        SGAdBlockSawOne(@"Requests");
        SGAdBlockSawOne(@"Requests");
        SGAdBlockSawOne(@"Requests");
        SGAdBlockCountOne(@"Bogus");
        CHECK(SGAdBlockCount(@"Requests") == 2 && SGAdBlockCount(nil) == 2, "stopped requests count");
        CHECK(SGAdBlockChecked(@"Requests") == 3, "checked requests count");
        CHECK(SGAdBlockChecked(@"Ad services") == NSNotFound, "service counters have no checked count");
        CHECK(SGAdBlockLabels().count == 6, "six counter rows");
        [NSNotificationCenter.defaultCenter postNotificationName:UIApplicationWillResignActiveNotification object:nil];
        NSDictionary *saved = [store dictionaryForKey:@"spotifyglass.adblock.counts"];
        CHECK([saved[@"Requests"] unsignedIntegerValue] == 2, "counters persist when the app leaves the screen");
        SGResetAdBlock();
        CHECK(SGAdBlockCount(nil) == 0 && [store dictionaryForKey:@"spotifyglass.adblock.counts"] == nil, "reset removes saved counters");

        clearSettings();
        printf("AdBlock tests: %d failures\n", failures);
    }
    return failures ? 1 : 0;
}
