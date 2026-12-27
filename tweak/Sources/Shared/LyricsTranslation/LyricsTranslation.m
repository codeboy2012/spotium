// Reused from PwEevee 3.6.2 (owner-authorized; see LOCKED-FEATURE-IMPORT-PLAN.md). Adapted for Spotium:
// SGLyricsSongName reads only the player track (no LocalFiles module). The on-device translator lives
// in OnDeviceTranslation.swift (GPL-3.0, adapted from Vitrine).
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
    row.noRestart = YES;
    row.changed = ^(BOOL on) {
        [NSNotificationCenter.defaultCenter postNotificationName:SGLyricsTranslationsDidChangeNotification object:nil];
    };
    return row;
}
