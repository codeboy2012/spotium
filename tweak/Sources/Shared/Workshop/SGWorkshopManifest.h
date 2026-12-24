// Decoding, strict validation and encoding of Spotium's native Workshop envelope
// (format "spotium.workshop", version 1). Type-specific payloads are validated by the registered
// content adapter, not here.
#import "Shared/Workshop/SGWorkshopContent.h"

@interface SGWorkshopManifest : NSObject
+ (instancetype)manifestWithData:(NSData *)data error:(NSError **)error;
@property (nonatomic, readonly) SGWorkshopContent *content;
@property (nonatomic, readonly) NSDictionary<NSString *, id> *dictionary;
@end

// Builds and validates a content model from its fields (id, name, description, type,
// contentVersion, requires, author, license, provenance, assets, payload). Adapters use this for
// built-in entries; envelope decoding uses it for files.
SGWorkshopContent *SGWorkshopContentFromFields(NSDictionary<NSString *, id> *fields,
                                                BOOL builtIn, NSError **error);
// Encodes content as a canonical envelope (sorted keys, pretty printed) and validates the result.
NSData *SGWorkshopEnvelopeDataForContent(SGWorkshopContent *content, NSError **error);
