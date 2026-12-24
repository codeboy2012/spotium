// Listening stats (Phase 7; feature CH-DA-04), under either look: plays counted on the phone as they
// happen, Spotify's own data export merged in, and the top tracks, artists and albums of a week, a
// month, a year and all time.
//
// Adapted for Spotium from Vitrine's Shared/ListeningStats/ListeningStats.h (GPL-3.0; Vitrine
// contributors; audited at commit 25deb9a6c40ed23696f982c8744a3b7daf0757a8; see
// docs/research/vitrine/vitrine-porting-status.md). Changes for Spotium: the log lives in
// Application Support/Spotium, the export is named Streaming_History_Audio_Spotium.json, and the
// page uses Spotium's alert and share helpers.
//
//     SGPlayLog.m            the log, the export's parsers and the adding up; the Mac harness runs it
//     ListeningStats.m       the player watched, a play written down once it counts
//     ListeningStatsPage.m   the page, and the export picked and imported
//
// Nothing leaves the phone: the log is a file in Application Support, out of the settings backup.
// Threading: main thread only.
#import <UIKit/UIKit.h>

@class SGPlayLog;

// Plays are written down unless this is switched off; it applies at once.
#define SGKeyListeningStats @"spotifyglass.stats.record"

SGPlayLog *SGListeningLog(void);
UIViewController *SGListeningStatsPage(void);
// What the Mod Settings row reads out: On or Off.
NSString *SGListeningSummary(void);
