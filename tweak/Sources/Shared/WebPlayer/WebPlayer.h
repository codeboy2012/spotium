// Web Player (written for Spotium): an opt-in second-screen page served from this iPhone on the
// local Wi-Fi network. It shows what Spotify is playing, including cover art, progress, transport
// controls and synchronized live lyrics. The sound stays on the phone. It is not Web Jam: the page
// does not stream audio, take song requests or keep a shared queue. This header is the public surface the
// settings list and Mod Settings call; WebPlayerModel/HTTP/Runtime keep the internals.
#import <UIKit/UIKit.h>

// Off until the user turns it on in Mod Settings > Web Player.
#define SGKeyWebPlayer @"spotifyglass.webplayer"
// Off at every launch; the public link exists only after the user confirms it in the settings page.
#define SGKeyWebPlayerTunnel @"spotifyglass.webplayer.tunnel"

// Posted on the main thread when the server starts or stops, or the join address changes.
extern NSNotificationName const SGWebPlayerDidChangeNotification;
// Posted on the main thread when a verified replacement tunnel gets a different public URL.
extern NSNotificationName const SGWebPlayerPublicURLDidChangeNotification;

// Stores the switch and starts or stops the local server at once. Main thread.
void SGWebPlayerApplyEnabled(BOOL on);
// Starts the runtime if the stored switch is on; called once at load. Main thread.
void SGWebPlayerStartIfEnabled(void);
BOOL SGWebPlayerIsEnabled(void);
// "http://<wifi-ip>:8787" while listening on Wi-Fi, nil otherwise.
NSString *SGWebPlayerJoinURL(void);
// "Off", "Waiting for Wi-Fi and the listener", "Could not start the server on port 8787" or
// "Serving at http://<wifi-ip>:8787".
NSString *SGWebPlayerStatus(void);
// Short value for the Web Player row in Mod Settings ("Off" or "On").
NSString *SGWebPlayerSummary(void);
// The Web Player settings page: switch, join address and share/copy/QR/open actions.
UIViewController *SGWebPlayerSettingsPage(void);
