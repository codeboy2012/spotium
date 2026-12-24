// Foundation-only rules shared by Pixie's host glue (PixieDownloads, the menus, offline lyrics):
// Spotify URI shapes, the engine's offline-state codes, the short menu read timeout and a
// one-shot callback gate. Kept free of UIKit and the engine so `harness/pixie` can host-test them.
// The URI rule is the engine's own (vendor/vitrine-pixie NativeDownloads/src/Spotify/OfflineLyrics.m
// entityURI): spotify:<kind>:<22 base62 characters>, nothing else.
#import <Foundation/Foundation.h>

// Whether Pixie is loaded and `uri` is a Spotify track it can download (not an episode, a local file or the DJ).
BOOL SGPixieIsTrackURI(id uri);
// The 22-character track id from an exact spotify:track: URI (NSString or NSURL), else nil.
NSString *SGPixieTrackIDFromURI(id uri);
// Whether `uri` is an exact spotify:artist: URI (NSString or NSURL).
BOOL SGPixieIsArtistURI(id uri);
// The canonical spotify:artist: string for `uri`, or nil when it is not an exact artist URI.
NSString *SGPixieArtistURIString(id uri);

typedef NS_ENUM(NSInteger, SGPixieTrackState) {
    SGPixieTrackUnknown,        // Pixie could not read it in time: offer Download as before
    SGPixieTrackNotDownloaded,  // includes a failed or expired download, which a new download fixes
    SGPixieTrackDownloading,    // downloading, waiting, or waiting for a redownload
    SGPixieTrackDownloaded,
};
// Spotify's offline codes, as Pixie's header lists them: 0 not downloaded, 1 error, 2 expired,
// 3 downloaded, 4 awaiting redownload, 5 downloading, 6 waiting, 7 waiting over the device limit,
// -1 unreadable. Any other value is treated as unknown instead of guessed at.
SGPixieTrackState SGPixieTrackStateForCode(NSInteger code);

// A menu read's wait: 0 for zero/negative/NaN, at most `maximum` (seconds). Infinity is `maximum`.
NSTimeInterval SGPixieClampTimeout(NSTimeInterval timeout, NSTimeInterval maximum);

// Lets exactly one caller through, from any thread; every later claim returns NO. Used so an
// engine callback that answers twice (or from two threads) reaches UIKit and the caller once.
@interface SGPixieOnce : NSObject
- (BOOL)claim;
@end
