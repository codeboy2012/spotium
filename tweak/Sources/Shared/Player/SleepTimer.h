// The sleep timer, shared by the mod's Live Activity Timer tab, the Shortcuts action and Spotify's
// own sleep timer. It pauses Spotify at a set time, at the end of the playing track, or at the end of
// the last track of the playing album or playlist. Over the last seconds before the pause (the Fade
// out choice) the sound fades out through SGPlayerSetGain; the gain returns to normal a second after
// the pause, so the next play is at full volume.
//
// The timer lives until it pauses, is canceled, or Spotify quits. Only the fade choice is stored.
// Main thread only.
#import <Foundation/Foundation.h>

@class SPTPlayerState;

typedef NS_ENUM(NSInteger, SGSleepTimerMode) {
    SGSleepTimerOff = 0,
    SGSleepTimerAtTime,      // at SGSleepTimerEnd()
    SGSleepTimerEndOfTrack,  // just before the end of the track playing when set
    SGSleepTimerEndOfAlbum,  // just before the end of the last context track
};

// The fade choice: an index into SGSleepTimerFadeNames(), read on each check so a change applies to a
// running timer. 0 is Off (pause at full volume).
#define SGKeySleepTimerFade @"spotifyglass.sleepTimer.fade"
NSArray<NSString *> *SGSleepTimerFadeNames(void);
// The stored index, or the default when unset or out of range.
NSInteger SGSleepTimerFadeChoice(void);
// The chosen fade in seconds; 0 for Off.
NSTimeInterval SGSleepTimerFade(void);

SGSleepTimerMode SGSleepTimerCurrentMode(void);
// The end date for SGSleepTimerAtTime, nil for other modes.
NSDate *SGSleepTimerEnd(void);

// Sets a timer `seconds` from now (SGSleepTimerAtTime) or at the end of the track or album (`seconds`
// is ignored), replacing any earlier timer. SGSleepTimerOff cancels.
void SGSetSleepTimer(SGSleepTimerMode mode, NSTimeInterval seconds);
// Adds `seconds` to a running AtTime timer; otherwise starts one from now.
void SGSleepTimerAdd(NSTimeInterval seconds);

// The gain `left` seconds before the pause, fading over `fade` seconds: 1 until the fade starts, then
// down 60 dB over the fade on a decibel curve. 1 when `fade` is 0.
float SGSleepTimerGain(NSTimeInterval left, NSTimeInterval fade);
// Whether the playing track is the last of its album or playlist: no context track follows in the
// player's future tracks (hand-queued and autoplay tracks do not count), or repeating context makes
// the next one this track or one already played.
BOOL SGSleepTimerOnLastOfContext(SPTPlayerState *state);
// Seconds left of the playing track by the state's position and duration; -1 when unknown.
NSTimeInterval SGSleepTimerTrackLeft(SPTPlayerState *state);
