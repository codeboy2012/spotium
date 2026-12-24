#import <Foundation/Foundation.h>
#import "Shared/AudioEffects/PerSongAudio.h"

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
        NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
        SGPerSongAudioForgetAll();
        check(SGPerSongAudioEnabled(), @"per-song memory defaults on");
        SGSetPerSongAudioEnabled(NO);
        check(!SGPerSongAudioEnabled(), @"switch turns per-song memory off");
        SGSetPerSongAudioEnabled(YES);
        check(SGPerSongAudioEnabled(), @"switch turns per-song memory on");

        check(SGPerSongAudioSnapshot(nil) == nil, @"nil URI has no snapshot");
        check(SGPerSongAudioSnapshot(@"") == nil, @"empty URI has no snapshot");
        check(SGPerSongAudioCount() == 0, @"fresh store is empty");
        SGPerSongAudioStore(nil, 1.5, 3, YES, 40);
        SGPerSongAudioStore(@"", 1.5, 3, YES, 40);
        check(SGPerSongAudioCount() == 0, @"invalid URI is not stored");

        NSString *a = @"spotify:track:aaaaaaaaaaaaaaaaaaaaaaaa";
        NSString *b = @"spotify:track:bbbbbbbbbbbbbbbbbbbbbbbb";
        SGPerSongAudioStore(a, 1.25, -4, YES, 60);
        NSDictionary *sa = SGPerSongAudioSnapshot(a);
        check(sa != nil, @"snapshot stored for track A");
        check(fabs([sa[@"speed"] doubleValue] - 1.25) < 0.001, @"speed restored exactly");
        check(fabs([sa[@"pitch"] doubleValue] - (-4)) < 0.001, @"pitch restored exactly");
        check([sa[@"reverbOn"] boolValue], @"reverb on flag restored");
        check(fabs([sa[@"reverbAmount"] doubleValue] - 60) < 0.001, @"reverb amount restored");
        check(SGPerSongAudioSnapshot(b) == nil, @"track B has no snapshot yet");
        SGPerSongAudioStore(b, 9.0, 99, NO, 500);
        NSDictionary *sb = SGPerSongAudioSnapshot(b);
        check(fabs([sb[@"speed"] doubleValue] - 2.0) < 0.001, @"speed clamped to 2.0");
        check(fabs([sb[@"pitch"] doubleValue] - 12.0) < 0.001, @"pitch clamped to 12 semitones");
        check(![sb[@"reverbOn"] boolValue], @"reverb off stored");
        check(fabs([sb[@"reverbAmount"] doubleValue] - 100.0) < 0.001, @"reverb amount clamped to 100");
        SGPerSongAudioStore(b, 0.1, -99, NO, -5);
        sb = SGPerSongAudioSnapshot(b);
        check(fabs([sb[@"speed"] doubleValue] - 0.5) < 0.001, @"speed clamped to 0.5");
        check(fabs([sb[@"pitch"] doubleValue] + 12.0) < 0.001, @"pitch clamped to -12 semitones");
        check(fabs([sb[@"reverbAmount"] doubleValue]) < 0.001, @"negative reverb amount clamped to 0");
        check(SGPerSongAudioCount() == 2, @"two tracks stored independently");

        SGPerSongAudioForget(a);
        check(SGPerSongAudioSnapshot(a) == nil, @"forget removes one track");
        check(SGPerSongAudioSnapshot(b) != nil, @"forget leaves other tracks intact");
        SGPerSongAudioForgetAll();
        check(SGPerSongAudioCount() == 0, @"forget all clears the table");

        for (NSUInteger i = 0; i < SGPerSongAudioMaxEntries + 5; i++) {
            NSString *uri = [NSString stringWithFormat:@"spotify:track:%04lu", (unsigned long)i];
            SGPerSongAudioStore(uri, 1.0 + (i % 10) * 0.05, 0, YES, 50);
        }
        check(SGPerSongAudioCount() == SGPerSongAudioMaxEntries, @"store is capped at 500 entries");
        check(SGPerSongAudioSnapshot(@"spotify:track:0504") != nil, @"newest entry survives pruning");
        check(SGPerSongAudioSnapshot(@"spotify:track:0000") == nil, @"oldest entry was pruned");
        SGPerSongAudioForgetAll();
        NSString *zz = @"spotify:track:zzzz-first";
        SGPerSongAudioStore(zz, 1.1, 0, YES, 50);
        for (NSUInteger i = 0; i < SGPerSongAudioMaxEntries - 1; i++) {
            SGPerSongAudioStore([NSString stringWithFormat:@"spotify:track:a%04lu", (unsigned long)i], 1.0, 0, NO, 50);
        }
        check(SGPerSongAudioSnapshot(zz) != nil, @"non-sequential first entry survives while under cap");
        SGPerSongAudioStore(@"spotify:track:new-one", 1.0, 0, NO, 50);
        check(SGPerSongAudioSnapshot(zz) == nil, @"oldest stored entry is pruned even when its URI sorts last");
        check(SGPerSongAudioSnapshot(@"spotify:track:a0000") != nil, @"lexicographically first newer entry is kept");
        SGPerSongAudioStore(@"spotify:track:a0000", 1.0, 0, YES, 60);
        SGPerSongAudioStore(@"spotify:track:new-two", 1.0, 0, NO, 50);
        check(SGPerSongAudioSnapshot(@"spotify:track:a0000") != nil, @"updating an entry refreshes its recency");
        check(SGPerSongAudioSnapshot(@"spotify:track:a0001") == nil, @"next-oldest entry is pruned after refresh");
        SGPerSongAudioForgetAll();
        [defaults removeObjectForKey:SGKeyPerSongAudio];

        if (failures) {
            fprintf(stderr, "%d/%d per-song checks failed\n", failures, checks);
            return 1;
        }
        printf("per-song memory: %d/%d checks passed\n", checks, checks);
        return 0;
    }
}
