// Phase 13 feature pages, App layer so one page can read and write the keys of both looks and of
// Shared. They use Settings/SGLook's primitives (pure black, rounded cards, uppercase section
// labels, preview cards, pills, swatch grid, choice cards).
#import "Core/SGCore.h"
#import "Settings/SGLook.h"
#import "Settings/SGModPage.h"
#import "Settings/SGPageStyle.h"
#import "LookPages.h"
#import "App/About/About.h"
#import "App/About/UpdateChannel.h"
#import "App/About/UpdateParser.h"
#import "Shared/LookExtras/SGLookPrefs.h"
#import "Shared/Localization/SGLocalization.h"
#import "Shared/ListeningStats/ListeningStats.h"
#import "Shared/ListeningStats/SGPlayLog.h"
#import "Shared/Player/SleepTimer.h"
#import "Shared/Haptics/Haptics.h"
#import "Shared/AIContent/AIContent.h"
#import "Shared/AIContent/AIContentCore.h"
#import "Shared/Lyrics/Lyrics.h"
#import "Shared/LyricsSources/LyricsSources.h"
#import "Shared/LockScreenLyrics/LockScreenLyrics.h"
#import "Shared/LyricsTranslation/LyricsTranslation.h"
#import "Shared/LyricsMeanings/Meanings.h"
#import "Native/Appearance/Appearance.h"
#import "Redesigned/Kit/SGRAccent.h"
#import "Redesigned/Kit/SGRBridges.h"
#import "Redesigned/Kit/SGRPalette.h"
#import "Redesigned/Lyrics/LyricsText.h"
#import "Redesigned/Navbar/Navbar.h"

#pragma mark - shared values

static NSString *accentKey(void) { return SGRedesignedUIStored() ? SGRKeyAccent : SGKeyAccent; }
static NSInteger accentRGB(void) { return SGInt(accentKey(), SGRedesignedUIStored() ? 0xFF375F : -1); }
static NSArray<NSNumber *> *accentPresets(void) {
    // The reference rows five colours: rose-red (the default), pink, green, purple and blue, plus
    // amber for Spotify's orange states. Kept to one row of swatches on a 6.1-inch screen.
    return @[@0xFF375F, @0xFF3B5C, @0x37F200, @0xBF5AF2, @0x0A84FF, @0xFF9F0A];
}
static void setAccent(NSInteger rgb) {
    SGSetInt(accentKey(), rgb);
    SGSetEnabled(SGKeyAccentAuto, NO);
}

NSArray *SGLookAppearanceExtraRows(void) {
    SGModRow *glass = SGPageRow(@"Liquid Glass", ^UIViewController *{ return SGLookGlassPage(); });
    glass.value = ^NSString *{ return SGLiquidGlassAvailable() ? @"On" : @"Fallback"; };
    SGModRow *checks = SGPageRow(@"Checkmarks and badges", ^UIViewController *{ return SGLookCheckmarksPage(); });
    checks.value = ^NSString *{ NSInteger style = SGInt(SGKeyLookCheckmarks, 0); return style == 1 ? @"X" : style == 2 ? @"Icon" : style == 3 ? @"Dots" : @"Checkmark"; };
    return @[SGWithSymbol(glass, @"sparkles"), SGWithSymbol(checks, @"checkmark.circle")];
}

NSString *SGLookWordTimingSummary(void) {
    NSInteger timing = SGInt(SGKeyLyricsWordTiming, -1);
    if (timing < 0) timing = SGFlag(SGKeyLyricsSimulateWords, NO) ? SGLookWordTimingEstimate : SGLookWordTimingWords;
    switch (SGLookNormalizedWordTiming(timing)) {
        case SGLookWordTimingEstimate: return @"Simulate words";
        case SGLookWordTimingLines: return @"Line by line";
        default: return @"Word by word";
    }
}

NSString *SGLookLockScreenSummary(void) {
    if (!SGFlag(SGKeyLockScreenLyrics, NO)) return @"Off";
    return SGFlag(SGKeyLockScreenLyricsSplit, YES) ? @"On · split long lines" : @"On";
}

NSString *SGLookTranslationSummary(void) {
    if (!SGFlag(SGRKeyLyricsTranslation, NO)) return @"Off";
    return SGLyricsTranslationLanguage() ?: @"Any";
}

NSString *SGLookPronunciationSummary(void) {
    if (!SGFlag(SGRKeyLyricsPronunciation, NO)) return SGFlag(SGKeyLyricsRomanised, NO) ? @"Romanized only" : @"Off";
    return SGFlag(SGKeyLyricsFurigana, YES) ? @"On · furigana" : @"On";
}

NSString *SGLookMeaningsSummary(void) {
    switch (SGLyricsMeaningsShown()) {
        case SGLyricsMeaningsArtist: return @"From the artist";
        case SGLyricsMeaningsEditors: return @"Artist and editors";
        case SGLyricsMeaningsAll: return @"Everyone";
        default: return @"Off";
    }
}

NSString *SGLookSleepSummary(void) {
    SGSleepTimerMode mode = SGSleepTimerCurrentMode();
    NSTimeInterval left = 0;
    if (mode == SGSleepTimerAtTime) {
        NSDate *end = SGSleepTimerEnd();
        left = end ? end.timeIntervalSinceNow : 0;
    } else if (mode == SGSleepTimerEndOfTrack || mode == SGSleepTimerEndOfAlbum) {
        left = 0;
    }
    return SGLookSleepTimerSummary(mode, left);
}

#pragma mark - automatic accent (CH-AC-02)

// The now playing cover's dominant colour becomes the accent; the colour is stored and applies at the
// next launch (SGRAccent.x swaps Spotify's green at launch). Off unless Automatic accent colour is on.
static void watchAutomaticAccent(void) {
    [NSNotificationCenter.defaultCenter addObserverForName:SGRNowPlayingArtworkDidChangeNotification
                                                    object:nil queue:NSOperationQueue.mainQueue
                                                usingBlock:^(NSNotification *note) {
        if (!SGRedesignedUIStored() || !SGFlag(SGKeyAccentAuto, NO)) return;
        UIImage *image = SGRNowPlayingArtwork(NULL, NULL);
        if (!image) return;
        SGRPaletteRequest request = {0};
        request.flow = YES;
        [SGRPalette paletteForImage:image request:request completion:^(SGRPalette *palette) {
            UIColor *colour = palette.flowColors.lastObject;
            CGFloat r = 0, g = 0, b = 0, a = 0;
            if (!colour || ![colour getRed:&r green:&g blue:&b alpha:&a]) return;
            NSInteger rgb = ((NSInteger)lround(MIN(1, MAX(0, r)) * 255) << 16)
                          | ((NSInteger)lround(MIN(1, MAX(0, g)) * 255) << 8)
                          | (NSInteger)lround(MIN(1, MAX(0, b)) * 255);
            if (SGInt(SGRKeyAccent, -1) == rgb) return;
            SGSetInt(SGRKeyAccent, rgb);
            SGLookNoteRestartNeededFor(SGRKeyAccent);
            SGLog(@"look accent: automatic accent #%06lX from the cover", (long)rgb);
        }];
    }];
}

__attribute__((constructor)) static void SGLookPagesInit(void) {
    // Settings stays below Shared; the App layer installs the localized dependent-row hint here.
    SGModPageSetDependentHintProvider(^NSString *(NSString *parentTitle) {
        return SGLocalizedFormat(@"settings.dependent_hint", parentTitle);
    });
    watchAutomaticAccent();
}

#pragma mark - accent (CH-AC-02)

UIViewController *SGLookAccentPickerPage(void) {
    __block __weak SGModPage *weakPage = nil;
    NSArray<NSNumber *> *presets = accentPresets();

    SGModRow *swatches = SGLookCustomRow(124, ^UIView *{
        NSInteger current = accentRGB(), selected = -1;
        for (NSUInteger i = 0; i < presets.count; i++) if (presets[i].integerValue == current) selected = (NSInteger)i;
        return SGLookSwatchGrid(presets, selected, ^(NSInteger index) {
            if (index >= 0 && index < (NSInteger)presets.count) {
                setAccent(presets[(NSUInteger)index].integerValue);
                SGLookNoteRestartNeededFor(accentKey());
            }
            [weakPage reloadLook];
        });
    });
    SGModRow *automatic = SGLookSwitchRow(@"Automatic accent colour", @"Takes the colour of the now playing cover", ^BOOL{
        return SGFlag(SGKeyAccentAuto, NO);
    }, ^(BOOL on) {
        SGSetEnabled(SGKeyAccentAuto, on);
        SGLookNoteRestartNeededFor(SGKeyAccentAuto);
        [weakPage reloadLook];
    });
    automatic.visible = ^BOOL { return SGRedesignedUIStored(); };
    automatic.hidesWhenUnavailable = YES;   // chosen by the look, not a switch on this page

    SGModRow *custom = SGStatActionRow(@"Custom colour", @"Pick any colour", ^NSString *{
        NSInteger rgb = accentRGB();
        return rgb < 0 ? @"Spotify green" : [NSString stringWithFormat:@"#%06lX", (long)rgb];
    }, ^{
        if (SGRedesignedUIStored()) SGRPickAccent(); else SGPickAccent();
        SGSetEnabled(SGKeyAccentAuto, NO);
        SGLookNoteRestartNeededFor(accentKey());
    });
    SGModRow *green = SGActionRow(@"Spotify's green", @"Go back to Spotify's own accent", ^{
        if (SGRedesignedUIStored()) SGSetInt(SGRKeyAccent, -1);
        else SGSetInt(SGKeyAccent, -1);
        SGSetEnabled(SGKeyAccentAuto, NO);
        SGLookNoteRestartNeededFor(accentKey());
        [weakPage reloadLook];
    });
    green.color = [UIColor colorWithRed:0x1E / 255.0 green:0xD7 / 255.0 blue:0x60 / 255.0 alpha:1];

    SGModPage *built = [[SGModPage alloc] initWithTitle:@"Accent colour" intro:nil sections:@[
        SGSection(nil, @[
            SGLookCustomRow(160, ^UIView *{
                return SGLookPreviewCard(@"The play button, links, switches and the lyrics highlight use the accent colour.", SGLookHeroPreview(@"Accent colour", @"Starboy", @"The Weeknd · 2016", @"play.fill"));
            }),
        ]),
        SGSection(@"Accent colour", @[swatches]),
        SGSection(@"Automatic", @[automatic]),
        SGSection(nil, @[custom, green]),
    ] footer:@"Changes apply after you restart Spotify."];
    weakPage = built;
    built.look = YES;
    return built;
}

#pragma mark - Liquid Glass controls (CH-AC-04)

UIViewController *SGLookGlassPage(void) {
    __block __weak SGModPage *weakPage = nil;
    SGModRow *topEdge = SGLookCustomRow(58, ^UIView *{
        return SGLookPills(@[@"Blur", @"Solid", @"Off"], SGInt(SGKeyLookTopEdge, 0), ^(NSInteger index) {
            SGSetInt(SGKeyLookTopEdge, index);
            SGLookNoteRestartNeededFor(SGKeyLookTopEdge);
            [weakPage reloadLook];
        });
    });

    SGModRow *touch = SGSwitchRow(@"Glass reacts to touch", @"Liquid Glass bends under a finger on iOS 26 and later", SGKeyLookGlassTouch);

    NSString *availability = SGLiquidGlassAvailable() ? @"Liquid Glass is available on this iPhone." : @"Liquid Glass is not available on this iOS version; Spotium uses its dark blur fallback.";
    SGModPage *page = [[SGModPage alloc] initWithTitle:@"Liquid Glass" intro:nil sections:@[
        SGSection(nil, @[
            SGLookCustomRow(160, ^UIView *{
                return SGLookPreviewCard(@"Glass materials, the soft top edge and the touch response of the redesigned look.", SGLookHeroPreview(@"Liquid Glass", @"Glass materials", @"Soft top edge · Touch response", @"sparkles"));
            }),
        ]),
        SGSection(@"Top edge", @[topEdge]),
        SGSection(nil, @[touch]),
    ] footer:availability];
    weakPage = page;
    page.look = YES;
    return page;
}

#pragma mark - checkmarks and badges (CH-AC-17)

UIViewController *SGLookCheckmarksPage(void) {
    __block __weak SGModPage *weakPage = nil;
    SGModRow *styles = SGLookCustomRow(142, ^UIView *{
        NSInteger current = SGInt(SGKeyLookCheckmarks, 0);
        if (current < 0 || current > 3) current = 0;
        return SGLookChoiceCards(@[
            @{@"title": @"Checkmark", @"subtitle": @"Plain tick", @"symbol": @"checkmark"},
            @{@"title": @"Dots", @"subtitle": @"Instead of ticks", @"symbol": @"circle.fill"},
            @{@"title": @"X", @"subtitle": @"Instead of ticks", @"symbol": @"xmark"},
            @{@"title": @"Icon", @"subtitle": @"Filled badge", @"symbol": @"checkmark.circle.fill"},
        ], current, ^(NSInteger index) {
            if (index < 0 || index > 3) return;
            SGSetInt(SGKeyLookCheckmarks, index);
            SGLookNoteRestartNeededFor(SGKeyLookCheckmarks);
            [weakPage reloadLook];
        });
    });
    SGModPage *page = [[SGModPage alloc] initWithTitle:@"Checkmarks and badges" intro:nil sections:@[
        SGSection(nil, @[
            SGLookCustomRow(170, ^UIView *{
                NSInteger style = SGInt(SGKeyLookCheckmarks, 0);
                NSString *glyph = style == 1 ? @"xmark" : style == 2 ? @"checkmark.circle.fill" : style == 3 ? @"circle.fill" : @"checkmark";
                return SGLookPreviewCard(@"Choose how a selected song, album or playlist is marked across Spotify.", SGLookHeroPreview(@"Checkmarks & badges", @"Starboy", @"The Weeknd · 2016", glyph));
            }),
        ]),
        SGNotedSection(@"Style", @[styles], @"Changes apply after you restart Spotify."),
    ] footer:nil];
    weakPage = page;
    page.look = YES;
    return page;
}

#pragma mark - lyrics pages (CH-AC-13, CH-LS-01, CH-LS-03, CH-LS-04, CH-LS-05)

UIViewController *SGLookLyricsStylePage(void) {
    __block __weak SGModPage *weakPage = nil;
    SGModRow *styles = SGLookCustomRow(142, ^UIView *{
        return SGLookChoiceCards(@[
            @{@"title": @"Default", @"subtitle": @"Bold, clean", @"symbol": @"textformat"},
            @{@"title": @"Pillars", @"subtitle": @"Wide lettering", @"symbol": @"square.stack.3d.up"},
            @{@"title": @"Neon", @"subtitle": @"Accent glow", @"symbol": @"sparkles"},
        ], SGInt(SGKeyLyricsStyle, 0), ^(NSInteger index) {
            SGSetInt(SGKeyLyricsStyle, index);
            [NSNotificationCenter.defaultCenter postNotificationName:SGRLyricsTextDidChangeNotification object:nil];
            [weakPage reloadLook];
        });
    });
    SGModPage *page = [[SGModPage alloc] initWithTitle:@"Lyrics style" intro:nil sections:@[
        SGSection(nil, @[
            SGLookCustomRow(170, ^UIView *{
                return SGLookPreviewCard(@"The words light up as they are sung. Styles change the weight, spacing and glow of the lit words.", SGLookLyricPreview(@"I'm singing in the dark", @"Highlighted Lyrics", @"Style preview"));
            }),
        ]),
        SGSection(@"Style", @[styles]),
    ] footer:nil];
    weakPage = page;
    page.look = YES;
    return page;
}

UIViewController *SGLookLyricsTimingPage(void) {
    __block __weak SGModPage *weakPage = nil;
    SGModRow *mode = SGLookCustomRow(58, ^UIView *{
        NSInteger timing = SGInt(SGKeyLyricsWordTiming, -1);
        if (timing < 0) timing = SGFlag(SGKeyLyricsSimulateWords, NO) ? SGLookWordTimingEstimate : SGLookWordTimingWords;
        return SGLookPills(@[@"Word by word", @"Simulate", @"Line by line"], timing, ^(NSInteger index) {
            SGSetInt(SGKeyLyricsWordTiming, index);
            SGSetEnabled(SGKeyLyricsSimulateWords, index == SGLookWordTimingEstimate);
            [NSNotificationCenter.defaultCenter postNotificationName:SGRLyricsTextDidChangeNotification object:nil];
            [weakPage reloadLook];
        });
    });
    SGModPage *page = [[SGModPage alloc] initWithTitle:@"Word-by-word lyrics" intro:nil sections:@[
        SGSection(nil, @[
            SGLookCustomRow(160, ^UIView *{
                return SGLookPreviewCard(@"Word by word sweeps words the lyrics source timed. Simulate estimates the timing of lines that only have a line start.", SGLookLyricPreview(@"I'm singing in the dark", @"Word by word", @"Karaoke timing"));
            }),
        ]),
        SGSection(@"Timing", @[mode]),
        SGSection(@"Delay", @[SGLyricsDelayRow()]),
    ] footer:@"Each audio output keeps its own delay. Delays apply to lyrics as they play."];
    weakPage = page;
    page.look = YES;
    return page;
}

UIViewController *SGLookLyricsTranslationsPage(void) {
    SGModRow *show = SGOptionRow(@"Show translation", @"The line in another language under the lyrics", SGRKeyLyricsTranslation);
    show.noRestart = YES;
    show.changed = ^(BOOL on) {
        [NSNotificationCenter.defaultCenter postNotificationName:SGRLyricsTextDidChangeNotification object:nil];
    };
    __block __weak SGModPage *weakPage = nil;
    SGModRow *largestRow = SGLookCustomRow(58, ^UIView *{
        return SGLookPills(@[@"Lyrics", @"Translation", @"Pronunciation"], SGInt(SGKeyLyricsLargestLine, 0), ^(NSInteger index) {
            SGSetInt(SGKeyLyricsLargestLine, index);
            [NSNotificationCenter.defaultCenter postNotificationName:SGRLyricsTextDidChangeNotification object:nil];
            [weakPage reloadLook];
        });
    });
    SGModPage *page = [[SGModPage alloc] initWithTitle:@"Translations" intro:nil sections:@[
        SGSection(nil, @[
            SGLookCustomRow(160, ^UIView *{
                return SGLookPreviewCard(@"Translate lyrics into the language you pick. Translated lines can be larger than the original words.", SGLookLyricPreview(@"I'm singing in the dark", @"Estoy cantando en la oscuridad", @"Translation preview"));
            }),
        ]),
        SGSection(nil, @[show, SGLyricsTranslationLanguageRow()]),
        SGNotedSection(@"Largest line", @[largestRow], @"Which text of a line is shown largest when several are shown at once."),
        SGSection(nil, @[SGTranslateEverySongRow(), SGSavedTranslationsRow()]),
    ] footer:nil];
    weakPage = page;
    page.look = YES;
    return page;
}

UIViewController *SGLookLyricsPronunciationPage(void) {
    __block __weak SGModPage *weakPage = nil;
    SGModRow *show = SGOptionRow(@"Pronunciation", @"Readings under the lyric words when the source has them", SGRKeyLyricsPronunciation);
    show.noRestart = YES;
    show.changed = ^(BOOL on) {
        [NSNotificationCenter.defaultCenter postNotificationName:SGRLyricsTextDidChangeNotification object:nil];
    };
    SGModRow *alphabet = SGChoiceRow(SGLocalized(@"looks.alphabet"), SGLocalized(@"looks.alphabet_subtitle"), SGKeyLyricsAlphabet, @[@"Latin", @"Hangul"], 0);
    alphabet.chosen = ^(NSInteger index) {
        [NSNotificationCenter.defaultCenter postNotificationName:SGLyricsRomanisedDidChangeNotification object:nil];
        [weakPage reloadLook];
    };
    SGModRow *roman = SGOptionRow(@"Romanized lyrics", @"Lines in other scripts, again in Latin letters", SGKeyLyricsRomanised);
    roman.noRestart = YES;
    roman.changed = ^(BOOL on) {
        [NSNotificationCenter.defaultCenter postNotificationName:SGLyricsRomanisedDidChangeNotification object:nil];
    };
    SGModRow *furigana = SGSwitchRow(@"Furigana over kanji", @"Show Japanese readings above the kanji", SGKeyLyricsFurigana);
    furigana.noRestart = YES;
    furigana.changed = ^(BOOL on) {
        [NSNotificationCenter.defaultCenter postNotificationName:SGLyricsRomanisedDidChangeNotification object:nil];
    };
    SGModPage *page = [[SGModPage alloc] initWithTitle:@"Pronunciation" intro:nil sections:@[
        SGSection(nil, @[
            SGLookCustomRow(160, ^UIView *{
                NSString *line = @"天井で光る";
                SGLyricsAlphabet script = SGLyricsAlphabetShown();
                NSString *reading = SGLyricsReading(line, YES, script);
                return SGLookPreviewCard(@"Pronunciation shows how the words sound under the line, with romanisation and furigana where available.", SGLookLyricPreview(line, reading ?: @"", @"Pronunciation preview"));
            }),
        ]),
        SGSection(nil, @[show, alphabet, roman, furigana]),
    ] footer:@"Pronunciation lines come from the lyrics source. Alphabet sets the script of the readings: Latin or Hangul. Furigana applies to Japanese lyrics when romanisation is on."];
    weakPage = page;
    page.look = YES;
    return page;
}

UIViewController *SGLookLyricsMeaningsPage(void) {
    __block __weak SGModPage *weakPage = nil;
    SGModRow *master = SGLookSwitchRow(@"Line meanings", @"Explanations from Genius after the lines", ^BOOL{
        return SGLyricsMeaningsShown() != SGLyricsMeaningsOff;
    }, ^(BOOL on) {
        NSInteger level = SGInt(SGKeyLyricsMeanings, SGLyricsMeaningsOff);
        SGSetInt(SGKeyLyricsMeanings, on ? (level > 0 ? level : SGLyricsMeaningsArtist) : SGLyricsMeaningsOff);
        [NSNotificationCenter.defaultCenter postNotificationName:SGRLyricsTextDidChangeNotification object:nil];
        [weakPage reloadLook];
    });
    SGModRow *source = SGLookCustomRow(58, ^UIView *{
        NSInteger level = SGLyricsMeaningsShown();
        return SGLookPills(@[@"From the artist", @"Artist and editors", @"Everyone"], level > 0 ? level - 1 : 0, ^(NSInteger index) {
            SGSetInt(SGKeyLyricsMeanings, index + 1);
            [NSNotificationCenter.defaultCenter postNotificationName:SGRLyricsTextDidChangeNotification object:nil];
            [weakPage reloadLook];
        });
    });
    source.visible = ^BOOL { return SGLyricsMeaningsShown() != SGLyricsMeaningsOff; };
    source.controllingRow = master;
    SGModPage *page = [[SGModPage alloc] initWithTitle:@"Line meanings" intro:nil sections:@[
        SGSection(nil, @[
            SGLookCustomRow(160, ^UIView *{
                return SGLookPreviewCard(@"Genius annotations appear after a line. Tap the bubble or hold the line to read one.", SGLookLyricPreview(@"I'm singing in the dark", @"Tap the bubble to read the meaning", @"Genius annotation"));
            }),
        ]),
        SGSection(nil, @[master]),
        SGNotedSection(@"Meanings from", @[source], @"Choose whose explanations count: the artist's own, ones the editors accepted, or the whole community's."),
    ] footer:nil];
    weakPage = page;
    page.look = YES;
    return page;
}

#pragma mark - lock-screen lyrics (CH-LS-06)

UIViewController *SGLookLockScreenLyricsPage(void) {
    SGModRow *master = SGOptionRow(@"Lock screen lyrics", @"The current line in place of the artist on the lock screen, Dynamic Island, Control Center and CarPlay", SGKeyLockScreenLyrics);
    master.noRestart = YES;
    SGModRow *split = SGSwitchRow(@"Split long lines", @"Break lines that do not fit the artist row into pieces", SGKeyLockScreenLyricsSplit);
    split.noRestart = YES;
    split.visible = ^BOOL { return SGFlag(SGKeyLockScreenLyrics, NO); };
    SGModRow *gap = SGSliderRow(@"Gap between lines", @"How long the artist stays between lines", 0, 10, 1,
                                 ^double { return SGInt(SGKeyLockScreenLyricsGap, 4); },
                                 ^(double value) { SGSetInt(SGKeyLockScreenLyricsGap, lround(value)); },
                                 ^NSString *(double value) { return [NSString stringWithFormat:@"%ld s", lround(value)]; });
    gap.visible = ^BOOL { return SGFlag(SGKeyLockScreenLyrics, NO); };
    SGModPage *page = [[SGModPage alloc] initWithTitle:@"Lock-screen lyrics" intro:nil sections:@[
        SGSection(nil, @[
            SGLookCustomRow(170, ^UIView *{
                return SGLookPreviewCard(@"The line being sung replaces the artist on the lock screen and in the system's now playing card.", SGLookLyricPreview(@"I'm singing in the dark", @"Replaces the artist line", @"Lock screen preview"));
            }),
        ]),
        SGNotedSection(nil, @[master, split, gap], @"Changes apply live to the lock screen and the system now playing card."),
    ] footer:nil];
    page.look = YES;
    return page;
}

#pragma mark - Home, Search, Library (CH-MI-08, CH-MI-09, CH-MI-10)

UIViewController *SGLookHomeSettingsPage(void) {
    SGModRow *shortcuts = SGSwitchRow(@"Shortcut tiles", @"The grid of shortcuts at the top", SGKeyHomeShortcuts);
    SGModRow *shelves = SGSwitchRow(@"Shelves", @"Recents, Jump back in, playlists, mixes and more", SGKeyHomeShelves);
    SGModRow *dj = SGSwitchRow(@"DJ", @"The DJ card", SGKeyHomeDJ);
    shortcuts.noRestart = shelves.noRestart = dj.noRestart = YES;
    SGModPage *page = [[SGModPage alloc] initWithTitle:@"Home" intro:nil sections:@[
        SGSection(nil, @[
            SGLookCustomRow(160, ^UIView *{
                return SGLookPreviewCard(@"Home keeps the music shelves on black. Pick which parts of the feed stay.", SGLookHeroPreview(@"Home", @"Good evening", @"Shortcuts, shelves and DJ", @"house.fill"));
            }),
        ]),
        SGNotedSection(@"Home feed", @[shortcuts, shelves, dj], @"Changes apply as Home lays out again; reopen Home after changing these."),
    ] footer:nil];
    page.look = YES;
    return page;
}

UIViewController *SGLookSearchSettingsPage(void) {
    SGModRow *cards = SGSwitchRow(@"Category cards", @"Show the browse category cards", SGKeySearchCards);
    SGModRow *glass = SGSwitchRow(@"Glass cards", @"Tint each card with Liquid Glass where available", SGKeySearchGlass);
    cards.noRestart = glass.noRestart = YES;
    SGModPage *page = [[SGModPage alloc] initWithTitle:@"Search" intro:nil sections:@[
        SGSection(nil, @[
            SGLookCustomRow(160, ^UIView *{
                return SGLookPreviewCard(@"Search shows the browse categories on black, with carousels and promos hidden.", SGLookHeroPreview(@"Search", @"Browse all", @"Category cards", @"magnifyingglass"));
            }),
        ]),
        SGNotedSection(@"Browse", @[cards, glass], @"Changes apply as Search lays out again."),
    ] footer:nil];
    page.look = YES;
    return page;
}

UIViewController *SGLookLibrarySettingsPage(void) {
    SGModRow *chips = SGSwitchRow(@"Filter chips", @"Show Spotify's filter chips under the header", SGKeyLibraryChips);
    SGModRow *round = SGSwitchRow(@"Round artwork", @"Keep library artwork at the redesign's corner radius", SGKeyLibraryRoundArt);
    SGModRow *hairlines = SGSwitchRow(@"Row hairlines", @"Thin line between rows", SGKeyLibraryHairlines);
    chips.noRestart = round.noRestart = hairlines.noRestart = YES;
    SGModPage *page = [[SGModPage alloc] initWithTitle:@"Library" intro:nil sections:@[
        SGSection(nil, @[
            SGLookCustomRow(160, ^UIView *{
                return SGLookPreviewCard(@"Your Library on black: rounded artwork, a clean header, and optional filter chips.", SGLookHeroPreview(@"Your Library", @"Liked Songs", @"Rows and cards", @"square.stack.fill"));
            }),
        ]),
        SGSection(@"SHOW IN LIBRARY", @[chips, round, hairlines]),
    ] footer:nil];
    page.look = YES;
    return page;
}

#pragma mark - tab bar and mini player (CH-MI-06)

UIViewController *SGLookTabBarPage(void) {
    SGModRow *controls = SGChoiceRow(@"Mini player controls", @"Which buttons the now playing card shows", SGKeyMiniControls,
                                      @[@"Play and next", @"Play only"], 0);
    SGModRow *iconsOnly = SGHideRow(@"Icons only", @"Hide the names under the tab bar icons", SGRKeyNavbarHideLabels);
    iconsOnly.noRestart = YES;
    iconsOnly.changed = ^(BOOL on) { SGRRefreshTabBar(); };
    SGModRow *appleIcons = SGSwitchRow(@"Apple-style icons", @"Use SF Symbols for Spotify's tab glyphs", SGKeyTabBarAppleIcons);
    appleIcons.noRestart = YES;
    appleIcons.changed = ^(BOOL on) { SGRRefreshTabBar(); };
    SGModPage *page = [[SGModPage alloc] initWithTitle:@"Tab bar & mini player" intro:nil sections:@[
        SGSection(nil, @[
            SGLookCustomRow(160, ^UIView *{
                return SGLookPreviewCard(@"The tab bar names its icons and the mini player keeps its cover square or round.", SGLookHeroPreview(@"Tab bar & mini player", @"Starboy", @"Icons, labels and mini player", @"rectangle.bottomthird.inset.filled"));
            }),
        ]),
        SGNotedSection(@"TAB BAR", @[iconsOnly, appleIcons], @"Tab bar changes refresh the bar in place."),
        SGNotedSection(@"MINI PLAYER", @[
            SGSwitchRow(@"Square cover", @"Show the cover with the redesign's square artwork corners", SGKeyMiniSquareCover),
            controls,
        ], @"Mini player cover and control changes apply after you restart Spotify."),
    ] footer:nil];
    page.look = YES;
    return page;
}

#pragma mark - updates (CH-EI-06)

static NSString *shortDate(NSString *published) {
    static NSISO8601DateFormatter *reader;
    static NSDateFormatter *writer;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        reader = [NSISO8601DateFormatter new];
        writer = [NSDateFormatter new];
        writer.locale = [NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"];
        writer.dateFormat = @"d MMM yyyy";
    });
    NSDate *date = published.length ? [reader dateFromString:published] : nil;
    return date ? [writer stringFromDate:date] : @"";
}

UIViewController *SGLookUpdatesPage(void) {
    NSMutableArray<SGModSection *> *sections = [NSMutableArray array];
    NSString *status = SGUpdateStatus() ?: @"";
#if SG_DEVELOPMENT_PREVIEW
    BOOL preview = [SGUpdatePolicyForBuild() isEqualToString:SGUpdatePolicyDevelopmentPreview];
    NSString *card = preview
        ? @"Unstable development previews from the temporary testing repository appear here after Spotium checks GitHub."
        : @"New releases and their changes appear here after Spotium checks GitHub.";
#else
    NSString *card = @"New releases and their changes appear here after Spotium checks GitHub.";
#endif
    [sections addObject:SGSection(nil, @[
        SGLookCustomRow(160, ^UIView *{
            return SGLookPreviewCard(card, SGLookHeroPreview(@"Updates", [@"Spotium " stringByAppendingString:@(SG_VERSION)], status.length ? status : @"What's New", @"arrow.down.circle"));
        }),
    ])];
    BOOL updateChecks = SGUpdateChannelAllowsUpdateChecks();
    SGModRow *check = SGStatActionRow(@"Check for updates",
        updateChecks ? @"Ask GitHub now" : @"Updates are disabled in testing builds",
        ^NSString *{ return SGUpdateStatus(); }, ^{ SGCheckForUpdate(YES); });
    SGModRow *autoCheck = SGSwitchRow(@"Auto check updates", @"Look for a newer release every day", SGKeyUpdateNotice);
    autoCheck.noRestart = YES;
    autoCheck.visible = ^BOOL { return SGUpdateChannelAllowsUpdateChecks(); };
    autoCheck.hidesWhenUnavailable = YES;   // chosen by the build/channel, not a switch
    [sections addObject:SGSection(@"Updates", @[check, autoCheck])];

    NSArray<SGUpdateRelease *> *releases = SGUpdateReleases();
    NSUInteger shown = 0;
    for (SGUpdateRelease *release in releases) {
        if (shown++ >= 6) break;
        NSMutableArray<SGModRow *> *rows = [NSMutableArray array];
        for (SGUpdateChange *change in release.changes) {
            SGModRow *row = SGActionRow(change.text, change.kind, nil);
            if (change.url.length) row.action = ^{ SGOpenURL(change.url); };
            [rows addObject:row];
        }
        if (!rows.count) [rows addObject:SGStatRow(@"Nothing written down", ^NSString *{ return release.url.length ? @"Tap to read on GitHub" : @""; })];
        NSString *date = shortDate(release.date);
        NSString *releaseLabel = SGUpdateReleaseLabel(release.version, release.developmentPreview);
        NSString *heading = date.length ? [NSString stringWithFormat:@"Version %@ · %@", releaseLabel, date] : [NSString stringWithFormat:@"Version %@", releaseLabel];
        [sections addObject:SGSection(heading, rows)];
    }
    if (!releases.count) {
        [sections addObject:SGSection(@"What's New", @[SGStatRow(@"No release notes yet", ^NSString *{ return @"Check for updates"; })])];
    }
    SGModPage *page = [[SGModPage alloc] initWithTitle:@"Updates" intro:nil sections:sections footer:nil];
    page.look = YES;
    return page;
}

#pragma mark - backup and reset (CH-EI-07)

UIViewController *SGLookBackupPage(void) {
    SGModRow *reset = SGActionRow(SGLocalized(@"about.reset_all"), SGLocalized(@"backup.reset_subtitle"), ^{ SGConfirmResetSettings(); });
    reset.color = SGRed();
    SGModPage *page = [[SGModPage alloc] initWithTitle:SGLocalized(@"about.backup_reset") intro:nil sections:@[
        SGSection(nil, @[
            SGLookCustomRow(160, ^UIView *{
                return SGLookPreviewCard(SGLocalized(@"backup.intro"), SGLookHeroPreview(SGLocalized(@"backup.preview_title"), SGLocalized(@"backup.preview_subtitle"), SGLocalized(@"backup.preview_headline"), @"externaldrive"));
            }),
        ]),
        SGSection(SGLocalized(@"backup.section"), @[
            SGWithSymbol(SGActionRow(SGLocalized(@"backup.export"), SGLocalized(@"backup.export_subtitle"), ^{ SGExportSettings(); }), @"square.and.arrow.up"),
            SGWithSymbol(SGActionRow(SGLocalized(@"backup.import"), SGLocalized(@"backup.import_subtitle"), ^{ SGImportSettings(); }), @"square.and.arrow.down"),
        ]),
        SGSection(SGLocalized(@"backup.reset_section"), @[SGWithSymbol(reset, @"trash")]),
    ] footer:nil];
    page.look = YES;
    return page;
}

#pragma mark - sleep timer (CH-MP-13)

UIViewController *SGLookSleepTimerPage(void) {
    NSMutableArray<SGModRow *> *presets = [NSMutableArray array];
    NSArray<NSString *> *names = SGLookSleepPresetNames();
    for (NSUInteger i = 0; i < names.count; i++) {
        NSInteger minutes = SGLookSleepPresetMinutesFor((NSInteger)i);
        SGModRow *row = SGActionRow(names[i], [NSString stringWithFormat:@"Pause Spotify in %ld minutes", (long)minutes], nil);
        row.action = ^{
            SGSetSleepTimer(SGSleepTimerAtTime, minutes * 60);
            UIAccessibilityPostNotification(UIAccessibilityAnnouncementNotification,
                                            [NSString stringWithFormat:@"Sleep timer set for %ld minutes", (long)minutes]);
        };
        [presets addObject:row];
    }
    SGModRow *endTrack = SGActionRow(@"End of track", @"Pause when the playing track finishes", ^{ SGSetSleepTimer(SGSleepTimerEndOfTrack, 0); });
    SGModRow *endAlbum = SGActionRow(@"End of album or playlist", @"Pause after the last song of the context", ^{ SGSetSleepTimer(SGSleepTimerEndOfAlbum, 0); });
    SGModRow *cancel = SGActionRow(@"Cancel timer", @"Back to no sleep timer", ^{ SGSetSleepTimer(SGSleepTimerOff, 0); });
    cancel.color = SGRed();
    SGModRow *status = SGStatRow(@"Timer", ^NSString *{ return SGLookSleepSummary(); });
    SGModRow *fade = SGChoiceRow(@"Fade out", @"Lower the volume over the last seconds before pausing", SGKeySleepTimerFade, SGSleepTimerFadeNames(), 2);
    SGModPage *page = [[SGModPage alloc] initWithTitle:@"Sleep timer" intro:nil sections:@[
        SGSection(nil, @[
            SGLookCustomRow(150, ^UIView *{
                return SGLookPreviewCard(@"Pause Spotify with a gentle fade when you fall asleep.", SGLookHeroPreview(@"Sleep timer", @"15 · 30 · 60", @"Pause with a gentle fade", @"moon.zzz.fill"));
            }),
        ]),
        SGSection(@"Timer", @[status, fade]),
        SGSection(@"Quick timers", presets),
        SGSection(@"When the music ends", @[endTrack, endAlbum, cancel]),
    ] footer:nil];
    page.look = YES;
    return page;
}

#pragma mark - vibrations (CH-MP-14)

UIViewController *SGLookVibrationsPage(void) {
    SGModRow *controls = SGSwitchRow(@"Button taps", @"Taps on playback controls and the scrubber", SGKeyControlHaptics);
    controls.noRestart = YES;
    controls.info = @"Plays a short tap when you press play, pause, skip or like, and when you drag the scrubber.";
    SGModRow *controlStrength = SGSliderRow(@"Strength", @"How hard button taps feel", SGControlStrengthMin, SGControlStrengthMax, SGStrengthStep,
        ^double { return SGHapticsStrength(SGKeyControlStrength) * 100; },
        ^(double value) { SGSetInt(SGKeyControlStrength, lround(value)); SGPlayFeedback(SGFeedbackAdd); },
        ^NSString *(double value) { return [NSString stringWithFormat:@"%ld%%", lround(value)]; });
    controlStrength.visible = ^BOOL { return SGEnabled(SGKeyControlHaptics); };

    NSMutableArray<SGModRow *> *feel = [NSMutableArray array];
    NSArray<NSString *> *titles = @[@"Play", @"Pause", @"Skip", @"Toggle shuffle or repeat", @"Like"];
    SGFeedback feedbacks[] = {SGFeedbackPlay, SGFeedbackPause, SGFeedbackSkip, SGFeedbackToggle, SGFeedbackAdd};
    for (NSUInteger i = 0; i < titles.count; i++) {
        SGFeedback feedback = feedbacks[i];
        SGModRow *row = SGActionRow(titles[i], @"Tap to feel this haptic", ^{ SGPlayFeedback(feedback); });
        row.visible = ^BOOL { return SGEnabled(SGKeyControlHaptics); };
        row.controllingRow = controls;
        [feel addObject:row];
    }

    SGModRow *music = SGOptionRow(@"Music Haptics", @"Taps along with the drums and rumbles under the bass of what is playing", SGKeyMusicHaptics);
    music.noRestart = YES;
    music.info = @"Turns on Spotify's Music Haptics for supported iPhones. Taps follow the audio playing in Spotify.";
    music.changed = ^(BOOL on) { SGSetMusicHapticsEnabled(on); };
    BOOL (^musicOn)(void) = ^BOOL { return SGFlag(SGKeyMusicHaptics, NO); };
    SGModRow *musicStrength = SGSliderRow(@"Music strength", @"How strong the taps along with the music feel", SGMusicStrengthMin, SGMusicStrengthMax, SGStrengthStep,
        ^double { return SGHapticsStrength(SGKeyMusicStrength) * 100; },
        ^(double value) { SGSetInt(SGKeyMusicStrength, lround(value)); SGMusicHapticsSettingsChanged(); },
        ^NSString *(double value) { return [NSString stringWithFormat:@"%ld%%", lround(value)]; });
    musicStrength.visible = musicOn;
    SGModRow *follows = SGChoiceRow(@"Follows", nil, SGKeyMusicFollows, @[@"Everything", @"Beat", @"Bass"], SGMusicFollowsEverything);
    follows.choiceNotes = @[@"A tap on each kick and snare, and a rumble under the bass",
                            @"A tap on each kick and snare, no rumble",
                            @"A tap on each kick, and a rumble under the bass"];
    follows.chosen = ^(NSInteger index) { SGMusicHapticsSettingsChanged(); };
    follows.visible = musicOn;

    SGModPage *page = [[SGModPage alloc] initWithTitle:@"Vibrations" intro:nil sections:@[
        SGSection(nil, @[
            SGLookCustomRow(155, ^UIView *{
                return SGLookPreviewCard(@"The Taptic Engine answers what your finger does and plays along with the music.", SGLookHeroPreview(@"Vibrations", @"Tap to feel", @"Button taps and Music Haptics", @"iphone.radiowaves.left.and.right"));
            }),
        ]),
        SGSection(@"Button taps", @[controls, controlStrength]),
        SGNotedSection(@"Tap to feel", feel, @"Plays the chosen haptic once at the current strength; nothing plays while Button taps is off."),
        SGNotedSection(@"Music Haptics", @[music, musicStrength, follows], @"Listens to the sound this iPhone plays while Spotify is open. Taps and the rumble are worked out from the audio itself."),
    ] footer:nil];
    page.look = YES;
    return page;
}

#pragma mark - AI content (CH-DA-07)

// The AI content page lives in Shared/AIContent so the legacy page name keeps its old wiring; it
// builds the Phase 13 look page there.
UIViewController *SGLookAIContentPage(void) {
    return SGAIContentSettingsPage();
}
