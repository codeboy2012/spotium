// Pixie's runtime entry points, looked up in the loaded SpotifyAudioProbe.dylib so the tweak still
// builds and runs when the engine is absent. Adapted from Vitrine's Shared/Pixie/PixieDownloads.h
// (GPL-3.0; see vendor/vitrine-pixie/SPOTIUM-INTEGRATION.md).
#import <UIKit/UIKit.h>
#import "PixieCore.h"

BOOL SGPixieLoaded(void);
// Resolves `name` only when the mapped SpotifyAudioProbe.dylib image exports it; never from another image.
void *SGPixieProbeSymbol(const char *name);
// Whether the loaded engine exports the artist download picker.
BOOL SGPixieCanShowArtistDownloads(void);
// Presents Pixie's download picker for the artist at `uri` over `presenter`. Main thread.
void SGPixieShowArtistDownloads(NSString *uri, NSString *name, UIViewController *presenter);

// Whether Pixie is loaded and `uri` is a Spotify track it can download (not an episode, a local file or the DJ).
// `uri` must be an exact spotify:track: URI (22 base62 characters after the prefix), the engine's own rule.
BOOL SGPixieCanDownloadTrack(NSString *uri);
// Starts Pixie's download of `uri` and shows each status line in Pixie's banner. Main thread;
// calls made from another thread are moved to the main thread. The first progress line and the first
// completion are shown once; repeated engine callbacks are ignored.
void SGPixieDownloadTrack(NSString *uri, NSString *title);
// Asks Pixie for the track's download state. `done` runs once on the main thread, with Unknown when Pixie has
// not answered within `timeout` seconds. A nil `done` is ignored.
void SGPixieReadTrackState(NSString *uri, NSTimeInterval timeout, void (^done)(SGPixieTrackState state));

// The Mod Settings page and its row summary. The page is Pixie's own manager page when the engine is
// loaded; otherwise it is an explanatory page that says the engine is not in this build.
UIViewController *SGPixieSettingsPage(void);
NSString *SGPixieRowSummary(void);
// Creates the engine's own settings page, or nil when the engine's factory symbol is absent.
UIViewController *SGPixieCreateDownloadsSettings(void);


// Account-attribute rewriting and the build-time offline capability flags, read from the engine.
BOOL SGPixieCanRewriteAttributes(void);
NSData *SGPixieRewriteAccountAttributes(NSData *body);
BOOL SGPixieOfflineBackupPatched(void);

// Whether the build patched Spotify to read the offline lyrics table.
BOOL SGPixieOfflineLyricsPatched(void);
// Fetches track metadata through the engine's restricted symbol; calls `done` on the main thread with
// nil when the engine or metadata is unavailable, or when the engine has not answered within 30 s.
// A nil `done` is ignored; `done` is called at most once.
void SGPixieFetchOfflineLyricsMetadata(NSString *trackURI, void (^done)(NSDictionary *metadata));
