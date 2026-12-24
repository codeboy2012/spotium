// Spotium's local Workshop catalogue. It registers typed content adapters (the six built-in
// categories plus any extension adapter), collects built-in entries and validates local files in
// <Documents>/Spotium/Workshop, tracks compatibility and load issues, persists the selected item per
// category, and saves or exports local presets. No network access, no automatic installation and no
// remote Workshop service are involved. Files use Spotium's own "spotium.workshop" envelope.
#import <Foundation/Foundation.h>
#import "Shared/Workshop/SGWorkshopContent.h"
#import "Shared/Workshop/SGWorkshopAdapter.h"

@interface SGWorkshopCatalog : NSObject

+ (instancetype)sharedCatalog;
// Designated initializer for tests: local files live under `directory` and the shader adapter uses
// `shaderCatalog` (nil uses the shared shader catalogue).
- (instancetype)initWithDirectory:(NSURL *)directory shaderCatalog:(id)shaderCatalog NS_DESIGNATED_INITIALIZER;
- (instancetype)init;

@property (nonatomic, readonly) NSURL *directory;
@property (nonatomic, readonly) NSArray<SGWorkshopContent *> *contents;      // all built-in and local items
@property (nonatomic, readonly) NSArray<NSDictionary *> *loadIssues;        // skipped or rejected local entries
@property (nonatomic, readonly) NSArray<NSString *> *registeredTypeIdentifiers;

// Extension mechanism: register an adapter for a new content-type identifier. Registering the same
// identifier again replaces the earlier adapter. Invalid identifiers are ignored.
- (void)registerAdapter:(id<SGWorkshopContentAdapter>)adapter;
- (void)reload;

- (NSArray<SGWorkshopContent *> *)contentsForTypeIdentifier:(NSString *)typeIdentifier;
- (SGWorkshopContent *)contentForStableIdentifier:(NSString *)stableIdentifier;
- (SGWorkshopContent *)selectedContentForTypeIdentifier:(NSString *)typeIdentifier;
// Applies a valid, compatible item and stores its stable identifier as the category's selection.
- (BOOL)selectContent:(SGWorkshopContent *)content error:(NSError **)error;

// Saves a validated local preset envelope under <directory>/presets. The preset id is derived from
// the name and kept unique. Returns success and reloads the catalogue.
- (BOOL)saveLocalPresetWithName:(NSString *)name payload:(NSDictionary<NSString *, id> *)payload
                          error:(NSError **)error;
// Canonical envelope data for local storage or explicit export. Does not contact any service.
- (NSData *)exportDataForContent:(SGWorkshopContent *)content error:(NSError **)error;

@end
