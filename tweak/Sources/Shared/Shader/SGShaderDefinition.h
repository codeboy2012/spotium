// One validated shader definition: a built-in entry or a parsed/validated JSON manifest.
#import <Foundation/Foundation.h>
#import "Shared/Shader/SGShaderTypes.h"

extern NSString *const SGShaderManifestFormat;
extern const NSInteger SGShaderManifestVersion;

@interface SGShaderDefinition : NSObject <NSCopying>

@property (nonatomic, copy) NSString *identifier;
@property (nonatomic, copy) NSString *name;
@property (nonatomic, copy) NSString *author;
@property (nonatomic, copy) NSString *summary;
@property (nonatomic, assign) SGShaderTemplate templateKind;
@property (nonatomic, copy) NSArray<NSNumber *> *palette;   // 3 or 4 0xRRGGBB numbers
@property (nonatomic, assign) double speed;                 // 0.10..4.00
@property (nonatomic, assign) double intensity;             // 0.00..2.00
@property (nonatomic, assign) double artworkMix;            // 0.00..1.00
@property (nonatomic, assign) BOOL audioReactive;
@property (nonatomic, assign) BOOL lyricsReactive;
@property (nonatomic, assign) BOOL builtIn;

// Built-in clean-room defaults. Spotium has no relationship to private shader packages.
+ (NSArray<SGShaderDefinition *> *)builtInDefinitions;
+ (instancetype)builtInWithIdentifier:(NSString *)identifier;

// Parses and strictly validates a UTF-8 JSON manifest. Unknown keys, unsafe fields, wrong types,
// out-of-range values, non-colour palette entries and identifiers that could escape the shader
// folder are rejected with SGShaderErrorDomain errors.
+ (instancetype)definitionWithManifestData:(NSData *)data error:(NSError **)error;

// The canonical manifest JSON (pretty printed, deterministic key order for the properties read).
- (NSData *)manifestDataWithError:(NSError **)error;
- (NSDictionary<NSString *, id> *)manifestDictionary;
- (SGShaderDefinition *)copyWithOverrides:(NSDictionary<NSString *, id> *)overrides;

// Runtime-only bounds clamp used when applying stored user overrides.
+ (NSString *)validIdentifierPattern;
+ (BOOL)isValidIdentifier:(NSString *)identifier;

@end
