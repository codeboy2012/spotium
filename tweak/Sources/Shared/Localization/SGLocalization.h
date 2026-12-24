#import <Foundation/Foundation.h>

FOUNDATION_EXPORT NSString *const SGKeyAppLanguage;

// Index 0 is Automatic; the remaining names and codes are in the same order as the ten languages
// listed by the reference 1.2.0 language screen (CH-ODS-078, CH-VID-018).
NSArray<NSString *> *SGAppLanguageNames(void);
NSArray<NSString *> *SGAppLanguageCodes(void);
NSArray<NSString *> *SGAppLanguageNativeNames(void);
NSInteger SGAppLanguageIndex(void);
NSString *SGAppLanguageCode(void);
NSString *SGAppLanguageName(void);
NSString *SGResolveAppLanguage(NSArray<NSString *> *preferred, NSInteger index);
NSString *SGAppLanguageCodeForIndex(NSInteger index, NSArray<NSString *> *preferred);
NSString *SGAppLanguageDisplayNameForCode(NSString *code);
NSString *SGAppLanguageStatusForCode(NSString *code);

// Spotium-owned strings. The table is complete in all ten languages; unknown keys return the key.
NSString *SGLocalized(NSString *key);
NSString *SGLocalizedForCode(NSString *key, NSString *code);
// The format string comes from the table at run time, so the key is not a compile-time format.
NSString *SGLocalizedFormat(NSString *key, ...);
NSArray<NSString *> *SGLocalizationKeys(void);
