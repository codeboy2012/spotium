// Gesture detection from AirPods head motion, independent of any UI. It reads the pitch and yaw
// turn rates from attitude samples: a double nod is four or five pitch swings with almost no yaw,
// and a shake is three to six yaw swings with almost no pitch, each inside its time limit.
//
// Learning reads several seconds of the user doing one gesture and picks a threshold below the
// weakest swing that gesture needs, then checks that the detector fires on the recording at that
// threshold. The teaching sheet records five samples and keeps the candidate that catches all but
// one at least. Foundation only, so a command-line test can compile it directly.
#import <Foundation/Foundation.h>

typedef NS_ENUM(NSInteger, SGHeadGesture) {
    SGHeadGestureNone,
    SGHeadGestureDoubleNod,
    SGHeadGestureShake,
};

typedef NS_ENUM(NSInteger, SGHeadAxis) {
    SGHeadAxisPitch,   // a nod
    SGHeadAxisYaw,     // a shake
};

// Radians a second. Defaults: a brisk nod turns at 2 to 3, walking bobs under 0.7.
#define SGHeadDefaultNod 1.1
#define SGHeadDefaultShake 1.4
// Bounds on a learned threshold, so a slow walk does not count as a gesture.
#define SGHeadMinThreshold 0.8
#define SGHeadMaxThreshold 4.0

typedef struct {
    double nodThreshold, shakeThreshold;
    double lastTime, lastPitch, lastYaw;
    bool hasLast;
    int pitchSign, yawSign;          // the direction of the last swing, 0 before a burst
    int pitchSwings, yawSwings;
    double burstStart, lastActive;   // first swing, last sample above either threshold
    double readyAt;                  // no gesture before this time
} SGHeadDetector;

void SGHeadDetectorReset(SGHeadDetector *detector, double nodThreshold, double shakeThreshold);
// One sample: seconds, attitude pitch and yaw in radians. Returns the gesture it completes.
SGHeadGesture SGHeadDetectorFeed(SGHeadDetector *detector, double time, double pitch, double yaw);

// The threshold for `axis` learned from one recording, or 0 when it holds no such gesture.
// `otherThreshold` is the other axis's threshold, used while checking the detector.
double SGHeadLearn(const double *time, const double *pitch, const double *yaw, int count, SGHeadAxis axis, double otherThreshold);

// One recording: `count` samples of seconds, pitch and yaw.
typedef struct {
    const double *time, *pitch, *yaw;
    int count;
} SGHeadRecording;

// Learns `axis` from several recordings: each valid one proposes a threshold, the candidate that
// fires in the most recordings wins (lowest on a tie). 0 when no candidate fires in `atLeast`.
double SGHeadLearnSamples(const SGHeadRecording *recordings, int n, SGHeadAxis axis, double otherThreshold, int atLeast);
