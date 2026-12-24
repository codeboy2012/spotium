// Host checks for the Phase 7 Foundation-only helpers: AI flag mapping, Spotify version support,
// per-output preset tables and per-output lyrics delay. Compiled by test_phase7.py with the
// production .m files; exits non-zero when a check fails.
#import <Foundation/Foundation.h>
#import "Shared/AIContent/AIContentCore.h"
#import "Core/SGSpotifySupport.h"
#import "Shared/AudioEffects/AudioEffectsOutputsCore.h"
#import "Shared/Lyrics/LyricsDelayCore.h"

static int failures = 0;
#define CHECK(cond, ...) do { if (cond) printf("ok    "); else { printf("FAIL  "); failures++; } printf(__VA_ARGS__); printf("\n"); } while (0)

static void checkAI(void) {
    NSArray<NSString *> *all = SGAIContentAllFlags();
    CHECK(all.count == 6, "six AI flags");
    for (NSString *flag in @[@"ios-creator-impl.is_ai_persona_badge_enabled",
                             @"ios-creator-impl.is_ai_attribution_enabled",
                             @"ios-feature-search.ai_persona_badge_enabled",
                             @"ios-listuxplatformconsumers-defaultrowslotplugins.ai_persona_badge_enabled",
                             @"ios-creator-impl.is_likely_ai_persona_badge_enabled",
                             @"ios-feature-search.likely_ai_persona_badge_enabled"]) {
        CHECK([all containsObject:flag], "flag pct-encoded name listed: %s", flag.UTF8String);
    }
    CHECK(SGAIContentFlagsFor(NO, NO).count == 0, "badge off, likely off: no flags forced");
    CHECK(SGAIContentFlagsFor(NO, YES).count == 0, "likely without badge: no flags forced");
    NSDictionary<NSString *, NSNumber *> *badge = SGAIContentFlagsFor(YES, NO);
    CHECK(badge.count == 4, "badge on: four badge flags forced");
    NSDictionary<NSString *, NSNumber *> *both = SGAIContentFlagsFor(YES, YES);
    CHECK(both.count == 6, "badge and likely on: six flags forced");
    BOOL allOn = YES;
    for (NSString *key in both) allOn = allOn && [both[key] boolValue];
    CHECK(allOn, "every forced AI flag is YES");
    CHECK(badge[@"ios-feature-search.likely_ai_persona_badge_enabled"] == nil, "likely flags stay off without likely");
    CHECK(both[@"ios-feature-search.likely_ai_persona_badge_enabled"] != nil, "likely flag forced when likely is on");
}

static void checkSupport(void) {
    CHECK(SGSpotiumSpotifySupportForVersion(@"9.2.4") == SGSpotifySupportSupported, "9.2.4 is the supported target");
    CHECK(SGSpotiumSpotifySupportForVersion(@"9.1.90") == SGSpotifySupportLikely, "9.1.90 is likely only");
    CHECK(SGSpotiumSpotifySupportForVersion(@"9.2.8") == SGSpotifySupportUnsupported, "9.2.8 is unsupported (fail-closed)");
    CHECK(SGSpotiumSpotifySupportForVersion(@"9.1.78") == SGSpotifySupportUnsupported, "unknown 9.1.x is unsupported");
    CHECK(SGSpotiumSpotifySupportForVersion(@"9.2.40") == SGSpotifySupportUnsupported, "no numeric range fallback");
    CHECK(SGSpotiumSpotifySupportForVersion(nil) == SGSpotifySupportUnknown, "nil version is unknown");
    CHECK(SGSpotiumSpotifySupportForVersion(@"") == SGSpotifySupportUnknown, "empty version is unknown");
    CHECK(SGSpotiumSupportedSpotifyVersions().count == 1, "one primary target version");
}

static void checkOutputPresetTable(void) {
    NSDictionary *raw = @{
        @"airpods": @{@"name": @"AirPods Pro", @"preset": @"Bass boost"},
        @"broken": @{@"name": @"No preset"},
        @"scalar": @"not a dictionary",
        @"empty": @{@"name": @"Empty", @"preset": @""},
    };
    NSDictionary *table = SGDSPOutputPresetTableFrom(raw);
    CHECK(table.count == 1 && [table[@"airpods"][@"preset"] isEqualToString:@"Bass boost"], "malformed entries dropped");
    CHECK(SGDSPOutputPresetTableFrom(nil).count == 0 && SGDSPOutputPresetTableFrom(@[]).count == 0, "non-dictionary table is empty");
    NSDictionary *t1 = SGDSPOutputPresetTableBySetting(table, @"carplay", @"CarPlay", @"Vocal");
    CHECK(t1.count == 2 && [t1[@"carplay"][@"name"] isEqualToString:@"CarPlay"] &&
          [t1[@"carplay"][@"preset"] isEqualToString:@"Vocal"], "remembering adds an output");
    NSDictionary *t2 = SGDSPOutputPresetTableBySetting(t1, @"airpods", nil, nil);
    CHECK(t2.count == 1 && t2[@"airpods"] == nil, "empty preset forgets an output");
    NSDictionary *t3 = SGDSPOutputPresetTableBySetting(t2, @"carplay", @"Car", @"Bass boost");
    CHECK([t3[@"carplay"][@"name"] isEqualToString:@"Car"] && [t3[@"carplay"][@"preset"] isEqualToString:@"Bass boost"],
          "remembering again replaces the entry");
    CHECK(table.count == 1 && t1.count == 2, "setting returns a new table without changing the input");
    NSDictionary *noName = SGDSPOutputPresetTableBySetting(@{}, @"speaker", nil, @"Vocal");
    CHECK([noName[@"speaker"][@"name"] isEqualToString:@"speaker"], "a missing name falls back to the UID");
    CHECK([SGKeyDSPOutputPresets isEqualToString:@"spotifyglass.audioOutputPresets"], "output presets are outside the dsp. prefix");
    CHECK(![SGKeyDSPOutputPresets hasPrefix:@"spotifyglass.dsp."], "user presets never capture per-output preset choices");
}

static void checkLyricsDelay(void) {
    NSDictionary *delays = @{@"airpods": @150, @"bad": @"x"};
    CHECK(SGLyricsDelayForOutput(YES, @"airpods", delays, 25) == 150, "per-output delay used for its own output");
    CHECK(SGLyricsDelayForOutput(YES, @"other", delays, 25) == 25, "another output falls back to the global delay");
    CHECK(SGLyricsDelayForOutput(NO, @"airpods", delays, 25) == 25, "per-output off uses the global delay");
    CHECK(SGLyricsDelayForOutput(YES, @"bad", delays, 25) == 25, "malformed stored delay falls back");
    CHECK(SGLyricsDelayForOutput(YES, @"", delays, 25) == 25, "no output falls back");
    CHECK(SGLyricsDelayForOutput(YES, @"airpods", nil, 25) == 25, "no map falls back");
    CHECK(SGLyricsDelayForOutput(YES, @"other", delays, 5000) == 1000, "global delay is clamped to 0..1000 ms");
    CHECK(SGLyricsDelayForOutput(YES, @"airpods", @{@"airpods": @(-10)}, 25) == 0, "stored delay is clamped to 0..1000 ms");
    NSDictionary *set = SGLyricsDelaysSetting(delays, @"carplay", 5000);
    CHECK([set[@"carplay"] integerValue] == 1000 && [set[@"airpods"] integerValue] == 150 && set[@"bad"] == nil,
          "setting clamps the new output and keeps valid entries only");
    CHECK([SGLyricsDelaysSetting(delays, @"airpods", -5)[@"airpods"] integerValue] == 0, "negative set clamps to zero");
    CHECK([SGLyricsDelaysSetting(nil, @"x", 200) count] == 1, "setting into an empty map makes a map");
    CHECK([SGLyricsDelaysSetting(delays, @"", 200) count] == 1, "empty UID leaves the map unchanged");
    CHECK([SGKeyLyricsDelayByOutput isEqualToString:@"spotifyglass.lyrics.output"], "output delay map uses the evidence key");
    CHECK([SGKeyLyricsDelayPerOutput isEqualToString:@"spotifyglass.lyricsDelayPerOutput"], "per-output option has its own key");
}

int main(void) {
    @autoreleasepool {
        checkAI();
        checkSupport();
        checkOutputPresetTable();
        checkLyricsDelay();
        printf(failures ? "\n%d FAILED\n" : "\nall passed\n", failures);
        return failures ? 1 : 0;
    }
}
