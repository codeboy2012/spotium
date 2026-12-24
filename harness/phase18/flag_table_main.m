// Phase 18 flag table check: the Labs row "Local files from the Files app" must bind to a real
// Spotify 9.2.4 flag. Runs on the booted iOS simulator because SGFlagList.m imports UIKit via Flags.h.
#import <Foundation/Foundation.h>
#import "Shared/Flags/Flags.h"

int main(int argc, char *argv[]) {
    @autoreleasepool {
        int failures = 0, checks = 0;
        const char *wanted = "ios-feature-localfiles.documents_enabled";
        const SGFlagDef *found = NULL;
        NSUInteger matches = 0;
        for (NSUInteger i = 0; i < SGFlagCount; i++) {
            if (strcmp(SGFlagTable[i].key, wanted) == 0) {
                matches++;
                if (!found) found = &SGFlagTable[i];
            }
        }
        checks++;
        if (matches != 1) {
            NSLog(@"FAIL: local-files flag appears %lu times, expected once", (unsigned long)matches);
            failures++;
        }
        if (found) {
            checks++;
            if (found->type != SGFlagBool) {
                NSLog(@"FAIL: local-files flag type is %d, expected SGFlagBool", (int)found->type);
                failures++;
            }
            checks++;
            if (found->value != 0) {
                NSLog(@"FAIL: local-files flag default is %ld, expected 0 (Labs/seed turns it on)", found->value);
                failures++;
            }
        }
        NSLog(@"Phase 18 flag table tests: %d checks, %d failures", checks, failures);
        return failures ? 1 : 0;
    }
}
