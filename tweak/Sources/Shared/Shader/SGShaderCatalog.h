// Local shader library: built-in clean-room definitions, validated imported manifests, the
// selected shader, favourites and per-shader overrides. No network calls and no Workshop service:
// remote Hub/Workshop endpoints are private and are deliberately not imitated.
#import <Foundation/Foundation.h>
#import "Shared/Shader/SGShaderDefinition.h"

// Posted on the main thread whenever the enabled switch, selection, favourites, overrides or the
// imported set change.
extern NSNotificationName const SGShaderDidChangeNotification;

@interface SGShaderCatalog : NSObject

+ (instancetype)sharedCatalog;
// Testable designated initializer: imported manifests live under `directory` (created lazily on
// import). Pass nil to use the default Application Support/spotium/shaders folder.
- (instancetype)initWithCustomDirectory:(NSURL *)directory NS_DESIGNATED_INITIALIZER;
- (instancetype)init;

@property (nonatomic, readonly) NSURL *customDirectory;
// Built-ins first, then imported shaders sorted by name.
@property (nonatomic, readonly) NSArray<SGShaderDefinition *> *shaders;
@property (nonatomic, readonly) NSArray<SGShaderDefinition *> *builtInShaders;
@property (nonatomic, readonly) NSArray<SGShaderDefinition *> *customShaders;
@property (nonatomic, readonly) NSString *loadWarning;   // nil when every imported file was valid

- (SGShaderDefinition *)definitionForIdentifier:(NSString *)identifier;
- (SGShaderDefinition *)selectedDefinition;
- (SGShaderDefinition *)effectiveDefinitionForIdentifier:(NSString *)identifier;
- (SGShaderDefinition *)selectedEffectiveDefinition;

- (BOOL)isEnabled;                                       // SGKeyShaderEnabled, default NO
- (void)setEnabled:(BOOL)enabled;
- (BOOL)isShuffleOnTrackChange;                          // SGKeyShaderShuffleOnTrack, default NO
- (void)setShuffleOnTrackChange:(BOOL)on;
- (BOOL)selectShaderWithIdentifier:(NSString *)identifier;
- (BOOL)selectNextShader;
- (BOOL)selectRandomShader;                              // avoids repeating the current one when possible
- (BOOL)isFavorite:(NSString *)identifier;
- (void)setFavorite:(BOOL)favorite forIdentifier:(NSString *)identifier;

// Per-shader overrides: speed, intensity, artworkMix, audioReactive, lyricsReactive, palette.
- (NSDictionary<NSString *, id> *)overridesForIdentifier:(NSString *)identifier;
- (BOOL)setOverrideValue:(id)value forKey:(NSString *)key identifier:(NSString *)identifier;
- (void)resetOverridesForIdentifier:(NSString *)identifier;
- (void)resetAllOverrides;

// Import/export. Import accepts only a validated Spotium JSON manifest: at most 32 KB, no
// executable source, no URLs or paths. It never overwrites a built-in id and never follows
// symlinks. Export writes only canonical manifest data for a known shader.
- (SGShaderDefinition *)importShaderData:(NSData *)data error:(NSError **)error;
- (SGShaderDefinition *)importShaderFromURL:(NSURL *)url error:(NSError **)error;
- (BOOL)removeCustomShaderWithIdentifier:(NSString *)identifier error:(NSError **)error;
- (NSData *)exportDataForIdentifier:(NSString *)identifier error:(NSError **)error;
- (void)reload;

@end
