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
                                     @"devpreview.about_row", @"devpreview.about_value", @"about.report_issue"];
        NSString *exact = @"%@. You can use this build daily, but bugs and incomplete features are expected. Please report any issues you encounter.";
        check([SGLocalizedForCode(@"devpreview.warning", @"en") isEqualToString:exact], @"English public-alpha warning uses exact required wording");
        check([SGLocalizedForCode(@"devpreview.designation", @"en") isEqualToString:@"%@ — Development Preview (Alpha)"],
              @"English designation takes the Spotium v4 display identity and alpha status");
        check([SGLocalizedForCode(@"devpreview.about_value", @"en") isEqualToString:@"Alpha — use daily; report bugs"],
              @"English preview About value shows daily use and bug reporting");
        NSArray<NSString *> *all = SGLocalizationKeys();
        for (NSString *key in keys) check([all containsObject:key], ([NSString stringWithFormat:@"key present: %@", key]));
        NSInteger missing = 0, notFormatted = 0, sameAsKey = 0, aboutHasPlaceholder = 0;
        for (NSString *key in keys) {
            for (NSString *code in codes) {
                NSString *value = SGLocalizedForCode(key, code);
                if (!value.length || [value isEqualToString:key]) sameAsKey++;
                if ([key isEqualToString:@"devpreview.warning"] || [key isEqualToString:@"devpreview.designation"]) {
                    if ([value rangeOfString:@"%@"].location == NSNotFound) missing++;
                    else if (![[NSString stringWithFormat:value, @"Spotium v4 · Development Build 2"] containsString:@"Spotium v4 · Development Build 2"]) notFormatted++;
                } else if ([key isEqualToString:@"devpreview.about_value"]) {
                    if ([value rangeOfString:@"%@"].location != NSNotFound) aboutHasPlaceholder++;
                }
            }
        }
        check(sameAsKey == 0, @"every development-preview key is translated in all ten languages");
        check(missing == 0, @"every identity string has a %@ placeholder in all ten languages");
        check(notFormatted == 0, @"every identity string formats the Spotium v4 display identity in all ten languages");
        check(aboutHasPlaceholder == 0, @"the short preview About value has no stale version placeholder");
        if (failures) {
            fprintf(stderr, "%d/%d localization checks failed\n", failures, checks);
            return 1;
        }
        printf("localization: %d/%d checks passed\n", checks, checks);
        return 0;
    }
}
