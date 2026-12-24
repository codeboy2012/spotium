// Local Files (written for Spotium): audio files kept in Spotify's Documents folder, shown in
// "Your Files", and played through Spotify's own player as spotify:local: URIs.
//
// An audio file's URI carries the tags Spotify indexes it by:
//     spotify:local:<artist>:<album>:<title>:<seconds>
// Each text part is form encoded ("+" for a space, other bytes percent escaped). Edits made in the
// app are laid over those tags by URI; the file itself is never changed. Covers picked for a file
// live in Application Support/spoti.pw/Local file covers and reach Spotify's image loader through
// spotify:localfileimage:<escaped path>.
//
// Threading: scanning and library reads may run on any thread; importing, editing and UI run on main.
#import <UIKit/UIKit.h>
@class SPTPlayerTrack;

// URI -> {title, artist, album, cover (a file name in SGLocalCoversDirectory), number}.
#define SGKeyLocalFilesEdits @"spotifyglass.localFiles.edits"

// Posted on the main thread after the library is rescanned or files are imported.
extern NSNotificationName const SGLocalFilesDidChangeNotification;
// Posted on the main thread after a file's names or cover are saved, object the URI.
extern NSNotificationName const SGLocalFileEditsDidChangeNotification;

#pragma mark - a file

@interface SGLocalFile : NSObject
@property (nonatomic, copy, readonly) NSString *path;          // absolute path in Documents
@property (nonatomic, copy, readonly) NSString *relativePath;  // relative to Documents
// The file's own tags, as scanned from the audio file (never from edits).
@property (nonatomic, copy, readonly) NSString *title;
@property (nonatomic, copy, readonly) NSString *artist;
@property (nonatomic, copy, readonly) NSString *album;
@property (nonatomic, readonly) NSTimeInterval duration;
@property (nonatomic, strong, readonly) UIImage *artwork;      // embedded artwork, nil if none
@property (nonatomic, copy, readonly) NSString *uri;
// The names and cover shown to the user: stored edits over the file's own tags.
@property (nonatomic, copy, readonly) NSString *displayTitle;
@property (nonatomic, copy, readonly) NSString *displayArtist;
@property (nonatomic, copy, readonly) NSString *displayAlbum;
@property (nonatomic, strong, readonly) UIImage *displayArtwork;   // picked cover, else embedded
@end

#pragma mark - URIs and edits

NSArray<NSString *> *SGLocalAudioExtensions(void);   // mp3, m4a, flac, wav, aac, alac, ogg
BOOL SGLocalFileIs(NSString *uri);                    // a spotify:local: URI (or its lyrics key)
NSString *SGLocalFileDocumentsPath(void);
NSString *SGLocalFileEncodePart(NSString *text);      // "+" for a space, percent escapes otherwise
NSString *SGLocalFileURI(NSString *artist, NSString *album, NSString *title, NSTimeInterval duration);
// The file's own names decoded from its URI: title, artist, album (when non-empty) and seconds.
NSDictionary<NSString *, id> *SGLocalFileTags(NSString *uri);
// The names the user sees: tags with the stored edit over them. Takes a URI or lyrics key.
NSDictionary<NSString *, id> *SGLocalFileInfo(NSString *uri);
// The lyrics key: the URI, then "#<number>" after the first rename so lyrics follow new names.
// A cover-only edit keeps the key. nil for anything but a local file.
NSString *SGLocalFileLyricsKey(NSString *uri);

// The stored edit for a URI, nil when there is none. Safe from any thread.
NSDictionary<NSString *, id> *SGLocalFileEditFor(NSString *uri);
// Saves edited names (empty or unchanged names fall back to the file's own) and a cover.
// `cover` non-nil stores a new cover; `keepCover` NO drops a stored cover. An edit that matches
// the file's own tags with no cover is removed. Main thread. NO with an error on a bad file/image.
BOOL SGLocalFileSaveEdit(NSString *uri, NSDictionary<NSString *, NSString *> *names, UIImage *cover,
                         BOOL keepCover, NSError **error);
NSString *SGLocalCoversDirectory(void);
NSString *SGLocalCoverPath(NSDictionary<NSString *, id> *edit);
void SGLocalClearCovers(void);                        // drops stored covers and their edits' cover field
// Spotify's local-file image address for a stored cover path, and the path back (nil if foreign).
NSString *SGLocalFileCoverURL(NSString *path);
NSString *SGLocalFileCoverPathFromURL(NSString *url);

#pragma mark - library, scan and import

// Scans Documents recursively for supported audio (skipping hidden files and the mod's spoti.pw
// folder), reads tags, duration and embedded artwork with AVFoundation, updates the cache and
// returns the new list. Synchronous; call off the main thread. No notification is posted.
NSArray<SGLocalFile *> *SGLocalScanDocuments(void);
// The last scan's list; scans once if none yet. Returns a snapshot.
NSArray<SGLocalFile *> *SGLocalLibrary(void);
// Rescans now and posts SGLocalFilesDidChangeNotification. Synchronous; call off main.
void SGLocalLibraryReload(void);
// Case- and diacritic-insensitive search over displayed title, artist, album and file name.
NSArray<SGLocalFile *> *SGLocalSearchFiles(NSArray<SGLocalFile *> *files, NSString *query);
// Copies picked audio files into Documents (unique names, never into spoti.pw), then rescans and
// posts SGLocalFilesDidChangeNotification on the main thread. May run off the main thread. YES when
// at least one file was copied; NO with an error when none could be copied.
BOOL SGLocalImportURLs(NSArray<NSURL *> *urls, NSError **error);
// Plays the file through Spotify's player. Returns YES when the play command was sent.
BOOL SGLocalPlayFile(SGLocalFile *file);

#pragma mark - pages

// Local Files settings: Open Your Files, Imported lyrics files, Clear Downloaded Covers.
UIViewController *SGLocalFilesSettingsPage(void);
// Your Files: searchable list of audio files with artwork, duration, play and edit actions.
UIViewController *SGYourFilesBrowserPage(void);
