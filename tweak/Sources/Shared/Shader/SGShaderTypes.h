// Shared declarative shader model types. A Spotium shader is a small, validated JSON manifest
// that selects one of the built-in clean-room Metal fragment templates and sets its look and
// reactivity. It is deliberately not WGSL: private shader packages and compilers are not
// available, so Spotium does not claim to execute them.
#import <Foundation/Foundation.h>

#pragma mark - preference keys

// Master switch. Off by default: the player keeps its existing Moving background field until a
// shader is turned on (fallback stays available at every step).
#define SGKeyShaderEnabled @"spotifyglass.shader.enabled"
// Identifier of the selected shader manifest (built-in or imported).
#define SGKeyShaderSelected @"spotifyglass.shader.selected"
// Pick a random shader when the playing track changes.
#define SGKeyShaderShuffleOnTrack @"spotifyglass.shader.shuffleOnTrack"
// Comma-separated favourite shader identifiers.
#define SGKeyShaderFavorites @"spotifyglass.shader.favorites"

#pragma mark - template kinds

typedef NS_ENUM(NSInteger, SGShaderTemplate) {
    SGShaderTemplatePrism = 0,   // flowing refracted colour bands over the artwork palette
    SGShaderTemplateCaustics,    // water-light caustic interference, artwork-tinted
    SGShaderTemplatePulse,       // radial bass/beat rings around the artwork colour
    SGShaderTemplateAurora,      // curtain bands; lyric progress sweeps the glow
    SGShaderTemplateLiquid,      // slow lava-lamp blobs and specular highlights
    SGShaderTemplateCount
};

// The manifest names, in SGShaderTemplate order.
extern NSArray<NSString *> *SGShaderTemplateNames(void);
// The display name for a template ("Prism", "Caustics", ...).
NSString *SGShaderTemplateDisplayName(SGShaderTemplate kind);
// -1 for an unknown name.
SGShaderTemplate SGShaderTemplateFromName(NSString *name);

#pragma mark - errors

extern NSErrorDomain const SGShaderErrorDomain;
typedef NS_ENUM(NSInteger, SGShaderErrorCode) {
    SGShaderErrorInvalidJSON = 1,
    SGShaderErrorInvalidManifest,
    SGShaderErrorUnsupportedVersion,
    SGShaderErrorUnsupportedTemplate,
    SGShaderErrorOutOfRange,
    SGShaderErrorTooLarge,
    SGShaderErrorIdentifierConflict,
    SGShaderErrorIO,
    SGShaderErrorUnsupportedFormat,
};

#pragma mark - renderer constants

// Maximum accepted manifest size for import. Small enough that a shader file cannot carry data,
// and large enough for metadata and four palette colours.
enum { SGShaderMaxBytes = 32768, SGShaderMaxCustomShaders = 64 };

// Target animation rate. Shaders are soft motion; 30 fps keeps GPU work and battery low. A run-loop
// timer is used instead of a CADisplayLink so the player's 120 Hz transitions are never capped.
enum { SGShaderTargetFPS = 30, SGShaderLowPowerFPS = 15 };

// Audio analysis buffer sizes.
enum { SGShaderAudioMaxFrames = 4096 };
