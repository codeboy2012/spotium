// Typed content model for Spotium's native Workshop. A content item is a small, validated local
// record: identity, display text, content type, versioning, compatibility requirement, optional
// attribution, asset references and a type-specific payload that its adapter validates. Nothing
// here downloads, installs or executes remote content.
#import <Foundation/Foundation.h>

typedef NS_ENUM(NSInteger, SGWorkshopContentType) {
    SGWorkshopContentTypeUnknown = -1,
    SGWorkshopContentTypeShader = 0,
    SGWorkshopContentTypeLyricsShader,
    SGWorkshopContentTypeTabBarStyle,
    SGWorkshopContentTypeLockScreenStyle,
    SGWorkshopContentTypePreset,
    SGWorkshopContentTypeAudioPreset,
    SGWorkshopContentTypeCount
};

typedef NS_ENUM(NSInteger, SGWorkshopValidationStatus) {
    SGWorkshopValidationStatusValid = 0,
    SGWorkshopValidationStatusInvalid,
    SGWorkshopValidationStatusIncompatible,
};

extern NSErrorDomain const SGWorkshopErrorDomain;

typedef NS_ENUM(NSInteger, SGWorkshopErrorCode) {
    SGWorkshopErrorInvalidJSON = 1,
    SGWorkshopErrorInvalidManifest,
    SGWorkshopErrorUnsupportedFormat,
    SGWorkshopErrorUnsupportedVersion,
    SGWorkshopErrorUnknownContentType,
    SGWorkshopErrorIncompatible,
    SGWorkshopErrorInvalidPayload,
    SGWorkshopErrorInvalidAsset,
    SGWorkshopErrorIO,
    SGWorkshopErrorTooLarge,
    SGWorkshopErrorConflict,
    SGWorkshopErrorNotFound,
    SGWorkshopErrorApplyFailed,
};

// The local envelope format. It is Spotium's own format and does not claim compatibility with any
// external Workshop store or its files.
extern NSString *const SGWorkshopManifestFormat;      // @"spotium.workshop"
extern const NSInteger SGWorkshopManifestVersion;     // 1
extern NSString *const SGWorkshopUnknownValue;        // @"unknown"
extern NSNotificationName const SGWorkshopDidChangeNotification;

enum {
    SGWorkshopMaxManifestBytes = 65536,
    SGWorkshopMaxAssetBytes = 16 * 1024 * 1024,
    SGWorkshopMaxContentItems = 128,
    SGWorkshopMaxAssets = 8,
};

// Known category identifiers. Custom adapter types use their own lowercase identifier; the enum
// maps them to SGWorkshopContentTypeUnknown while the string stays available.
NSString *SGWorkshopContentTypeIdentifier(SGWorkshopContentType type);
SGWorkshopContentType SGWorkshopContentTypeFromIdentifier(NSString *identifier);
BOOL SGWorkshopContentTypeIdentifierIsKnown(NSString *identifier);
BOOL SGWorkshopTypeIdentifierSyntaxIsValid(NSString *identifier);

// The Spotium version this build was compiled as (SG_VERSION from the Makefile).
NSString *SGWorkshopCurrentVersionString(void);
// Trimmed attribution text; nil, empty or "unknown" stays the canonical unknown value.
NSString *SGWorkshopNormalizeAttribution(NSString *value);
BOOL SGWorkshopIdentifierIsValid(NSString *identifier);
BOOL SGWorkshopVersionStringIsValid(NSString *version);
int SGWorkshopCompareVersions(NSString *a, NSString *b);
// A requirement is one or more comma-separated comparisons such as ">=4.0.0,<5.0.0".
BOOL SGWorkshopCompatibilityRequirementIsValid(NSString *requirement);
BOOL SGWorkshopCompatibilityAllowsVersion(NSString *requirement, NSString *version);
BOOL SGWorkshopAssetPathIsSafe(NSString *path);

NSError *SGWorkshopMakeError(SGWorkshopErrorCode code, NSString *message);

@interface SGWorkshopAssetReference : NSObject
@property (nonatomic, copy) NSString *path;
@property (nonatomic, copy) NSString *kind;          // image, text, binary or unknown
@property (nonatomic, copy) NSString *sha256;             // lowercase hex, 64 characters, or nil when unknown
@property (nonatomic, assign) unsigned long long size;    // declared bytes, 0 when not stated
@end

@interface SGWorkshopContent : NSObject
@property (nonatomic, copy) NSString *identifier;        // stable id within its type
@property (nonatomic, copy) NSString *typeIdentifier;    // canonical category identifier
@property (nonatomic) SGWorkshopContentType type;        // Unknown for extension adapter types
@property (nonatomic, copy) NSString *name;
@property (nonatomic, copy) NSString *summary;
@property (nonatomic, copy) NSString *contentVersion;
@property (nonatomic, copy) NSString *requiredSpotium;   // e.g. ">=4.0.0"
@property (nonatomic, copy) NSString *author;            // "unknown" when not known
@property (nonatomic, copy) NSString *license;           // "unknown" when not known
@property (nonatomic, copy) NSString *provenance;        // "unknown" when not known
@property (nonatomic, copy) NSArray<SGWorkshopAssetReference *> *assets;
@property (nonatomic, copy) NSDictionary<NSString *, id> *payload;
@property (nonatomic) BOOL builtIn;
@property (nonatomic, copy) NSURL *sourceDirectory;        // folder local content and assets came from
@property (nonatomic) SGWorkshopValidationStatus validationStatus;
@property (nonatomic, copy) NSString *validationMessage;
@property (nonatomic, readonly) NSString *stableIdentifier;     // "<type>/<id>"
@property (nonatomic, readonly) BOOL compatibilityRequirementMet;
@property (nonatomic, readonly) BOOL isUsable;
@end

// Row description for Workshop content: the summary, then attribution and licence when present.
// Spotium's own "Spotium" + "GPL-3.0-or-later" pair is omitted: the project licence lives in
// Mod Info > Licenses, and repeating it in every built-in description adds no explanation.
NSString *SGWorkshopContentDisplayText(SGWorkshopContent *content);
