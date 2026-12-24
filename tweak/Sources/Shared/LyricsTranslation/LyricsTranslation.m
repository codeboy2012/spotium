// Reused from PwEevee 3.6.2 (owner-authorized; see LOCKED-FEATURE-IMPORT-PLAN.md). Adapted for Spotium:
// SGLyricsSongName reads only the player track (no LocalFiles module), and SGOnDeviceTranslation is an
// independent placeholder that reports unavailability rather than the held Taurus-identical Swift file.
#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import "Settings/SGPageStyle.h"
#import "Shared/Lyrics/Lyrics.h"
#import "Shared/LyricsSources/LyricsSources.h"
#import "Headers/SPTPlayer.h"
#import "LyricsTranslation.h"

NSNotificationName const SGLyricsTranslationsDidChangeNotification = @"spotifyglass.lyricsTranslationsDidChange";

NSString *SGLyricsSongName(NSString *trackID) {
    SPTPlayerTrack *track = trackID ? SGKaraokeTrackFor(trackID) : nil;
    NSString *title = track.trackTitle, *artist = track.artistName;
    if (![title isKindOfClass:NSString.class] || !title.length) return nil;
    return [artist isKindOfClass:NSString.class] && artist.length ? [NSString stringWithFormat:@"\u201C%@\u201D by %@", title, artist]
                                                                     : [NSString stringWithFormat:@"\u201C%@\u201D", title];
}

NSString *SGLyricsTranslationTarget(void) {
    return SGLyricsTranslationLanguage() ?: NSLocale.preferredLanguages.firstObject ?: @"en";
}

SGModRow *SGTranslateEverySongRow(void) {
    SGModRow *row = SGOptionRow(@"Translate any song", @"The lyrics' translate menu for songs that already read as your language",
                                SGKeyLyricsTranslateEverySong);
    row.changed = ^(BOOL on) {
        [NSNotificationCenter.defaultCenter postNotificationName:SGLyricsTranslationsDidChangeNotification object:nil];
    };
    return row;
}

#pragma mark - on device placeholder

@implementation SGOnDeviceTranslation

+ (BOOL)translationAvailable {
    return NO;
}

+ (BOOL)appleIntelligenceAvailable:(NSString *)languageTag {
    return NO;
}

+ (void)translate:(NSArray<NSString *> *)lines to:(NSString *)languageTag done:(void (^)(NSArray<NSString *> *, NSString *))done {
    if (!done) return;
    dispatch_async(dispatch_get_main_queue(), ^{
        done(nil, @"On-device translation is not available in this build. Choose the public translator or a cloud model on the Lyrics page.");
    });
}

+ (void)translateWithAppleIntelligence:(NSArray<NSString *> *)lines to:(NSString *)languageTag song:(NSString *)song
                              progress:(void (^)(NSArray<NSString *> *))progress
                                  done:(void (^)(NSArray<NSString *> *, NSString *))done {
    if (!done) return;
    dispatch_async(dispatch_get_main_queue(), ^{
        done(nil, @"Apple Intelligence translation is not available in this build.");
    });
}

@end
