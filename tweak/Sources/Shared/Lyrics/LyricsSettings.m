// The Lyrics page's parts; App/Pages.m assembles the page.
#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import "Lyrics.h"
#import "LyricsDelayCore.h"
#import "Shared/LockScreenLyrics/LockScreenLyrics.h"
#import "Shared/LyricsSources/LyricsSources.h"
#import "Shared/LyricsSources/LocalLyrics.h"

SGModSection *SGLyricsSourcesSection(BOOL namingSource) {
    SGModRow *sources = SGPageRow(@"Sources", ^UIViewController *{ return SGLyricsSourcesPage(); });
    sources.value = ^NSString *{
        NSMutableArray<NSString *> *names = [NSMutableArray array];
        for (NSString *key in SGLyricsOrder()) [names addObject:SGLyricsProviderFor(key).name];
        return names.count ? [names componentsJoinedByString:@", "] : @"Off";
    };
    SGModRow *imported = SGPageRow(@"Imported LRC files", ^UIViewController *{ return SGImportedLRCPage(); });
    imported.value = ^NSString *{
        NSUInteger count = SGImportedLRCFiles().count;
        return count ? @(count).stringValue : @"None";
    };
    NSMutableArray<SGModRow *> *rows = [NSMutableArray arrayWithObjects:sources, imported, nil];
    SGModRow *keyRow = SGSpicyLyricsKeyRow();
    if (keyRow) [rows addObject:keyRow];
    [rows addObject:SGOptionRow(@"Lyrics for every track", @"Even where Spotify has none", SGKeyLyricsAllTracks)];
    if (namingSource) [rows addObject:SGOptionRow(@"Show source", nil, SGKeyLyricsCredit)];
    return SGSection(@"Sources", rows);
}

SGModRow *SGLockScreenLyricsRow(void) {
    SGModRow *row = SGOptionRow(@"Lock screen lyrics", @"Current line in place of the artist", SGKeyLockScreenLyrics);
    row.noRestart = YES;
    row.changed = ^(BOOL on) { SGLockScreenLyricsSettingsChanged(); };
    return row;
}

SGModRow *SGLyricsTranslationLanguageRow(void) {
    SGModRow *row = SGChoiceRow(@"Translation language", nil, SGKeyLyricsTranslationLanguage, SGLyricsTranslationLanguageNames(), 0);
    row.choiceFooter = @"Used when the lyrics come with translations. Any shows the first.";
    return row;
}

// Only the redesign's lyrics view sweeps words.
SGModRow *SGLyricsWordTimingRow(void) {
    return SGOptionRow(@"Simulate word timing", nil, SGKeyLyricsSimulateWords);
}

// Only the redesign's lyrics view draws it; open views reload when it changes.
SGModRow *SGLyricsRomanisedRow(void) {
    SGModRow *row = SGOptionRow(@"Romanized lyrics", @"Lines in other scripts, again in Latin letters", SGKeyLyricsRomanised);
    row.noRestart = YES;
    row.changed = ^(BOOL on) {
        [NSNotificationCenter.defaultCenter postNotificationName:SGLyricsRomanisedDidChangeNotification object:nil];
    };
    return row;
}

// Read wherever lines are timed, so it applies as the slider moves. With per-output delay on,
// the slider reads and writes the delay of the audio output playing now.
SGModRow *SGLyricsDelayRow(void) {
    return SGSliderRow(@"Delay", @"Shows the lyrics later than the music", 0, 1000, 25,
                       ^double { return SGKaraokeDelayMs(); },
                       ^(double value) { SGKaraokeSetDelayMs((NSInteger)lround(value)); },
                       ^NSString *(double value) { return [NSString stringWithFormat:@"%ld ms", lround(value)]; });
}

SGModRow *SGLyricsDelayPerOutputRow(void) {
    SGModRow *row = SGOptionRow(@"Delay per output", @"Each audio output keeps its own delay", SGKeyLyricsDelayPerOutput);
    row.noRestart = YES;   // SGKaraokeDelayMs reads it on every tick.
    return row;
}
