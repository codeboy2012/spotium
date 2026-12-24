#import <Foundation/Foundation.h>

// Declared in Shared/Localization/SGLocalization.h; declared here to keep the host test Foundation-only.
NSString *SGLocalizedForCode(NSString *key, NSString *code);
NSArray<NSString *> *SGLocalizationKeys(void);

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
        NSArray<NSString *> *codes = @[@"en", @"zh-Hans", @"nl", @"fr", @"de", @"it", @"ko", @"pt-BR", @"es", @"vi"];
        NSArray<NSString *> *keys = @[@"devpreview.title", @"devpreview.warning", @"devpreview.designation",
                                     @"devpreview.about_row", @"devpreview.about_value"];
        NSString *exact = @"Spotium %@ is not released to the public yet. This build is marked as unstable and should not be used for daily use.";
        check([SGLocalizedForCode(@"devpreview.warning", @"en") isEqualToString:exact], @"English warning uses exact required wording");
        check([SGLocalizedForCode(@"devpreview.designation", @"en") isEqualToString:@"Spotium %@ — Development Preview"],
              @"English designation matches suggested development preview label");
        NSArray<NSString *> *all = SGLocalizationKeys();
        for (NSString *key in keys) check([all containsObject:key], ([NSString stringWithFormat:@"key present: %@", key]));
        NSInteger missing = 0, notFormatted = 0, sameAsKey = 0;
        for (NSString *key in keys) {
            for (NSString *code in codes) {
                NSString *value = SGLocalizedForCode(key, code);
                if (!value.length || [value isEqualToString:key]) sameAsKey++;
                if ([key isEqualToString:@"devpreview.warning"] || [key isEqualToString:@"devpreview.designation"] ||
                    [key isEqualToString:@"devpreview.about_value"]) {
                    if ([value rangeOfString:@"%@"].location == NSNotFound) missing++;
                    else if (![[NSString stringWithFormat:value, @"3.6.2"] containsString:@"Spotium 3.6.2"]) notFormatted++;
                }
            }
        }
        check(sameAsKey == 0, @"every development-preview key is translated in all ten languages");
        check(missing == 0, @"every versioned string has a %@ placeholder in all ten languages");
        check(notFormatted == 0, @"every versioned string formats the dynamic version in all ten languages");
        if (failures) {
            fprintf(stderr, "%d/%d localization checks failed\n", failures, checks);
            return 1;
        }
        printf("localization: %d/%d checks passed\n", checks, checks);
        return 0;
    }
}
