#import <Foundation/Foundation.h>
#import "Shared/HeadGestures/SGHeadDetector.h"

static int failures = 0;
#define CHECK(cond, ...) do { if (!(cond)) { failures++; NSLog(@"FAIL: " __VA_ARGS__); } else { NSLog(@"ok: " __VA_ARGS__); } } while (0)

// Makes a gesture recording: `swings` alternating quarter-waves on `pitch` or `yaw`, each swing
// `samplesPerSwing` samples long with `rate` rad/s, followed by still samples. Returns sample count.
static int makeGesture(double *time, double *pitch, double *yaw, int swings, BOOL usePitch, double rate, int samplesPerSwing, int still) {
    double dt = 0.04, p = 0, y = 0, t = 0;
    int n = 0;
    for (int s = 0; s < swings; s++) {
        double sign = s % 2 == 0 ? 1 : -1;
        for (int i = 0; i < samplesPerSwing; i++) {
            t += dt;
            if (usePitch) p += sign * rate * dt; else y += sign * rate * dt;
            time[n] = t; pitch[n] = p; yaw[n] = y; n++;
        }
    }
    for (int i = 0; i < still; i++) {
        t += dt;
        time[n] = t; pitch[n] = p; yaw[n] = y; n++;
    }
    return n;
}

static SGHeadGesture feedAll(SGHeadDetector *d, double *time, double *pitch, double *yaw, int n) {
    SGHeadGesture found = SGHeadGestureNone;
    for (int i = 0; i < n; i++) {
        SGHeadGesture g = SGHeadDetectorFeed(d, time[i], pitch[i], yaw[i]);
        if (g != SGHeadGestureNone && found == SGHeadGestureNone) found = g;
    }
    return found;
}

int main(void) {
    @autoreleasepool {
        double time[512], pitch[512], yaw[512];
        SGHeadDetector d;

        int n = makeGesture(time, pitch, yaw, 4, YES, 2.0, 3, 15);
        SGHeadDetectorReset(&d, SGHeadDefaultNod, SGHeadDefaultShake);
        SGHeadGesture g = feedAll(&d, time, pitch, yaw, n);
        CHECK(g == SGHeadGestureDoubleNod, @"four fast pitch swings read as a double nod (got %ld)", (long)g);

        n = makeGesture(time, pitch, yaw, 3, NO, 2.4, 3, 15);
        SGHeadDetectorReset(&d, SGHeadDefaultNod, SGHeadDefaultShake);
        g = feedAll(&d, time, pitch, yaw, n);
        CHECK(g == SGHeadGestureShake, @"three fast yaw swings read as a shake (got %ld)", (long)g);

        n = makeGesture(time, pitch, yaw, 2, YES, 0.5, 2, 15);
        SGHeadDetectorReset(&d, SGHeadDefaultNod, SGHeadDefaultShake);
        g = feedAll(&d, time, pitch, yaw, n);
        CHECK(g == SGHeadGestureNone, @"slow small movement reads as nothing");

        // A second gesture right after the first is inside the cooldown and is ignored.
        n = makeGesture(time, pitch, yaw, 4, YES, 2.0, 3, 15);
        SGHeadDetectorReset(&d, SGHeadDefaultNod, SGHeadDefaultShake);
        g = feedAll(&d, time, pitch, yaw, n);
        CHECK(g == SGHeadGestureDoubleNod, @"first nod fires");
        double t = time[n - 1], p = pitch[n - 1], y = yaw[n - 1];
        int m = 0;
        for (int s = 0; s < 4; s++) {
            double sign = s % 2 == 0 ? 1 : -1;
            for (int i = 0; i < 3; i++) { t += 0.04; p += sign * 2.0 * 0.04; time[m] = t; pitch[m] = p; yaw[m] = y; m++; }
        }
        for (int i = 0; i < 15; i++) { t += 0.04; time[m] = t; pitch[m] = p; yaw[m] = y; m++; }
        g = feedAll(&d, time, pitch, yaw, m);
        CHECK(g == SGHeadGestureNone, @"repeat inside the cooldown is ignored");

        // Learning: five nod recordings at slightly different speeds give a usable threshold.
        SGHeadRecording recs[5];
        static double times[5][512], pitches[5][512], yaws[5][512];
        for (int i = 0; i < 5; i++) {
            int count = makeGesture(times[i], pitches[i], yaws[i], 4, YES, 1.8 + 0.15 * i, 3, 15);
            recs[i] = (SGHeadRecording){times[i], pitches[i], yaws[i], count};
        }
        double learned = SGHeadLearnSamples(recs, 5, SGHeadAxisPitch, SGHeadDefaultShake, 4);
        CHECK(learned >= SGHeadMinThreshold && learned <= SGHeadMaxThreshold, @"learned nod threshold %.2f is in range", learned);
        double single = SGHeadLearn(recs[0].time, recs[0].pitch, recs[0].yaw, recs[0].count, SGHeadAxisPitch, SGHeadDefaultShake);
        CHECK(single >= SGHeadMinThreshold, @"one recording also teaches a threshold %.2f", single);
        int noiseCount = makeGesture(time, pitch, yaw, 0, YES, 0, 1, 15);
        double none = SGHeadLearn(time, pitch, yaw, noiseCount, SGHeadAxisPitch, SGHeadDefaultShake);
        CHECK(none == 0, @"still recording teaches nothing");

        NSLog(@"Head detector tests: %d failures", failures);
        return failures ? 1 : 0;
    }
}
