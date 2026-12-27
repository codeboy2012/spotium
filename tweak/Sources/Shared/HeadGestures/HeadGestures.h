// AirPods gestures (Mod Settings > Player > AirPods gestures): a double nod and a head shake, each
// running its chosen action (Like and Next track by default), read from AirPods head motion through
// CoreMotion's CMHeadphoneMotionManager. Works under either look.
//
// HeadGestures.x owns the one CMHeadphoneMotionManager and reads motion while the switch is on and
// Spotify plays, or while the page records, tries or teaches; other features can listen through
// SGHeadMotionListen. HeadGesturesSettings.m is the settings page, HeadGesturesTeach.m the teaching
// sheet. Everything applies at once.
//
// Main thread only, except the motion and listener handlers.
#import <CoreMotion/CoreMotion.h>
#import <UIKit/UIKit.h>
#import "SGHeadDetector.h"

#define SGKeyHeadGestures @"spotifyglass.headgestures"
// Percentage the thresholds are divided by: over 100 counts a smaller move.
#define SGKeyHeadSensitivity @"spotifyglass.headgestures.sensitivity"
// Learned thresholds in thousandths of a radian a second; unset or 0 is the default.
#define SGKeyHeadNod @"spotifyglass.headgestures.nod"
#define SGKeyHeadShake @"spotifyglass.headgestures.shake"
// Each gesture's SGHeadAction; Like for the nod and Next track for the shake by default.
#define SGKeyHeadNodAction @"spotifyglass.headgestures.nodaction"
#define SGKeyHeadShakeAction @"spotifyglass.headgestures.shakeaction"
// Play the cue tone when a gesture is picked up; on unless switched off.
#define SGKeyHeadChime @"spotifyglass.headgestures.chime"

enum { SGHeadSensitivityMin = 50, SGHeadSensitivityMax = 200, SGHeadSensitivityStep = 10 };

// Stored as this number; the order is the picker's and only grows at the end.
typedef NS_ENUM(NSInteger, SGHeadAction) {
    SGHeadActionNothing,
    SGHeadActionSeekBack,      // 15 s
    SGHeadActionSeekForward,   // 15 s
    SGHeadActionPlayPause,
    SGHeadActionNext,
    SGHeadActionPrevious,
    SGHeadActionShuffle,
    SGHeadActionRepeat,        // off, context, track, as Spotify's button goes
    SGHeadActionLike,          // adds to Liked Songs, never removes
    SGHeadActionCount,
};
SGHeadAction SGHeadGestureAction(SGHeadGesture gesture);
void SGSetHeadGestureAction(SGHeadGesture gesture, SGHeadAction action);

// Cue tones mixed into the music: one to time a gesture, a rising pair when it worked, a low tone
// when it did not. A haptic comes with each while Spotify is in front.
typedef NS_ENUM(NSInteger, SGHeadCue) {
    SGHeadCueReady,
    SGHeadCueWorked,
    SGHeadCueFailed,
};
void SGHeadGesturesCue(SGHeadCue cue);

// Adds the playing track to Liked Songs (never removes it) through Spotify's collection platform.
// NO when nothing playable or the platform was not reached yet.
BOOL SGLikePlayingTrack(void);

// Reads the switch, sensitivity, actions and learned thresholds again, and starts or stops listening.
void SGHeadGesturesSettingsChanged(void);
// Whether this device can read headphone motion at all. NO on Designed for iPad on Mac.
BOOL SGHeadGesturesAvailable(void);

// Page listening, with no action taken on the song. One at a time; starting one ends the last.
// Records `seconds` of motion: three doubles per sample (time, pitch, yaw), empty when no motion.
void SGHeadGesturesRecord(double seconds, void (^done)(NSData *motion));
// Listens up to `seconds`, answering the first gesture or None; `heard` says whether motion came.
void SGHeadGesturesTry(double seconds, void (^done)(SGHeadGesture gesture, BOOL heard));
void SGHeadGesturesStopListening(void);
// Keeps motion running while held, with no gesture action; the teaching sheet holds it open.
void SGHeadGesturesHold(BOOL hold);

// The threshold one recording teaches for `axis`, 0 when it holds none.
double SGHeadGesturesSampleThreshold(NSData *motion, SGHeadAxis axis);
// Learns `axis` from recordings, stores the threshold, and answers it; 0 stores nothing.
double SGHeadGesturesLearnFrom(NSArray<NSData *> *motions, SGHeadAxis axis);

UIViewController *SGHeadGesturesSettingsPage(void);
// The Status row's text: why it is or is not listening.
NSString *SGHeadGestureStatus(void);
// Presents the teaching sheet over `owner`; `closed` runs once when it is gone.
void SGPresentHeadGesturesTeaching(UIViewController *owner, void (^closed)(void));

// Head motion for another feature under `name`; nil removes it. Called on the motion's serial queue
// with each motion, and with nil when motion stops or the listener is removed.
void SGHeadMotionListen(NSString *name, void (^handler)(CMDeviceMotion *motion));
// Asks for Motion & Fitness while a page is in front, if not asked yet.
void SGHeadMotionAskPermission(void);
