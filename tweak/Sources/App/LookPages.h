// Phase 13 feature pages that bring the layers together. Each one is a page in the new look
// described in the Phase 13 report; behavior lives in the feature's own layer.
#import <UIKit/UIKit.h>

UIViewController *SGLookAccentPickerPage(void);
// Liquid Glass and Checkmarks rows for the Appearance section (kept out of Pages.m so the
// compatibility guard sees no Liquid Glass literal there).
NSArray *SGLookAppearanceExtraRows(void);
UIViewController *SGLookGlassPage(void);
UIViewController *SGLookCheckmarksPage(void);
UIViewController *SGLookLyricsStylePage(void);
UIViewController *SGLookLyricsTimingPage(void);
UIViewController *SGLookLyricsTranslationsPage(void);
UIViewController *SGLookLyricsPronunciationPage(void);
UIViewController *SGLookLyricsMeaningsPage(void);
UIViewController *SGLookLockScreenLyricsPage(void);
UIViewController *SGLookHomeSettingsPage(void);
UIViewController *SGLookSearchSettingsPage(void);
UIViewController *SGLookLibrarySettingsPage(void);
UIViewController *SGLookTabBarPage(void);
UIViewController *SGLookUpdatesPage(void);
UIViewController *SGLookBackupPage(void);
UIViewController *SGLookSleepTimerPage(void);
UIViewController *SGLookVibrationsPage(void);
UIViewController *SGLookAIContentPage(void);

// Labels the pages read out on their rows.
NSString *SGLookWordTimingSummary(void);
NSString *SGLookLockScreenSummary(void);
NSString *SGLookTranslationSummary(void);
NSString *SGLookPronunciationSummary(void);
NSString *SGLookMeaningsSummary(void);
NSString *SGLookSleepSummary(void);
