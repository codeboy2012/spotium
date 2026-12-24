#import <Foundation/Foundation.h>
#import "App/About/UpdateParser.h"

// Compiles against the real UpdateParser.m in production and preview modes and reads/writes only
// the cache key that build compiles in. Used by harness/phase20/test.sh to prove that the two
// builds' NSUserDefaults release/checked/told state never contaminates each other.
int main(int argc, char *argv[]) {
    (void)argc; (void)argv;
    @autoreleasepool {
        NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
        NSArray<NSString *> *args = NSProcessInfo.processInfo.arguments;
        NSString *command = args.count > 1 ? args[1] : @"";
        if ([command isEqualToString:@"clean"]) {
            for (NSString *suffix in @[@"releases", @"checked", @"told"]) {
                [defaults removeObjectForKey:[@"spotifyglass.update." stringByAppendingString:suffix]];
                [defaults removeObjectForKey:[@"spotifyglass.update.preview." stringByAppendingString:suffix]];
            }
            [defaults synchronize];
            printf("clean\n");
            return 0;
        }
        NSString *suffix = args.count > 2 ? args[2] : @"releases";
        NSString *key = SGUpdateCacheKey(suffix);
        if ([command isEqualToString:@"write"]) {
            NSString *value = args.count > 3 ? args[3] : @"value";
            [defaults setObject:value forKey:key];
            [defaults synchronize];
            printf("wrote %s=%s\n", key.UTF8String, value.UTF8String);
            return 0;
        }
        if ([command isEqualToString:@"read"]) {
            id value = [defaults objectForKey:key];
            if ([value isKindOfClass:NSString.class])
                printf("read %s present=1 value=%s\n", key.UTF8String, [(NSString *)value UTF8String]);
            else
                printf("read %s present=%d value=(none)\n", key.UTF8String, value != nil ? 1 : 0);
            return 0;
        }
        fprintf(stderr, "usage: cache_probe clean | write <suffix> <value> | read <suffix>\n");
        return 2;
    }
}
