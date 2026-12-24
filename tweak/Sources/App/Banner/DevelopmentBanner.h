// Development-preview disclosure for the Mod Settings page and Mod Info. Compiled only as active UI
// when SG_DEVELOPMENT_PREVIEW=1 (tweak/Makefile defaults it to 0, so an official build never shows
// the development warning unless release policy explicitly builds with the flag).
#import <UIKit/UIKit.h>

// The exact localized warning, with SG_VERSION substituted at run time.
NSString *SGDevelopmentPreviewWarning(void);
// Wraps the existing Mod Settings top banner with the persistent amber warning when enabled;
// otherwise returns the existing banner unchanged.
UIView *SGDevelopmentPreviewTopView(UIView *existing);
