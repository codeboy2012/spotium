// Phase 14 simulator harness stand-ins for the Spotify-facing side of the Phase 13 look pages.
// The pages, SGLook, SGModPage, AIContent, FontImport and TabPicker are the real shipped sources;
// these stubs only answer what the surrounding app or network would provide, with fixed sample data.
#import <UIKit/UIKit.h>
#import "Core/SGCore.h"
#import "Settings/SGLook.h"
#import "Settings/SGModPage.h"
#import "Settings/SGPageStyle.h"
#import "Shared/AIContent/AIContentCore.h"
#import "App/About/About.h"
#import "Shared/LockScreenLyrics/LockScreenLyrics.h"
#import "Shared/Player/SleepTimer.h"
#import "Shared/Haptics/Haptics.h"
#import "Shared/Lyrics/Lyrics.h"
#import "Shared/LyricsSources/LyricsSources.h"
#import "Shared/Player/PlayerState.h"
#import "Shared/Player/SpeedPitch.h"
#import "Shared/LyricsTranslation/LyricsTranslation.h"
#import "Shared/LyricsMeanings/Meanings.h"
#import "Native/Appearance/Appearance.h"
#import "Redesigned/Kit/SGRAccent.h"
#import "Redesigned/Kit/SGRBridges.h"
#import "Redesigned/Kit/SGRPalette.h"
#import "Redesigned/Lyrics/LyricsText.h"
#import "Redesigned/Navbar/Navbar.h"
#import "Shared/Navigation/Links.h"
#import "Shared/Fonts/Fonts.h"
#import "Shared/ListeningStats/SGPlayLog.h"

// About / Updates (CH-EI-06, CH-EI-07).
@implementation SGUpdateChange
@end
@implementation SGUpdateRelease
@end
NSString *SGUpdateStatus(void) { return @"Up to date · 4.0.0"; }
void SGCheckForUpdate(BOOL force) { NSLog(@"[harness] update check force=%d", force); }
NSArray<SGUpdateRelease *> *SGUpdateReleases(void) {
    SGUpdateRelease *first = [SGUpdateRelease new];
    first.version = @"4.0.0";
    first.date = @"2026-12-20T12:00:00Z";
    first.url = SGRepoURL;
    SGUpdateChange *change = [SGUpdateChange new];
    change.kind = @"Features";
    change.text = @"Look pages and lock-screen lyrics";
    change.url = SGRepoURL;
    first.changes = @[change];
    return @[first];
}
void SGExportSettings(void) { NSLog(@"[harness] export settings"); }
void SGImportSettings(void) { NSLog(@"[harness] import settings"); }
void SGConfirmResetSettings(void) { NSLog(@"[harness] confirm reset"); }

// Sleep timer stand-ins (the timer itself is tested on the simulator by harness/sleep-timer).
NSArray<NSString *> *SGSleepTimerFadeNames(void) { return @[@"Off", @"10 s", @"30 s", @"1 minute", @"2 minutes"]; }
SGSleepTimerMode SGSleepTimerCurrentMode(void) { return SGSleepTimerOff; }
NSDate *SGSleepTimerEnd(void) { return nil; }
void SGSetSleepTimer(SGSleepTimerMode mode, NSTimeInterval seconds) { NSLog(@"[harness] sleep timer mode=%ld seconds=%.0f", (long)mode, seconds); }

// Haptics stand-ins.
void SGPlayFeedback(SGFeedback feedback) { NSLog(@"[harness] haptic %ld", (long)feedback); }
void SGSetMusicHapticsEnabled(BOOL on) { NSLog(@"[harness] music haptics %d", on); }
void SGMusicHapticsSettingsChanged(void) { NSLog(@"[harness] music haptics settings changed"); }
void SGLockScreenLyricsSettingsChanged(void) { NSLog(@"[harness] lock screen lyrics settings changed"); }

// Player state and speed stand-ins (used by LyricsAwake and HoldSpeed; the real ones are in the tweak).
SPTPlayerState *SGPlayerState(void) { return nil; }
void SGAddPlayerStateObserver(id<SGPlayerStateObserver> observer) { (void)observer; }
BOOL SGPlayerSpeedAllowed(void) { return NO; }
double SGPlayerSpeed(void) { return 1.0; }
void SGSetPlayerSpeed(double speed) { (void)speed; }

// Lyrics stand-ins.
NSString *SGLyricsTranslationLanguage(void) { return SGFlag(@"spotifyglass.lyrics.translationLanguage", NO) ? @"Spanish" : nil; }
NSString *SGLyricsTranslationTarget(void) { return @"en"; }
SGModRow *SGLyricsTranslationLanguageRow(void) {
    SGModRow *row = SGPageRow(@"Language", ^UIViewController *{ return nil; });
    row.value = ^NSString *{ return @"Any"; };
    return row;
}
SGModRow *SGLyricsWordTimingRow(void) { return SGOptionRow(@"Simulate word timing", nil, SGKeyLyricsSimulateWords); }
SGModRow *SGLyricsRomanisedRow(void) { return SGOptionRow(@"Romanized lyrics", nil, SGKeyLyricsRomanised); }
SGLyricsAlphabet SGLyricsAlphabetShown(void) {
    return SGInt(SGKeyLyricsAlphabet, 0) == SGLyricsAlphabetHangul ? SGLyricsAlphabetHangul : SGLyricsAlphabetLatin;
}
NSString *SGLyricsReading(NSString *text, BOOL japanese, SGLyricsAlphabet alphabet) {
    if (alphabet == SGLyricsAlphabetHangul && japanese) return @"텐조우 데 히카루";
    return japanese ? @"tenjou de hikaru" : nil;
}
static NSString *const kHarnessLyricsDelay = @"spotifyglass.lyricsDelay";
SGModRow *SGLyricsDelayRow(void) {
    return SGSliderRow(@"Delay", @"Shows the lyrics later than the music", 0, 1000, 25,
                       ^double { return SGInt(kHarnessLyricsDelay, 0); },
                       ^(double value) { SGSetInt(kHarnessLyricsDelay, lround(value)); },
                       ^NSString *(double value) { return [NSString stringWithFormat:@"%ld ms", lround(value)]; });
}
SGModRow *SGLyricsMeaningsRow(void) { return SGOptionRow(@"Line meanings", nil, SGKeyLyricsMeanings); }
SGModRow *SGTranslateEverySongRow(void) { return SGOptionRow(@"Translate every song", nil, SGKeyLyricsTranslateEverySong); }
SGModRow *SGSavedTranslationsRow(void) { SGModRow *row = SGPageRow(@"Saved translations", ^UIViewController *{ return nil; }); row.value = ^NSString *{ return @"None"; }; return row; }
SGLyricsMeaningsLevel SGLyricsMeaningsShown(void) { return (SGLyricsMeaningsLevel)SGInt(SGKeyLyricsMeanings, SGLyricsMeaningsOff); }
NSNotificationName const SGLyricsRomanisedDidChangeNotification = @"spotifyglass.lyricsRomanisedDidChange";
NSNotificationName const SGLyricsTranslationsDidChangeNotification = @"spotifyglass.lyricsTranslationsDidChange";

// Accent and artwork stand-ins.
void SGPickAccent(void) { NSLog(@"[harness] native colour picker"); }
void SGRPickAccent(void) { NSLog(@"[harness] redesign colour picker"); }
UIColor *SGRAccentColor(void) { return nil; }
NSString *SGRAccentLabel(void) { return @"Spotify green"; }
NSNotificationName const SGRNowPlayingArtworkDidChangeNotification = @"spotifyglass.redesign.artworkChanged";
UIImage *SGRNowPlayingArtwork(NSString **trackURI, NSString **identity) { return nil; }
NSNotificationName const SGRLyricsTextDidChangeNotification = @"spotifyglass.redesign.lyricsTextChanged";
@implementation SGRPalette
+ (void)paletteForImage:(UIImage *)image request:(SGRPaletteRequest)request completion:(void (^)(SGRPalette *))completion {
    if (completion) completion([SGRPalette new]);
}
+ (void)tintForImage:(UIImage *)image surface:(UIColor *)surface completion:(void (^)(UIColor *))completion {
    if (completion) completion(surface);
}
@end

// Tab picker stand-ins: Links and the navbar store.
__attribute__((constructor)) static void phase14NavbarConstants(void) {
    // The constants live in NavbarLayout.m in the tweak; expose the same names here.
}
NSString *const SGRNavbarID = @"id";
NSString *const SGRNavbarTitle = @"title";
NSString *const SGRNavbarURI = @"uri";
NSString *const SGRNavbarIcon = @"icon";
NSString *const SGRNavbarHidden = @"hidden";
NSArray<NSDictionary *> *SGRNavbarLayout(void) { return @[]; }
void SGRSetNavbarLayout(NSArray<NSDictionary *> *layout) {
    NSLog(@"[harness] set navbar layout %@", layout);
    for (NSDictionary *entry in layout) {
        NSLog(@"[harness] navbar entry %@ -> %@ (%@)", entry[SGRNavbarTitle], entry[SGRNavbarURI], entry[SGRNavbarIcon]);
    }
}
NSArray<NSString *> *SGRNavbarStock(void) { return @[@"Home", @"Search", @"Your Library"]; }
void SGRSetNavbarStock(NSArray<NSString *> *stock) {}
void SGRRefreshTabBar(void) { NSLog(@"[harness] refresh tab bar"); }
void SGRRefreshNowPlayingBar(void) { NSLog(@"[harness] refresh now playing bar"); }
NSURL *SGRNavbarTabURL(NSString *uri) { return uri.length ? [NSURL URLWithString:uri] : nil; }
SGLinkRoute SGSpotifyURIRoute(NSURL *uri, NSString **via) {
    NSString *string = uri.absoluteString ?: @"";
    if ([string hasPrefix:@"spotify:"]) return SGLinkRouteOpens;
    return SGLinkRouteNone;
}
NSURL *SGSpotifyURIFromText(NSString *text) {
    NSString *trimmed = [text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    if (!trimmed.length) return nil;
    if ([trimmed hasPrefix:@"spotify:"]) return [NSURL URLWithString:trimmed];
    NSRange range = [trimmed rangeOfString:@"open.spotify.com/"];
    if (range.location != NSNotFound) {
        NSString *tail = [trimmed substringFromIndex:range.location + range.length];
        if ([tail hasPrefix:@"intl-"]) {
            NSRange slash = [tail rangeOfString:@"/"];
            if (slash.location != NSNotFound) tail = [tail substringFromIndex:slash.location + 1];
        }
        NSArray<NSString *> *parts = [tail componentsSeparatedByString:@"/"];
        NSArray<NSString *> *kinds = @[@"playlist", @"track", @"album", @"artist", @"episode", @"show"];
        if (parts.count >= 2 && [kinds containsObject:parts[0]]) {
            NSString *ident = [parts[1] componentsSeparatedByString:@"?"].firstObject;
            if (ident.length) return [NSURL URLWithString:[NSString stringWithFormat:@"spotify:%@:%@", parts[0], ident]];
        }
    }
    return nil;
}

// Font setting stand-ins (Fonts.x owns these in the tweak).
NSArray<NSString *> *SGAppFontNames(void) { return @[@"Default", @"San Francisco", @"SF Rounded", @"New York", @"SF Mono"]; }
NSArray<NSString *> *SGAppFontFamilies(void) { return @[@"Avenir Next", @"Helvetica Neue", @"Futura", @"Gill Sans", @"Optima"]; }
SGAppFont SGAppFontChosen(void) {
    NSInteger value = SGInt(SGKeyAppFont, SGAppFontSpotify);
    return value >= SGAppFontSpotify && value <= SGAppFontFamily ? (SGAppFont)value : SGAppFontSpotify;
}

// Listening stats stand-ins (ListeningStats.m owns the live log in the tweak). The page and the
// log maths are real; this just hands it a few sample plays so the layout can be rendered.
static SGPlay *samplePlay(int64_t end, int64_t ms, NSString *title, NSString *artist, NSString *album) {
    SGPlay *play = [SGPlay new];
    play.end = end;
    play.ms = ms;
    play.uri = [NSString stringWithFormat:@"spotify:track:%@", title];
    play.title = title;
    play.artist = artist;
    play.album = album;
    return play;
}
SGPlayLog *SGListeningLog(void) {
    static SGPlayLog *log;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        log = [[SGPlayLog alloc] initWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:@"phase14-sample-plays.log"]];
        [log erase];
        int64_t now = (int64_t)NSDate.date.timeIntervalSince1970;
        [log merge:@[
            samplePlay(now - 3600, 180000, @"Midnight City", @"M83", @"Hurry Up, We're Dreaming"),
            samplePlay(now - 7200, 168000, @"Starboy", @"The Weeknd", @"Starboy"),
            samplePlay(now - 90000, 195000, @"Midnight City", @"M83", @"Hurry Up, We're Dreaming"),
            samplePlay(now - 172800, 205000, @"Blinding Lights", @"The Weeknd", @"After Hours"),
        ]];
    });
    return log;
}

