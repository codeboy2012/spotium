// Phase 14 host checks for the Phase 13/14 preference layer (Foundation only, no UIKit).
// Covers the lyric-key aliases added in Phase 14 and the pure helpers the feature pages use.
#import <Foundation/Foundation.h>
#import "../../tweak/Sources/Shared/LookExtras/SGLookPrefs.h"
#import "../../tweak/Sources/Shared/Player/SleepTimer.h"

static int failures = 0;
static int checks = 0;

#define CHECK(cond, what) do { \
    checks++; \
    if (!(cond)) { failures++; fprintf(stderr, "FAIL %s:%d: %s\n", __FILE__, __LINE__, what); } \
} while (0)

int main(void) {
    @autoreleasepool {
        // Alias keys point at the live redesign lyric preferences instead of a second stored key.
        CHECK([SGKeyLyricsTranslationOn isEqualToString:@"spotifyglass.redesign.lyricsTranslation"],
              "translation alias matches the live redesign key");
        CHECK([SGKeyLyricsPronunciationOn isEqualToString:@"spotifyglass.redesign.lyricsPronunciation"],
              "pronunciation alias matches the live redesign key");
        CHECK(![SGKeyLyricsTranslationOn isEqualToString:SGKeyLyricsPronunciationOn],
              "translation and pronunciation aliases are distinct");

        NSArray<NSString *> *keys = @[
            SGKeyAccentAuto, SGKeyLyricsStyle, SGKeyLyricsWordTiming, SGKeyLyricsLargestLine,
            SGKeyLyricsFurigana, SGKeyLyricsTranslationOn, SGKeyLyricsPronunciationOn,
            SGKeyLockScreenLyricsSplit, SGKeyLockScreenLyricsGap,
            SGKeyHomeShortcuts, SGKeyHomeDJ, SGKeyHomeShelves, SGKeySearchCards, SGKeySearchGlass,
            SGKeyLibraryChips, SGKeyLibraryRoundArt, SGKeyLibraryHairlines,
            SGKeyTabBarFade, SGKeyTabBarAppleIcons, SGKeyMiniArtist, SGKeyMiniSquareCover, SGKeyMiniControls,
        ];
        CHECK([NSSet setWithArray:keys].count == keys.count, "all Phase 13/14 keys are unique");
        for (NSString *key in keys) {
            CHECK([key hasPrefix:@"spotifyglass."], "key uses the spotifyglass namespace");
        }
        CHECK(![SGKeyLyricsTranslationOn isEqualToString:@"spotifyglass.lyrics.translationOn"],
              "old unused translation key is not stored");
        CHECK(![SGKeyLyricsPronunciationOn isEqualToString:@"spotifyglass.lyrics.pronunciationOn"],
              "old unused pronunciation key is not stored");

        // Word timing helpers accept every valid choice and fail safe on out-of-range values.
        for (NSInteger choice = 0; choice <= 2; choice++) {
            CHECK(SGLookNormalizedWordTiming(choice) == choice, "valid word timing choice is preserved");
        }
        CHECK(SGLookNormalizedWordTiming(-42) == SGLookWordTimingWords, "negative timing falls back");
        CHECK(SGLookNormalizedWordTiming(42) == SGLookWordTimingWords, "large timing falls back");
        CHECK(SGLookSimulatesWords(SGLookWordTimingEstimate, NO), "estimate simulates without legacy flag");
        CHECK(!SGLookSimulatesWords(SGLookWordTimingLines, YES), "line timing overrides legacy flag");
        CHECK(SGLookSweepsWords(SGLookWordTimingWords), "word timing sweeps");
        CHECK(!SGLookSweepsWords(SGLookWordTimingLines), "line timing does not sweep");

        // Largest-line ordering: moves only when the chosen text is present and shown.
        NSArray<NSNumber *> *order = @[@0, @1, @2];
        CHECK([SGLookOrderWithLargest(order, 2, 0, 1, 2) isEqualToArray:(@[@2, @0, @1])], "pronunciation largest moves first");
        CHECK([SGLookOrderWithLargest(order, 1, 0, 0, 2) isEqualToArray:order], "hidden translation leaves order");
        CHECK([SGLookOrderWithLargest(@[], 1, 0, 1, 2) isEqualToArray:@[]], "empty order stays empty");

        // Sleep timer helpers (quick timers and status text).
        CHECK([SGLookSleepPresetMinutes() isEqualToArray:(@[@15, @30, @60])], "three quick timer presets");
        CHECK(SGLookSleepPresetMinutesFor(0) == 15 && SGLookSleepPresetMinutesFor(1) == 30 && SGLookSleepPresetMinutesFor(2) == 60,
              "preset minutes map to 15/30/60");
        CHECK(SGLookSleepPresetMinutesFor(-5) == 30 && SGLookSleepPresetMinutesFor(99) == 30, "invalid preset falls back to 30");
        CHECK([SGLookSleepTimerSummary(SGSleepTimerAtTime, 900) isEqualToString:@"15 min left"], "quarter-hour timer summary");
        CHECK([SGLookSleepTimerSummary(SGSleepTimerAtTime, 0) isEqualToString:@"Ending now"], "zero timer ends now");
        CHECK([SGLookSleepTimerSummary(SGSleepTimerEndOfTrack, 0) isEqualToString:@"End of track"], "end-of-track summary");
        CHECK([SGLookSleepTimerSummary(SGSleepTimerEndOfAlbum, 0) isEqualToString:@"End of album"], "end-of-album summary");
        CHECK([SGLookSleepTimerSummary(SGSleepTimerOff, 500) isEqualToString:@"Off"], "off mode ignores seconds");

        // Formatting helpers.
        CHECK([SGLookDurationText(0) isEqualToString:@"0 min"], "zero duration");
        CHECK([SGLookDurationText(3600000) isEqualToString:@"1 h 0 min"], "whole hour");
        CHECK([SGLookPlaysText(0) isEqualToString:@"0 plays"] && [SGLookPlaysText(1) isEqualToString:@"1 play"]
              && [SGLookPlaysText(2) isEqualToString:@"2 plays"], "play count pluralisation");
    }
    printf("phase14 pure helper checks: %d checks, %d failures\n", checks, failures);
    return failures ? 1 : 0;
}
