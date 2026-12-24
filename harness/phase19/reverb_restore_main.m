#import <Foundation/Foundation.h>
#import "Core/SGPrefs.h"
#import "Shared/AudioEffects/AudioEffects.h"

// Stub only the apply queue; the real AudioEffectsSettings.m and SGPrefs.m handle the keys.
static NSMutableArray<NSString *> *applied;
void SGDSPApply(NSString *effect) {
    if (!applied) applied = [NSMutableArray array];
    if (effect) [applied addObject:effect];
}

static int checks = 0, failures = 0;
static void check(BOOL condition, NSString *what) {
    checks++;
    if (!condition) {
        failures++;
        fprintf(stderr, "FAIL: %s\n", what.UTF8String);
    }
}

int main(int argc, char *argv[]) {
    (void)argc; (void)argv;
    @autoreleasepool {
        NSUserDefaults *store = NSUserDefaults.standardUserDefaults;
        [store removeObjectForKey:SGKeyDSP];
        [store removeObjectForKey:SGKeyDSPReverb];
        [store removeObjectForKey:SGKeyDSPReverbAmount];
        [store removeObjectForKey:SGKeyDSPReverbPreset];
        applied = [NSMutableArray array];

        // Global Effects master is off; restoring a saved "reverb on" must not enable it.
        SGSetEnabled(SGKeyDSP, NO);
        SGDSPSetReverbRestore(YES, 60);
        check(!SGDSPSwitch(SGKeyDSP), @"restoring reverb does not enable the Effects master");
        check(SGDSPSwitch(SGKeyDSPReverb), @"restoring reverb on enables the reverb switch");
        check(fabs(SGDSPNumber(SGKeyDSPReverbAmount) - 60) < 0.01, @"restoring reverb keeps the saved amount");
        check(![applied containsObject:SGKeyDSP], @"restoring reverb does not apply the master effect");
        check([applied containsObject:SGKeyDSPReverb], @"restoring reverb applies the reverb effect");

        // A saved "on" with amount 0 uses the preset's full mix.
        SGDSPSetReverbRestore(YES, 0);
        check(fabs(SGDSPNumber(SGKeyDSPReverbAmount) - 100) < 0.01, @"restoring on with zero amount becomes 100");
        check(!SGDSPSwitch(SGKeyDSP), @"defaulting the amount still leaves the master off");

        // A saved "off" leaves the master untouched in both directions and restores the amount.
        SGDSPSetReverbRestore(NO, 75);
        check(!SGDSPSwitch(SGKeyDSPReverb), @"restoring off disables the reverb switch");
        check(fabs(SGDSPNumber(SGKeyDSPReverbAmount) - 75) < 0.01, @"restoring off keeps the saved amount");
        check(!SGDSPSwitch(SGKeyDSP), @"restoring off leaves master off");
        SGSetEnabled(SGKeyDSP, YES);
        SGDSPSetReverbRestore(NO, 75);
        check(SGDSPSwitch(SGKeyDSP), @"restoring off does not disable an enabled master");

        // Room preset restore: clamped, applies reverb only, never changes master or reverb switch.
        SGSetEnabled(SGKeyDSP, NO);
        SGSetEnabled(SGKeyDSPReverb, NO);
        [applied removeAllObjects];
        SGDSPSetReverbPresetRestore(7);
        check(fabs(SGDSPNumber(SGKeyDSPReverbPreset) - 7) < 0.01, @"restoring room preset stores index 7");
        check(!SGDSPSwitch(SGKeyDSP), @"restoring room preset does not enable the Effects master");
        check(!SGDSPSwitch(SGKeyDSPReverb), @"restoring room preset does not enable the reverb switch");
        check([applied containsObject:SGKeyDSPReverb], @"restoring room preset applies the reverb effect");
        check(![applied containsObject:SGKeyDSP], @"restoring room preset does not apply the master effect");
        SGDSPSetReverbPresetRestore(99);
        check(fabs(SGDSPNumber(SGKeyDSPReverbPreset) - 8) < 0.01, @"room preset 99 clamps to 8");
        SGDSPSetReverbPresetRestore(-4);
        check(fabs(SGDSPNumber(SGKeyDSPReverbPreset)) < 0.01, @"negative room preset clamps to 0");
        SGSetEnabled(SGKeyDSP, YES);
        SGSetEnabled(SGKeyDSPReverb, YES);
        SGDSPSetReverbPresetRestore(3);
        check(SGDSPSwitch(SGKeyDSP), @"room restore leaves an enabled master on");
        check(SGDSPSwitch(SGKeyDSPReverb), @"room restore leaves the reverb switch on");

        [store removeObjectForKey:SGKeyDSP];
        [store removeObjectForKey:SGKeyDSPReverb];
        [store removeObjectForKey:SGKeyDSPReverbAmount];
        [store removeObjectForKey:SGKeyDSPReverbPreset];
        if (failures) {
            fprintf(stderr, "%d/%d reverb restore checks failed\n", failures, checks);
            return 1;
        }
        printf("reverb restore: %d/%d checks passed\n", checks, checks);
        return 0;
    }
}
