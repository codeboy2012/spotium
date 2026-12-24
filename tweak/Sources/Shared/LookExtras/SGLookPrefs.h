// Phase 13 look preferences and the pure helpers behind them. Foundation only, so the Mac
// harness compiles this file as the tweak does. Every key starts with "spotifyglass." so Reset all
// settings and the settings backup sweep it.
#import <Foundation/Foundation.h>

#pragma mark - accent (CH-AC-02)

// Automatic accent: take the accent from the now playing cover's dominant colour (redesign; applies
// after a restart). Requires SGRAccent.h's SGRKeyAccent to hold the computed colour.
#define SGKeyAccentAuto @"spotifyglass.redesign.accent.auto"

#pragma mark - lyrics (CH-AC-13, CH-LS-01, CH-LS-03, CH-LS-04)

// 0 = Default, 1 = Pillars, 2 = Neon.
#define SGKeyLyricsStyle @"spotifyglass.lyrics.style"
// 0 = Word by word (sweep words the source timed), 1 = Simulate words (estimate every line), 2 = Line by line.
#define SGKeyLyricsWordTiming @"spotifyglass.lyrics.wordTiming"
// 0 = Lyrics largest, 1 = Translation largest, 2 = Pronunciation largest.
#define SGKeyLyricsLargestLine @"spotifyglass.lyrics.largestLine"
// Japanese readings over kanji (default YES).
#define SGKeyLyricsFurigana @"spotifyglass.lyrics.furigana"
// Aliases of the live redesign lyric keys (SGRKeyLyricsTranslation / SGRKeyLyricsPronunciation in
// Redesigned/Lyrics/LyricsText.h). They keep the old Phase 13 names pointing at the one stored key.
#define SGKeyLyricsTranslationOn @"spotifyglass.redesign.lyricsTranslation"
#define SGKeyLyricsPronunciationOn @"spotifyglass.redesign.lyricsPronunciation"

#pragma mark - lock-screen lyrics (CH-LS-06)

// Split lines longer than the lock screen's artist row fits (default YES), and the pause in seconds before
// the artist comes back between lines (default 4).
#define SGKeyLockScreenLyricsSplit @"spotifyglass.lockScreenLyrics.splitLines"
#define SGKeyLockScreenLyricsGap @"spotifyglass.lockScreenLyrics.breakSeconds"

#pragma mark - Home, Search, Library (CH-MI-08, CH-MI-09, CH-MI-10)

#define SGKeyHomeShortcuts @"spotifyglass.redesign.home.shortcuts"
#define SGKeyHomeDJ @"spotifyglass.redesign.home.dj"
#define SGKeyHomeShelves @"spotifyglass.redesign.home.shelves"
#define SGKeySearchCards @"spotifyglass.redesign.search.cards"
#define SGKeySearchGlass @"spotifyglass.redesign.search.glassCards"
#define SGKeyLibraryChips @"spotifyglass.redesign.library.filterChips"
#define SGKeyLibraryRoundArt @"spotifyglass.redesign.library.roundArtwork"
#define SGKeyLibraryHairlines @"spotifyglass.redesign.library.hairlines"

#pragma mark - tab bar and mini player (CH-MI-06)

#define SGKeyTabBarFade @"spotifyglass.redesign.tabBar.fade"
#define SGKeyTabBarAppleIcons @"spotifyglass.redesign.tabBar.appleIcons"
// Hide the labels under the tab bar icons (the redesign's navbar key, shared with Workshop).
#define SGKeyTabBarIconsOnly @"spotifyglass.redesign.navbar.hideLabels"
#define SGKeyMiniArtist @"spotifyglass.redesign.miniPlayer.artistUnderTitle"
#define SGKeyMiniSquareCover @"spotifyglass.redesign.miniPlayer.squareCover"
// 0 = Play and next, 1 = Play only.
#define SGKeyMiniControls @"spotifyglass.redesign.miniPlayer.controls"

#pragma mark - lyrics timing helpers

typedef NS_ENUM(NSInteger, SGLookWordTiming) {
    SGLookWordTimingWords = 0,
    SGLookWordTimingEstimate = 1,
    SGLookWordTimingLines = 2,
};

NSInteger SGLookNormalizedWordTiming(NSInteger value);
// Whether a line should be swept word by word when the source timed it only by the line.
BOOL SGLookSimulatesWords(NSInteger timing, BOOL legacySimulate);
// Whether the words of a line are swept at all (Line by line turns every sweep off).
BOOL SGLookSweepsWords(NSInteger timing);
// The order re-arranged so `largestLine` (0 Lyrics, 1 Translation, 2 Pronunciation) is first, when it is
// in the list; an unknown choice or a text that is not shown leaves the order alone.
NSArray<NSNumber *> *SGLookOrderWithLargest(NSArray<NSNumber *> *order, NSInteger largestLine, NSInteger lyricsValue, NSInteger translationValue, NSInteger pronunciationValue);

#pragma mark - listening stats helpers (CH-DA-04)

typedef NS_ENUM(NSInteger, SGLookStatsPeriod) {
    SGLookStatsWeek = 0,
    SGLookStatsMonth,
    SGLookStatsYear,
    SGLookStatsAll,
};

NSString *SGLookStatsPeriodName(SGLookStatsPeriod period);
// Local-calendar start of the period, at or before `now` (Unix seconds); 0 for All.
int64_t SGLookStatsPeriodStart(SGLookStatsPeriod period, int64_t now);
// "This week so far", "This month so far", "This year so far", or "All time".
NSString *SGLookStatsPeriodHeading(SGLookStatsPeriod period);
NSString *SGLookDurationText(int64_t ms);
NSString *SGLookPlaysText(NSUInteger plays);

#pragma mark - sleep timer helpers (CH-MP-13)

// The quick presets Look offers: 15, 30 and 60 minutes.
NSArray<NSNumber *> *SGLookSleepPresetMinutes(void);
NSArray<NSString *> *SGLookSleepPresetNames(void);
NSInteger SGLookSleepPresetMinutesFor(NSInteger index);
// "Off", "15 min", "End of track", "End of album", or the time left for an at-time timer.
NSString *SGLookSleepTimerSummary(NSInteger mode, NSTimeInterval secondsLeft);
