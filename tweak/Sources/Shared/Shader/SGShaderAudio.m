#import "Shared/Shader/SGShaderAudio.h"
#import <mach/mach_time.h>
#import <math.h>
#import <stdatomic.h>

// All fields are plain atomics so the render thread can publish a snapshot while the display link
// reads one. The analysis filter state is touched only by the render thread (except a generation
// bump from reset, which makes the next buffer start clean).
static atomic_int sg_wanted;
static atomic_uint sg_generation;
static atomic_uint_fast64_t sg_levelBits, sg_bassBits, sg_trebleBits, sg_beatBits, sg_energyBits, sg_bassRawBits;
static atomic_uint_fast64_t sg_lastFeedHostTime;
static atomic_uint_fast64_t sg_lastFeedSampleTime;   // sample clock in frames (consumer decay helper)

static double sg_lastRate;
static uint32_t sg_seenGeneration;
static double sg_lpBass;
static double sg_lpMid;
static double sg_level, sg_bass, sg_treble, sg_beat, sg_energy;
static double sg_baseline;
static double sg_beatCooldown;
static uint64_t sg_framesSinceStart;

static inline float loadFloat(atomic_uint_fast64_t *slot) {
    uint64_t bits = atomic_load_explicit(slot, memory_order_relaxed);
    uint32_t low = (uint32_t)bits;
    float value;
    memcpy(&value, &low, sizeof value);
    return value;
}

static inline void storeFloatSlot(atomic_uint_fast64_t *slot, float value) {
    uint32_t bits;
    memcpy(&bits, &value, sizeof bits);
    atomic_store_explicit(slot, bits, memory_order_relaxed);
}

void SGShaderAudioRetainWanted(void) {
    atomic_fetch_add_explicit(&sg_wanted, 1, memory_order_relaxed);
}

void SGShaderAudioReleaseWanted(void) {
    int old = atomic_fetch_add_explicit(&sg_wanted, -1, memory_order_relaxed);
    if (old < 1) atomic_store_explicit(&sg_wanted, 0, memory_order_relaxed);
}

BOOL SGShaderAudioWanted(void) {
    return atomic_load_explicit(&sg_wanted, memory_order_relaxed) > 0;
}

void SGShaderAudioReset(void) {
    atomic_fetch_add_explicit(&sg_generation, 1, memory_order_relaxed);
    storeFloatSlot(&sg_levelBits, 0);
    storeFloatSlot(&sg_bassBits, 0);
    storeFloatSlot(&sg_trebleBits, 0);
    storeFloatSlot(&sg_beatBits, 0);
    storeFloatSlot(&sg_energyBits, 0);
    storeFloatSlot(&sg_bassRawBits, 0);
    atomic_store_explicit(&sg_lastFeedHostTime, 0, memory_order_relaxed);
    atomic_store_explicit(&sg_lastFeedSampleTime, 0, memory_order_relaxed);
}

static void resetFilters(double sampleRate, uint32_t generation) {
    sg_lastRate = sampleRate;
    sg_seenGeneration = generation;
    sg_lpBass = 0;
    sg_lpMid = 0;
    sg_level = sg_bass = sg_treble = sg_beat = sg_energy = 0;
    sg_baseline = 0;
    sg_beatCooldown = 0;
    sg_framesSinceStart = 0;
}

static inline double coefficient(double cutoff, double sampleRate) {
    if (sampleRate <= 0) return 1;
    double x = 1.0 - exp(-2.0 * M_PI * cutoff / sampleRate);
    return x < 0 ? 0 : (x > 1 ? 1 : x);
}

static inline float clamp01(double value) {
    if (!isfinite(value)) return 0;
    return (float)(value < 0 ? 0 : (value > 1 ? 1 : value));
}

// Core of the analyzer, separated so the feed loop stays simple. `mono` may be NULL for silence.
static void processMono(const float *mono, uint32_t frames, double sampleRate) {
    if (sampleRate <= 0 || frames == 0) return;
    uint32_t generation = atomic_load_explicit(&sg_generation, memory_order_relaxed);
    if (sampleRate != sg_lastRate || generation != sg_seenGeneration) resetFilters(sampleRate, generation);

    const double aBass = coefficient(140.0, sampleRate);
    const double aMid = coefficient(2500.0, sampleRate);
    const double dt = frames / sampleRate;
    double sum = 0, bassSum = 0, trebleSum = 0;
    for (uint32_t i = 0; i < frames; i++) {
        double x = mono ? mono[i] : 0.0;
        if (!isfinite(x)) x = 0;
        if (x > 1) x = 1; else if (x < -1) x = -1;
        sg_lpBass += (x - sg_lpBass) * aBass;
        sg_lpMid += (x - sg_lpMid) * aMid;
        double high = x - sg_lpMid;
        sum += x * x;
        bassSum += sg_lpBass * sg_lpBass;
        trebleSum += high * high;
    }
    double rms = sqrt(sum / frames) * 3.0;
    double bassRaw = sqrt(bassSum / frames) * 5.0;
    double trebleRaw = sqrt(trebleSum / frames) * 4.0;
    if (bassRaw > 1) bassRaw = 1;
    if (trebleRaw > 1) trebleRaw = 1;

    double levelTarget = rms > 1 ? 1 : rms;
    double attack = 1.0 - exp(-dt / 0.035);
    double release = 1.0 - exp(-dt / 0.22);
    sg_level += (levelTarget - sg_level) * (levelTarget > sg_level ? attack : release);

    double bassTarget = bassRaw;
    sg_bass += (bassTarget - sg_bass) * (bassTarget > sg_bass ? attack : release);
    sg_treble += (trebleRaw - sg_treble) * (trebleRaw > sg_treble ? 1.0 - exp(-dt / 0.05) : 1.0 - exp(-dt / 0.12));
    sg_energy += (levelTarget - sg_energy) * (1.0 - exp(-dt / 0.45));

    // Beat approximation: a low-band onset clearly above its slow baseline, with a refractory
    // gap. This is deliberately conservative so it does not flash on every bass note.
    double smoothSlow = 1.0 - exp(-dt / 1.8);
    sg_baseline += (bassRaw - sg_baseline) * smoothSlow;
    sg_beatCooldown -= dt;
    if (sg_beatCooldown <= 0 && bassRaw > 0.18 && bassRaw > sg_baseline * 1.45 + 0.06 && sg_framesSinceStart > sampleRate * 0.35) {
        sg_beat = 1.0;
        sg_beatCooldown = 0.22;
    } else {
        sg_beat *= exp(-dt / 0.15);
        if (sg_beat < 0.001) sg_beat = 0;
    }
    sg_framesSinceStart += frames;

    storeFloatSlot(&sg_levelBits, clamp01(sg_level));
    storeFloatSlot(&sg_bassBits, clamp01(sg_bass));
    storeFloatSlot(&sg_trebleBits, clamp01(sg_treble));
    storeFloatSlot(&sg_beatBits, clamp01(sg_beat));
    storeFloatSlot(&sg_energyBits, clamp01(sg_energy));
    storeFloatSlot(&sg_bassRawBits, clamp01(bassRaw));
    uint64_t now = mach_absolute_time();
    atomic_store_explicit(&sg_lastFeedHostTime, now, memory_order_relaxed);
    atomic_store_explicit(&sg_lastFeedSampleTime, sg_framesSinceStart, memory_order_relaxed);
}

void SGShaderAudioFeed(const float *mono, uint32_t frames, double sampleRate) {
    if (!mono || frames == 0 || frames > SGShaderAudioMaxFrames) return;
    processMono(mono, frames, sampleRate);
}

void SGShaderAudioFeedSilence(uint32_t frames, double sampleRate) {
    if (frames == 0) return;
    if (frames > 4096) frames = 4096;
    processMono(NULL, frames, sampleRate);
}

static double hostSeconds(uint64_t ticks) {
    static double secondsPerTick;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        mach_timebase_info_data_t info;
        mach_timebase_info(&info);
        secondsPerTick = (double)info.numer / (double)info.denom / 1e9;
    });
    return ticks * secondsPerTick;
}

SGShaderAudioSnapshot SGShaderAudioReadDecayed(SGShaderAudioSnapshot previous, double dt, uint64_t now) {
    SGShaderAudioSnapshot current = {0};
    current.level = loadFloat(&sg_levelBits);
    current.bass = loadFloat(&sg_bassBits);
    current.treble = loadFloat(&sg_trebleBits);
    current.beat = loadFloat(&sg_beatBits);
    current.energy = loadFloat(&sg_energyBits);
    current.bassRaw = loadFloat(&sg_bassRawBits);
    current.hostTime = atomic_load_explicit(&sg_lastFeedHostTime, memory_order_relaxed);

    if (dt < 0) dt = 0;
    if (dt > 0.5) dt = 0.5;
    // If the render notify has not fed us for a while (paused player, unit stopped, silence), let
    // the shader settle to rest instead of freezing at the last beat.
    double age = current.hostTime ? hostSeconds(now) - hostSeconds(current.hostTime) : 1000;
    if (age > 0.25) dt = 0.5;
    if (age > 2.0) {
        memset(&current, 0, sizeof current);
        return current;
    }
    double decay = exp(-dt / 0.30);
    double fastDecay = exp(-dt / 0.16);
    current.level *= (float)(previous.level > current.level ? 1 : 0.5 + 0.5 * decay);
    current.bass *= (float)(0.5 + 0.5 * decay);
    current.treble *= (float)(0.5 + 0.5 * decay);
    current.energy *= (float)(0.5 + 0.5 * exp(-dt / 0.5));
    current.beat *= (float)fastDecay;
    return current;
}
