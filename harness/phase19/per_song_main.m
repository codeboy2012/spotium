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
        SGPerSongAudioStore(nil, 1.5, 3, YES, 40, 4);
        SGPerSongAudioStore(@"", 1.5, 3, YES, 40, 4);
        check(SGPerSongAudioCount() == 0, @"invalid URI is not stored");

        NSString *a = @"spotify:track:aaaaaaaaaaaaaaaaaaaaaaaa";
        NSString *b = @"spotify:track:bbbbbbbbbbbbbbbbbbbbbbbb";
        SGPerSongAudioStore(a, 1.25, -4, YES, 60, 7);
        NSDictionary *sa = SGPerSongAudioSnapshot(a);
        check(sa != nil, @"snapshot stored for track A");
        check(fabs([sa[@"speed"] doubleValue] - 1.25) < 0.001, @"speed restored exactly");
        check(fabs([sa[@"pitch"] doubleValue] - (-4)) < 0.001, @"pitch restored exactly");
        check([sa[@"reverbOn"] boolValue], @"reverb on flag restored");
        check(fabs([sa[@"reverbAmount"] doubleValue] - 60) < 0.001, @"reverb amount restored");
        check([sa[@"reverbPreset"] integerValue] == 7, @"reverb room preset stored and restored");
        check(SGPerSongAudioSnapshot(b) == nil, @"track B has no snapshot yet");
        SGPerSongAudioStore(b, 9.0, 99, NO, 500, 99);
        NSDictionary *sb = SGPerSongAudioSnapshot(b);
        check(fabs([sb[@"speed"] doubleValue] - 2.0) < 0.001, @"speed clamped to 2.0");
        check(fabs([sb[@"pitch"] doubleValue] - 12.0) < 0.001, @"pitch clamped to 12 semitones");
        check(![sb[@"reverbOn"] boolValue], @"reverb off stored");
        check(fabs([sb[@"reverbAmount"] doubleValue] - 100.0) < 0.001, @"reverb amount clamped to 100");
        check([sb[@"reverbPreset"] integerValue] == 8, @"reverb room clamped to 8");
        SGPerSongAudioStore(b, 0.1, -99, NO, -5, -3);
        sb = SGPerSongAudioSnapshot(b);
        check(fabs([sb[@"speed"] doubleValue] - 0.5) < 0.001, @"speed clamped to 0.5");
        check(fabs([sb[@"pitch"] doubleValue] + 12.0) < 0.001, @"pitch clamped to -12 semitones");
        check(fabs([sb[@"reverbAmount"] doubleValue]) < 0.001, @"negative reverb amount clamped to 0");
        check([sb[@"reverbPreset"] integerValue] == 0, @"negative reverb room clamped to 0");
        check(SGPerSongAudioCount() == 2, @"two tracks stored independently");

        // Updating one track cannot corrupt another track's snapshot.
        SGPerSongAudioStore(a, 0.75, 2, NO, 25, 3);
        sa = SGPerSongAudioSnapshot(a);
        sb = SGPerSongAudioSnapshot(b);
        check([sa[@"reverbPreset"] integerValue] == 3 && ![sa[@"reverbOn"] boolValue], @"track A update saved its own values");
        check(fabs([sb[@"speed"] doubleValue] - 0.5) < 0.001 && [sb[@"reverbPreset"] integerValue] == 0,
              @"track B snapshot stays intact after track A update");

        // Legacy entries saved before reverbPreset existed stay readable and keep the current room.
        NSMutableDictionary *table = [defaults dictionaryForKey:SGKeyPerSongAudioTable].mutableCopy;
        NSString *legacy = @"spotify:track:legacy-entry";
        table[legacy] = @{@"speed": @1.5, @"pitch": @(-2), @"reverbOn": @YES, @"reverbAmount": @45};
        NSString *legacyNoRoom = @"spotify:track:legacy-no-room";
        table[legacyNoRoom] = @{@"speed": @0.9, @"pitch": @3, @"reverbOn": @NO, @"reverbAmount": @70,
                                @"reverbPreset": @"Large hall"};
        table[@"spotify:track:corrupt-missing-pitch"] = @{@"speed": @1.1, @"reverbOn": @YES, @"reverbAmount": @50};
        [defaults setObject:table forKey:SGKeyPerSongAudioTable];
        NSDictionary *old = SGPerSongAudioSnapshot(legacy);
        check(old != nil, @"legacy entry without reverbPreset still restores");
        check(fabs([old[@"speed"] doubleValue] - 1.5) < 0.001 && [old[@"reverbOn"] boolValue], @"legacy values preserved");
        check(old[@"reverbPreset"] == nil, @"legacy entry leaves the current room untouched");
        NSDictionary *badRoom = SGPerSongAudioSnapshot(legacyNoRoom);
        check(badRoom != nil && badRoom[@"reverbPreset"] == nil, @"malformed persisted room is ignored safely");
        check(fabs([badRoom[@"speed"] doubleValue] - 0.9) < 0.001, @"other values of malformed-room entry survive");
        check(SGPerSongAudioSnapshot(@"spotify:track:corrupt-missing-pitch") == nil, @"corrupt entry is dropped");
        SGPerSongAudioStore(legacy, 1.2, 0, NO, 10, 2);
        NSDictionary *upgraded = SGPerSongAudioSnapshot(legacy);
        check([upgraded[@"reverbPreset"] integerValue] == 2, @"legacy entry gains the room when saved again");

        SGPerSongAudioForget(a);
        check(SGPerSongAudioSnapshot(a) == nil, @"forget removes one track");
        check(SGPerSongAudioSnapshot(b) != nil, @"forget leaves other tracks intact");
        SGPerSongAudioForgetAll();
        check(SGPerSongAudioCount() == 0, @"forget all clears the table");

        for (NSUInteger i = 0; i < SGPerSongAudioMaxEntries + 5; i++) {
            NSString *uri = [NSString stringWithFormat:@"spotify:track:%04lu", (unsigned long)i];
            SGPerSongAudioStore(uri, 1.0 + (i % 10) * 0.05, 0, YES, 50, (NSInteger)(i % 9));
        }
        check(SGPerSongAudioCount() == SGPerSongAudioMaxEntries, @"store is capped at 500 entries");
        check(SGPerSongAudioSnapshot(@"spotify:track:0504") != nil, @"newest entry survives pruning");
        check(SGPerSongAudioSnapshot(@"spotify:track:0000") == nil, @"oldest entry was pruned");
        SGPerSongAudioForgetAll();
        NSString *zz = @"spotify:track:zzzz-first";
        SGPerSongAudioStore(zz, 1.1, 0, YES, 50, 5);
        for (NSUInteger i = 0; i < SGPerSongAudioMaxEntries - 1; i++) {
            SGPerSongAudioStore([NSString stringWithFormat:@"spotify:track:a%04lu", (unsigned long)i], 1.0, 0, NO, 50, 5);
        }
        check(SGPerSongAudioSnapshot(zz) != nil, @"non-sequential first entry survives while under cap");
        SGPerSongAudioStore(@"spotify:track:new-one", 1.0, 0, NO, 50, 5);
        check(SGPerSongAudioSnapshot(zz) == nil, @"oldest stored entry is pruned even when its URI sorts last");
        check(SGPerSongAudioSnapshot(@"spotify:track:a0000") != nil, @"lexicographically first newer entry is kept");
        SGPerSongAudioStore(@"spotify:track:a0000", 1.0, 0, YES, 60, 8);
        SGPerSongAudioStore(@"spotify:track:new-two", 1.0, 0, NO, 50, 5);
        check(SGPerSongAudioSnapshot(@"spotify:track:a0000") != nil, @"updating an entry refreshes its recency");
        check([SGPerSongAudioSnapshot(@"spotify:track:a0000")[@"reverbPreset"] integerValue] == 8,
              @"refreshed entry keeps its own room preset");
        check(SGPerSongAudioSnapshot(@"spotify:track:a0001") == nil, @"next-oldest entry is pruned after refresh");

        // Invalid numeric values are sanitised rather than persisted as NaN/infinity.
        SGPerSongAudioForgetAll();
        SGPerSongAudioStore(@"spotify:track:nan", NAN, NAN, YES, NAN, 4);
        NSDictionary *nan = SGPerSongAudioSnapshot(@"spotify:track:nan");
        check(fabs([nan[@"speed"] doubleValue] - 1.0) < 0.001, @"non-finite speed falls back to 1.0");
        check(fabs([nan[@"pitch"] doubleValue]) < 0.001, @"non-finite pitch falls back to 0");
        check(fabs([nan[@"reverbAmount"] doubleValue] - 100.0) < 0.001, @"non-finite reverb amount falls back to 100");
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
