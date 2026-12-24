#import <Foundation/Foundation.h>
#import "Shared/Localization/SGLocalization.h"

static int failures;
static void check(BOOL ok, NSString *name) {
    printf("%s %s\n", ok ? "PASS" : "FAIL", name.UTF8String);
    if (!ok) failures++;
}

int main(int argc, char **argv) {
    @autoreleasepool {
        NSArray<NSString *> *keys = SGLocalizationKeys();
        if (argc > 1 && strcmp(argv[1], "--keys") == 0) {
            for (NSString *key in keys) printf("%s\n", key.UTF8String);
            return 0;
        }
        NSArray<NSString *> *codes = SGAppLanguageCodes();
        NSArray<NSString *> *names = SGAppLanguageNames();
        NSArray<NSString *> *native = SGAppLanguageNativeNames();
        check(codes.count == 11 && names.count == 11 && native.count == 10, @"Automatic plus ten languages are listed");
        check([codes.firstObject isEqualToString:@"auto"] && [native.firstObject isEqualToString:@"English"],
              @"Automatic leads the list");
        check([codes isEqualToArray:@[@"auto", @"en", @"zh-Hans", @"nl", @"fr", @"de", @"it", @"ko", @"pt-BR", @"es", @"vi"]],
              @"language order matches the reference list");

        NSArray<NSString *> *realCodes = [codes subarrayWithRange:NSMakeRange(1, codes.count - 1)];
        NSUInteger incomplete = 0;
        for (NSString *key in keys) {
            for (NSString *code in realCodes) {
                NSString *value = SGLocalizedForCode(key, code);
                if (!value.length || [value isEqualToString:key]) incomplete++;
            }
            if (![SGLocalizedForCode(key, @"en") isEqualToString:SGLocalizedForCode(key, @"de-DE")]) incomplete++;
            if (![SGLocalizedForCode(key, @"xx") isEqualToString:SGLocalizedForCode(key, @"en")]) incomplete++;
        }
        check(keys.count >= 40, @"localization table has the settings keys");
        check(incomplete == 0, @"every key has all ten translations and falls back to English");
        check([SGLocalizedForCode(@"no.such.key", @"en") isEqualToString:@"no.such.key"], @"unknown key returns the key");
        check([SGLocalizedForCode(@"about.version", @"ko") isEqualToString:@"버전"], @"known key returns the selected language");
        check([SGLocalizedFormat(@"problem.created_fmt", @"today") rangeOfString:@"today"].location != NSNotFound,
              @"format strings keep their argument");
        check([SGLocalizedForCode(@"language.automatic", @"es") isEqualToString:@"Automático"], @"Automatic is translated");

        check([SGAppLanguageCodeForIndex(0, @[@"fr-CA", @"en-US"]) isEqualToString:@"fr"], @"Automatic follows the first supported preferred language");
        check([SGAppLanguageCodeForIndex(0, @[@"zh-Hant-TW"]) isEqualToString:@"zh-Hans"], @"Chinese maps to Simplified");
        check([SGAppLanguageCodeForIndex(0, @[@"pt-PT"]) isEqualToString:@"pt-BR"], @"Portuguese maps to Brazil");
        check([SGAppLanguageCodeForIndex(0, @[@"ko-KR"]) isEqualToString:@"ko"], @"Korean region suffix is accepted");
        check([SGAppLanguageCodeForIndex(0, @[@"ru-RU"]) isEqualToString:@"en"], @"unsupported languages fall back to English");
        check([SGAppLanguageCodeForIndex(4, @[@"de-DE"]) isEqualToString:@"fr"], @"a chosen index overrides the preferred list");
        check([SGAppLanguageCodeForIndex(99, @[]) isEqualToString:@"en"], @"out-of-range index falls back to English");
        check([SGResolveAppLanguage(@[@"es-MX"], 0) isEqualToString:@"es"], @"resolver matches the code helper");
        check([SGAppLanguageDisplayNameForCode(@"fr") isEqualToString:@"Français"], @"display names are native names");
        check([SGAppLanguageDisplayNameForCode(@"unknown") isEqualToString:@"English"], @"unknown codes show English");

        NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
        [defaults removeObjectForKey:SGKeyAppLanguage];
        check(SGAppLanguageIndex() == 0 && [SGAppLanguageName() isEqualToString:SGLocalizedForCode(@"language.automatic", @"en")],
              @"unset preference is Automatic");
        [defaults setInteger:5 forKey:SGKeyAppLanguage];
        check(SGAppLanguageIndex() == 5 && [SGAppLanguageCode() isEqualToString:@"de"] && [SGAppLanguageName() isEqualToString:@"Deutsch"],
              @"stored index selects the language");
        [defaults setInteger:999 forKey:SGKeyAppLanguage];
        check(SGAppLanguageIndex() == 10 && [SGAppLanguageCode() isEqualToString:@"vi"], @"stored index is clamped");
        [defaults removeObjectForKey:SGKeyAppLanguage];
        NSString *automatic = SGAppLanguageCode();
        check(![automatic isEqualToString:@"auto"] && [codes containsObject:automatic], @"Automatic resolves to a real language");

        printf("localization checks complete, failures: %d\n", failures);
    }
    return failures ? 1 : 0;
}
