// Extension point for Workshop content types. A small adapter validates a type's payload,
// provides built-in entries, applies a selected entry and can teach the catalogue about an older
// file format. Future categories register another adapter; no plugin framework is needed.
#import "Shared/Workshop/SGWorkshopContent.h"

@protocol SGWorkshopContentAdapter <NSObject>
- (NSString *)contentTypeIdentifier;
- (NSString *)typeDisplayName;
// Built-in Spotium entries for this type (may be empty).
- (NSArray<SGWorkshopContent *> *)builtInContent;
// Validates and may annotate validation status or message on the content. Called for built-ins and
// for discovered files after asset and compatibility checks.
- (BOOL)validateContent:(SGWorkshopContent *)content error:(NSError **)error;
// Applies or selects the content. Called only for valid, compatible content.
- (BOOL)applyContent:(SGWorkshopContent *)content error:(NSError **)error;
@optional
// Identifies and decodes a non-envelope file format this adapter owns (for example a shader
// manifest). Return nil without an error when the format is not this adapter's.
- (SGWorkshopContent *)contentFromData:(NSData *)data format:(NSString *)format
                       sourceDirectory:(NSURL *)directory error:(NSError **)error;
// Current selection derived from live preferences, or nil when the stored selection should be used.
- (NSString *)currentSelectedIdentifierAmongContent:(NSArray<SGWorkshopContent *> *)content;
@end
