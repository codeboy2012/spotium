#import "Shared/Shader/SGShaderRenderer.h"
#import "Shared/Shader/SGShaderSource.h"
#import <MetalKit/MetalKit.h>
#import <os/lock.h>
#import <mach/mach_time.h>

static double sgHostSeconds(uint64_t ticks) {
    static double secondsPerTick;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        mach_timebase_info_data_t info;
        mach_timebase_info(&info);
        secondsPerTick = (double)info.numer / (double)info.denom / 1e9;
    });
    return ticks * secondsPerTick;
}

typedef struct {
    float p0[4];   // time, aspect, 0, 0
    float p1[4];   // level, bass, treble, beat
    float p2[4];   // line progress, word progress, lyric energy, lyrics available
    float c0[4];   // palette 0 rgb, artwork mix
    float c1[4];   // palette 1 rgb, speed
    float c2[4];   // palette 2 rgb, intensity
    float c3[4];   // palette 3 rgb, audio reactive
    float c4[4];   // lyrics reactive, artwork available, 0, 0
} SGUniforms;

static float sgComponent(NSNumber *color, int shift) {
    unsigned rgb = color.unsignedIntValue & 0xFFFFFFu;
    return (float)((rgb >> shift) & 0xFF) / 255.0f;
}

static void sgFillColor(float out[4], NSNumber *color) {
    out[0] = sgComponent(color, 16);
    out[1] = sgComponent(color, 8);
    out[2] = sgComponent(color, 0);
}

@interface SGShaderRenderer () {
    CAMetalLayer *_layer;
    id<MTLDevice> _device;
    id<MTLCommandQueue> _commandQueue;
    id<MTLLibrary> _library;
    id<MTLRenderPipelineState> _pipelines[SGShaderTemplateCount];
    id<MTLSamplerState> _sampler;
    id<MTLTexture> _fallbackTexture;
    id<MTLTexture> _artworkTexture;
    CGImageRef _pendingArtwork;
    CGImageRef _textureSource;
    BOOL _hasArtwork;
    MTKTextureLoader *_textureLoader;
    os_unfair_lock _artworkLock;
    os_unfair_lock _statsLock;
    SGShaderRenderStats _stats;
    double _lastRenderTime;
    double _frameInterval;
    BOOL _available;
    NSString *_status;
    NSString *_failureReason;
    NSMutableDictionary<NSNumber *, NSString *> *_pipelineErrors;
    double _renderScale;
    BOOL _prepared;
}
@end

@implementation SGShaderRenderer

- (instancetype)initWithLayer:(CAMetalLayer *)layer {
    if (!(self = [super init])) return nil;
    _layer = layer;
    _device = layer.device ?: MTLCreateSystemDefaultDevice();
    _artworkLock = OS_UNFAIR_LOCK_INIT;
    _statsLock = OS_UNFAIR_LOCK_INIT;
    _status = @"Metal renderer not prepared";
    _pipelineErrors = [NSMutableDictionary dictionary];
    _renderScale = 0.75;
    _stats.renderScale = _renderScale;
    if (!_device) {
        _status = @"Metal is not available on this device";
        _failureReason = _status;
    } else {
        _layer.device = _device;
        _layer.pixelFormat = MTLPixelFormatBGRA8Unorm;
        _layer.framebufferOnly = YES;
        _commandQueue = [_device newCommandQueue];
        _commandQueue.label = @"Spotium.Shader";
        if (!_commandQueue) {
            _failureReason = @"The Metal command queue could not be created.";
            _status = _failureReason;
        }
    }
    return self;
}

- (void)dealloc {
    [self teardown];
}

- (BOOL)prepared { return _prepared; }
- (BOOL)available { return _available; }
- (NSString *)status { return _status; }
- (NSString *)failureReason { return _failureReason; }

- (SGShaderRenderStats)stats {
    os_unfair_lock_lock(&_statsLock);
    SGShaderRenderStats copy = _stats;
    os_unfair_lock_unlock(&_statsLock);
    return copy;
}

- (void)setArtworkImage:(CGImageRef)image {
    if (image) CGImageRetain(image);
    os_unfair_lock_lock(&_artworkLock);
    CGImageRef old = _pendingArtwork;
    _pendingArtwork = image;
    os_unfair_lock_unlock(&_artworkLock);
    if (old) CGImageRelease(old);
}

- (void)noteSkippedFrame {
    os_unfair_lock_lock(&_statsLock);
    _stats.skipped++;
    os_unfair_lock_unlock(&_statsLock);
}

- (MTLSamplerDescriptor *)newSamplerDescriptor {
    MTLSamplerDescriptor *descriptor = [MTLSamplerDescriptor new];
    descriptor.minFilter = MTLSamplerMinMagFilterLinear;
    descriptor.magFilter = MTLSamplerMinMagFilterLinear;
    descriptor.sAddressMode = MTLSamplerAddressModeClampToEdge;
    descriptor.tAddressMode = MTLSamplerAddressModeClampToEdge;
    descriptor.normalizedCoordinates = YES;
    return descriptor;
}

- (id<MTLTexture>)newFallbackTexture {
    uint8_t pixel[4] = {18, 21, 31, 255};
    MTLTextureDescriptor *descriptor = [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:MTLPixelFormatRGBA8Unorm
                                                                                         width:1 height:1 mipmapped:NO];
    descriptor.usage = MTLTextureUsageShaderRead;
    id<MTLTexture> texture = [_device newTextureWithDescriptor:descriptor];
    [texture replaceRegion:MTLRegionMake2D(0, 0, 1, 1) mipmapLevel:0 withBytes:pixel bytesPerRow:4];
    return texture;
}

- (BOOL)prepare {
    if (_prepared) return _available;
    _prepared = YES;
    _available = NO;
    if (!_device || !_commandQueue) return NO;

    _sampler = [_device newSamplerStateWithDescriptor:[self newSamplerDescriptor]];
    _fallbackTexture = [self newFallbackTexture];
    _artworkTexture = _fallbackTexture;
    if (!_sampler || !_fallbackTexture) {
        _failureReason = @"The Metal sampler or fallback texture could not be created.";
        _status = _failureReason;
        return NO;
    }
    _textureLoader = [[MTKTextureLoader alloc] initWithDevice:_device];

    NSError *error = nil;
    MTLCompileOptions *options = [MTLCompileOptions new];
    _library = [_device newLibraryWithSource:SGShaderMetalSource() options:options error:&error];
    if (!_library) {
        _failureReason = [NSString stringWithFormat:@"Metal shader compile failed: %@", error.localizedDescription ?: @"unknown error"];
        _status = _failureReason;
        return NO;
    }

    MTLRenderPipelineDescriptor *template = [MTLRenderPipelineDescriptor new];
    template.vertexFunction = [_library newFunctionWithName:SGShaderVertexFunctionName()];
    template.colorAttachments[0].pixelFormat = MTLPixelFormatBGRA8Unorm;
    if (!template.vertexFunction) {
        _failureReason = @"The Metal vertex function is missing.";
        _status = _failureReason;
        return NO;
    }
    for (NSInteger kind = 0; kind < SGShaderTemplateCount; kind++) {
        NSString *name = SGShaderFragmentFunctionName((SGShaderTemplate)kind);
        id<MTLFunction> fragment = [_library newFunctionWithName:name];
        if (!fragment) {
            _pipelineErrors[@(kind)] = [NSString stringWithFormat:@"%@ is missing", name];
            continue;
        }
        MTLRenderPipelineDescriptor *descriptor = [template copy];
        descriptor.fragmentFunction = fragment;
        descriptor.label = [NSString stringWithFormat:@"Spotium.Shader.%@", name];
        NSError *pipelineError = nil;
        id<MTLRenderPipelineState> pipeline = [_device newRenderPipelineStateWithDescriptor:descriptor error:&pipelineError];
        if (pipeline) _pipelines[kind] = pipeline;
        else _pipelineErrors[@(kind)] = pipelineError.localizedDescription ?: @"pipeline creation failed";
    }
    if (!_pipelines[SGShaderTemplatePrism]) {
        _failureReason = [NSString stringWithFormat:@"The Metal pipelines could not be created: %@", _pipelineErrors[@(SGShaderTemplatePrism)] ?: @"no pipeline"];
        _status = _failureReason;
        return NO;
    }
    if (_pipelineErrors.count == 0) {
        _status = [NSString stringWithFormat:@"Metal ready (%d shader templates)", (int)SGShaderTemplateCount];
    } else {
        _status = [NSString stringWithFormat:@"Metal ready; %lu template(s) fell back to Prism", (unsigned long)_pipelineErrors.count];
    }
    _available = YES;
    return YES;
}

- (void)teardown {
    if (_textureSource) {
        CGImageRelease(_textureSource);
        _textureSource = NULL;
    }
    os_unfair_lock_lock(&_artworkLock);
    if (_pendingArtwork) {
        CGImageRelease(_pendingArtwork);
        _pendingArtwork = NULL;
    }
    os_unfair_lock_unlock(&_artworkLock);
    _artworkTexture = nil;
    _fallbackTexture = nil;
    _textureLoader = nil;
    _sampler = nil;
    for (NSInteger i = 0; i < SGShaderTemplateCount; i++) _pipelines[i] = nil;
    _library = nil;
    _commandQueue = nil;
    _available = NO;
    _prepared = NO;
}

- (void)uploadArtworkIfNeeded {
    os_unfair_lock_lock(&_artworkLock);
    CGImageRef pending = _pendingArtwork;
    if (pending) CGImageRetain(pending);
    os_unfair_lock_unlock(&_artworkLock);
    if (pending == _textureSource) {
        if (pending) CGImageRelease(pending);
        return;
    }
    if (_textureSource) {
        CGImageRelease(_textureSource);
        _textureSource = NULL;
    }
    _textureSource = pending;   // retains ownership of the copy
    if (!pending) {
        _artworkTexture = _fallbackTexture;
        _hasArtwork = NO;
        return;
    }
    NSError *error = nil;
    NSDictionary *options = @{
        MTKTextureLoaderOptionSRGB: @NO,
        MTKTextureLoaderOptionGenerateMipmaps: @NO,
        MTKTextureLoaderOptionTextureUsage: @(MTLTextureUsageShaderRead),
    };
    id<MTLTexture> texture = [_textureLoader newTextureWithCGImage:pending options:options error:&error];
    if (texture) {
        _artworkTexture = texture;
        _hasArtwork = YES;
    } else {
        _artworkTexture = _fallbackTexture;
        _hasArtwork = NO;
    }
}

- (id<MTLRenderPipelineState>)pipelineForKind:(SGShaderTemplate)kind usedKind:(SGShaderTemplate *)usedKind {
    if (kind >= 0 && kind < SGShaderTemplateCount && _pipelines[kind]) {
        if (usedKind) *usedKind = kind;
        return _pipelines[kind];
    }
    if (usedKind) *usedKind = SGShaderTemplatePrism;
    return _pipelines[SGShaderTemplatePrism];
}

- (BOOL)renderWithDefinition:(SGShaderDefinition *)definition
                       state:(SGShaderFrameState)state
                drawableSize:(CGSize)drawableSize
                 renderScale:(double)renderScale
                       error:(NSError **)error {
    if (!_available) {
        if (error) *error = [NSError errorWithDomain:SGShaderErrorDomain code:SGShaderErrorIO
                                           userInfo:@{NSLocalizedDescriptionKey: _failureReason ?: @"Metal renderer is not ready."}];
        return NO;
    }
    if (!_layer || drawableSize.width < 1 || drawableSize.height < 1) return YES;
    _renderScale = renderScale;
    CGSize pixels = CGSizeMake(floor(drawableSize.width), floor(drawableSize.height));
    if (!CGSizeEqualToSize(_layer.drawableSize, pixels)) _layer.drawableSize = pixels;

    id<CAMetalDrawable> drawable = [_layer nextDrawable];
    if (!drawable) {
        // Keep the opaque shader layer from covering the fallback field with black.
        if (error) *error = [NSError errorWithDomain:SGShaderErrorDomain code:SGShaderErrorIO
                                           userInfo:@{NSLocalizedDescriptionKey: @"Shader drawable is unavailable."}];
        return NO;
    }
    [self uploadArtworkIfNeeded];

    SGShaderTemplate usedKind = SGShaderTemplatePrism;
    id<MTLRenderPipelineState> pipeline = [self pipelineForKind:definition.templateKind usedKind:&usedKind];
    if (!pipeline) {
        if (error) *error = [NSError errorWithDomain:SGShaderErrorDomain code:SGShaderErrorIO
                                           userInfo:@{NSLocalizedDescriptionKey: @"No Metal pipeline is available."}];
        return NO;
    }

    uint64_t cpuStart = mach_absolute_time();
    SGUniforms uniforms;
    memset(&uniforms, 0, sizeof uniforms);
    float aspect = (float)(pixels.width / pixels.height);
    uniforms.p0[0] = state.time;
    uniforms.p0[1] = aspect;
    uniforms.p1[0] = state.audioLevel;
    uniforms.p1[1] = state.audioBass;
    uniforms.p1[2] = state.audioTreble;
    uniforms.p1[3] = state.audioBeat;
    uniforms.p2[0] = state.lyricLineProgress;
    uniforms.p2[1] = state.lyricWordProgress;
    uniforms.p2[2] = state.lyricEnergy;
    uniforms.p2[3] = state.lyricAvailable;
    SGShaderDefinition *effective = definition;
    NSArray<NSNumber *> *palette = effective.palette.count >= 3 ? effective.palette : @[@0xFF375F, @0x5E5CE6, @0x32D7E8, @0xFFFFFF];
    NSNumber *pal[4] = {palette[0], palette[1], palette[2], palette.count > 3 ? palette[3] : palette[0]};
    sgFillColor(uniforms.c0, pal[0]);
    sgFillColor(uniforms.c1, pal[1]);
    sgFillColor(uniforms.c2, pal[2]);
    sgFillColor(uniforms.c3, pal[3]);
    uniforms.c0[3] = (float)effective.artworkMix;
    uniforms.c1[3] = (float)effective.speed;
    uniforms.c2[3] = (float)effective.intensity;
    uniforms.c3[3] = effective.audioReactive ? 1.0f : 0.0f;
    uniforms.c4[0] = effective.lyricsReactive ? 1.0f : 0.0f;
    uniforms.c4[1] = _hasArtwork ? 1.0f : 0.0f;

    MTLRenderPassDescriptor *pass = [MTLRenderPassDescriptor new];
    pass.colorAttachments[0].texture = drawable.texture;
    pass.colorAttachments[0].loadAction = MTLLoadActionClear;
    pass.colorAttachments[0].storeAction = MTLStoreActionStore;
    pass.colorAttachments[0].clearColor = MTLClearColorMake(0.02, 0.025, 0.04, 1.0);

    id<MTLCommandBuffer> commandBuffer = [_commandQueue commandBuffer];
    commandBuffer.label = @"Spotium.ShaderFrame";
    id<MTLRenderCommandEncoder> encoder = [commandBuffer renderCommandEncoderWithDescriptor:pass];
    [encoder setRenderPipelineState:pipeline];
    [encoder setVertexBytes:&uniforms length:sizeof uniforms atIndex:0];
    [encoder setFragmentBytes:&uniforms length:sizeof uniforms atIndex:0];
    [encoder setFragmentTexture:(_artworkTexture ?: _fallbackTexture) atIndex:0];
    [encoder setFragmentSamplerState:_sampler atIndex:0];
    [encoder drawPrimitives:MTLPrimitiveTypeTriangle vertexStart:0 vertexCount:3];
    [encoder endEncoding];
    double cpuMs = (sgHostSeconds(mach_absolute_time() - cpuStart)) * 1000.0;
    __weak SGShaderRenderer *weakSelf = self;
    // The completion handler must be added before commit; Metal rejects handlers added afterward.
    [commandBuffer addCompletedHandler:^(id<MTLCommandBuffer> buffer) {
        SGShaderRenderer *strong = weakSelf;
        if (!strong) return;
        if (buffer.status == MTLCommandBufferStatusError) {
            NSError *renderError = buffer.error ?: [NSError errorWithDomain:SGShaderErrorDomain code:SGShaderErrorIO
                                                                  userInfo:@{NSLocalizedDescriptionKey: @"Metal command buffer failed."}];
            void (^handler)(NSError *) = strong.failureHandler;
            if (handler) dispatch_async(dispatch_get_main_queue(), ^{ handler(renderError); });
        }
        double gpuMs = 0;
        if (buffer.GPUEndTime > buffer.GPUStartTime) gpuMs = (buffer.GPUEndTime - buffer.GPUStartTime) * 1000.0;
        os_unfair_lock_lock(&strong->_statsLock);
        strong->_stats.frames++;
        strong->_stats.cpuMs = cpuMs;
        if (gpuMs > 0) strong->_stats.gpuMs = strong->_stats.gpuMs > 0 ? strong->_stats.gpuMs * 0.8 + gpuMs * 0.2 : gpuMs;
        os_unfair_lock_unlock(&strong->_statsLock);
    }];
    [commandBuffer presentDrawable:drawable];
    [commandBuffer commit];

    double now = sgHostSeconds(mach_absolute_time());
    double interval = _lastRenderTime > 0 ? now - _lastRenderTime : 0;
    _lastRenderTime = now;
    if (interval > 0.001 && interval < 2.0) _frameInterval = _frameInterval > 0 ? _frameInterval * 0.8 + interval * 0.2 : interval;

    os_unfair_lock_lock(&_statsLock);
    _stats.fps = _frameInterval > 0 ? 1.0 / _frameInterval : 0;
    _stats.renderScale = renderScale;
    _stats.templateKind = usedKind;
    _stats.width = (NSInteger)pixels.width;
    _stats.height = (NSInteger)pixels.height;
    os_unfair_lock_unlock(&_statsLock);
    return YES;
}

@end
