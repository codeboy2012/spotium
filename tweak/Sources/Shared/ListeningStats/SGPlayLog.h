// The plays Listening stats counts, kept on the phone: recorded as they happen, merged in from Spotify's own
// data export, and added up into tops for a period. Foundation only, so the Mac harness
// (harness/phase7) builds it as the tweak does.
//
// Adapted for Spotium from Vitrine's Shared/ListeningStats/SGPlayLog.h (GPL-3.0; Vitrine
// contributors; audited at commit 25deb9a6c40ed23696f982c8744a3b7daf0757a8; see
// docs/research/vitrine/vitrine-porting-status.md). The export's marker for a counted short play
// is written as spotium_counted; vitrine_counted is still read so an earlier export imports.
//
// The log is a text file of one play per line, appended to as plays end, so recording costs one write:
//     end <tab> ms <tab> uri <tab> title <tab> artist <tab> album
// `end` is when the play stopped, in Unix seconds, which is what both of Spotify's export shapes record.
//
// Threading: an SGPlayLog is used from one thread (the main one in the tweak). The parsers are pure and
// run on any.
#import <Foundation/Foundation.h>

@interface SGPlay : NSObject
@property (nonatomic) int64_t end;   // Unix seconds, when the play stopped
@property (nonatomic) int64_t ms;    // how long it was listened to
@property (nonatomic, copy) NSString *uri, *title, *artist, *album;   // uri and album may be empty, never nil
@end

// A play counts once it has run 30 s, or half of a track shorter than a minute.
enum { SGPlayMinimumMs = 30000 };
BOOL SGPlayCounts(double listenedSeconds, double durationSeconds);

// The plays in one of the export's JSON files, either shape: StreamingHistory_music_*.json (endTime,
// artistName, trackName, msPlayed) or the extended Streaming_History_Audio_*.json (ts, ms_played,
// master_metadata_*, spotify_track_uri). Podcasts and plays under SGPlayMinimumMs are left out, but for the
// short plays SGExtendedHistoryJSON marks as counted. Nil when
// the data is not one of those files.
NSArray<SGPlay *> *SGPlaysFromExport(NSData *json);
// The plays as an extended streaming history file, oldest first, with the keys SGPlaysFromExport reads: ts
// (the end, "2024-05-01T18:04:12Z" in UTC), ms_played, master_metadata_track_name,
// master_metadata_album_artist_name, master_metadata_album_album_name and spotify_track_uri (null when empty).
// Imported again it adds nothing, as merge already has every play in it.
NSData *SGExtendedHistoryJSON(NSArray<SGPlay *> *plays);
// The .json files inside a zip, such as the export as Spotify mails it. Empty when it is not a zip.
NSArray<NSData *> *SGJSONFilesInZip(NSData *zip);

@interface SGPlayLog : NSObject
- (instancetype)initWithPath:(NSString *)path;
// Every play, read from the file the first time it is asked for.
@property (nonatomic, readonly) NSArray<SGPlay *> *plays;
- (void)record:(SGPlay *)play;
// Waits for the writes record, merge and erase queued: the app is about to exit.
- (void)flush;
// Adds the plays the log does not have yet, and answers how many that was: a play it has is the same
// track and artist ending within 90 s of it, which covers the basic export's whole minutes and a
// clock's drift, so importing a file twice, or both shapes of one export, adds nothing.
- (NSUInteger)merge:(NSArray<SGPlay *> *)plays;
- (void)erase;
// Lets go of the plays read from the file; the next ask reads it again. The file is untouched.
- (void)forget;
@end

// One line of a top list: a track (detail is its artist), an artist (no detail) or an album (its artist).
@interface SGStatEntry : NSObject
@property (nonatomic, copy) NSString *name, *detail;
@property (nonatomic) NSUInteger plays;
@property (nonatomic) int64_t ms;
@end

@interface SGStats : NSObject
@property (nonatomic) NSUInteger plays;
@property (nonatomic) int64_t ms;
// The most played artist of the same plays, or nil when there are none: what the stats page reads as "Mostly".
@property (nonatomic, strong) SGStatEntry *topArtist;
// Most played first, then most listened to; at most `top` of each.
@property (nonatomic, copy) NSArray<SGStatEntry *> *tracks, *artists, *albums;
@end

// The plays that ended at or after `since` (Unix seconds; 0 for all of them), added up.
SGStats *SGStatsSince(NSArray<SGPlay *> *plays, int64_t since, NSUInteger top);
// The plays that ended in [since, until), added up; `until` 0 means no upper bound.
SGStats *SGStatsBetween(NSArray<SGPlay *> *plays, int64_t since, int64_t until, NSUInteger top);

// Local calendar helpers, in the phone's time zone and calendar, for period starts, streaks and "When you
// listen". Pure: they read no log or settings, so the Mac harness tests them.
int64_t SGDayStart(int64_t when);     // local midnight at or before `when`
int64_t SGWeekStart(int64_t when);    // first day of the local week (the calendar's first weekday)
int64_t SGMonthStart(int64_t when);
int64_t SGYearStart(int64_t when);
// How many days in a row with at least one play: the answer is the run ending today (or yesterday, while
// today has no play yet); `best`, when not NULL, is the longest run in the whole log.
NSUInteger SGPlayStreaks(NSArray<SGPlay *> *plays, int64_t now, NSUInteger *best);
// 24 local-hour buckets of listening time in ms (index 0 is 00:00-00:59), for plays ending in [since, until);
// `until` 0 means no upper bound. A play counts in the hour it ended in.
void SGHourCounts(NSArray<SGPlay *> *plays, int64_t since, int64_t until, int64_t counts[24]);
// The hour with the most listening time, the earliest on a tie, or -1 when every bucket is empty.
NSInteger SGBusiestHour(const int64_t counts[24]);
