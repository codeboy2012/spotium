// Metal renderer for Spotium's declarative shaders. It owns the runtime-compiled MTLibrary and
// one pipeline per fragment template, renders a full-screen triangle into a CAMetalLayer drawable,
// uploads the now-playing artwork as a shader texture, and reports GPU/CPU/frame statistics.
// All Metal work runs on the caller's serial render queue; the main thread only asks for frames.
#import <Foundation/Foundation.h>
#import <CoreGraphics/CoreGraphics.h>
#import <Metal/Metal.h>
#import <QuartzCore/QuartzCore.h>
#import "Shared/Shader/SGShaderDefinition.h"

typedef struct {
    float time;                 // animation time in seconds
    float aspect;               // drawable width / height
    float audioLevel, audioBass, audioTreble, audioBeat;
    float lyricLineProgress, lyricWordProgress, lyricEnergy, lyricAvailable;
} SGShaderFrameState;

typedef struct {
    double fps;
    double cpuMs;
    double gpuMs;
    double renderScale;
    unsigned long long frames;
    unsigned long long skipped;
    NSInteger templateKind;     // template actually drawn last (may be the Prism fallback)
    NSInteger width, height;    // last drawable pixel size
} SGShaderRenderStats;

@interface SGShaderRenderer : NSObject

// `layer` must be a CAMetalLayer whose device is set (or this initializer can set it from
// MTLCreateSystemDefaultDevice when nil). Must be created/called on the render queue.
- (instancetype)initWithLayer:(CAMetalLayer *)layer;

@property (nonatomic, readonly) BOOL prepared;
@property (nonatomic, readonly) BOOL available;
@property (nonatomic, readonly, copy) NSString *status;
@property (nonatomic, readonly, copy) NSString *failureReason;
@property (nonatomic, readonly) SGShaderRenderStats stats;
// Called on the main queue if a committed command buffer fails asynchronously.
@property (nonatomic, copy) void (^failureHandler)(NSError *error);

// Compiles the MSL source into a library and builds one pipeline per template. Any template that
// fails to build is skipped; if none build, `available` is NO and `failureReason` explains why.
// Call on the render queue.
- (BOOL)prepare;

// Renders one frame on the render queue. Returns NO for a fatal error (including an unavailable
// drawable), sets the error and leaves the caller to hide the view and fall back. Asynchronous
// command-buffer failures are reported through `failureHandler` on the main queue.
- (BOOL)renderWithDefinition:(SGShaderDefinition *)definition
                       state:(SGShaderFrameState)state
                drawableSize:(CGSize)drawableSize
                     renderScale:(double)renderScale
                       error:(NSError **)error;

// Thread-safe artwork handoff: the render queue uploads it on the next frame. Pass NULL to clear.
- (void)setArtworkImage:(CGImageRef)image;

// Thread-safe statistics counters.
- (void)noteSkippedFrame;
- (void)teardown;

@end
