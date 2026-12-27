// Phase 9 host test for Core/SGPrefs.m preference defaults and SGMigrateKey (used by the
// Vibrations keys that moved from Redesigned to Shared). Uses unique throwaway keys and removes
// them at the end; it does not read or change any real setting.
#import <Foundation/Foundation.h>
#import "Core/SGPrefs.h"

static int failures = 0;
#define CHECK(cond, ...) do { if (cond) printf("ok    "); else { printf("FAIL  "); failures++; } printf(__VA_ARGS__); printf("\n"); } while (0)

int main(void) {
    @autoreleasepool {
        NSUserDefaults *store = NSUserDefaults.standardUserDefaults;
        NSString *old = @"spotium.phase9.test.old", *new = @"spotium.phase9.test.new", *key = @"spotifyglass.phase9.test";
        for (NSString *k in @[old, new, key]) [store removeObjectForKey:k];
        [store removeObjectForKey:SGKeyStock];

        // SGMigrateKey moves a stored value once and removes the old key.
        [store setObject:@150 forKey:old];
        SGMigrateKey(old, new);
        CHECK([[store objectForKey:new] isEqual:@150] && [store objectForKey:old] == nil, "old key moves to the new key");
        SGMigrateKey(old, new);
        CHECK([[store objectForKey:new] isEqual:@150], "migrating again keeps the new value");

        // A value already at the new key wins and the old key is not deleted.
        [store setObject:@25 forKey:old];
        [store setObject:@75 forKey:new];
        SGMigrateKey(old, new);
        CHECK([[store objectForKey:new] isEqual:@75] && [[store objectForKey:old] isEqual:@25],
              "existing new value is kept and the old key is left alone");

        [store removeObjectForKey:old];
        [store removeObjectForKey:new];
        [store removeObjectForKey:key];
        SGMigrateKey(old, new);
        CHECK([store objectForKey:new] == nil, "migrating an unset key changes nothing");

        // Switch defaults: a normal switch is on unless stored off; an option switch is off unless set.
        CHECK(SGEnabled(key) && SGFlag(key, YES) && !SGHidden(key), "an unset switch reads on, an option reads off");
        SGSetEnabled(key, NO);
        CHECK(!SGFlag(key, YES) && !SGEnabled(key), "a stored off value wins over the fallback");
        [store removeObjectForKey:key];
        CHECK(SGFlag(key, NO) == NO && SGEnabled(key), "removing the key restores the defaults");

        // After Reset all settings (SGKeyStock), unset fallback-on values read off.
        [store setBool:YES forKey:SGKeyStock];
        CHECK(!SGEnabled(key) && !SGFlag(key, YES), "stock mode turns unset fallback-on switches off");
        SGSetEnabled(key, YES);
        CHECK(SGEnabled(key), "an explicitly stored on value still reads on in stock mode");
        [store removeObjectForKey:key];
        [store removeObjectForKey:SGKeyStock];
        CHECK(SGEnabled(key), "leaving stock mode restores fallback-on");

        // Integers: default, stored, and replacing with a new value.
        CHECK(SGInt(key, 42) == 42, "unset integer uses its fallback");
        SGSetInt(key, 200);
        CHECK(SGInt(key, 42) == 200, "stored integer is read back");
        SGSetInt(key, -7);
        CHECK(SGInt(key, 42) == -7, "stored integer can change sign");

        // Invalid stored types fall back safely instead of sending scalar selectors to collections.
        [store setObject:@[@1, @2] forKey:key];
        CHECK(SGInt(key, 42) == 42, "an array stored for an integer key uses the fallback");
        CHECK(SGFlag(key, YES), "an array stored for a switch key uses the fallback");
        [store setObject:@{@"value": @1} forKey:key];
        CHECK(SGInt(key, 42) == 42 && SGFlag(key, NO) == NO, "a dictionary stored for a scalar key uses the fallback");
        [store setObject:@"  " forKey:key];
        CHECK(SGInt(key, 42) == 42 && SGFlag(key, YES), "a blank string uses the fallback");
        [store setObject:@"-7" forKey:key];
        CHECK(SGInt(key, 42) == -7 && SGFlag(key, NO), "a numeric string is read");
        [store setObject:@"YES" forKey:key];
        CHECK(SGFlag(key, NO) && SGInt(key, 42) == 42, "a boolean word is read as a switch, not an integer");
        [store setObject:@"garbage" forKey:key];
        CHECK(SGInt(key, 42) == 42 && SGFlag(key, YES), "a non-numeric string uses the fallback");
        [store setObject:@{@"bad": @YES} forKey:@"spotifyglass.flag.phase9.invalid"];
        CHECK(SGFlagOverride(@"phase9.invalid") == nil, "a corrupt flag override reads as unset");

        for (NSString *k in @[old, new, key, @"spotifyglass.flag.phase9.invalid", SGKeyStock]) [store removeObjectForKey:k];
        printf(failures ? "\n%d FAILED\n" : "\nall passed\n", failures);
        return failures ? 1 : 0;
    }
}
