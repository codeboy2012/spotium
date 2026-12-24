// Independent implementation of SGHeadDetector.h: count alternating turn-rate swings in a burst,
// then wait for a quiet gap before reading the burst as a gesture.
#import "SGHeadDetector.h"

static const double kSampleGap = 0.3;       // longer than this and a turn rate is unreliable
static const double kQuietGap = 0.35;       // still this long ends a burst
static const double kNodWindow = 1.6;
static const double kShakeWindow = 1.2;
static const double kCooldown = 1.0;
static const double kLearnFloor = 0.5;
static const double kLearnStartMargin = 0.6;
static const double kStillStep = 0.04;

static double wrap(double angle) {
    return remainder(angle, 2 * M_PI);
}

static void clearBurst(SGHeadDetector *d) {
    d->pitchSign = 0;
    d->yawSign = 0;
    d->pitchSwings = 0;
    d->yawSwings = 0;
}

void SGHeadDetectorReset(SGHeadDetector *d, double nodThreshold, double shakeThreshold) {
    memset(d, 0, sizeof *d);
    d->nodThreshold = nodThreshold;
    d->shakeThreshold = shakeThreshold;
}

// Records a new swing when the rate crosses the threshold in the opposite direction.
static bool countSwing(double rate, double threshold, int *direction, int *swings) {
    if (fabs(rate) <= threshold) return false;
    int way = rate > 0 ? 1 : -1;
    if (way != *direction) {
        *direction = way;
        (*swings)++;
    }
    return true;
}

static SGHeadGesture gestureFrom(const SGHeadDetector *d) {
    double span = d->lastActive - d->burstStart;
    if (d->pitchSwings >= 4 && d->pitchSwings <= 5 && d->yawSwings <= 1 && span <= kNodWindow) return SGHeadGestureDoubleNod;
    if (d->yawSwings >= 3 && d->yawSwings <= 6 && d->pitchSwings <= 1 && span <= kShakeWindow) return SGHeadGestureShake;
    return SGHeadGestureNone;
}

SGHeadGesture SGHeadDetectorFeed(SGHeadDetector *d, double time, double pitch, double yaw) {
    double dt = time - d->lastTime;
    bool continuous = d->hasLast && dt > 0 && dt <= kSampleGap;
    double pitchRate = continuous ? (pitch - d->lastPitch) / dt : 0;
    double yawRate = continuous ? wrap(yaw - d->lastYaw) / dt : 0;
    d->lastTime = time;
    d->lastPitch = pitch;
    d->lastYaw = yaw;
    d->hasLast = true;
    if (!continuous) {
        clearBurst(d);
        return SGHeadGestureNone;
    }
    bool activeBefore = d->pitchSwings != 0 || d->yawSwings != 0;
    bool pitchMoved = countSwing(pitchRate, d->nodThreshold, &d->pitchSign, &d->pitchSwings);
    bool yawMoved = countSwing(yawRate, d->shakeThreshold, &d->yawSign, &d->yawSwings);
    if (pitchMoved || yawMoved) {
        if (!activeBefore) d->burstStart = time;
        d->lastActive = time;
        return SGHeadGestureNone;
    }
    bool inBurst = d->pitchSwings != 0 || d->yawSwings != 0;
    if (!inBurst || time - d->lastActive < kQuietGap) return SGHeadGestureNone;
    SGHeadGesture gesture = gestureFrom(d);
    double started = d->burstStart;
    clearBurst(d);
    if (gesture == SGHeadGestureNone || started < d->readyAt) return SGHeadGestureNone;
    d->readyAt = time + kCooldown;
    return gesture;
}

// Runs the detector over a recording, adding still samples at the end so a gesture right at the end
// is still read. True only when the wanted gesture fires and no other gesture does.
static bool fires(const double *time, const double *pitch, const double *yaw, int count, SGHeadAxis axis,
                  double nodThreshold, double shakeThreshold) {
    if (count < 1) return false;
    SGHeadGesture wantedKind = axis == SGHeadAxisPitch ? SGHeadGestureDoubleNod : SGHeadGestureShake;
    SGHeadDetector d;
    SGHeadDetectorReset(&d, nodThreshold, shakeThreshold);
    bool found = false;
    for (int i = 0; i < count; i++) {
        SGHeadGesture g = SGHeadDetectorFeed(&d, time[i], pitch[i], yaw[i]);
        if (g != SGHeadGestureNone && g != wantedKind) return false;
        if (g == wantedKind) found = true;
    }
    for (double t = time[count - 1] + kStillStep; t <= time[count - 1] + kQuietGap + 2 * kStillStep; t += kStillStep) {
        SGHeadGesture g = SGHeadDetectorFeed(&d, t, pitch[count - 1], yaw[count - 1]);
        if (g != SGHeadGestureNone && g != wantedKind) return false;
        if (g == wantedKind) found = true;
    }
    return found;
}

static int decreasing(const void *a, const void *b) {
    double x = *(const double *)a, y = *(const double *)b;
    return x < y ? 1 : x > y ? -1 : 0;
}

double SGHeadLearn(const double *time, const double *pitch, const double *yaw, int count, SGHeadAxis axis, double otherThreshold) {
    const double *angle = axis == SGHeadAxisPitch ? pitch : yaw;
    int swingsNeeded = axis == SGHeadAxisPitch ? 4 : 3;
    double *peaks = calloc(count > 0 ? (size_t)count : 1, sizeof *peaks);
    int peaksCount = 0, direction = 0;
    for (int i = 1; i < count; i++) {
        double dt = time[i] - time[i - 1];
        if (dt <= 0 || dt > kSampleGap) {
            direction = 0;
            continue;
        }
        double rate = wrap(angle[i] - angle[i - 1]) / dt;
        if (fabs(rate) <= kLearnFloor) continue;
        int way = rate > 0 ? 1 : -1;
        if (way != direction) {
            direction = way;
            peaks[peaksCount++] = 0;
        }
        peaks[peaksCount - 1] = fmax(peaks[peaksCount - 1], fabs(rate));
    }
    double weakest = 0;
    if (peaksCount >= swingsNeeded) {
        qsort(peaks, (size_t)peaksCount, sizeof *peaks, decreasing);
        weakest = peaks[swingsNeeded - 1];
    }
    free(peaks);
    if (weakest * kLearnStartMargin < SGHeadMinThreshold * 0.75) return 0;
    for (double margin = kLearnStartMargin; margin < 0.95; margin += 0.1) {
        double threshold = fmin(SGHeadMaxThreshold, fmax(SGHeadMinThreshold, weakest * margin));
        double nod = axis == SGHeadAxisPitch ? threshold : otherThreshold;
        double shake = axis == SGHeadAxisPitch ? otherThreshold : threshold;
        if (fires(time, pitch, yaw, count, axis, nod, shake)) return threshold;
    }
    return 0;
}

double SGHeadLearnSamples(const SGHeadRecording *recordings, int n, SGHeadAxis axis, double otherThreshold, int atLeast) {
    double best = 0;
    int bestHits = 0;
    for (int candidateIndex = 0; candidateIndex < n; candidateIndex++) {
        const SGHeadRecording *own = &recordings[candidateIndex];
        double candidate = SGHeadLearn(own->time, own->pitch, own->yaw, own->count, axis, otherThreshold);
        if (candidate <= 0) continue;
        double nod = axis == SGHeadAxisPitch ? candidate : otherThreshold;
        double shake = axis == SGHeadAxisPitch ? otherThreshold : candidate;
        int hits = 0;
        for (int i = 0; i < n; i++) {
            const SGHeadRecording *r = &recordings[i];
            if (fires(r->time, r->pitch, r->yaw, r->count, axis, nod, shake)) hits++;
        }
        if (hits > bestHits || (hits == bestHits && candidate < best)) {
            best = candidate;
            bestHits = hits;
        }
    }
    return bestHits >= atLeast ? best : 0;
}
