#import "App/ShaderPages.h"
#import "Core/SGCore.h"
#import "Settings/SGLook.h"
#import "Settings/SGModPage.h"
#import "Settings/SGPageStyle.h"
#import "Shared/Shader/SGShaderCatalog.h"
#import "Shared/Shader/SGShaderMetalView.h"
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#import <objc/runtime.h>

#pragma mark - helpers

static char kSGShaderPickerDelegateKey;

static UIViewController *SGShaderTopViewController(void) {
    UIWindow *key = nil;
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:UIWindowScene.class] || scene.activationState != UISceneActivationStateForegroundActive) continue;
        for (UIWindow *window in ((UIWindowScene *)scene).windows) {
            if (window.isKeyWindow) { key = window; break; }
        }
        if (key) break;
    }
    if (!key) {
        for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
            if (![scene isKindOfClass:UIWindowScene.class]) continue;
            key = ((UIWindowScene *)scene).windows.firstObject;
            if (key) break;
        }
    }
    UIViewController *top = key.rootViewController;
    while (top.presentedViewController) top = top.presentedViewController;
    return top;
}

static void SGShaderShowAlert(NSString *title, NSString *message) {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIViewController *top = SGShaderTopViewController();
        if (!top) return;
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:title message:message preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
        [top presentViewController:alert animated:YES completion:nil];
    });
}

static NSString *SGShaderSymbolForTemplate(SGShaderTemplate kind, BOOL builtIn) {
    if (!builtIn) return @"square.and.arrow.down";
    switch (kind) {
        case SGShaderTemplatePrism: return @"sparkles";
        case SGShaderTemplateCaustics: return @"water.waves";
        case SGShaderTemplatePulse: return @"waveform.path.ecg";
        case SGShaderTemplateAurora: return @"sun.horizon";
        case SGShaderTemplateLiquid: return @"drop.fill";
        default: return @"sparkles";
    }
}

// A synthetic cover for the preview card so the settings page never depends on what is playing
// and always has an artwork texture to sample (gradient, bright disc, arcs and a light streak).
static UIImage *SGShaderPreviewArtwork(void) {
    static UIImage *image;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        CGSize size = CGSizeMake(480, 480);
        UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat preferredFormat];
        format.scale = 1;
        format.opaque = YES;
        UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:size format:format];
        image = [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
            CGContextRef c = context.CGContext;
            CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
            CGFloat colors[] = {
                0.09, 0.04, 0.26, 1.0,
                0.82, 0.16, 0.45, 1.0,
                1.00, 0.63, 0.20, 1.0,
            };
            CGFloat locations[] = {0.0, 0.55, 1.0};
            CGGradientRef gradient = CGGradientCreateWithColorComponents(space, colors, locations, 3);
            CGContextDrawLinearGradient(c, gradient, CGPointMake(0, size.height), CGPointMake(size.width, 0), 0);
            CGGradientRelease(gradient);

            // Bright sun disc.
            CGFloat sun[] = {1.0, 0.93, 0.66, 0.98, 1.0, 0.45, 0.25, 0.0};
            CGFloat sunLocations[] = {0.0, 1.0};
            CGGradientRef sunGradient = CGGradientCreateWithColorComponents(space, sun, sunLocations, 2);
            CGContextDrawRadialGradient(c, sunGradient, CGPointMake(318, 160), 6, CGPointMake(318, 160), 140, 0);
            CGGradientRelease(sunGradient);

            // Cool teal disc and orbit arcs balance the warm cover.
            CGContextSetFillColorWithColor(c, [UIColor colorWithRed:0.15 green:0.78 blue:0.82 alpha:0.55].CGColor);
            CGContextFillEllipseInRect(c, CGRectMake(52, 238, 190, 190));
            CGContextSetStrokeColorWithColor(c, [UIColor colorWithWhite:1 alpha:0.55].CGColor);
            CGContextSetLineWidth(c, 5);
            for (int i = 0; i < 3; i++) {
                CGFloat inset = 34 + i * 34;
                CGContextStrokeEllipseInRect(c, CGRectInset(CGRectMake(150, 70, 300, 300), inset, inset));
            }
            // Diagonal light streak and a dark footer band give the shaders strong edges to sample.
            CGContextSetFillColorWithColor(c, [UIColor colorWithWhite:1 alpha:0.12].CGColor);
            CGContextMoveToPoint(c, 0, 390);
            CGContextAddLineToPoint(c, 480, 250);
            CGContextAddLineToPoint(c, 480, 300);
            CGContextAddLineToPoint(c, 0, 440);
            CGContextClosePath(c);
            CGContextFillPath(c);
            CGContextSetFillColorWithColor(c, [UIColor colorWithWhite:0.03 alpha:0.55].CGColor);
            CGContextFillRect(c, CGRectMake(0, 410, size.width, 70));
            CGColorSpaceRelease(space);
        }];
    });
    return image;
}

#pragma mark - document picker

@interface SGShaderPickerDelegate : NSObject <UIDocumentPickerDelegate>
@property (nonatomic, copy) void (^picked)(NSURL *url);
@end

@implementation SGShaderPickerDelegate
- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    NSURL *url = urls.firstObject;
    void (^picked)(NSURL *) = self.picked;
    self.picked = nil;
    if (picked && url) picked(url);
}
- (void)documentPickerWasCancelled:(UIDocumentPickerViewController *)controller {
    self.picked = nil;
}
@end

#pragma mark - public entry points

NSString *SGShaderSummary(void) {
    SGShaderCatalog *catalog = SGShaderCatalog.sharedCatalog;
    if (![catalog isEnabled]) return @"Off";
    SGShaderDefinition *definition = [catalog selectedEffectiveDefinition];
    return definition ? definition.name : @"Off";
}

UIViewController *SGShaderSettingsPage(void) {
    SGShaderCatalog *catalog = SGShaderCatalog.sharedCatalog;
    __weak SGModPage *weakPage = nil;
    __block SGShaderMetalView *previewView = nil;

    NSArray<SGModSection *> *(^buildSections)(void) = ^NSArray<SGModSection *> *{
        SGModPage *page = weakPage;
        NSMutableArray<SGModSection *> *sections = [NSMutableArray array];
        SGShaderDefinition *selected = [catalog selectedEffectiveDefinition];
        NSString *selectedID = selected.identifier ?: @"";

        // Live, actual Metal preview of the selected shader, independent of the master switch.
        SGModRow *previewRow = SGLookCustomRow(200, ^UIView *{
            if (!previewView) {
                previewView = [[SGShaderMetalView alloc] initWithFrame:CGRectMake(0, 0, 320, 116)];
                previewView.forcePreview = YES;
                previewView.randomOnTrackChange = NO;
                previewView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
                previewView.layer.cornerRadius = 14;
                previewView.layer.cornerCurve = kCACornerCurveContinuous;
                previewView.clipsToBounds = YES;
                previewView.backgroundColor = UIColor.blackColor;
                [previewView setArtworkImage:SGShaderPreviewArtwork()];
                previewView.statusChanged = ^(SGShaderMetalView *view) {
                    SGLog(@"shader preview: %@", view.statusMessage);
                };
            }
            SGShaderDefinition *current = [catalog selectedEffectiveDefinition] ?: catalog.builtInShaders.firstObject;
            NSString *caption = current
                ? [NSString stringWithFormat:@"%@ · Live Metal preview. Sound and lyrics shape it when available.", current.name]
                : @"Choose a shader below to preview it.";
            return SGLookPreviewCard(caption, previewView);
        });
        [sections addObject:SGSection(nil, @[previewRow])];

        NSMutableArray<SGModRow *> *main = [NSMutableArray array];
        SGModRow *enable = SGLookSwitchRowInfo(@"Shaders in the player",
            @"Draw a Metal shader behind the player controls instead of the moving colours",
            ^BOOL { return [catalog isEnabled]; },
            ^(BOOL on) { [catalog setEnabled:on]; },
            @"Shaders render behind the full-screen player. If Metal is unavailable or a shader fails, Spotium hides the shader and keeps its normal player background.");
        SGModRow *random = SGLookSwitchRow(@"Random shader on track change",
            @"Pick a different installed shader when the song changes",
            ^BOOL { return [catalog isShuffleOnTrackChange]; },
            ^(BOOL on) { [catalog setShuffleOnTrackChange:on]; });
        [main addObject:enable];
        [main addObject:random];
        [sections addObject:SGSection(@"Player", main)];

        // Installed shaders: built-ins first, then validated imported manifests.
        NSMutableArray<SGModRow *> *installed = [NSMutableArray array];
        for (SGShaderDefinition *definition in catalog.shaders) {
            NSString *identifier = definition.identifier;
            NSString *subtitle = definition.builtIn
                ? definition.summary
                : [NSString stringWithFormat:@"Imported by %@ · %@", definition.author, definition.summary];
            __weak SGModPage *pageRef = page;
            SGModRow *row = SGStatActionRow(definition.name, subtitle,
                ^NSString *{ return [catalog isFavorite:identifier] ? @"★" : @""; },
                ^{
                    [catalog selectShaderWithIdentifier:identifier];
                    [pageRef reloadLook];
                });
            row.value = ^NSString *{
                NSString *current = [catalog selectedDefinition].identifier;
                BOOL isSelected = [current isEqualToString:identifier];
                BOOL favorite = [catalog isFavorite:identifier];
                if (isSelected && favorite) return @"Selected · ★";
                if (isSelected) return @"Selected";
                return favorite ? @"★" : @"";
            };
            [installed addObject:SGWithSymbol(row, SGShaderSymbolForTemplate(definition.templateKind, definition.builtIn))];
        }
        if (installed.count == 0) [installed addObject:SGStatRow(@"No shaders installed", ^NSString *{ return @"Built-in shaders are missing"; })];
        [sections addObject:SGNotedSection(@"Installed shaders", installed,
            @"Built-in shaders are drawn by five clean-room Metal templates written for Spotium. Imported shaders use the same templates through a validated local JSON manifest.")];

        NSMutableArray<SGModRow *> *switching = [NSMutableArray array];
        __weak SGModPage *switchPage = page;
        [switching addObject:SGWithSymbol(SGStatActionRow(@"Next shader", @"Cycle to the next installed shader",
            ^NSString *{ return [catalog selectedDefinition].name ?: @""; },
            ^{ [catalog selectNextShader]; [switchPage reloadLook]; }), @"arrow.right.circle")];
        [switching addObject:SGWithSymbol(SGStatActionRow(@"Random shader", @"Pick at random; favourites win when any are set",
            ^NSString *{ return @""; },
            ^{ [catalog selectRandomShader]; [switchPage reloadLook]; }), @"shuffle")];
        [sections addObject:SGSection(@"Switch", switching)];

        // Per-shader controls for the selected shader.
        if (selected) {
            __weak SGModPage *controlPage = page;
            SGShaderDefinition *(^effective)(void) = ^SGShaderDefinition *{
                return [catalog effectiveDefinitionForIdentifier:selectedID];
            };
            SGModRow *speed = SGSliderRow(@"Speed", @"How fast the shader motion flows", 0.10, 4.0, 0.05,
                ^double { return effective().speed; },
                ^(double value) { [catalog setOverrideValue:@(value) forKey:@"speed" identifier:selectedID]; },
                ^NSString *(double value) { return [NSString stringWithFormat:@"%.2f×", value]; });
            SGModRow *intensity = SGSliderRow(@"Intensity", @"Brightness and strength of the effect", 0.20, 2.0, 0.05,
                ^double { return effective().intensity; },
                ^(double value) { [catalog setOverrideValue:@(value) forKey:@"intensity" identifier:selectedID]; },
                ^NSString *(double value) { return [NSString stringWithFormat:@"%.2f×", value]; });
            SGModRow *artMix = SGSliderRow(@"Artwork mix", @"How strongly the cover art colours and shapes the shader", 0.0, 1.0, 0.05,
                ^double { return effective().artworkMix; },
                ^(double value) { [catalog setOverrideValue:@(value) forKey:@"artworkMix" identifier:selectedID]; },
                ^NSString *(double value) { return [NSString stringWithFormat:@"%ld%%", (long)lround(value * 100)]; });
            SGModRow *audio = SGLookSwitchRow(@"Audio reactive",
                @"Bass, treble and transients shape the motion (an approximation from Spotify's output)",
                ^BOOL { return effective().audioReactive; },
                ^(BOOL on) { [catalog setOverrideValue:@(on) forKey:@"audioReactive" identifier:selectedID]; });
            SGModRow *lyrics = SGLookSwitchRow(@"Lyrics reactive",
                @"The current lyric line and word progress move the light",
                ^BOOL { return effective().lyricsReactive; },
                ^(BOOL on) { [catalog setOverrideValue:@(on) forKey:@"lyricsReactive" identifier:selectedID]; });
            SGModRow *favorite = SGLookSwitchRow(@"Favourite this shader",
                @"Random selection prefers favourites when any are set",
                ^BOOL { return [catalog isFavorite:selectedID]; },
                ^(BOOL on) { [catalog setFavorite:on forIdentifier:selectedID]; });
            NSDictionary *overrides = [catalog overridesForIdentifier:selectedID];
            SGModRow *reset = SGStatActionRow(@"Reset to defaults", @"Put this shader's sliders and switches back",
                ^NSString *{ return overrides.count ? @"Changed" : @""; },
                ^{
                    [catalog resetOverridesForIdentifier:selectedID];
                    [controlPage reloadLook];
                });
            NSMutableArray<SGModRow *> *rows = [NSMutableArray arrayWithObjects:speed, intensity, artMix, audio, lyrics, favorite, reset, nil];
            if (!selected.builtIn) {
                SGModRow *remove = SGActionRow(@"Remove imported shader", @"Delete this manifest and go back to Prism",
                    ^{
                        SGShaderDefinition *current = [catalog definitionForIdentifier:selectedID];
                        UIAlertController *alert = [UIAlertController alertControllerWithTitle:[NSString stringWithFormat:@"Remove %@?", current.name ?: @"shader"]
                                                                                       message:@"This deletes the imported manifest from Spotium. Built-in shaders are not affected."
                                                                                preferredStyle:UIAlertControllerStyleAlert];
                        [alert addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
                        [alert addAction:[UIAlertAction actionWithTitle:@"Remove" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) {
                            NSError *error = nil;
                            if (![catalog removeCustomShaderWithIdentifier:selectedID error:&error]) {
                                SGShaderShowAlert(@"Could not remove shader", error.localizedDescription ?: @"The manifest could not be deleted.");
                                return;
                            }
                            [controlPage reloadLook];
                        }]];
                        UIViewController *top = SGShaderTopViewController();
                        if (top) [top presentViewController:alert animated:YES completion:nil];
                    });
                remove.color = UIColor.systemRedColor;
                [rows addObject:SGWithSymbol(remove, @"trash")];
            }
            NSString *footer = [NSString stringWithFormat:@"%@ · %@ · Template: %@. Overrides stay on this device; built-in defaults never change.",
                                selected.author ?: @"Unknown", selected.summary ?: @"", SGShaderTemplateDisplayName(selected.templateKind)];
            [sections addObject:SGNotedSection([NSString stringWithFormat:@"%@ settings", selected.name ?: @"Shader"], rows, footer)];
        }

        // Import/export and the local format note. No Workshop service is implied or contacted.
        NSMutableArray<SGModRow *> *files = [NSMutableArray array];
        __weak SGModPage *filePage = page;
        SGModRow *importRow = SGActionRow(@"Import shader file", @"Choose a Spotium JSON shader manifest", ^{
            UIDocumentPickerViewController *picker = [[UIDocumentPickerViewController alloc] initForOpeningContentTypes:@[UTTypeJSON] asCopy:YES];
            picker.allowsMultipleSelection = NO;
            SGShaderPickerDelegate *delegate = [SGShaderPickerDelegate new];
            delegate.picked = ^(NSURL *url) {
                NSError *error = nil;
                SGShaderDefinition *imported = [catalog importShaderFromURL:url error:&error];
                if (!imported) {
                    SGShaderShowAlert(@"Could not import shader", error.localizedDescription ?: @"The file is not a valid Spotium shader manifest.");
                    return;
                }
                [catalog selectShaderWithIdentifier:imported.identifier];
                [filePage reloadLook];
                SGShaderShowAlert(@"Shader imported", [NSString stringWithFormat:@"%@ is installed and selected.", imported.name]);
            };
            picker.delegate = delegate;
            objc_setAssociatedObject(picker, &kSGShaderPickerDelegateKey, delegate, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            UIViewController *top = SGShaderTopViewController();
            if (top) [top presentViewController:picker animated:YES completion:nil];
        });
        [files addObject:SGWithSymbol(importRow, @"square.and.arrow.down")];
        if (selected) {
            SGModRow *exportRow = SGActionRow(@"Export selected shader", @"Save its manifest as a JSON file", ^{
                NSError *error = nil;
                NSData *data = [catalog exportDataForIdentifier:selectedID error:&error];
                if (!data) {
                    SGShaderShowAlert(@"Could not export shader", error.localizedDescription ?: @"The manifest could not be written.");
                    return;
                }
                NSURL *directory = [NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:@"SpotiumShaders"] isDirectory:YES];
                [[NSFileManager defaultManager] createDirectoryAtURL:directory withIntermediateDirectories:YES attributes:nil error:nil];
                NSURL *file = [directory URLByAppendingPathComponent:[selectedID stringByAppendingString:@".json"]];
                if (![data writeToURL:file options:NSDataWritingAtomic error:&error]) {
                    SGShaderShowAlert(@"Could not export shader", error.localizedDescription ?: @"The manifest could not be saved.");
                    return;
                }
                UIViewController *top = SGShaderTopViewController();
                if (!top) return;
                UIActivityViewController *activity = [[UIActivityViewController alloc] initWithActivityItems:@[file] applicationActivities:nil];
                if (activity.popoverPresentationController) {
                    activity.popoverPresentationController.sourceView = top.view;
                    activity.popoverPresentationController.sourceRect = CGRectMake(CGRectGetMidX(top.view.bounds), CGRectGetMidY(top.view.bounds), 1, 1);
                }
                [top presentViewController:activity animated:YES completion:nil];
            });
            [files addObject:SGWithSymbol(exportRow, @"square.and.arrow.up")];
        }
        [files addObject: SGStatRow(@"Format", ^NSString *{ return @"spotium.shader v1"; })];
        [sections addObject:SGNotedSection(@"Import and export", files,
            @"Manifests are small JSON files (at most 32 KB, 64 imported shaders) that select one of Spotium's Metal templates and set colours and sliders. Shader code or scripts are never loaded from files. WGSL packages and online Workshop shaders from other apps need a private service that is not available here, so they cannot be imported or downloaded.")];

        if (catalog.loadWarning.length) {
            [sections addObject:SGNotedSection(@"Imported files", @[SGStatRow(@"Some files were skipped", ^NSString *{ return catalog.loadWarning; })],
                @"Only valid manifests named after their id are kept in Application Support/spotium/shaders.")];
        }
        return [sections copy];
    };

    SGModPage *page = [[SGModPage alloc] initWithTitle:@"Shaders" intro:nil sections:buildSections() footer:nil];
    page.look = YES;
    weakPage = page;
    return page;
}
