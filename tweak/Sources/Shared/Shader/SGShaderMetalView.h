// A CAMetalLayer-backed UIView that renders the selected declarative shader behind the player.
// The view is intentionally passive: playback never waits on it, the main thread only schedules
// frames on a serial render queue, and the view hides itself on failure so the existing artwork
// field (SGRArtworkField flow/backdrop) remains the fallback.
#import <UIKit/UIKit.h>
#import "Shared/Shader/SGShaderRenderer.h"
#import "Shared/Shader/SGShaderAudio.h"
#import "Shared/Shader/SGShaderLyrics.h"

@interface SGShaderMetalView : UIView

@property (nonatomic, readonly, getter=isReady) BOOL ready;
@property (nonatomic, readonly, copy) NSString *statusMessage;
@property (nonatomic, readonly) SGShaderRenderStats stats;
// YES while the player reports paused: animation slows to a calm low frame rate and audio is not
// analysed. Playback state itself is owned by the player.
@property (nonatomic, assign, getter=isPaused) BOOL paused;
// Now-playing track identifier. A change can select a random shader when the setting is on.
@property (nonatomic, copy) NSString *trackIdentifier;
// If NO, the view never changes the selected shader itself (preview pages set this).
@property (nonatomic, assign) BOOL randomOnTrackChange;
// Fixed animation time for deterministic previews/screenshots; negative (default) uses live time.
@property (nonatomic, assign) NSTimeInterval previewTime;
// A settings/preview surface: render the selected shader even while the player-facing master
// switch is off. It still hides on Metal failure and releases resources when it leaves the window.
@property (nonatomic, assign) BOOL forcePreview;
// Called on the main thread when preparation, selection or fallback status changes.
@property (nonatomic, copy) void (^statusChanged)(SGShaderMetalView *view);
// Optional test/preview injection; nil uses the real audio analyzer and lyrics pipeline.
@property (nonatomic, copy) SGShaderAudioSnapshot (^audioProvider)(SGShaderAudioSnapshot previous, double dt, uint64_t now);
@property (nonatomic, copy) SGShaderLyricSnapshot (^lyricProvider)(void);

- (instancetype)initWithFrame:(CGRect)frame NS_DESIGNATED_INITIALIZER;
- (instancetype)initWithCoder:(NSCoder *)coder NS_DESIGNATED_INITIALIZER;

// Re-reads the catalog's enabled switch and effective definition.
- (void)refreshShader;
- (void)setArtworkImage:(UIImage *)image;

@end
