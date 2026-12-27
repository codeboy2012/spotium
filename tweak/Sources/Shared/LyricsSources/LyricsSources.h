// Where lyrics come from. Every source answers the same question — what are this track's lines, and
// how finely are they timed — and the chain asks them in the order the Lyrics page puts them in,
// keeping the best answer rather than the first: a source with only plain text does not shut out a
// later one that times every word.
//
// SGTTML.m reads the TTML that Apple Music's own lyrics are written in, which is what BiniLyrics,
// Unison and AMLL serve. It is the only shape carrying a second voice and the (oh, aye) sung under a
// line; every other source times lines, or the words inside them, and nothing more.
#import <UIKit/UIKit.h>
#import "Shared/Lyrics/Lyrics.h"
#import "LyricsExtraParsers.h"

// The sources in the order they are asked, as their keys. Unset means the order below on a fresh
// install; an empty stored list keeps every source off, and a stored list keeps exactly the selected
// sources in the user's order.
#define SGKeyLyricsProviders @"spotifyglass.lyricsProviders"
// Offers the lyrics card on tracks Spotify itself has no lyrics for.
#define SGKeyLyricsAllTracks @"spotifyglass.lyricsAllTracks"
// Names the source the shown lines came from, on the full screen page.
#define SGKeyLyricsCredit @"spotifyglass.lyricsCredit"
// The language a line's translation is asked for in, as an index into SGLyricsTranslationLanguages;
// unset or 0 takes whatever translation the source has.
#define SGKeyLyricsTranslationLanguage @"spotifyglass.lyricsTranslationLanguage"

// A page a source's credit links to, as SpicyLyrics.m's terms require for community syncs.
@interface SGLyricsLink : NSObject
@property (nonatomic, copy) NSString *title;
@property (nonatomic, strong) NSURL *url;
@end

// What a source answers with, and what the chain merges several of into one.
@interface SGLyricsResult : NSObject
@property (nonatomic, copy) NSString *provider;   // the credit text of the source the lines came from
@property (nonatomic) BOOL synced;                // the lines have starts of their own
@property (nonatomic) BOOL wordTimed;             // the words inside them are timed, not estimated
// Every line as Spotify's lyrics page takes it: ♪ over a break and an empty last line where the
// singing ends. Starts are in milliseconds, all 0 when not synced. nil when a source times words
// but has no text for Spotify's own page.
@property (nonatomic, copy) NSArray<NSNumber *> *starts;
@property (nonatomic, copy) NSArray<NSString *> *texts;
@property (nonatomic, copy) NSArray<SGKaraokeLine *> *karaokeLines;
// What the source learned about the track on the way, for the sources asked after it: one that
// matched the track by Spotify's id knows the title and artist the ones searching by name need.
@property (nonatomic, copy) NSString *title, *artist, *album;
@property (nonatomic) NSInteger seconds;
@property (nonatomic) BOOL instrumental;
// Credit details from sources whose terms ask for them (SpicyLyrics.m): pages to open on a tap and
// whether the credit must show even when the Show source switch is off.
@property (nonatomic, copy) NSArray<SGLyricsLink *> *creditLinks;
@property (nonatomic) BOOL creditRequired;
@end

// What is known about the track when a source is asked. Only trackID is always there; the rest is
// filled in by the player, and by whichever source answered before.
@interface SGLyricsQuery : NSObject
@property (nonatomic, copy) NSString *trackID;   // Spotify's base62 id
@property (nonatomic, copy) NSString *title, *artist, *album;
@property (nonatomic) NSInteger seconds;
@end

// The lines as Spotify's own page takes them, ♪ over a break and an empty line at the end.
void SGLyricsPageLines(NSArray<SGKaraokeLine *> *lines, NSArray<NSNumber *> **starts, NSArray<NSString *> **texts);
// Sorts a synced result's parallel starts/texts arrays chronologically (stable for equal starts) so
// the offline cache and other stores never keep out-of-order lines; untimed results are left alone.
void SGLyricsNormalizeTextsAndStarts(SGLyricsResult *result);

// Calls back on the main queue, nil when the source has nothing for the track.
typedef void (^SGLyricsAsk)(SGLyricsQuery *query, void (^done)(SGLyricsResult *result));

@interface SGLyricsProvider : NSObject
@property (nonatomic, copy) NSString *key;      // stored in the order, never shown
@property (nonatomic, copy) NSString *name;     // "BiniLyrics", what the credit reads
@property (nonatomic, copy) NSString *detail;   // one line under the name on the Lyrics page
// Searches by title and artist, so it has nothing to ask with until someone has named the track.
// Musixmatch matches by Spotify's id and can go without.
@property (nonatomic) BOOL needsName;
@property (nonatomic, copy) SGLyricsAsk ask;
@end

// Every source there is, in the order a fresh install asks them.
NSArray<SGLyricsProvider *> *SGLyricsAllProviders(void);
SGLyricsProvider *SGLyricsProviderFor(NSString *key);
// The keys in the user's order, the ones switched off left out. An empty list means the mod leaves
// Spotify's own lyrics alone.
NSArray<NSString *> *SGLyricsOrder(void);
// Stores the order, drops every kept and missing answer so the next request asks the new order,
// and posts SGLyricsOrderDidChangeNotification on the main queue.
void SGLyricsSetOrder(NSArray<NSString *> *keys);
extern NSNotificationName const SGLyricsOrderDidChangeNotification;
BOOL SGLyricsEnabled(void);   // any source at all is on
// Drops every kept and missing answer after imported files, links or the order change, so the next
// request asks the sources again. Main queue work runs at once when called on it.
void SGLyricsForgetAll(void);
// Drops one track's kept answer, missing mark and credit, and invalidates any walk already in
// flight for it, so a refresh asks the sources again and a stale answer cannot be kept.
void SGLyricsForgetTrack(NSString *trackID);
// Names a track from metadata outside the player (Pixie's downloaded catalog), so sources that search by
// title and artist can name it before the player reports it.
void SGLyricsNoteTrackNames(NSString *trackID, NSString *title, NSString *artist);

// Asks the sources in order and merges what they give, on the main queue. nil when none had lyrics.
void SGLyricsFetch(NSString *trackID, void (^done)(SGLyricsResult *result));
// NO once every source has said it has nothing for the track; safe from any thread.
BOOL SGLyricsMayHave(NSString *trackID);
// Starts the walk for a track before anyone has asked, so the answer is in when Spotify's request
// comes; a walk already run or running is left alone. Safe from any thread.
void SGLyricsPrefetch(NSString *trackID);
// What Spotify's own metadata says of a track: 1 has lyrics, 0 has none, -1 not seen yet. The
// player-track hook notes it; the request hook reads it to send a track Spotify has none for to
// the donor. Safe from any thread.
NSInteger SGLyricsSpotifyHas(NSString *trackID);
void SGLyricsNoteSpotifyHas(NSString *trackID, BOOL has);
// The remote-config values the lyrics feature forces while a source is on, nil for any other flag:
// the player gives its cards this long to load before it shows the list without the slow ones, and
// a source of the mod's can take longer than Spotify's default to answer.
id SGLyricsForcedFlag(NSString *key);
// Set on the requests the mod sends to spclient itself, so the request hook leaves them alone.
extern NSString *const SGLyricsOwnRequestKey;
// The name of the source the lines shown for the track came from, nil until they arrive.
NSString *SGLyricsCreditFor(NSString *trackID);
void SGLyricsSetCredit(NSString *trackID, NSString *name);
// What the walk learned of a credit, by its text: whether it must show, and the links it carries.
// SGLyricsCreditLinks takes the credit or any text holding it. Main queue.
BOOL SGLyricsCreditRequired(NSString *credit);
NSArray<SGLyricsLink *> *SGLyricsCreditLinks(NSString *text);
// Turns an install's old Musixmatch switches into an order. Called once, before anything reads one.
void SGLyricsMigrateLegacyKeys(void);

// The requests the sources share; each calls back on the main queue. The convenience calls below
// pass nil when the request or HTTP status failed; the Reply variants also pass the body, status
// and headers so a source can classify a 2xx HTML or error page itself.
NSURL *SGLyricsURL(NSString *base, NSDictionary<NSString *, NSString *> *query);
void SGLyricsGetJSON(NSURL *url, NSDictionary<NSString *, NSString *> *headers, void (^done)(id root));
// The same with the reply's status and headers, and the body read whatever the status: an error's
// body says why. reply is nil when the request never got an answer.
void SGLyricsGetJSONReply(NSURL *url, NSDictionary<NSString *, NSString *> *headers,
                          void (^done)(id root, NSHTTPURLResponse *reply));
void SGLyricsGetText(NSURL *url, void (^done)(NSString *text));
// The text reply with its status and headers, so a source can reject an HTML challenge page that
// came back with a 200 instead of keeping it as "no lyrics".
void SGLyricsGetTextReply(NSURL *url, NSDictionary<NSString *, NSString *> *headers,
                          void (^done)(NSString *text, NSHTTPURLResponse *reply));
// For the one source that is asked a question rather than sent to an address. body is anything
// NSJSONSerialization writes; nothing is sent at all when it is not.
void SGLyricsPostJSON(NSURL *url, NSDictionary<NSString *, NSString *> *headers, id body, void (^done)(id root));
// Every source's reply goes through this, so a walk that lost a request to the network or a busy
// server is not kept as "no lyrics". The two above call it themselves.
void SGLyricsNoteReply(NSURLResponse *response, NSError *error);
// What it counts as lost: the network failed, or the server refused (401/403), throttled (429) or
// failed (5xx). A 404 or other definitive miss is not a lost request.
BOOL SGLyricsReplyFailed(NSURLResponse *response, NSError *error);

// SGTTML.m. Apple Music's TTML as timed lines, the voices already turned into alignments and each
// line's translation and pronunciation added where the head or AMLL's x-translation/x-roman spans
// have them; nil when the document holds no line the page could show.
NSArray<SGKaraokeLine *> *SGTTMLLines(NSString *xml);
BOOL SGLyricsIsSpotifyID(NSString *trackID);
NSString *SGLyricsBareText(NSString *text);
// A pronunciation line for `of`, its words timed by the source, else estimated across `of`; nil when
// it reads the same as `of`.
SGKaraokeLine *SGLyricsPronunciation(NSArray<SGKaraokeWord *> *words, NSString *plain, SGKaraokeLine *of);

// LrcLib.m. Timed LRC as a synced result, nil when no line in it is timed.
SGLyricsResult *SGLyricsLRCResult(NSString *lrc);
// What the QQ Music and KuGou catalogs are asked as: a mobile browser.
#define SGLyricsBrowserAgent @"Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1"

// The languages a translation can be asked for in, as language tags ("en", "es"), the first one ""
// for whatever the source has; SGKeyLyricsTranslationLanguage indexes it, so it only ever grows at
// the end. Their names, in English, for the Lyrics page.
NSArray<NSString *> *SGLyricsTranslationLanguages(void);
NSArray<NSString *> *SGLyricsTranslationLanguageNames(void);
// The tag of the language asked for, nil for whatever the source has.
NSString *SGLyricsTranslationLanguage(void);


// The sources themselves, each in its own file.
extern SGLyricsAsk SGBiniLyricsAsk;
extern SGLyricsAsk SGMusixmatchAsk;
extern SGLyricsAsk SGUnisonAsk;
extern SGLyricsAsk SGNetEaseAsk;
extern SGLyricsAsk SGLrcLibAsk;
extern SGLyricsAsk SGPetitLyricsAsk;
extern SGLyricsAsk SGQQMusicAsk;
extern SGLyricsAsk SGKuGouAsk;
extern SGLyricsAsk SGGeniusAsk;
extern SGLyricsAsk SGAMLLAsk;
extern SGLyricsAsk SGSpicyLyricsAsk;
extern NSString *const SGSpicyLyricsKey;   // the source's key in the order
void SGAMLLForget(NSString *trackID);
void SGSpicyLyricsForget(NSString *trackID);

// SpicyLyrics.m, through the user's own publishable key kept in the Keychain.
NSString *SGSpicyLyricsKeyProblem(NSString *key);
SGLyricsResult *SGSpicyLyricsResult(id root);
SGModRow *SGSpicyLyricsKeyRow(void);

UIViewController *SGLyricsSourcesPage(void);   // the ordered list on the Lyrics page
