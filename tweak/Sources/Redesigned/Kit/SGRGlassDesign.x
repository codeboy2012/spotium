// Spotify's own newer design, which it ships behind several flags switched off: the new player
// slider, the sheet style player, the queue and Connect sheets, the redesigned player header, the
// sleep timer's options sheet, and the glass navigation bar. The redesigned screens are laid out
// with those flags on iOS 18 and newer; only the navigation bar preference asks for Liquid Glass and
// is overridden when the system provides it (Core/SGCapabilities.h).
#import "Core/SGCore.h"
#import "SGRedesign.h"

%group SGRLiquidGlassNavigationBar
%hook SPTHubViewController
- (BOOL)prefersLiquidGlassNavigationBar {
    return YES;
}
%end
%end

%ctor {
    SGRedesignForceFlags(@"glass design", @{
        @"ios-reprise-liquid-glass-properties.context_menu_in_navigation_bar_enabled": @YES,
        @"ios-feature-encoreexperiments.new_npv_slider_enabled": @YES,
        @"ios-feature-nowplaying.sheet_style_npv": @YES,
        @"ios-feature-nowplaying.bottom_sheet_queue_enabled": @YES,
        @"ios-feature-nowplaying.new_redesign_header_with_context_menu_enabled": @YES,
        @"ios-feature-nowplaying-elements.enable_connect_bottom_sheet": @YES,
        @"ios-playbackcontrol-audiovideoswitcher-impl.enable_connect_bottom_sheet": @YES,
        @"ios-feature-sleeptimer.use_options_sheet": @YES,
    });
    if (!SGRedesignedUI()) return;
    if (SGLiquidGlassAvailable()) %init(SGRLiquidGlassNavigationBar);
    SGRequireClasses(@[@"SPTHubViewController"]);
}
