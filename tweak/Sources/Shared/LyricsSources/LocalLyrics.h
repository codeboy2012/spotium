// Imported LRC files: the user's own .lrc files, kept in Documents/spoti.pw/Lyrics. A file can be
// linked to the track playing when it is imported, or matched later by its [ti:] and [ar:] tags (or
// an "Artist - Title" file name) folded to letters and digits. The Lyrics page has its own page for
// importing, linking and deleting them; the lyrics source chain asks this source first.
#import <UIKit/UIKit.h>
#import "Shared/LyricsSources/LyricsSources.h"

// Track URI -> the name of the linked .lrc file, stored as a dictionary.
#define SGKeyImportedLRCLinks @"spotifyglass.localFiles.lrcLinks"

// The source's key in the lyrics sources order, and its ask. It needs no track name: a linked file
// is found by track URI, and a local file URI carries its own artist and title.
extern NSString *const SGImportedLRCKey;
extern SGLyricsAsk SGImportedLRCAsk;

// The imported file names, sorted. Safe from any thread.
NSArray<NSString *> *SGImportedLRCFiles(void);
// Copies an .lrc file in (refusing empty files, files over 1 MB, non-UTF-8/UTF-16 text, and files
// without a lyric line), linked to `uri` when it is not empty. Main thread. Returns the kept name,
// or nil with an error to show.
NSString *SGImportLRC(NSURL *url, NSString *uri, NSError **error);
// Saves pasted lyric text as a new .lrc file, linked to `uri` when it is not empty. Accepts timed
// LRC and plain untimed lyric lines; refuses empty text, text over 1 MB and text with no lyric
// lines. `suggestedName` is used for the file name when it has no .lrc extension. Main thread.
// Returns the kept name, or nil with an error to show.
NSString *SGImportLRCText(NSString *text, NSString *suggestedName, NSString *uri, NSError **error);
// Removes a file and every link to it. Main thread.
BOOL SGDeleteImportedLRC(NSString *name);
// The file linked to a track URI, or nil. Safe from any thread.
NSString *SGImportedLRCLinkedTo(NSString *uri);
// Links an imported file to a track URI, or removes that link. Main thread.
void SGImportedLRCLink(NSString *uri, NSString *name);
void SGImportedLRCUnlink(NSString *uri);
// The lines for a track: its linked file, else the first file whose title and artist match. Safe
// from any thread. nil when no imported file matches.
SGLyricsResult *SGImportedLRCFor(NSString *trackID, NSString *title, NSString *artist);
// One line about an imported file for its row: title, artist, line count and timing. Main thread.
NSString *SGImportedLRCDetail(NSString *name);
// Posted on the main thread after an import, a delete or a link change.
extern NSNotificationName const SGImportedLRCDidChangeNotification;

// LocalLyricsPage.m
UIViewController *SGImportedLRCPage(void);
