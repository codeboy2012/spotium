// Premium, ads & privacy: client-side ad and upsell blocking adapted from Taurus's functionality to
// Spotium's own settings framework. Hide ads keeps Spotify's ad services and ad components from
// starting and answers ad requests empty; Hide upsells drops premium prompts and upsell pop-ups and
// forces Spotify's upsell flags off. Server-side subscription entitlements are never rewritten: audio
// ads between songs stay under Spotify's control.
#import <UIKit/UIKit.h>

#define SGKeyHideAds @"spotifyglass.adblock.ads"
#define SGKeyHideUpsells @"spotifyglass.adblock.upsells"
#define SGKeyHideSearchVideos @"spotifyglass.adblock.searchVideos"

typedef NS_ENUM(NSInteger, SGAdBlockURLAction) {
    SGAdBlockURLPass = 0,
    SGAdBlockURLBlock,
    SGAdBlockURLFilterFeed,
};

// The value the ads, upsells or Search video switch forces a flag to while it is on, or nil.
NSNumber *SGAdBlockForcedFlag(NSString *key);

// Network classification and content filters. The filters are pure so harness/adblock can check them.
SGAdBlockURLAction SGAdBlockActionForURL(NSURL *url);
BOOL SGAdBlockIsAdComponent(NSDictionary *component);
BOOL SGAdBlockIsSellingText(NSString *text);
NSArray *SGAdBlockFilteredComponents(NSArray *components, NSUInteger *checked, NSUInteger *stopped);
NSDictionary *SGAdBlockFilteredPage(NSDictionary *page, NSUInteger *checked, NSUInteger *stopped);
// A browsita/casita/scrollsita protobuf feed with its ad and upsell sections removed; nil when nothing
// changed or the bytes did not parse. `sections` and `dropped` receive the counts when non-NULL.
NSData *SGAdBlockFilterFeed(NSData *body, NSUInteger *sections, NSUInteger *dropped);

// Counters for the page. Checked is NSNotFound for a kind whose hook has no check count.
void SGAdBlockCountOne(NSString *label);
void SGAdBlockSawOne(NSString *label);
NSArray<NSString *> *SGAdBlockLabels(void);
NSUInteger SGAdBlockCount(NSString *label);
NSUInteger SGAdBlockChecked(NSString *label);
void SGResetAdBlock(void);

// The Premium, ads & privacy page: these switches, ads/upsell flags, telemetry and the counters.
UIViewController *SGAdsSettingsPage(void);
