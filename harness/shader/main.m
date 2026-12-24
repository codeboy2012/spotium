// Shader harness app for the iOS simulator. It compiles the real App/ShaderPages and
// Shared/Shader sources against the Phase 14 look pages and stand-ins, and has four modes:
//
//   mode=render shader=<id> [time=4] [audio=1] [lyrics=1] [overlay=1] [art=1]
//       Full-screen real SGShaderMetalView (the same view the player embeds), optional synthetic
//       audio/lyric providers and an optional mock player overlay. Writes render_<id>.json.
//   mode=settings [shader=<id>] [scroll=1]
//       Real SGShaderSettingsPage in a dark navigation controller.
//   mode=selftest
//       Manifest, catalog, audio, lyrics and live Metal renderer checks; writes selftest.json.
//
// Arguments are key=value (args after the bundle id) or SIMCTL_CHILD_key=value environment entries.
#import <UIKit/UIKit.h>
#import "Core/SGCore.h"
#import "App/ShaderPages.h"
#import "Settings/SGLook.h"
#import "Settings/SGModPage.h"
#import "Shared/Shader/SGShaderCatalog.h"
#import "Shared/Shader/SGShaderMetalView.h"
#import "Shared/Shader/SGShaderRenderer.h"
#import "Shared/Shader/SGShaderLyrics.h"
#import "Shared/Lyrics/Lyrics.h"

extern void SGShaderHarnessSetLyrics(NSString *track, NSArray<SGKaraokeLine *> *lines, NSInteger positionMs, NSInteger delayMs);

// Test-only declaration so the harness can exercise the view's render-failure fallback directly.
@interface SGShaderMetalView (HarnessFailure)
- (void)handleRenderFailure:(NSError *)error;
@end

static NSDictionary<NSString *, NSString *> *sgArguments(void) {
    NSMutableDictionary *args = [NSMutableDictionary dictionary];
    for (NSString *entry in NSProcessInfo.processInfo.environment) {
        if ([entry hasPrefix:@"SHADER_"]) args[entry] = NSProcessInfo.processInfo.environment[entry];
    }
    for (NSString *arg in NSProcessInfo.processInfo.arguments) {
        NSRange eq = [arg rangeOfString:@"="];
        if (eq.location == NSNotFound) continue;
        args[[arg substringToIndex:eq.location]] = [arg substringFromIndex:eq.location + 1];
    }
    return args;
}

static void sgWriteJSON(NSString *name, NSDictionary *object) {
    NSURL *documents = [[NSFileManager.defaultManager URLsForDirectory:NSDocumentDirectory inDomains:NSUserDomainMask] firstObject];
    if (!documents) return;
    NSData *data = [NSJSONSerialization dataWithJSONObject:object options:NSJSONWritingPrettyPrinted | NSJSONWritingSortedKeys error:nil];
    [data writeToURL:[documents URLByAppendingPathComponent:name] atomically:YES];
}

static UIImage *sgAlbumArt(void) {
    static UIImage *image;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        CGSize size = CGSizeMake(640, 640);
        UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat preferredFormat];
        format.scale = 1;
        format.opaque = YES;
        image = [[[UIGraphicsImageRenderer alloc] initWithSize:size format:format] imageWithActions:^(UIGraphicsImageRendererContext *context) {
            CGContextRef c = context.CGContext;
            CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
            CGFloat colors[] = {0.05, 0.03, 0.20, 1, 0.72, 0.10, 0.46, 1, 1.0, 0.54, 0.14, 1};
            CGFloat locations[] = {0.0, 0.52, 1.0};
            CGGradientRef gradient = CGGradientCreateWithColorComponents(space, colors, locations, 3);
            CGContextDrawLinearGradient(c, gradient, CGPointMake(0, 640), CGPointMake(640, 0), 0);
            CGGradientRelease(gradient);
            CGFloat sun[] = {1, 0.94, 0.70, 1, 1, 0.55, 0.22, 0};
            CGFloat sunLocations[] = {0, 1};
            CGGradientRef sunGradient = CGGradientCreateWithColorComponents(space, sun, sunLocations, 2);
            CGContextDrawRadialGradient(c, sunGradient, CGPointMake(430, 205), 10, CGPointMake(430, 205), 190, 0);
            CGGradientRelease(sunGradient);
            CGContextSetFillColorWithColor(c, [UIColor colorWithRed:0.12 green:0.82 blue:0.84 alpha:0.62].CGColor);
            CGContextFillEllipseInRect(c, CGRectMake(64, 310, 250, 250));
            CGContextSetStrokeColorWithColor(c, [UIColor colorWithWhite:1 alpha:0.62].CGColor);
            CGContextSetLineWidth(c, 7);
            for (int i = 0; i < 3; i++) {
                CGContextStrokeEllipseInRect(c, CGRectInset(CGRectMake(190, 90, 410, 410), 42 + i * 46, 42 + i * 46));
            }
            CGContextSetFillColorWithColor(c, [UIColor colorWithWhite:0.03 alpha:0.62].CGColor);
            CGContextFillRect(c, CGRectMake(0, 540, 640, 100));
            CGContextSetFillColorWithColor(c, [UIColor colorWithWhite:1 alpha:0.12].CGColor);
            CGContextMoveToPoint(c, 0, 520);
            CGContextAddLineToPoint(c, 640, 330);
            CGContextAddLineToPoint(c, 640, 390);
            CGContextAddLineToPoint(c, 0, 580);
            CGContextClosePath(c);
            CGContextFillPath(c);
            CGColorSpaceRelease(space);
        }];
    });
    return image;
}

#pragma mark - mock player overlay

static UILabel *sgLabel(NSString *text, UIFont *font, UIColor *color) {
    UILabel *label = [UILabel new];
    label.text = text;
    label.font = font;
    label.textColor = color;
    label.textAlignment = NSTextAlignmentCenter;
    label.numberOfLines = 1;
    return label;
}

static UIView *sgMockPlayerOverlay(CGRect bounds, UIImage *artwork) {
    UIView *overlay = [[UIView alloc] initWithFrame:bounds];
    overlay.userInteractionEnabled = NO;
    CGFloat w = bounds.size.width, h = bounds.size.height;
    CGFloat top = bounds.origin.y + MAX(54, h * 0.065);
    UILabel *header = sgLabel(@"Now Playing", [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold], [UIColor colorWithWhite:1 alpha:0.72]);
    header.frame = CGRectMake(0, top, w, 18);
    [overlay addSubview:header];
    UIImageView *down = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"chevron.down"]];
    down.tintColor = [UIColor colorWithWhite:1 alpha:0.86];
    down.frame = CGRectMake(20, top - 4, 26, 26);
    down.contentMode = UIViewContentModeScaleAspectFit;
    [overlay addSubview:down];

    CGFloat artSide = MIN(w - 72, h * 0.40);
    UIImageView *art = [[UIImageView alloc] initWithImage:artwork];
    art.frame = CGRectMake((w - artSide) / 2, h * 0.13, artSide, artSide);
    art.layer.cornerRadius = 16;
    art.layer.cornerCurve = kCACornerCurveContinuous;
    art.clipsToBounds = YES;
    art.layer.shadowColor = UIColor.blackColor.CGColor;
    art.layer.shadowOpacity = 0.45;
    art.layer.shadowRadius = 24;
    art.layer.shadowOffset = CGSizeMake(0, 14);
    [overlay addSubview:art];

    CGFloat y = CGRectGetMaxY(art.frame) + 28;
    UILabel *title = sgLabel(@"Midnight Bloom", [UIFont systemFontOfSize:24 weight:UIFontWeightBold], UIColor.whiteColor);
    title.frame = CGRectMake(24, y, w - 48, 30);
    [overlay addSubview:title];
    UILabel *artist = sgLabel(@"Spotium Harness", [UIFont systemFontOfSize:17 weight:UIFontWeightMedium], [UIColor colorWithWhite:1 alpha:0.65]);
    artist.frame = CGRectMake(24, y + 31, w - 48, 22);
    [overlay addSubview:artist];

    // Lyrics line (mock text: the real player uses SGKaraokeView above the controls).
    UILabel *lyric = sgLabel(@"Neon light across the water", [UIFont systemFontOfSize:20 weight:UIFontWeightSemibold], [UIColor colorWithWhite:1 alpha:0.92]);
    lyric.frame = CGRectMake(20, y + 78, w - 40, 28);
    [overlay addSubview:lyric];
    UILabel *nextLyric = sgLabel(@"Hold the colour till the morning", [UIFont systemFontOfSize:18 weight:UIFontWeightMedium], [UIColor colorWithWhite:1 alpha:0.42]);
    nextLyric.frame = CGRectMake(20, y + 108, w - 40, 26);
    [overlay addSubview:nextLyric];

    // Progress bar and times.
    CGFloat barY = h * 0.80;
    UIView *track = [[UIView alloc] initWithFrame:CGRectMake(28, barY, w - 56, 4)];
    track.backgroundColor = [UIColor colorWithWhite:1 alpha:0.22];
    track.layer.cornerRadius = 2;
    track.clipsToBounds = YES;
    [overlay addSubview:track];
    UIView *fill = [[UIView alloc] initWithFrame:CGRectMake(0, 0, (w - 56) * 0.42, 4)];
    fill.backgroundColor = [UIColor colorWithWhite:1 alpha:0.9];
    fill.layer.cornerRadius = 2;
    [track addSubview:fill];
    UILabel *elapsed = sgLabel(@"1:24", [UIFont systemFontOfSize:11 weight:UIFontWeightMedium], [UIColor colorWithWhite:1 alpha:0.55]);
    elapsed.frame = CGRectMake(28, barY + 10, 40, 14);
    [overlay addSubview:elapsed];
    UILabel *remaining = sgLabel(@"-2:02", [UIFont systemFontOfSize:11 weight:UIFontWeightMedium], [UIColor colorWithWhite:1 alpha:0.55]);
    remaining.frame = CGRectMake(w - 68, barY + 10, 40, 14);
    [overlay addSubview:remaining];

    // Transport controls.
    CGFloat controlsY = h * 0.855;
    CGFloat center = w / 2;
    UIImageView *play = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"pause.fill"]];
    play.tintColor = UIColor.whiteColor;
    play.contentMode = UIViewContentModeScaleAspectFit;
    play.frame = CGRectMake(center - 22, controlsY - 16, 44, 44);
    [overlay addSubview:play];
    NSArray *symbols = @[@"shuffle", @"backward.fill", @"forward.fill", @"repeat"];
    CGFloat offsets[] = {-124, -68, 68, 124};
    for (NSUInteger i = 0; i < symbols.count; i++) {
        UIImageView *symbol = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:symbols[i]]];
        symbol.tintColor = [UIColor colorWithWhite:1 alpha:i == 0 || i == 3 ? 0.55 : 0.92];
        symbol.contentMode = UIViewContentModeScaleAspectFit;
        symbol.frame = CGRectMake(center + offsets[i] - 20, controlsY - 10, 40, 30);
        [overlay addSubview:symbol];
    }
    UIImageView *device = [[UIImageView alloc] initWithImage:[UIImage systemImageNamed:@"airplayaudio"]];
    device.tintColor = [UIColor colorWithWhite:1 alpha:0.7];
    device.frame = CGRectMake(w - 44, controlsY + 58, 24, 24);
    device.contentMode = UIViewContentModeScaleAspectFit;
    [overlay addSubview:device];
    return overlay;
}

#pragma mark - helpers for selftest

static NSMutableArray *sgChecks;

static void sgCheck(BOOL condition, NSString *name, NSString *detail) {
    [sgChecks addObject:@{@"name": name, @"passed": @(condition), @"detail": detail ?: @""}];
    NSLog(@"[shader selftest] %@ %@: %@", condition ? @"PASS" : @"FAIL", name, detail ?: @"");
}

static void sgWaitUntil(NSTimeInterval timeout, BOOL (^condition)(void), void (^done)(BOOL met)) {
    NSTimeInterval start = CACurrentMediaTime();
    NSTimer *timer = [NSTimer scheduledTimerWithTimeInterval:0.05 repeats:YES block:^(NSTimer *t) {
        if (condition()) { [t invalidate]; done(YES); }
        else if (CACurrentMediaTime() - start > timeout) { [t invalidate]; done(NO); }
    }];
    (void)timer;
}

static SGKaraokeLine *sgStubLine(NSInteger start, NSInteger end, NSArray<NSString *> *words, NSArray<NSNumber *> *starts, NSArray<NSNumber *> *ends) {
    SGKaraokeLine *line = [SGKaraokeLine new];
    line.start = start;
    line.end = end;
    NSMutableArray *built = [NSMutableArray array];
    for (NSUInteger i = 0; i < words.count; i++) {
        SGKaraokeWord *word = [SGKaraokeWord new];
        word.text = words[i];
        word.start = starts[i].integerValue;
        word.end = ends[i].integerValue;
        [built addObject:word];
    }
    line.words = built;
    return line;
}

static NSData *sgManifest(NSString *identifier, NSString *template, double speed) {
    NSDictionary *json = @{
        @"format": @"spotium.shader", @"version": @1, @"id": identifier, @"name": @"Test Shader",
        @"author": @"Harness", @"summary": @"Selftest", @"template": template,
        @"palette": @[@0x112233, @0x445566, @0x778899], @"speed": @(speed),
        @"intensity": @1, @"artworkMix": @0.5, @"audioReactive": @YES, @"lyricsReactive": @YES,
    };
    return [NSJSONSerialization dataWithJSONObject:json options:0 error:nil];
}

#pragma mark - app delegate

@interface SGShaderHarnessDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, strong) UIWindow *window;
@property (nonatomic, strong) SGShaderMetalView *shaderView;
@property (nonatomic, strong) NSDictionary<NSString *, NSString *> *args;
@property (nonatomic, assign) NSUInteger lyricFrame;
@property (nonatomic, copy) NSArray<NSString *> *switchShaders;
@property (nonatomic, assign) NSInteger switchStep;
@end

@implementation SGShaderHarnessDelegate

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)options {
    // Keep the simulator awake: the idle timer can lock the device during long capture runs,
    // which backgrounds the app and produces blank screenshots or fallback-hide results.
    application.idleTimerDisabled = YES;
    self.args = sgArguments();
    NSString *mode = self.args[@"mode"] ?: @"render";
    self.window = [[UIWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    self.window.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    UIViewController *root = [UIViewController new];
    root.view.backgroundColor = UIColor.blackColor;
    self.window.rootViewController = root;

    if ([mode isEqualToString:@"settings"]) {
        SGShaderCatalog *catalog = SGShaderCatalog.sharedCatalog;
        [catalog setEnabled:YES];
        if (self.args[@"shader"]) [catalog selectShaderWithIdentifier:self.args[@"shader"]];
        UIViewController *page = SGShaderSettingsPage();
        UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:page];
        nav.navigationBar.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
        nav.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
        self.window.rootViewController = nav;
        [self.window makeKeyAndVisible];
        BOOL wantScroll = [self.args[@"scroll"] isEqualToString:@"1"];
        if (wantScroll) {
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.2 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                if ([page isKindOfClass:UITableViewController.class]) {
                    UITableViewController *tablePage = (UITableViewController *)page;
                    CGFloat maxOffset = MAX(0, tablePage.tableView.contentSize.height - tablePage.tableView.bounds.size.height);
                    tablePage.tableView.contentOffset = CGPointMake(0, MIN(1000, maxOffset));
                }
            });
        }
        // Let the test driver wait for a real, laid-out page instead of a fixed sleep; this avoids
        // capturing a black launch frame on a busy simulator.
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.9 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            NSDictionary *info = @{@"ready": @YES, @"scroll": @(wantScroll)};
            NSData *data = [NSJSONSerialization dataWithJSONObject:info options:0 error:nil];
            NSString *path = [NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject stringByAppendingPathComponent:@"settings_ready.json"];
            [data writeToFile:path atomically:YES];
        });
        return YES;
    }

    if ([mode isEqualToString:@"selftest"]) {
        self.window.rootViewController = root;
        [self.window makeKeyAndVisible];
        for (NSString *key in @[SGKeyShaderEnabled, SGKeyShaderSelected, SGKeyShaderShuffleOnTrack, @"spotifyglass.shader.favorites", @"spotifyglass.shader.overrides"]) {
            [NSUserDefaults.standardUserDefaults removeObjectForKey:key];
        }
        [self runSelfTestWithRoot:root];
        return YES;
    }

    // Render mode: the real player shader view full screen.
    NSString *shader = self.args[@"shader"] ?: @"prism";
    SGShaderCatalog *catalog = SGShaderCatalog.sharedCatalog;
    [catalog selectShaderWithIdentifier:shader];
    [catalog setEnabled:YES];
    SGShaderMetalView *view = [[SGShaderMetalView alloc] initWithFrame:self.window.bounds];
    view.randomOnTrackChange = NO;
    view.forcePreview = NO;
    view.paused = NO;
    [view setArtworkImage:sgAlbumArt()];
    double fixed = self.args[@"time"].doubleValue;
    if (fixed > 0) view.previewTime = fixed;
    BOOL useAudio = [self.args[@"audio"] isEqualToString:@"1"];
    BOOL useLyrics = [self.args[@"lyrics"] isEqualToString:@"1"];
    __block NSUInteger frame = 0;
    __block NSInteger lineIndex = -1;
    if (useAudio) {
        view.audioProvider = ^SGShaderAudioSnapshot(SGShaderAudioSnapshot previous, double dt, uint64_t now) {
            (void)previous; (void)now;
            double t = CACurrentMediaTime();
            SGShaderAudioSnapshot snapshot = {0};
            snapshot.level = (float)(0.55 + 0.25 * sin(t * 2.1));
            snapshot.bass = (float)(0.68 + 0.30 * sin(t * 1.7 + 0.6));
            snapshot.treble = (float)(0.36 + 0.22 * sin(t * 3.4));
            snapshot.beat = (float)MAX(0.0, 0.55 + 0.45 * sin(t * 2.4));
            snapshot.energy = (float)(0.5 + 0.3 * sin(t * 0.9));
            snapshot.bassRaw = snapshot.bass;
            snapshot.hostTime = now;
            return snapshot;
        };
    }
    if (useLyrics) {
        view.lyricProvider = ^SGShaderLyricSnapshot(void) {
            SGShaderLyricSnapshot snapshot = {0};
            frame++;
            if (frame == 1) lineIndex = 0;
            if (frame % 100 == 0) lineIndex = (lineIndex + 1) % 4;
            snapshot.available = YES;
            snapshot.lineIndex = lineIndex;
            snapshot.lineCount = 4;
            snapshot.lineProgress = (float)fmod(frame * 0.012, 1.0);
            snapshot.wordProgress = (float)fmod(frame * 0.035, 1.0);
            snapshot.lineEnergy = 1.0f;
            snapshot.positionMs = (NSInteger)(frame * 33);
            snapshot.lineStartMs = 1000; snapshot.lineEndMs = 5000; snapshot.hasWords = YES;
            return snapshot;
        };
    }
    [root.view addSubview:view];
    self.shaderView = view;
    if ([self.args[@"overlay"] isEqualToString:@"1"]) {
        [root.view addSubview:sgMockPlayerOverlay(self.window.bounds, sgAlbumArt())];
    }
    [self.window makeKeyAndVisible];
    __weak SGShaderHarnessDelegate *weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.6 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        SGShaderHarnessDelegate *strong = weakSelf;
        if (!strong) return;
        SGShaderRenderStats stats = strong.shaderView.stats;
        NSDictionary *status = @{
            @"shader": shader, @"ready": @(strong.shaderView.isReady), @"hidden": @(strong.shaderView.hidden),
            @"status": strong.shaderView.statusMessage ?: @"", @"frames": @(stats.frames), @"fps": @(stats.fps),
            @"gpuMs": @(stats.gpuMs), @"cpuMs": @(stats.cpuMs), @"renderScale": @(stats.renderScale),
            @"templateKind": @(stats.templateKind), @"width": @(stats.width), @"height": @(stats.height),
            @"skipped": @(stats.skipped),
        };
        sgWriteJSON([NSString stringWithFormat:@"render_%@.json", shader], status);
    });
    return YES;
}

#pragma mark - selftest

- (void)runSelfTestWithRoot:(UIViewController *)root {
    sgChecks = [NSMutableArray array];
    // 1. Manifest parsing and validation.
    SGShaderDefinition *base = [SGShaderDefinition builtInWithIdentifier:@"prism"];
    sgCheck(base != nil, @"builtin_prism", base.name);
    sgCheck([SGShaderDefinition builtInDefinitions].count == 5, @"builtin_count", @"5 templates");
    for (SGShaderDefinition *definition in [SGShaderDefinition builtInDefinitions]) {
        NSData *data = [definition manifestDataWithError:nil];
        SGShaderDefinition *round = [SGShaderDefinition definitionWithManifestData:data error:nil];
        sgCheck(round != nil && [round.identifier isEqualToString:definition.identifier], [@"roundtrip_" stringByAppendingString:definition.identifier], round ? @"ok" : @"failed");
    }
    sgCheck([SGShaderDefinition definitionWithManifestData:[@"not json" dataUsingEncoding:NSUTF8StringEncoding] error:nil] == nil, @"reject_bad_json", @"not JSON");
    NSData *oversize = [NSMutableData dataWithLength:SGShaderMaxBytes + 1];
    sgCheck([SGShaderDefinition definitionWithManifestData:oversize error:nil] == nil, @"reject_too_large", @"32769 bytes");
    NSMutableDictionary *unknown = [NSMutableDictionary dictionaryWithDictionary:@{@"format": @"spotium.shader", @"version": @1, @"id": @"x", @"name": @"X", @"author": @"A", @"template": @"prism", @"palette": @[@1, @2, @3], @"script": @"alert(1)"}];
    sgCheck([SGShaderDefinition definitionWithManifestData:[NSJSONSerialization dataWithJSONObject:unknown options:0 error:nil] error:nil] == nil, @"reject_unknown_key", @"script key");
    [unknown removeObjectForKey:@"script"]; unknown[@"id"] = @"../escape";
    sgCheck([SGShaderDefinition definitionWithManifestData:[NSJSONSerialization dataWithJSONObject:unknown options:0 error:nil] error:nil] == nil, @"reject_traversal_id", @"../escape");
    unknown[@"id"] = @"good-id"; unknown[@"template"] = @"wgsl";
    sgCheck([SGShaderDefinition definitionWithManifestData:[NSJSONSerialization dataWithJSONObject:unknown options:0 error:nil] error:nil] == nil, @"reject_unknown_template", @"wgsl");
    unknown[@"template"] = @"prism"; unknown[@"speed"] = @99;
    sgCheck([SGShaderDefinition definitionWithManifestData:[NSJSONSerialization dataWithJSONObject:unknown options:0 error:nil] error:nil] == nil, @"reject_speed_range", @"99");
    unknown[@"speed"] = @1; unknown[@"audioReactive"] = @"yes";
    sgCheck([SGShaderDefinition definitionWithManifestData:[NSJSONSerialization dataWithJSONObject:unknown options:0 error:nil] error:nil] == nil, @"reject_bool_type", @"string yes");
    unknown[@"audioReactive"] = @YES; unknown[@"palette"] = @[@1, @2, @0x1000000];
    sgCheck([SGShaderDefinition definitionWithManifestData:[NSJSONSerialization dataWithJSONObject:unknown options:0 error:nil] error:nil] == nil, @"reject_palette", @"out of range colour");

    // 2. Catalog, import/export, overrides, selection, random and removal.
    NSURL *tmp = [NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:[NSString stringWithFormat:@"spotium-shader-test-%@", NSUUID.UUID.UUIDString]] isDirectory:YES];
    SGShaderCatalog *catalog = [[SGShaderCatalog alloc] initWithCustomDirectory:tmp];
    sgCheck(catalog.shaders.count == 5, @"catalog_builtins", @"5 built-in");
    sgCheck([catalog selectedDefinition].identifier != nil, @"catalog_default_selection", [catalog selectedDefinition].name);
    NSError *importError = nil;
    SGShaderDefinition *imported = [catalog importShaderData:sgManifest(@"harness-test", @"caustics", 1.5) error:&importError];
    sgCheck(imported != nil && catalog.customShaders.count == 1, @"catalog_import", imported ? imported.identifier : importError.localizedDescription);
    NSError *dupError = nil;
    sgCheck([catalog importShaderData:sgManifest(@"harness-test", @"caustics", 1.5) error:&dupError] == nil, @"catalog_duplicate_rejected", dupError.localizedDescription ?: @"");
    sgCheck([catalog importShaderData:sgManifest(@"prism", @"prism", 1.0) error:nil] == nil, @"catalog_builtin_conflict_rejected", @"prism exists");
    sgCheck([catalog exportDataForIdentifier:@"harness-test" error:nil] != nil, @"catalog_export", @"canonical data");
    sgCheck([catalog selectShaderWithIdentifier:@"harness-test"], @"catalog_select", @"harness-test");
    sgCheck([[catalog selectedDefinition].identifier isEqualToString:@"harness-test"], @"catalog_selected_readback", @"");
    sgCheck([catalog setOverrideValue:@1.75 forKey:@"speed" identifier:@"harness-test"], @"catalog_override_set", @"");
    sgCheck(fabs([catalog effectiveDefinitionForIdentifier:@"harness-test"].speed - 1.75) < 0.001, @"catalog_override_effective", @"1.75");
    [catalog setOverrideValue:@"bad" forKey:@"speed" identifier:@"harness-test"];
    sgCheck(fabs([catalog effectiveDefinitionForIdentifier:@"harness-test"].speed - 1.75) < 0.001, @"catalog_override_bad_ignored", @"still 1.75");
    [catalog resetOverridesForIdentifier:@"harness-test"];
    sgCheck(fabs([catalog effectiveDefinitionForIdentifier:@"harness-test"].speed - 1.5) < 0.001, @"catalog_override_reset", @"1.5");
    [catalog setFavorite:YES forIdentifier:@"harness-test"];
    sgCheck([catalog isFavorite:@"harness-test"], @"catalog_favorite", @"");
    sgCheck([catalog selectRandomShader], @"catalog_random", [catalog selectedDefinition].identifier);
    sgCheck([[catalog selectedDefinition].identifier isEqualToString:@"harness-test"], @"catalog_random_prefers_favorite", @"");
    NSString *beforeNext = [catalog selectedDefinition].identifier;
    sgCheck([catalog selectNextShader] && ![[catalog selectedDefinition].identifier isEqualToString:beforeNext], @"catalog_next", [catalog selectedDefinition].identifier);
    sgCheck([catalog selectShaderWithIdentifier:@"no-such-shader"] == NO, @"catalog_select_missing_rejected", @"");
    sgCheck([catalog removeCustomShaderWithIdentifier:@"harness-test" error:nil], @"catalog_remove_custom", @"");
    sgCheck(catalog.customShaders.count == 0 && [catalog definitionForIdentifier:@"harness-test"] == nil, @"catalog_removed", @"");
    sgCheck([catalog removeCustomShaderWithIdentifier:@"prism" error:nil] == NO, @"catalog_builtin_not_removable", @"");
    [[NSFileManager defaultManager] removeItemAtURL:tmp error:nil];

    // 3. Audio analyzer: real sample data path and decay.
    SGShaderAudioReset();
    SGShaderAudioRetainWanted();
    sgCheck(SGShaderAudioWanted(), @"audio_wanted_retained", @"");
    SGShaderAudioReleaseWanted();
    sgCheck(!SGShaderAudioWanted(), @"audio_wanted_released", @"");
    const double rate = 48000;
    float buffer[512];
    for (NSUInteger chunk = 0; chunk < 40; chunk++) {
        for (NSUInteger i = 0; i < 512; i++) {
            double t = (chunk * 512 + i) / rate;
            // Strong 70 Hz bass with a small 4 kHz component.
            buffer[i] = (float)(0.55 * sin(2 * M_PI * 70 * t) + 0.08 * sin(2 * M_PI * 4000 * t));
        }
        SGShaderAudioFeed(buffer, 512, rate);
    }
    SGShaderAudioSnapshot snap = SGShaderAudioReadDecayed((SGShaderAudioSnapshot){0}, 0.03, 0);
    sgCheck(snap.level > 0.15f && snap.bass > 0.2f, @"audio_level_bass", [NSString stringWithFormat:@"level %.2f bass %.2f treble %.2f beat %.2f", snap.level, snap.bass, snap.treble, snap.beat]);
    sgCheck(snap.beat > 0.2f, @"audio_beat_transient", [NSString stringWithFormat:@"beat %.2f", snap.beat]);
    sgCheck(snap.bass > snap.treble, @"audio_bass_gt_treble", [NSString stringWithFormat:@"%.2f > %.2f", snap.bass, snap.treble]);
    for (NSUInteger chunk = 0; chunk < 12; chunk++) SGShaderAudioFeedSilence(512, rate);
    SGShaderAudioSnapshot quiet = SGShaderAudioReadDecayed(snap, 0.1, 0);
    sgCheck(quiet.level < snap.level && quiet.bass < snap.bass, @"audio_silence_decays", [NSString stringWithFormat:@"%.2f -> %.2f", snap.level, quiet.level]);
    SGShaderAudioReset();
    SGShaderAudioSnapshot stale = SGShaderAudioReadDecayed((SGShaderAudioSnapshot){0}, 0.03, 0);
    sgCheck(stale.level == 0 && stale.bass == 0 && stale.beat == 0, @"audio_reset_zero", @"");

    // 4. Lyrics progress math and the existing lyrics pipeline adapter.
    SGKaraokeLine *lineA = sgStubLine(1000, 5000, @[@"Neon", @"light"], @[@1000, @2600], @[@2400, @4400]);
    SGKaraokeLine *lineB = sgStubLine(5200, 9000, @[@"across"], @[@5200], @[@8600]);
    SGShaderLyricSnapshot lp = SGShaderLyricsProgress(@[lineA, lineB], 0, 2500);
    sgCheck(lp.available && fabs(lp.lineProgress - 0.375) < 0.01 && lp.hasWords && lp.wordProgress > 0 && lp.wordProgress <= 1, @"lyrics_progress", [NSString stringWithFormat:@"line %.2f word %.2f", lp.lineProgress, lp.wordProgress]);
    SGShaderLyricSnapshot none = SGShaderLyricsProgress(@[], 0, 0);
    sgCheck(!none.available && none.lineIndex == -1, @"lyrics_unavailable", @"");
    SGKaraokeLine *noWords = sgStubLine(0, 4000, @[], @[], @[]);
    SGShaderLyricSnapshot lw = SGShaderLyricsProgress(@[noWords], 0, 2000);
    sgCheck(lw.available && !lw.hasWords && fabs(lw.wordProgress - 0.5) < 0.01, @"lyrics_line_only_fallback", @"");
    SGShaderHarnessSetLyrics(@"track-1", @[lineA, lineB], 2800, 100);
    SGShaderLyricSnapshot live = SGShaderLyricsRead();
    sgCheck(live.available && live.lineIndex == 0 && fabs(live.lineProgress - ((2700.0 - 1000.0) / 4000.0)) < 0.02, @"lyrics_live_read", [NSString stringWithFormat:@"index %ld progress %.2f", (long)live.lineIndex, live.lineProgress]);
    SGShaderHarnessSetLyrics(nil, nil, -1, 0);
    sgCheck(!SGShaderLyricsRead().available, @"lyrics_nil_degrades", @"");

    // 5. Live Metal renderer and fallback checks on the simulator.
    SGShaderCatalog *shared = SGShaderCatalog.sharedCatalog;
    [shared setEnabled:YES];
    [shared selectShaderWithIdentifier:@"prism"];
    SGShaderMetalView *view = [[SGShaderMetalView alloc] initWithFrame:root.view.bounds];
    view.forcePreview = NO;
    view.randomOnTrackChange = NO;
    [view setArtworkImage:sgAlbumArt()];
    view.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [root.view addSubview:view];
    self.shaderView = view;

    __weak SGShaderHarnessDelegate *weakSelf = self;
    sgWaitUntil(6.0, ^BOOL{ return view.isReady && view.stats.frames >= 3; }, ^(BOOL rendered) {
        SGShaderHarnessDelegate *strong = weakSelf;
        if (!strong) return;
        SGShaderRenderStats first = view.stats;
        sgCheck(rendered, @"metal_view_renders", [NSString stringWithFormat:@"status=%@ frames=%llu fps=%.1f gpu=%.2fms size=%ldx%ld", view.statusMessage, first.frames, first.fps, first.gpuMs, (long)first.width, (long)first.height]);
        sgCheck(view.isReady && view.statusMessage.length > 0, @"metal_view_ready", view.statusMessage);
        sgCheck(first.frames >= 3 && first.width > 0 && first.height > 0, @"metal_frames_stats", [NSString stringWithFormat:@"%llu frames, %ldx%ld, gpu %.2f ms", first.frames, (long)first.width, (long)first.height, first.gpuMs]);
        sgCheck(first.templateKind == SGShaderTemplatePrism, @"metal_prism_drawn", [NSString stringWithFormat:@"kind %ld", (long)first.templateKind]);

        // Switch shaders through the catalog; the view listens for the change and draws each one.
        strong.switchShaders = @[@"caustics", @"pulse", @"aurora", @"liquid"];
        strong.switchStep = 0;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.35 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            [strong advanceSelfTestShader:view root:root];
        });
    });
}

- (void)advanceSelfTestShader:(SGShaderMetalView *)view root:(UIViewController *)root {
    if (self.switchStep >= (NSInteger)self.switchShaders.count) {
        [self finishSelfTestAfterMetal:view root:root];
        return;
    }
    NSString *identifier = self.switchShaders[(NSUInteger)self.switchStep];
    [[SGShaderCatalog sharedCatalog] selectShaderWithIdentifier:identifier];
    NSUInteger base = view.stats.frames;
    __weak SGShaderHarnessDelegate *weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.45 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        SGShaderHarnessDelegate *strong = weakSelf;
        if (!strong) return;
        SGShaderRenderStats stats = view.stats;
        SGShaderTemplate expected = SGShaderTemplateFromName(identifier);
        sgCheck(stats.frames >= base + 2 && stats.templateKind == expected, [@"metal_switch_" stringByAppendingString:identifier],
                [NSString stringWithFormat:@"frames %llu (base %lu), kind %ld", stats.frames, (unsigned long)base, (long)stats.templateKind]);
        strong.switchStep++;
        [strong advanceSelfTestShader:view root:root];
    });
}

- (void)finishSelfTestAfterMetal:(SGShaderMetalView *)view root:(UIViewController *)root {
    SGShaderCatalog *shared = SGShaderCatalog.sharedCatalog;
    // Disabling must hide the view so the normal player field shows through (fallback).
    [shared selectShaderWithIdentifier:@"prism"];
    [shared setEnabled:NO];
    sgCheck(view.hidden, @"fallback_disabled_hides_view", view.hidden ? @"hidden" : @"visible");
    [shared setEnabled:YES];
    // Note: SGShaderDidChangeNotification posts synchronously on main, so the state above is immediate.
    NSUInteger countBefore = sgChecks.count;
    (void)countBefore;
    __weak SGShaderHarnessDelegate *weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.3 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        SGShaderHarnessDelegate *strong = weakSelf;
        if (!strong) return;
        sgCheck(!view.hidden, @"fallback_reenabled_shows_view", view.hidden ? @"hidden" : @"visible");
        // With a fixed preview time and no audio/lyric input the frame state is static. A new
        // artwork image must still invalidate the unchanged-frame cache and submit a frame.
        view.previewTime = 2.0;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.4 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            SGShaderHarnessDelegate *artStrong = weakSelf;
            if (!artStrong) return;
            NSUInteger beforeArtwork = view.stats.frames;
            UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:CGSizeMake(64, 64)];
            UIImage *changed = [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
                [[UIColor colorWithRed:0.1 green:0.7 blue:0.3 alpha:1.0] setFill];
                UIRectFill(CGRectMake(0, 0, 64, 64));
            }];
            [view setArtworkImage:changed];
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.4 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                SGShaderHarnessDelegate *innerStrong = weakSelf;
                if (!innerStrong) return;
                NSUInteger afterArtwork = view.stats.frames;
                sgCheck(afterArtwork > beforeArtwork, @"metal_artwork_change_renders_at_fixed_time",
                        [NSString stringWithFormat:@"frames %lu -> %lu", (unsigned long)beforeArtwork, (unsigned long)afterArtwork]);
                // Pause and resume keep the view usable.
                view.paused = YES;
                sgCheck(view.paused, @"pause_state_stored", @"");
                view.paused = NO;
                sgCheck(!view.paused, @"resume_state_stored", @"");
                // A render failure must hide the view so the existing artwork field shows through.
                NSError *forced = [NSError errorWithDomain:SGShaderErrorDomain code:SGShaderErrorIO
                                                 userInfo:@{NSLocalizedDescriptionKey: @"Harness forced render failure"}];
                [view handleRenderFailure:forced];
                sgCheck(view.hidden && [view.statusMessage containsString:@"Shader stopped"], @"fallback_render_failure_hides_view", view.statusMessage ?: @"");
                [view removeFromSuperview];
                innerStrong.shaderView = nil;
                dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                    BOOL allPassed = YES;
                    NSUInteger failures = 0;
                    for (NSDictionary *check in sgChecks) {
                        if (![check[@"passed"] boolValue]) { allPassed = NO; failures++; }
                    }
                    sgWriteJSON(@"selftest.json", @{@"passed": @(allPassed), @"checks": sgChecks, @"failures": @(failures), @"count": @(sgChecks.count)});
                    NSLog(@"[shader selftest] DONE passed=%d checks=%lu failures=%lu", allPassed, (unsigned long)sgChecks.count, (unsigned long)failures);
                });
            });
        });
    });
}

@end

int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass(SGShaderHarnessDelegate.class));
    }
}
