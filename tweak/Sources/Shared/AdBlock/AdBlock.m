#import "Core/SGCore.h"
#import "Shared/Lyrics/Protobuf.h"
#import "AdBlock.h"

#pragma mark - flags

// Flags verified against the Taurus reference for Spotify 9.1/9.2. Hide ads forces the ad features
// off and pins their guards/skip buttons on; Hide upsells forces the upsell surfaces off.
static NSString *const adFlags[] = {
    @"ios-feature-adonappopen.enabled",
    @"ios-feature-adonappopen.cta_card_enabled",
    @"ios-nowplaying-scroll-impl.unified_leavebehind_npv_scroll_music_enabled",
    @"ios-nowplaying-scroll-impl.unified_leavebehind_npv_scroll_podcast_enabled",
    @"ios-feature-embeddedplaylist.use_unified_leavebehind_fetch",
    @"ios-adsnowplaying-embeddednpv-impl.foreground_enabled",
    @"ios-adsnowplaying-embeddednpv-impl.music_track_change_enabled",
    @"ios-adsnowplaying-embeddednpv-impl.enable_ads_on_podcast",
    @"ios-feature-adsbase.enable_ads_connect_state_observer",
    @"ios-feature-adsbase.enable_minimal_preroll_management",
    @"ios-feature-adsnowplayingui.embedded_npv_video_show_with_canvas",
    @"ios-feature-adssponsoredcontext.sponsored_playlist_v2_enabled",
    @"ios-feature-adssponsoredcontext.sponsored_context_mismatch_aderror_enabled",
    @"ios-feature-adssponsoredcontextnpbattachment.sponsored_npb_slot_fetch_enabled",
};

static NSString *const upsellFlags[] = {
    @"ios-feature-shuffletoggleupsell.is_enabled_pt2",
    @"ios-feature-shuffletoggleupsell.linear_upsell_new_style_experiment_enabled",
    @"ios-feature-shuffletoggleupsell.play_modes_upsell_new_style_experiment_enabled",
    @"ios-feature-nowplaying-modes.video_first_shuffle_upsell_enabled",
    @"ios-jam-freeusershuffleupsellsheetpage-impl.free_user_shuffle_upsell_sheet_enabled",
    @"ios-jam-freeuserskipupsellpage-impl.free_user_skip_upsell_sheet_enabled",
    @"ios-jam-freehostedjamsupsell-impl.free_hosted_jams_upsell_enabled",
    @"ios-reinventfree-contextualupsellpremiumpromo-impl.is_promo_cta_enabled",
    @"ios-reinventfree-contextualupsellpremiumpromo-impl.show_time_cap_upsell_with_premium_badge",
    @"ios-reinventfree-controllerui-impl.enable_video_time_cap_upsell",
    @"ios-reinventfree-controllerui-impl.enable_video_time_cap_upsell_on_search",
    @"ios-reinventfree-timecappivot-impl.music_video_upsell_enabled",
    @"ios-settings-mediaqualitypageplugin-impl.is_gbb_upsell_enabled",
    @"ios-settings-mediaqualitypageplugin-impl.should_show_pigeon_upsell",
    @"ios-system-listeningparties.preview_ended_upsell_enabled",
};

// The extra ad flag values Hide ads sets: booleans and delays from the same flag table.
static NSDictionary<NSString *, NSNumber *> *adFlagValues(void) {
    static NSDictionary<NSString *, NSNumber *> *values;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        values = @{
            @"ios-adsnowplaying-embeddednpv-impl.embedded_ad_html_element_enabled": @NO,
            @"ios-adsnowplaying-embeddednpv-impl.reopen_refresh_enabled": @NO,
            @"ios-adsnowplaying-embeddednpv-impl.canvas_skeleton_enabled": @NO,
            @"ios-feature-adonappopen.core_fetch_enabled": @NO,
            @"ios-home-evopage-impl.video_brand_ads_tagline_and_logo_enabled": @NO,
            @"ios-jam-adsdisclaimersheetpage-impl.ads_disclaimer_sheet_enabled": @NO,
            @"ios-reinventfree-adunlockeligibility-impl.ad_unlocked_on_demand_enabled": @NO,
            @"ios-adsplatform-elementimpl.display_ad_prevent_dismiss_on_iawb_present": @NO,
            @"ios-adsnowplaying-embeddednpv-impl.car_connection_check_enabled": @YES,
            @"ios-adsnowplaying-embeddednpv-impl.podcast_like_check_enabled": @YES,
            @"ios-adsnowplaying-embeddednpv-impl.prevent_duplicate_element_setup": @YES,
            @"ios-feature-adonappopen.skip_button_enabled": @YES,
            @"ios-feature-nowplayingbar.show_skip_button_during_skippable_ads": @YES,
            @"ios-adsnowplaying-embeddednpv-impl.render_delay_ms": @9999999,
            @"ios-adsnowplaying-embeddednpv-impl.canvas_render_delay_ms": @9999999,
            @"ios-feature-adonappopen.skippable_ad_delay_ms": @0,
            @"ios-feature-adonappopen.cached_ad_expiration_period_seconds": @0,
            @"ios-feature-adonappopen.background_refresh_frequency_seconds": @INT32_MAX,
        };
    });
    return values;
}

static BOOL listed(NSString *key, NSString *const list[], size_t count) {
    for (size_t i = 0; i < count; i++) {
        if ([key isEqualToString:list[i]]) return YES;
    }
    return NO;
}

enum { kSwitchAds = 1, kSwitchVideos = 2, kSwitchUpsells = 4 };

static unsigned switchesNow(void) {
    return (SGFlag(SGKeyHideAds, YES) ? kSwitchAds : 0)
         | (SGFlag(SGKeyHideSearchVideos, YES) ? kSwitchVideos : 0)
         | (SGFlag(SGKeyHideUpsells, YES) ? kSwitchUpsells : 0);
}

static NSNumber *forcedValue(NSString *key, unsigned on) {
    if (on & kSwitchAds) {
        if (listed(key, adFlags, sizeof(adFlags) / sizeof(adFlags[0]))) return @NO;
        NSNumber *value = adFlagValues()[key];
        if (value) return value;
    }
    if ((on & kSwitchVideos) && [key isEqualToString:@"ios-feature-search.video_carousel_section_enabled"]) return @NO;
    return (on & kSwitchUpsells) && listed(key, upsellFlags, sizeof(upsellFlags) / sizeof(upsellFlags[0])) ? @NO : nil;
}

NSNumber *SGAdBlockForcedFlag(NSString *key) {
    return key ? forcedValue(key, switchesNow()) : nil;
}

// After an override from the All flags page, and locking the flags rows that would set the same flag.
__attribute__((constructor)) static void registerAdBlockForcer(void) {
    SGRegisterFlagForcer(NO, ^id(NSString *key) {
        static unsigned atLaunch;
        static dispatch_once_t once;
        dispatch_once(&once, ^{ atLaunch = switchesNow(); });
        return atLaunch ? forcedValue(key, atLaunch) : nil;
    }, ^id(NSString *key) {
        return SGAdBlockForcedFlag(key);
    });
}

#pragma mark - network classification

static NSString *const adPaths[] = {
    @"/ads/", @"/ad-logic/", @"/dac/view/v1/", @"/ad-slot/", @"/ad-inventory/", @"/ad-on-app-open", @"/sponsored/",
    @"/promoted/", @"/upsell/", @"/premium-upsell", @"/upsell-banner", @"/upsell-card", @"/referrals/upsell",
    @"/campaign/", @"/billboard/", @"/banner/", @"/interstitial/", @"/overlay/", @"/popup/", @"/pop-up/",
    @"/search-ad/", @"/home-ad/", @"/marquee/", @"/leavebehind", @"/leave-behind", @"/display-ad/", @"/fullbleed/",
    @"/leaderboard/", @"/ad-card/", @"/sponsored-content/", @"/sponsored-ad/", @"/native-ad/", @"/sponsored-shelf/",
    @"/sponsored-row/", @"/ad-shelf/", @"/ad-row/", @"/sponsored-item/", @"/ad-item/", @"/merchandising/",
    @"/upgrade-component/", @"/marketing/", @"/home-ads/", @"/search-ads/",
};

static BOOL contains(NSString *text, NSString *needle) {
    return [text containsString:needle];
}

static BOOL isEsperantoAdRoute(NSString *path) {
    NSRange marker = [path rangeOfString:@"/esperanto/"];
    if (marker.location == NSNotFound) return NO;
    static NSRegularExpression *tokens;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        tokens = [NSRegularExpression regularExpressionWithPattern:@"(?:^|[/._-])(?:ads?|slots?)(?=$|[/._-])" options:0 error:NULL];
    });
    NSString *route = [path substringFromIndex:NSMaxRange(marker)];
    return [tokens firstMatchInString:route options:0 range:NSMakeRange(0, route.length)] != nil;
}

static BOOL isAdURL(NSURL *url) {
    NSString *path = url.path.lowercaseString ?: @"";
    for (size_t i = 0; i < sizeof(adPaths) / sizeof(adPaths[0]); i++) {
        if (contains(path, adPaths[i])) return YES;
    }
    if (isEsperantoAdRoute(path)) return YES;
    NSString *host = url.host.lowercaseString ?: @"";
    if (contains(host, @"doubleclick") || contains(host, @"googlesyndication") || [host hasPrefix:@"aet."]) return YES;
    return [@[@"ad.spotify.com", @"ads.spotify.com", @"aet.spotify.com"] containsObject:host];
}

static BOOL isFeedURL(NSURL *url) {
    NSString *path = url.path.lowercaseString ?: @"";
    if (contains(path, @"/casita/v1/feeds")) return NO;
    return contains(path, @"/browsita/") || contains(path, @"/casita/") || contains(path, @"/scrollsita/");
}

SGAdBlockURLAction SGAdBlockActionForURL(NSURL *url) {
    if (!url) return SGAdBlockURLPass;
    if (isAdURL(url)) return SGAdBlockURLBlock;
    if (isFeedURL(url)) return SGAdBlockURLFilterFeed;
    return SGAdBlockURLPass;
}

#pragma mark - page components and popups

static NSString *const adWords[] = {
    @"sponsored", @"upsell", @"campaign", @"promoted", @"premium-upsell", @"billboard", @"interstitial", @"marquee",
    @"leavebehind", @"leave-behind", @"displayad", @"display-ad", @"fullbleed", @"full-bleed", @"leaderboard",
    @"advertisement", @"sponsor", @"native-ad", @"mobile-ads", @"on-surface", @"onsurface", @"search-ad", @"home-ad",
    @"sponsored-content", @"sponsored-ad", @"ad-card", @"native-ad-home-shelf", @"sponsored-shelf", @"sponsored-row",
    @"ad-shelf", @"ad-row", @"sponsored-item", @"ad-item", @"upgrade-component", @"mobile-display-ad-card",
    @"mobile-ads-display-ad-element",
};
static NSString *const intentWords[] = {@"premium", @"upgrade", @"offer", @"marketing", @"promo", @"promotion", @"subscribe", @"subscription"};
static NSString *const surfaceWords[] = {@"banner", @"card", @"popup", @"pop-up", @"sheet", @"overlay", @"component", @"message"};
static NSString *const sellingWords[] = {
    @"premium", @"upgrade", @"subscribe", @"subscription", @"listening without limits", @"unlimited skips",
    @"play the songs you love", @"go premium", @"like listening", @"free account", @"ad-free", @"ad free", @"try free",
    @"get premium", @"start premium", @"upsell", @"paywall", @"free tier", @"limited listening", @"předplatn", @"bez reklam",
};

#define SG_COUNT(list) (sizeof(list) / sizeof(list[0]))

static BOOL containsAny(NSString *text, NSString *const words[], size_t count) {
    for (size_t i = 0; i < count; i++) {
        if ([text containsString:words[i]]) return YES;
    }
    return NO;
}

static BOOL adWord(NSString *text) {
    if (![text isKindOfClass:NSString.class]) return NO;
    text = text.lowercaseString;
    if (SGFlag(SGKeyHideAds, YES) && containsAny(text, adWords, SG_COUNT(adWords))) return YES;
    if (SGFlag(SGKeyHideUpsells, YES) && containsAny(text, intentWords, SG_COUNT(intentWords))
        && containsAny(text, surfaceWords, SG_COUNT(surfaceWords))) return YES;
    return NO;
}

static BOOL anyAdKey(NSDictionary *dictionary) {
    if (![dictionary isKindOfClass:NSDictionary.class]) return NO;
    for (NSString *key in dictionary) {
        if (adWord(key)) return YES;
    }
    return NO;
}

BOOL SGAdBlockIsAdComponent(NSDictionary *component) {
    if (![component isKindOfClass:NSDictionary.class]) return NO;
    id kind = component[@"component"];
    if ([kind isKindOfClass:NSDictionary.class]) {
        NSString *namespace = kind[@"namespace"], *name = kind[@"name"];
        if (adWord(namespace) || adWord(name) || adWord([NSString stringWithFormat:@"%@:%@", namespace ?: @"", name ?: @""])) return YES;
    } else if (adWord(kind)) {
        return YES;
    }
    if (adWord(component[@"id"]) || adWord(component[@"type"])) return YES;
    NSDictionary *metadata = component[@"metadata"];
    if ([metadata isKindOfClass:NSDictionary.class]) {
        for (NSString *key in @[@"ad", @"is_ad", @"is_sponsored"]) {
            if ([metadata[key] respondsToSelector:@selector(boolValue)] && [metadata[key] boolValue]) return YES;
        }
    }
    if (anyAdKey(metadata) || anyAdKey(component[@"custom"])) return YES;
    NSDictionary *logging = component[@"logging"];
    return [logging isKindOfClass:NSDictionary.class] && (adWord(logging[@"type"]) || anyAdKey(logging));
}

BOOL SGAdBlockIsSellingText(NSString *text) {
    if (![text isKindOfClass:NSString.class]) return NO;
    return containsAny(text.lowercaseString, sellingWords, SG_COUNT(sellingWords));
}

NSArray *SGAdBlockFilteredComponents(NSArray *components, NSUInteger *checked, NSUInteger *stopped) {
    if (![components isKindOfClass:NSArray.class]) return components ?: @[];
    NSMutableArray *kept = [NSMutableArray array];
    for (id item in components) {
        if (![item isKindOfClass:NSDictionary.class]) {
            [kept addObject:item];
            continue;
        }
        if (checked) (*checked)++;
        if (SGAdBlockIsAdComponent(item)) {
            if (stopped) (*stopped)++;
            SGLog(@"dropped page component %@", item[@"id"] ?: item[@"component"]);
            continue;
        }
        NSMutableDictionary *copy = [item mutableCopy];
        for (NSString *key in @[@"children", @"rows", @"body"]) {
            if ([copy[key] isKindOfClass:NSArray.class]) copy[key] = SGAdBlockFilteredComponents(copy[key], checked, stopped);
        }
        [kept addObject:copy];
    }
    return kept;
}

NSDictionary *SGAdBlockFilteredPage(NSDictionary *page, NSUInteger *checked, NSUInteger *stopped) {
    if (![page isKindOfClass:NSDictionary.class]) return page;
    NSMutableDictionary *copy = [page mutableCopy];
    for (NSString *key in @[@"body", @"overlays", @"sections"]) {
        if ([copy[key] isKindOfClass:NSArray.class]) copy[key] = SGAdBlockFilteredComponents(copy[key], checked, stopped);
    }
    id header = copy[@"header"];
    if ([header isKindOfClass:NSDictionary.class]) {
        if (SGAdBlockIsAdComponent(header)) {
            if (checked) (*checked)++;
            if (stopped) (*stopped)++;
            [copy removeObjectForKey:@"header"];
        } else {
            NSMutableDictionary *headerCopy = [header mutableCopy];
            if ([headerCopy[@"children"] isKindOfClass:NSArray.class]) {
                headerCopy[@"children"] = SGAdBlockFilteredComponents(headerCopy[@"children"], checked, stopped);
            }
            copy[@"header"] = headerCopy;
        }
    }
    return copy;
}

#pragma mark - feed protobuf filtering

static BOOL containsBytes(NSData *data, const char *needle) {
    const uint8_t *bytes = data.bytes;
    size_t length = data.length, n = strlen(needle);
    for (size_t i = 0; i + n <= length; i++) {
        size_t k = 0;
        while (k < n && tolower(bytes[i + k]) == needle[k]) k++;
        if (k == n) return YES;
    }
    return NO;
}

static BOOL containsAnyBytes(NSData *data, const char *const markers[], size_t count) {
    for (size_t i = 0; i < count; i++) {
        if (containsBytes(data, markers[i])) return YES;
    }
    return NO;
}

static const char *const feedHardMarkers[] = {
    "spotify:ad:", "ad-formats", "advertisement", "brand-ad", "sponsored", "marquee", "promoted", "home-ads",
    "adsproduct", "leavebehind", "leave-behind", "premium-upsell", "premium_upsell", "premiumupsell", "referralsupsellcard",
};
static const char *const feedIntentMarkers[] = {
    "upsell", "upgrade", "subscribe", "premium", "promo", "promotion", "marketing", "offer",
};
static const char *const feedSurfaceMarkers[] = {
    "banner", "card", "popup", "pop-up", "sheet", "interstitial", "promotion", "promo",
};
static const char *const feedKeepMarkers[] = {"filter", "chip", "pillar", "browse:chips"};

static BOOL feedSectionIsAd(NSData *section) {
    if (containsAnyBytes(section, feedHardMarkers, SG_COUNT(feedHardMarkers))) return YES;
    if (containsAnyBytes(section, feedKeepMarkers, SG_COUNT(feedKeepMarkers))) return NO;
    if (!SGFlag(SGKeyHideUpsells, YES)) return NO;
    return containsAnyBytes(section, feedIntentMarkers, SG_COUNT(feedIntentMarkers))
        && containsAnyBytes(section, feedSurfaceMarkers, SG_COUNT(feedSurfaceMarkers));
}

NSData *SGAdBlockFilterFeed(NSData *body, NSUInteger *sections, NSUInteger *dropped) {
    if (sections) *sections = 0;
    if (dropped) *dropped = 0;
    if (![body isKindOfClass:NSData.class] || !body.length) return nil;
    NSMutableArray<SGPBField *> *outer = SGPBParse(body);
    SGPBField *container = outer.firstObject;
    if (!container || container.number != 1 || container.wire != 2) return nil;
    NSMutableArray<SGPBField *> *inner = SGPBParse(container.payload);
    if (!inner) return nil;
    NSMutableArray<SGPBField *> *kept = [NSMutableArray array];
    NSUInteger total = 0, removed = 0;
    for (SGPBField *section in inner) {
        if (section.number != 1 || section.wire != 2) return nil;
        total++;
        if (feedSectionIsAd(section.payload)) removed++;
        else [kept addObject:section];
    }
    if (sections) *sections = total;
    if (dropped) *dropped = removed;
    if (!removed) return nil;
    container.payload = SGPBSerialize(kept);
    SGLog(@"dropped %lu of %lu feed sections", (unsigned long)removed, (unsigned long)total);
    return SGPBSerialize(outer);
}

#pragma mark - counters

static NSString *const kAdCounts = @"spotifyglass.adblock.counts";
static NSString *const counterLabels[] = {
    @"Ad services", @"Upsell services", @"Popups", @"Page components", @"Feed sections", @"Requests",
};
static NSMutableDictionary<NSString *, NSNumber *> *sg_adCounts;
static BOOL sg_adCountsUnsaved;

static id countLock(void) {
    static id lock;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ lock = [NSObject new]; });
    return lock;
}

static NSString *checkedKey(NSString *label) {
    return [label stringByAppendingString:@" checked"];
}

static BOOL countsChecks(NSString *label) {
    return [@[@"Popups", @"Page components", @"Feed sections", @"Requests"] containsObject:label];
}

static NSMutableDictionary<NSString *, NSNumber *> *countsLocked(void) {
    if (!sg_adCounts) {
        sg_adCounts = [[NSUserDefaults.standardUserDefaults dictionaryForKey:kAdCounts] mutableCopy] ?: [NSMutableDictionary dictionary];
        NSMutableSet<NSString *> *valid = [NSMutableSet set];
        for (size_t i = 0; i < SG_COUNT(counterLabels); i++) {
            [valid addObject:counterLabels[i]];
            if (countsChecks(counterLabels[i])) [valid addObject:checkedKey(counterLabels[i])];
        }
        for (NSString *key in sg_adCounts.allKeys) {
            if (![valid containsObject:key]) sg_adCounts[key] = nil;
        }
    }
    return sg_adCounts;
}

static BOOL knownLabel(NSString *label) {
    return [SGAdBlockLabels() containsObject:label];
}

void SGAdBlockCountOne(NSString *label) {
    if (!knownLabel(label)) return;
    @synchronized(countLock()) {
        NSMutableDictionary<NSString *, NSNumber *> *counts = countsLocked();
        counts[label] = @(counts[label].unsignedIntegerValue + 1);
        // Counts can arrive on network threads; keep them in memory and write them when Spotify leaves.
        sg_adCountsUnsaved = YES;
    }
}

void SGAdBlockSawOne(NSString *label) {
    if (!knownLabel(label)) return;
    @synchronized(countLock()) {
        NSMutableDictionary<NSString *, NSNumber *> *counts = countsLocked();
        NSString *key = checkedKey(label);
        counts[key] = @(counts[key].unsignedIntegerValue + 1);
        sg_adCountsUnsaved = YES;
    }
}

NSUInteger SGAdBlockChecked(NSString *label) {
    if (!label || !countsChecks(label)) return NSNotFound;
    @synchronized(countLock()) {
        return countsLocked()[checkedKey(label)].unsignedIntegerValue;
    }
}

NSArray<NSString *> *SGAdBlockLabels(void) {
    return [NSArray arrayWithObjects:counterLabels count:SG_COUNT(counterLabels)];
}

NSUInteger SGAdBlockCount(NSString *label) {
    @synchronized(countLock()) {
        NSDictionary<NSString *, NSNumber *> *counts = countsLocked();
        if (label) return counts[label].unsignedIntegerValue;
        NSUInteger total = 0;
        for (NSString *each in SGAdBlockLabels()) total += counts[each].unsignedIntegerValue;
        return total;
    }
}

void SGResetAdBlock(void) {
    @synchronized(countLock()) {
        sg_adCounts = [NSMutableDictionary dictionary];
        sg_adCountsUnsaved = NO;
        [NSUserDefaults.standardUserDefaults removeObjectForKey:kAdCounts];
    }
}

__attribute__((constructor)) static void saveAdCountsOnLeaving(void) {
    [NSNotificationCenter.defaultCenter addObserverForName:UIApplicationWillResignActiveNotification object:nil queue:nil
                                                usingBlock:^(__unused NSNotification *note) {
        @synchronized(countLock()) {
            if (!sg_adCountsUnsaved) return;
            [NSUserDefaults.standardUserDefaults setObject:countsLocked() forKey:kAdCounts];
            sg_adCountsUnsaved = NO;
        }
    }];
}
