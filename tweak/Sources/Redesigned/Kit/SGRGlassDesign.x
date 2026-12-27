// Spotify's own newer design, which it ships behind several flags switched off: the new player
// slider, the sheet style player, the queue and Connect sheets, the redesigned player header, the
// sleep timer's options sheet, and the Spotify glass surfaces. The redesigned screens are laid out
// with those flags on iOS 18 and newer.
//
// Liquid Glass options adapted from EeveeSpotifyReincarnated (GPL-3.0; LiquidGlassOptions.swift,
// LiquidGlassSettingsView.swift, LiquidGlass.x.swift, revision f733e46063398fd64e86e7e520cb51652aead8af):
// Spotium's own master switch and glass surface switches live in Settings > Appearance > Liquid
// Glass (App/LookPages.m, Core/SGGlass.m). The navigation bar preference is answered at call time
// from the stored switches; the hook is installed on every system that has Liquid Glass, and turning
// either switch off makes pages answer NO so Spotify's own navigation bar handling takes over.
#import "Core/SGCore.h"
#import "SGRedesign.h"

static NSString *const kSGRGlassContextMenuFlag = @"ios-reprise-liquid-glass-properties.context_menu_in_navigation_bar_enabled";

// Spotify's glass context-menu flag is forced only while Redesigned UI is on and the "Spotify glass"
// option is enabled. Registered as a plain forcer so each read reflects the current switches.
static id SGRGlassContextMenuValue(NSString *key, BOOL redesignOn) {
    if (!redesignOn || ![key isEqualToString:kSGRGlassContextMenuFlag]) return nil;
    return SGLiquidGlassSpotifyEnabled() ? @YES : nil;
}

%group SGRLiquidGlassNavigationBar
%hook SPTHubViewController
- (BOOL)prefersLiquidGlassNavigationBar {
    // Asked on iOS 26+ only, and at call time: with Liquid Glass or Spotify glass off this answers
    // NO so the page keeps Spotify's stock navigation bar instead of a glass bar.
    return SGLiquidGlassSpotifyEnabled();
}
%end
%end

%ctor {
    // The player, queue, sleep timer and header flags are part of the redesign's layout and stay on
    // whatever the Liquid Glass options say.
    SGRedesignForceFlags(@"glass design", @{
        @"ios-feature-encoreexperiments.new_npv_slider_enabled": @YES,
        @"ios-feature-nowplaying.sheet_style_npv": @YES,
        @"ios-feature-nowplaying.bottom_sheet_queue_enabled": @YES,
        @"ios-feature-nowplaying.new_redesign_header_with_context_menu_enabled": @YES,
        @"ios-feature-nowplaying-elements.enable_connect_bottom_sheet": @YES,
        @"ios-playbackcontrol-audiovideoswitcher-impl.enable_connect_bottom_sheet": @YES,
        @"ios-feature-sleeptimer.use_options_sheet": @YES,
    });
    SGRegisterFlagForcer(YES,
        ^id(NSString *key) { return SGRGlassContextMenuValue(key, SGRedesignedUI()); },
        ^id(NSString *key) { return SGRGlassContextMenuValue(key, SGRedesignedUIStored()); });
    if (!SGRedesignedUI()) return;
    if (SGLiquidGlassAvailable()) %init(SGRLiquidGlassNavigationBar);
    SGRequireClasses(@[@"SPTHubViewController"]);
}
