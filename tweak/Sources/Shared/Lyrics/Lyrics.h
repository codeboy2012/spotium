// The lyrics engine: timed lines and the player's clock, for the redesign's Apple Music style lyrics
// (Redesigned/Lyrics/SGRKaraokeView.h) and the lock screen (Shared/LockScreenLyrics). Spotify only
// times whole lines, and so do many sources; every line says how finely it was really timed
// (SGKaraokeTiming), so a line timed by the line lights up whole unless the user asks for the words
// inside it to be estimated (KaraokeTiming.m) and swept. The lines are read from the color-lyrics
// response as it arrives, or handed over by Shared/LyricsSources, and the position from the player's
// state (KaraokeSource.x).
#import <UIKit/UIKit.h>

@class SGModRow, SGModSection, SGKaraokeLine;
// LyricsSettings.m: the Lyrics page's parts (App/Pages.m puts the page together): where lyrics come
// from, naming the source (read by the redesign's lyrics view only), the lock screen, which
// language a line's translation is taken in, of those the lyrics come with (the redesign's lyrics
// being where translations show), and whether lines timed only by the line are swept word by word.
SGModSection *SGLyricsSourcesSection(BOOL namingSource);
SGModRow *SGLockScreenLyricsRow(void);
SGModRow *SGLyricsTranslationLanguageRow(void);
SGModRow *SGLyricsWordTimingRow(void);
SGModRow *SGLyricsRomanisedRow(void);
SGModRow *SGLyricsDelayRow(void);
// Each audio output keeps its own delay (Phase 7; LyricsDelayCore.h). Shown under the delay slider.
SGModRow *SGLyricsDelayPerOutputRow(void);

// Sweeps a line timed only by the line word by word, on the estimate of when each word is sung, as if
// the source had timed them. Off, such a line lights up whole as it starts. Off by default: the
// estimate is a guess dressed up as timing.
#define SGKeyLyricsSimulateWords @"spotifyglass.lyricsSimulateWords"
// Shows a line in another script again in Latin letters (Romanise.m), under the lyrics.
#define SGKeyLyricsRomanised @"spotifyglass.lyricsRomanised"
// The alphabet of the reading shown under a line: Latin (0, default) or Hangul (1).
#define SGKeyLyricsAlphabet @"spotifyglass.lyrics.alphabet"
typedef NS_ENUM(NSInteger, SGLyricsAlphabet) {
    SGLyricsAlphabetLatin = 0,
    SGLyricsAlphabetHangul = 1,
};
// Milliseconds by which the lyrics wait behind the player's position.
#define SGKeyLyricsDelay @"spotifyglass.lyricsDelay"
extern NSNotificationName const SGLyricsRomanisedDidChangeNotification;
NSString *SGLyricsRomanised(NSString *text, BOOL japanese);   // nil where there is nothing to read
// The reading in the chosen alphabet (CH-LS-04): Latin keeps SGLyricsRomanised, Hangul
// transliterates the Latin reading into Hangul. Nil where there is nothing to show.
NSString *SGLyricsReading(NSString *text, BOOL japanese, SGLyricsAlphabet alphabet);
SGLyricsAlphabet SGLyricsAlphabetShown(void);
BOOL SGLyricsLooksJapanese(NSArray<SGKaraokeLine *> *lines);

// How finely a line was timed by where it came from. The words of a line timed by the line are still
// there, each with an estimated time, for a page that wants to sweep them anyway; a line with no time
// at all has start and end 0. Ordered finest first, so a line built from timed words is the default.
typedef NS_ENUM(NSUInteger, SGKaraokeTiming) {
    SGKaraokeTimingWords = 0,   // every word or syllable timed by the source
    SGKaraokeTimingLine,        // the line's start (and maybe its end); the words estimated
    SGKaraokeTimingNone,        // plain text, nothing timed
};

// Which edge a line is laid against. Apple Music puts a duet's second voice against the far one, so
// the two sides of the song read apart; a track sung by one voice stays leading throughout.
typedef NS_ENUM(NSUInteger, SGKaraokeAlign) {
    SGKaraokeAlignLeading = 0,
    SGKaraokeAlignTrailing,
};

// Times in milliseconds from the start of the track.
@interface SGKaraokeWord : NSObject
@property (nonatomic, copy) NSString *text;
@property (nonatomic) NSInteger start, end;
// Set when nothing separates the word from the one before it, as between Japanese, Chinese or Korean
// syllables: the line lays it flush instead of leaving a space for a word break that is not there.
@property (nonatomic) BOOL joined;
@end

@interface SGKaraokeLine : NSObject
@property (nonatomic, copy) NSArray<SGKaraokeWord *> *words;
@property (nonatomic) NSInteger start, end;
// The voice singing the line, named as the source names it ("v1", "v2"), nil when it names none.
// SGKaraokeAlignVoices turns these into alignments; nothing else reads it.
@property (nonatomic, copy) NSString *voice;
@property (nonatomic) SGKaraokeAlign align;
// How finely the source timed it; the words of a line built here from timed words are timed.
@property (nonatomic) SGKaraokeTiming timing;
// The (oh, aye) sung under the line, smaller and dimmer, nil for nearly every line. Its words are
// timed like any other and it is lit by the same sweep, a beat behind the line it hangs off.
@property (nonatomic, strong) SGKaraokeLine *backing;
// How the line sounds, written in the Latin alphabet (Apple Music's pronunciation): its words sung
// at the times of the line's own, each starting with the word it spells, and the backing's under the
// backing. nil where the source has none, or where it reads the same as the line.
@property (nonatomic, strong) SGKaraokeLine *pronunciation;
// The line in another language, the backing's words with it; nil where the source has none.
@property (nonatomic, copy) NSString *translation;
// The translation came from a translator of the lyrics' menu (LyricsTranslation), not from the source.
@property (nonatomic) BOOL translationMade;
// The line's reading (SGLyricsReading) in the alphabet chosen on the Pronunciation page, filled in by
// the lyrics view when Romanized lyrics is on.
@property (nonatomic, copy) NSString *romanised;
@end

// The line as one string, a space between the words that are not joined.
NSString *SGKaraokeLineText(SGKaraokeLine *line);
// When the singing of a line is over: its own end, or its backing's when that runs on past it.
NSInteger SGKaraokeSungEnd(SGKaraokeLine *line);
// VoiceOver label for one line: its words, its backing, and the shown pronunciation, romanisation
// and translation. Nil for a non-line or an empty line.
NSString *SGKaraokeAccessibleLineText(SGKaraokeLine *line, BOOL pronunciation, BOOL translation);
// Advances the view's eased lyric clock one display frame. All times are milliseconds; elapsed is
// seconds since the last frame and rate is the playback speed (<= 0 or non-finite counts as 1).
// A jump larger than snapMs snaps to reported; a smaller error is eased in by pull (0..1).
double SGKaraokeClockNext(double clock, double reported, double elapsed, double rate,
                          double snapMs, double pull, BOOL *snapped);
// The lines in start-time order. The sort is stable, so lines with the same start keep their source
// order; untimed lines are returned unchanged. Sources and cached lyrics pass through this so a
// source that returns its lines out of order cannot make the view or lock screen pick the wrong line.
NSArray<SGKaraokeLine *> *SGKaraokeChronologicalLines(NSArray<SGKaraokeLine *> *lines);
// The one line a place with room for one names as the one being sung at `ms`. Two voices can sing
// over each other, and a line another voice comes in over keeps its place until it is sung out, so
// this is the earliest line still being sung; between lines, the last one begun; -1 before the first.
// Input order does not matter: the lines are put in start-time order before the lookup.
// The lock screen and the Live Activity show this one.
NSInteger SGKaraokeLeadLine(NSArray<SGKaraokeLine *> *lines, NSInteger ms);
// Whether the text is written in a script that does not space its words, so the pieces of a line
// are words in their own right rather than halves of one.
BOOL SGKaraokeUnspacedScript(NSString *text);
// Gives every line the alignment its voice earns: the voice heard first leads, the next one to be
// named trails, and any after that lead again. A track naming one voice or none is left alone.
void SGKaraokeAlignVoices(NSArray<SGKaraokeLine *> *lines);

// A color-lyrics body, protobuf or JSON, as lines: timed by the line where Spotify synced it, plain
// (SGKaraokeTimingNone) where it did not; nil for a body with no lines.
NSArray<SGKaraokeLine *> *SGKaraokeLinesFromBody(NSData *body);
// Lines timed only by their starts, the words inside them estimated; a ♪ or empty text is a break.
NSArray<SGKaraokeLine *> *SGKaraokeEstimatedLines(NSArray<NSNumber *> *starts, NSArray<NSString *> *texts);
// Lines with no time at all, for lyrics that come as plain text; a ♪ or empty text is dropped.
NSArray<SGKaraokeLine *> *SGKaraokeStaticLines(NSArray<NSString *> *texts);
// The finest timing any of the lines has; SGKaraokeTimingNone for none at all.
SGKaraokeTiming SGKaraokeLinesTiming(NSArray<SGKaraokeLine *> *lines);

NSArray<SGKaraokeLine *> *SGKaraokeLinesForTrack(NSString *trackID);   // nil until the lyrics came
void SGKaraokeKeepLines(NSString *trackID, NSArray<SGKaraokeLine *> *lines);
// Asks spclient for a track's lyrics once, with the headers of Spotify's own requests, for when no
// page of Spotify's has asked for them, e.g. with the app in the background.
void SGKaraokeRequestLyrics(NSString *trackID);
// Asks Spotify's JSON lyrics for the track once, and keeps its lines only if they are more finely
// timed than the ones kept: the lyrics view was left with plain text, and Spotify may have it timed.
void SGKaraokeAskSpotifyForTiming(NSString *trackID);
// The Authorization header of Spotify's own requests, nil until one has gone out. Only ever sent
// back to Spotify's servers (the lock screen's canvaz lookup), never to a lyrics source.
NSString *SGKaraokeSpotifyAuthorization(void);
NSString *SGKaraokePlayingTrack(void);   // the base62 id, nil before the player reported
NSInteger SGKaraokePositionMs(void);     // negative when unknown
// Playback rate from the player state; 1 when unknown, paused or outside a positive finite value.
double SGKaraokePlaybackSpeed(void);
// The Lyrics page's delay in milliseconds, subtracted from the player's position for lyrics. With
// the per-output option on and a delay kept for the audio output playing now, that output's delay.
NSInteger SGKaraokeDelayMs(void);
// Stores the delay where the Lyrics page's Delay slider writes: the output's own value when the
// per-output option is on and an output is known, else the global one.
void SGKaraokeSetDelayMs(NSInteger ms);
void SGKaraokeSeek(NSInteger ms);
id SGKaraokePlayer(void);                // SPTEsperantoPlayer, nil before the app asked it for its state
// A track the player has reported, by its base62 id; nil for one it has not played this session.
@class SPTPlayerTrack;
SPTPlayerTrack *SGKaraokeTrackFor(NSString *trackID);
// Keeps a track seen elsewhere, so a source can name it before the player has reported it.
void SGKaraokeRememberTrack(SPTPlayerTrack *track);

// Pixie's saved offline lyrics (Shared/Pixie/OfflineLyrics.x): whether this build has patched
// Spotify's offline lyrics table, and whether lines saved for the track are read back. The block
// runs once on the main thread; SGPixieSavedLines returns NO (and does not call it) when Pixie's
// offline lyrics are not patched.
BOOL SGPixieOfflineLyricsOn(void);
BOOL SGPixieSavedLines(NSString *trackID, void (^done)(NSArray<SGKaraokeLine *> *lines, NSString *provider));
