// The licence documents shown by Mod > Licenses. Foundation-only so the host tests can verify the
// exact text against the tracked licence files; the App layer draws the list and text pages.
#import <Foundation/Foundation.h>

@interface SGLicenseDocument : NSObject
@property (nonatomic, copy, readonly) NSString *identifier;
@property (nonatomic, copy, readonly) NSString *name;          // component name
@property (nonatomic, copy, readonly) NSString *subtitleKey;   // SGLocalization key for its summary
@property (nonatomic, copy, readonly) NSString *licenseName;   // short licence identifier
@property (nonatomic, copy, readonly) NSString *text;          // verbatim licence text
@end

// Spotium itself first, then every third-party component the tweak and development IPA ship.
NSArray<SGLicenseDocument *> *SGLicenseDocuments(void);
SGLicenseDocument *SGLicenseDocumentForIdentifier(NSString *identifier);
