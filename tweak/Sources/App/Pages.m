#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import "Settings/SGPageStyle.h"
#import "Settings/SGLook.h"
#import "Shared/LookExtras/SGLookPrefs.h"
#import "Pages.h"
#import "Shared/ArtistBlock/ArtistBlock.h"
#import "Shared/Gestures/Gestures.h"
#import "Shared/Fonts/Fonts.h"
#import "Shared/Lyrics/Lyrics.h"
#import "Shared/LyricsMeanings/Meanings.h"
#import "Shared/LyricsTranslation/LyricsTranslation.h"
#import "Shared/LyricsTranslation/CloudTranslation.h"
#import "Shared/Player/PlayerSettings.h"
#import "Shared/Player/HoldSpeed.h"
#import "Shared/Player/PlayerVideoChip.h"
#import "Shared/Player/GameMode.h"
#import "Shared/Lyrics/LyricsAwake.h"
#import "Native/Appearance/Appearance.h"
#import "Native/Navbar/Navbar.h"
#import "Native/NowPlayingBar/NowPlayingBar.h"
#import "Native/Player/NowPlaying.h"
#import "Shared/Haptics/Haptics.h"
#import "Shared/HeadGestures/HeadGestures.h"
#import "Shared/LiveActivity/LiveActivity.h"
#import "Redesigned/Lyrics/LyricsText.h"
#import "Redesigned/Player/Player.h"
#import "Redesigned/Navbar/Navbar.h"
#import "Redesigned/NowPlayingBar/NowPlayingBar.h"
#import "Redesigned/Kit/SGRAccent.h"
#import "App/LookPages.h"
#import "App/ShaderPages.h"

NSString *const SGRedesignedUIInfo = @"The newest version of Spotium, leaning towards Apple Music's style. It is not compatible with the legacy look's settings.\n\nThe legacy look gives you more freedom, yet still looks like Spotify.";

void SGSetRedesignedUI(BOOL on) {
    SGSetEnabled(SGKeyRedesign, on);
}

// The whole look changes hands at launch, so the switch asks for the restart straight away rather than
// leaving Spotify half in the old look.
static void offerRestart(BOOL on) {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Restart Spotify"
        message:on ? @"The redesign takes over when Spotify starts again. Spotify closes now; open it again to see it." : @"Spotify's own look comes back when Spotify starts again. Spotify closes now; open it again to see it."
        preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"Later" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Restart now" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) { SGRestartSpotify(); }]];
    [SGTopController() presentViewController:alert animated:YES completion:nil];
}

// Below iOS 18 the row is not a switch: the redesign needs iOS 18 and newer, so the row reads out
// what is missing and the card carries the native look's rows alone. Liquid Glass is optional and
// only changes how the redesign is drawn on iOS 26+.
static SGModRow *unavailableRow(void) {
    SGModRow *row = SGStatActionRow(@"Redesigned UI", nil, ^NSString *{ return @"Needs iOS 18"; }, ^{
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Redesigned UI"
            message:[NSString stringWithFormat:@"The redesign needs iOS 18 or later. This phone runs iOS %@, so the mod gives you its legacy look instead: Spotify's own screens with everything else the mod adds on them.", UIDevice.currentDevice.systemVersion]
            preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleCancel handler:nil]];
        [SGTopController() presentViewController:alert animated:YES completion:nil];
    });
    return SGWithSymbol(row, @"sparkles");
}

SGModSection *SGAppearanceSection(void) {
    if (!SGRedesignAvailable()) {
        NSMutableArray<SGModRow *> *rows = [NSMutableArray arrayWithObject:unavailableRow()];
        [rows addObjectsFromArray:SGNativeAppearanceRows()];
        // The app-wide font works under either look (Shared/Fonts, ported from Vitrine).
        [rows addObjectsFromArray:SGAppFontRows()];
        return SGNotedSection(@"Appearance", rows, @"Changes apply after you restart Spotify.");
    }
    SGModRow *redesign = SGOptionRow(@"Redesigned UI", nil, SGKeyRedesign);
    redesign.glows = YES;
    redesign.info = SGRedesignedUIInfo;
    redesign.changed = ^(BOOL on) {
        SGSetRedesignedUI(on);
        offerRestart(on);
    };
    NSMutableArray<SGModRow *> *rows = [NSMutableArray arrayWithObject:SGWithSymbol(redesign, @"sparkles")];
    SGModRow *accent = SGPageRow(@"Accent colour", ^UIViewController *{ return SGLookAccentPickerPage(); });
    accent.value = ^NSString *{ return SGRedesignedUIStored() ? SGRAccentLabel() : SGAccentLabel(); };
    [rows addObject:SGWithSymbol(accent, @"paintpalette")];
    if (!SGRedesignedUIStored()) [rows addObject:SGWithSymbol(SGOptionRow(@"AMOLED background", nil, SGKeyAmoled), @"moon")];
    [rows addObjectsFromArray:SGLookAppearanceExtraRows()];
    [rows addObjectsFromArray:SGAppFontRows()];
    return SGNotedSection(@"Appearance", rows, @"Changes apply after you restart Spotify.");
}

UIViewController *SGNavbarPage(void) {
    return SGRedesignedUIStored() ? SGRNavbarSettingsPage() : SGNavbarSettingsPage();
}

// Pronunciation, translation, word sweeping and line meanings exist only in the redesign's lyrics view.
static UIViewController *lyricsPage(void) {
    BOOL redesigned = SGRedesignedUIStored();
    NSMutableArray<SGModSection *> *sections = [NSMutableArray arrayWithObject:SGLyricsSourcesSection(redesigned)];
    SGModRow *keepAwake = SGSwitchRow(@"Keep screen on", @"While the lyrics are open and a song plays", SGKeyLyricsKeepAwake);
    keepAwake.noRestart = YES;
    keepAwake.changed = ^(BOOL on) { SGLyricsAwakeRefresh(); };
    if (redesigned) {
        SGModRow *landscape = SGOptionRow(@"Landscape lyrics", @"Turn your phone sideways to show lyrics beside the player controls", SGRKeyLyricsLandscape);
        landscape.noRestart = YES;
        landscape.changed = ^(BOOL on) { SGRPlayerLyricsOrientationChanged(); };
        SGModRow *style = SGPageRow(@"Lyrics style", ^UIViewController *{ return SGLookLyricsStylePage(); });
        style.value = ^NSString *{ NSInteger s = SGInt(SGKeyLyricsStyle, 0); return s == 1 ? @"Pillars" : s == 2 ? @"Neon" : @"Default"; };
        SGModRow *timing = SGPageRow(@"Word-by-word lyrics", ^UIViewController *{ return SGLookLyricsTimingPage(); });
        timing.value = ^NSString *{ return SGLookWordTimingSummary(); };
        SGModRow *translation = SGPageRow(@"Translations", ^UIViewController *{ return SGLookLyricsTranslationsPage(); });
        translation.value = ^NSString *{ return SGLookTranslationSummary(); };
        SGModRow *pronunciation = SGPageRow(@"Pronunciation", ^UIViewController *{ return SGLookLyricsPronunciationPage(); });
        pronunciation.value = ^NSString *{ return SGLookPronunciationSummary(); };
        SGModRow *meanings = SGPageRow(@"Line meanings", ^UIViewController *{ return SGLookLyricsMeaningsPage(); });
        meanings.value = ^NSString *{ return SGLookMeaningsSummary(); };
        SGModRow *autoHide = SGSwitchRow(@"Auto-hide landscape controls", @"Bring them back with a tap after a few seconds", SGRKeyLyricsLandscapeAutoHide);
        autoHide.noRestart = YES;
        NSMutableArray<SGModRow *> *display = [NSMutableArray arrayWithObjects:style, timing, translation, pronunciation, meanings, nil];
        // Lock-screen lyrics need an iOS lock screen; the Mac iPad compatibility environment has none.
        if (!SGDesignedForIPadOnMac()) {
            SGModRow *lock = SGPageRow(@"Lock-screen lyrics", ^UIViewController *{ return SGLookLockScreenLyricsPage(); });
            lock.value = ^NSString *{ return SGLookLockScreenSummary(); };
            [display addObject:lock];
        }
        [display addObjectsFromArray:@[SGLyricsDelayRow(), SGLyricsDelayPerOutputRow(), SGRLyricsTextSizesRow()]];
        // Landscape lyrics is the phone layout's separate window; the Mac iPad compatibility
        // environment keeps the iPad layout and its existing rows.
        if (!SGDesignedForIPadOnMac()) {
            [display addObjectsFromArray:@[landscape, autoHide]];
        }
        [display addObject:keepAwake];
        [sections addObject:SGSection(@"Display", display)];
        [sections addObject:SGLyricsTranslationSection()];
    } else {
        [sections addObject:SGSection(@"Display", @[keepAwake])];
        NSMutableArray<SGModRow *> *more = [NSMutableArray arrayWithObject:SGGlassLyricsRow()];
        if (!SGDesignedForIPadOnMac()) [more addObject:SGLockScreenLyricsRow()];
        [sections addObject:SGSection(nil, more)];
    }
    return [[SGModPage alloc] initWithTitle:@"Lyrics" intro:SGRestartNote sections:sections footer:nil];
}

UIViewController *SGPlayerSettingsPage(void) {
    SGModRow *blocked = SGPageRow(@"Blocked artists", ^UIViewController *{ return SGArtistBlockSettingsPage(); });
    blocked.value = ^NSString *{
        return SGFlag(SGKeyArtistBlock, NO) ? @(SGBlockedArtists().count).stringValue : @"Off";
    };
    BOOL native = !SGRedesignedUIStored();
    SGModRow *gameMode = SGOptionRow(@"Game Mode", @"Mix Spotify audio with other apps when iOS permits; games can still interrupt playback", SGKeyGameMode);
    gameMode.noRestart = YES;
    gameMode.changed = ^(BOOL on) { SGGameModeSettingsChanged(); };

    NSMutableArray<SGModRow *> *playerRows = [NSMutableArray arrayWithObjects:
        SGWithSymbol(SGPageRow(@"Gestures", ^UIViewController *{ return SGGesturesSettingsPage(); }), @"hand.tap"),
        nil];
    // AirPods head tracking needs iOS device hardware and is disabled in the Mac compatibility environment.
    if (!SGDesignedForIPadOnMac()) {
        [playerRows addObject:SGWithSymbol(SGPageRow(@"AirPods gestures", ^UIViewController *{ return SGHeadGesturesSettingsPage(); }), @"airpods.pro")];
    }
    [playerRows addObjectsFromArray:@[
        SGWithSymbol(SGPageRow(@"Lyrics", ^UIViewController *{ return lyricsPage(); }), @"quote.bubble"),
        SGWithSymbol(blocked, @"person.crop.circle.badge.xmark"),
        SGWithSymbol(SGOptionRow(@"Hold cover for 2× speed", @"Temporary speed until you let go", SGKeyHoldSpeed), @"speedometer"),
    ]];
    // Game Mode mixes an iOS AVAudioSession with games; macOS has no equivalent.
    if (!SGDesignedForIPadOnMac()) [playerRows addObject:SGWithSymbol(gameMode, @"gamecontroller")];
    NSMutableArray<SGModSection *> *sections = [NSMutableArray arrayWithObject:SGSection(nil, playerRows)];
    NSMutableArray<SGModRow *> *pages = [NSMutableArray array];
    if (native) {
        [pages addObject:SGWithSymbol(SGPageRow(@"Now playing bar", ^UIViewController *{ return SGNowPlayingBarSettingsPage(); }), @"rectangle.bottomthird.inset.filled")];
        [pages addObject:SGWithSymbol(SGPageRow(@"Queue & devices", ^UIViewController *{ return SGQueueSettingsPage(); }), @"text.line.first.and.arrowtriangle.forward")];
    } else {
        [pages addObject:SGWithSymbol(SGPageRow(@"Now playing", ^UIViewController *{ return SGRNowPlayingBarSettingsPage(); }), @"rectangle.bottomthird.inset.filled")];
        SGModRow *shaders = SGPageRow(@"Shaders", ^UIViewController *{ return SGShaderSettingsPage(); });
        shaders.value = ^NSString *{ return SGShaderSummary(); };
        [pages addObject:SGWithSymbol(shaders, @"sparkles")];
    }
    SGModRow *sleep = SGPageRow(@"Sleep timer", ^UIViewController *{ return SGLookSleepTimerPage(); });
    sleep.value = ^NSString *{ return SGLookSleepSummary(); };
    [pages addObject:SGWithSymbol(sleep, @"moon.zzz")];
    // The Taptic Engine and Music Haptics are iOS hardware features and are disabled on Mac.
    if (!SGDesignedForIPadOnMac()) {
        SGModRow *vibrations = SGPageRow(@"Vibrations", ^UIViewController *{ return SGLookVibrationsPage(); });
        vibrations.value = ^NSString *{ return SGEnabled(SGKeyControlHaptics) ? @"On" : SGFlag(SGKeyMusicHaptics, NO) ? @"Music" : @"Off"; };
        [pages addObject:SGWithSymbol(vibrations, @"iphone.radiowaves.left.and.right")];
    }
    // The lock screen and its widget settings are iOS surfaces and are disabled on Mac.
    if (!SGDesignedForIPadOnMac()) {
        [pages addObject:SGWithSymbol(SGPageRow(@"Lock screen widget", ^UIViewController *{ return SGLockScreenWidgetPage(); }), @"lock")];
    }
    [sections addObject:SGSection(nil, pages)];
    if (native) [sections addObjectsFromArray:SGNativePlayerScreenSections()];

    return [[SGModPage alloc] initWithTitle:@"Player" intro:SGRestartNote sections:sections footer:nil];
}
