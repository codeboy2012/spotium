#import <Foundation/Foundation.h>
#import "App/About/UpdateParser.h"

// Reads a GitHub releases-list JSON document on stdin and prints the stable releases the app's
// real UpdateParser keeps. Used by live_update_check.py against the temporary repository.
int main(int argc, char *argv[]) {
    (void)argc; (void)argv;
    @autoreleasepool {
        NSData *data = [[NSFileHandle fileHandleWithStandardInput] readDataToEndOfFile];
        NSArray<NSDictionary *> *parsed = SGUpdateParseReleases(data);
        if (!parsed) {
            fprintf(stderr, "parser rejected response\n");
            return 2;
        }
        printf("parser valid=1 stable=%lu\n", (unsigned long)parsed.count);
        for (NSDictionary *release in parsed) {
            printf("stable version=%s download=%s notes=%lu\n",
                   [release[@"version"] UTF8String],
                   [release[@"download"] length] ? [release[@"download"] UTF8String] : "(none)",
                   (unsigned long)[release[@"notes"] length]);
        }
        return 0;
    }
}
