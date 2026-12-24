// Phase 18 behavioral check for the real SGLocalFilesSeed.m: first-run seeding, turn-off
// persistence across a second call, an existing override kept, and reset-to-stock respect.
#import <Foundation/Foundation.h>
#import "Shared/Flags/SGLocalFilesSeed.h"
#import "Core/SGPrefs.h"

static void clearState(NSUserDefaults *defaults) {
    [defaults removeObjectForKey:SGKeyStock];
    [defaults removeObjectForKey:SGLocalFilesSeededKey];
    SGSetFlagOverride(SGLocalFilesFlagKey, nil);
}

int main(int argc, char *argv[]) {
    @autoreleasepool {
        NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
        __block int checks = 0, failures = 0;
        void (^expect)(BOOL, NSString *) = ^(BOOL ok, NSString *message) {
            if (!ok) {
                failures++;
                NSLog(@"FAIL: %@", message);
            }
        };

        // 1. First run seeds the flag on and records that seeding happened.
        clearState(defaults);
        SGSeedLocalFilesFlagOnce();
        checks++;
        expect([SGFlagOverride(SGLocalFilesFlagKey) isEqual:@1], @"first seed did not set the override to 1");
        checks++;
        expect([defaults boolForKey:SGLocalFilesSeededKey], @"first seed did not set the seeded marker");

        // 2. Turning it off persists: a second seed call does not re-enable it.
        SGSetFlagOverride(SGLocalFilesFlagKey, @0);
        SGSeedLocalFilesFlagOnce();
        checks++;
        expect([SGFlagOverride(SGLocalFilesFlagKey) isEqual:@0], @"second seed re-enabled a turned-off override");

        // 3. An existing off override is kept and still marks seeding as done.
        clearState(defaults);
        SGSetFlagOverride(SGLocalFilesFlagKey, @0);
        SGSeedLocalFilesFlagOnce();
        checks++;
        expect([SGFlagOverride(SGLocalFilesFlagKey) isEqual:@0], @"seed replaced an existing off override");
        checks++;
        expect([defaults boolForKey:SGLocalFilesSeededKey], @"existing-override seed did not set the seeded marker");

        // 4. Reset to stock: no override is written and no seeded marker is set.
        clearState(defaults);
        [defaults setBool:YES forKey:SGKeyStock];
        SGSeedLocalFilesFlagOnce();
        checks++;
        expect(SGFlagOverride(SGLocalFilesFlagKey) == nil, @"seed wrote an override while reset to stock");
        checks++;
        expect(![defaults boolForKey:SGLocalFilesSeededKey], @"seed set the seeded marker while reset to stock");

        // 5. Clearing stock allows a later seed to work again.
        clearState(defaults);
        SGSeedLocalFilesFlagOnce();
        checks++;
        expect([SGFlagOverride(SGLocalFilesFlagKey) isEqual:@1], @"seed did not work after clearing stock");

        clearState(defaults);
        NSLog(@"Phase 18 seed tests: %d checks, %d failures", checks, failures);
        return failures ? 1 : 0;
    }
}
