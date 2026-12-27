// Simulator runtime checks for the iOS 18 redesign compatibility layer. Built against the real
// Core/ and Redesigned/Kit sources and run with `xcrun simctl spawn <udid> compat-sim [native]`.
// Mode `native` sets the stored switch off before SGRedesignedUI() reads it, so legacy UI selection
// can be checked in a fresh process. Every assertion is based on the running simulator's classes,
// selectors and UIKit objects; this is still simulator evidence, not a physical-device test.
#import <UIKit/UIKit.h>
#import "Core/SGCore.h"
#import "Redesigned/Kit/SGRGlass.h"
#import "Redesigned/Kit/SGRTokens.h"

// SGRTokens.m's SGRAccent() reaches for SGRAccent.x, which this harness does not compile.
UIColor *SGRAccentColor(void) { return nil; }

static int checks, failures, skips;

static void check(BOOL condition, NSString *label) {
    checks++;
    if (!condition) {
        failures++;
        printf("FAIL %s\n", label.UTF8String);
    } else {
        printf("ok   %s\n", label.UTF8String);
    }
}

static void skip(NSString *label) {
    skips++;
    printf("skip %s\n", label.UTF8String);
}

static CGFloat alphaOf(UIColor *color) {
    return color ? CGColorGetAlpha(color.CGColor) : 0;
}

static void runMode(NSOperatingSystemVersion os, BOOL nativeMode) {
    NSUserDefaults *store = NSUserDefaults.standardUserDefaults;
    NSString *modeName = nativeMode ? @"native-selected" : @"redesign-selected";
    printf("-- %s on iOS %ld.%ld --\n", modeName.UTF8String, (long)os.majorVersion, (long)os.minorVersion);

    BOOL expectedRedesign = !nativeMode && os.majorVersion >= 18;
    BOOL expectedLiquid = os.majorVersion >= 26;
    BOOL expectedRedesignAvailable = os.majorVersion >= 18;

    [store setBool:!nativeMode forKey:SGKeyRedesign];
    [store setBool:YES forKey:SGKeyRedesignUntested];
    [store setObject:@"kept" forKey:@"spotifyglass.test.unrelated"];

    check(SGRedesignAvailable() == expectedRedesignAvailable,
          [NSString stringWithFormat:@"SGRedesignAvailable is %@ on iOS %ld", expectedRedesignAvailable ? @"YES" : @"NO", (long)os.majorVersion]);
    check(SGRedesignSupportedOnVersion(os) == expectedRedesignAvailable, @"version floor classifier matches the runtime");
    check(SGRedesignedUIStored() == expectedRedesign, @"SGRedesignedUIStored matches stored switch and OS floor");
    check(SGRedesignedUI() == expectedRedesign, @"SGRedesignedUI resolves the current look");
    check(SGNativeUI() == !expectedRedesign, @"SGNativeUI is the opposite of SGRedesignedUI");
    check([store objectForKey:SGKeyRedesignUntested] == nil, @"legacy redesign.untested key is removed at launch");
    check([[store objectForKey:@"spotifyglass.test.unrelated"] isEqualToString:@"kept"], @"unrelated preference survives launch migration");
    check([store boolForKey:SGKeyRedesign] == !nativeMode, @"stored redesign switch is preserved even when unavailable");

    check(SGLiquidGlassAvailable() == expectedLiquid,
          [NSString stringWithFormat:@"SGLiquidGlassAvailable is %@ on iOS %ld", expectedLiquid ? @"YES" : @"NO", (long)os.majorVersion]);
    check(SGTintedLiquidGlassAvailable() == expectedLiquid, @"tinted Liquid Glass capability follows UIGlassEffect");
    check(SGLiquidGlassScrollEdgeAvailable() == expectedLiquid, @"soft scroll edge capability follows UIScrollView/UIScrollEdgeEffectStyle");
    check(SGGlassMaterialFor(expectedLiquid, NO) == (expectedLiquid ? SGGlassMaterialLiquid : SGGlassMaterialBlur),
          @"SGGlassMaterialFor selects Liquid Glass or blur from runtime capability");
    check(SGGlassMaterialFor(expectedLiquid, YES) == SGGlassMaterialSolid, @"Reduce Transparency overrides material to solid");

    if (nativeMode) {
        check(SGRTabBarFallbackAppearance() != nil || expectedLiquid, @"tab bar fallback helper is nil only with Liquid Glass");
        Class glassClass = NSClassFromString(@"UIGlassEffect");
        UIVisualEffect *shared = SGGlassEffect();
        if (expectedLiquid) {
            check(glassClass != Nil && [shared isKindOfClass:glassClass], @"native look shared pane uses UIGlassEffect on iOS 26+");
        } else {
            check([shared isKindOfClass:UIBlurEffect.class], @"native look shared pane uses system material blur on iOS 18/17");
        }
        UIView *nativeHost = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 200, 80)];
        static char nativeKey;
        UIVisualEffectView *nativePane = SGGlassFor(nativeHost, &nativeKey);
        check(nativePane != nil && nativePane.superview == nativeHost && nativePane.effect != nil,
              @"native look shared pane factory renders a fallback pane");
        UITabBarAppearance *opaque = SGRTabBarFallbackAppearanceForReduceTransparency(YES);
        check(expectedLiquid ? opaque == nil : (opaque != nil && opaque.backgroundEffect == nil),
              @"native mode tab bar fallback respects Reduce Transparency");
        return;
    }

    SGRGlassLook expectedLook = SGRReduceTransparency() ? SGRGlassLookSolid : (expectedLiquid ? SGRGlassLookLiquid : SGRGlassLookBlur);
    check(SGRGlassCurrentLook() == expectedLook, @"SGRGlassCurrentLook selects the expected look");

    Class glassClass = NSClassFromString(@"UIGlassEffect");
    UIVisualEffect *effect = SGGlassEffect();
    check(effect != nil, @"SGGlassEffect returns an effect");
    if (expectedLiquid) {
        check(glassClass != Nil && [effect isKindOfClass:glassClass], @"SGGlassEffect uses UIGlassEffect on iOS 26+");
    } else {
        check([effect isKindOfClass:UIBlurEffect.class], @"SGGlassEffect uses system material blur on iOS 18/17");
    }

    UIColor *tint = [UIColor colorWithRed:1 green:0 blue:0 alpha:0.35];
    UIVisualEffect *tinted = SGGlassTintedEffect(tint);
    if (expectedLiquid) {
        check(tinted != nil && glassClass != Nil && [tinted isKindOfClass:glassClass], @"SGGlassTintedEffect returns UIGlassEffect on iOS 26+");
        if (@available(iOS 26.0, *)) {
            check([((UIGlassEffect *)tinted).tintColor isEqual:tint], @"SGGlassTintedEffect keeps the requested tint");
        }
    } else {
        check(tinted == nil, @"SGGlassTintedEffect returns nil on iOS 18/17");
    }

    UITabBarAppearance *fallback = SGRTabBarFallbackAppearance();
    UITabBarAppearance *opaque = SGRTabBarFallbackAppearanceForReduceTransparency(YES);
    if (expectedLiquid) {
        check(fallback == nil && opaque == nil, @"tab bar fallback appearances are nil on iOS 26+");
    } else {
        check(fallback != nil, @"SGRTabBarFallbackAppearance is available on iOS 18/17");
        if (SGRReduceTransparency()) {
            check(fallback.backgroundEffect == nil && alphaOf(fallback.backgroundColor) > 0.99, @"tab bar fallback is opaque when Reduce Transparency is on");
        } else {
            check([fallback.backgroundEffect isKindOfClass:UIBlurEffect.class], @"tab bar fallback uses a system material blur");
            check(alphaOf(fallback.backgroundColor) > 0.2 && alphaOf(fallback.backgroundColor) < 0.8, @"tab bar fallback keeps a translucent dark fill");
        }
        check(alphaOf(fallback.shadowColor) > 0 && alphaOf(fallback.shadowColor) < 0.5, @"tab bar fallback has a subtle edge");
        check(opaque != nil && opaque.backgroundEffect == nil && alphaOf(opaque.backgroundColor) > 0.99, @"tab bar fallback has an explicit opaque branch for Reduce Transparency");
        CGFloat white = 1;
        [opaque.backgroundColor getWhite:&white alpha:NULL];
        check(white < 0.2, @"opaque tab bar fallback stays dark for contrast");
        UITabBar *bar = [[UITabBar alloc] initWithFrame:CGRectMake(0, 0, 390, 49)];
        bar.standardAppearance = fallback;
        bar.scrollEdgeAppearance = fallback;
        BOOL blurAccepted = [bar.standardAppearance.backgroundEffect isKindOfClass:UIBlurEffect.class] || bar.standardAppearance.backgroundEffect == nil;
        check(blurAccepted && alphaOf(bar.standardAppearance.backgroundColor) > 0.2 && [bar.scrollEdgeAppearance isKindOfClass:UITabBarAppearance.class],
              @"tab bar accepts the fallback appearance");
    }

    UIColor *green = [UIColor colorWithRed:0.12 green:0.73 blue:0.33 alpha:1];
    UIButtonConfiguration *prominent = SGRGlassButtonConfiguration(YES, green);
    UIButtonConfiguration *regular = SGRGlassButtonConfiguration(NO, nil);
    check(prominent != nil && regular != nil, @"glass button configurations are always returned");
    if (!expectedLiquid) {
        check([prominent.baseBackgroundColor isEqual:green], @"iOS 18 prominent button uses the supplied fallback fill");
        check([regular.baseBackgroundColor isEqual:SGRSolidGlassFill()], @"iOS 18 regular button uses SGRSolidGlassFill");
        check(prominent.cornerStyle == UIButtonConfigurationCornerStyleCapsule, @"iOS 18 button keeps the capsule shape");
        check(regular.cornerStyle == UIButtonConfigurationCornerStyleCapsule, @"iOS 18 regular button keeps the capsule shape");
    }

    // Shared pane factory: panes stay behind host content, support multiple panes and hide unused ones.
    UIView *host = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 200, 120)];
    UIView *content = [[UIView alloc] initWithFrame:host.bounds];
    [host addSubview:content];
    static char paneKey;
    UIVisualEffectView *single = SGGlassFor(host, &paneKey);
    check(single != nil && single.superview == host, @"SGGlassFor installs a pane in its host");
    check(host.subviews.firstObject == single && single.layer.zPosition < 0, @"SGGlassFor keeps its pane behind host content");
    check(SGGlassFor(host, &paneKey) == single, @"SGGlassFor returns the same pane for the same key");
    UIVisualEffectView *pane0 = SGGlassAt(host, 0);
    UIVisualEffectView *pane1 = SGGlassAt(host, 1);
    check(pane0 != nil && pane1 != nil && pane0 != pane1, @"SGGlassAt creates distinct indexed panes");
    SGHideGlassFrom(host, 1);
    check(pane0.hidden == NO && pane1.hidden == YES, @"SGHideGlassFrom hides panes past the count");

    // SGRGlassInside: first subview, behind the glyph, centered, 44x44, dark, non-interactive.
    UIView *control = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 48, 48)];
    UIView *glyph = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 48, 48)];
    [control addSubview:glyph];
    static char insideKey, capsuleKey;
    UIView *shape = SGRGlassInside(control, &insideKey, SGRGlassCircleSize);
    check(shape != nil && shape.superview == control, @"SGRGlassInside installs the shape in the control");
    check(control.subviews.firstObject == shape, @"SGRGlassInside puts the shape first, behind the glyph");
    check(shape.userInteractionEnabled == NO && shape.overrideUserInterfaceStyle == UIUserInterfaceStyleDark, @"SGRGlassInside shape is passive and dark");
    check(CGSizeEqualToSize(shape.bounds.size, CGSizeMake(44, 44)), @"SGRGlassInside shape is 44x44");
    check(CGPointEqualToPoint(shape.center, CGPointMake(24, 24)), @"SGRGlassInside shape is centered on the control");
    check(SGRGlassInside(control, &insideKey, SGRGlassCircleSize) == shape && control.subviews.firstObject == shape, @"SGRGlassInside is stable on repeated calls");
    check(glyph.superview == control && [control.subviews indexOfObject:glyph] > [control.subviews indexOfObject:shape], @"glyph stays above the shape");
    if (expectedLook == SGRGlassLookBlur) {
        check([shape isKindOfClass:UIVisualEffectView.class] && [((UIVisualEffectView *)shape).effect isKindOfClass:UIBlurEffect.class],
              @"iOS 18 circle shape uses a system material blur");
        check(shape.layer.cornerRadius == 22 && shape.clipsToBounds == YES, @"iOS 18 circle shape falls back to a layer corner radius");
    } else if (expectedLook == SGRGlassLookLiquid) {
        check([shape isKindOfClass:UIVisualEffectView.class] && glassClass != Nil && [((UIVisualEffectView *)shape).effect isKindOfClass:glassClass],
              @"iOS 26 circle shape uses UIGlassEffect");
    }

    UIView *capsule = SGRGlassCapsuleInside(control, &capsuleKey, CGSizeMake(80, 36), YES);
    check(capsule != nil && capsule.superview == control && control.subviews.firstObject == capsule, @"SGRGlassCapsuleInside installs a leading capsule");
    check(CGSizeEqualToSize(capsule.bounds.size, CGSizeMake(80, 36)) && CGPointEqualToPoint(capsule.center, CGPointMake(24, 24)), @"SGRGlassCapsuleInside keeps the requested size and center");
    UIView *film = nil;
    if ([capsule isKindOfClass:UIVisualEffectView.class]) {
        for (UIView *sub in ((UIVisualEffectView *)capsule).contentView.subviews) {
            if (sub.userInteractionEnabled == NO && alphaOf(sub.backgroundColor) > 0) film = sub;
        }
    } else {
        film = capsule;
    }
    check(film != nil, @"prominent capsule keeps its white film or solid highlight");
    if (film && film != capsule) {
        check(CGRectEqualToRect(film.frame, ((UIVisualEffectView *)capsule).contentView.bounds), @"prominent film fills the shape content");
        check(film.layer.cornerRadius == 18, @"prominent film carries the capsule corner radius");
    }
    if (expectedLook == SGRGlassLookBlur) {
        check(capsule.layer.cornerRadius == 18 && capsule.clipsToBounds == YES, @"iOS 18 capsule shape falls back to a layer corner radius");
    }

    // Extra component coverage: a sheet/menu-like host shares the same pane factory, and a zero-size
    // shape is hidden without removing the previously installed pane.
    UIView *sheet = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 390, 200)];
    UIVisualEffectView *sheetPane = SGGlassAt(sheet, 0);
    check(sheetPane != nil && sheetPane.superview == sheet && sheet.subviews.firstObject == sheetPane, @"sheet/menu host gets its own pane");
    static char emptyKey;
    UIView *empty = SGRGlassInside(control, &emptyKey, 0);
    check(empty != nil && empty.hidden == YES, @"zero-size glass shape hides instead of drawing");

    // Soft scroll edge: no-op below iOS 26; soft style on iOS 26 when the scroll view has a window.
    if (!SGLiquidGlassScrollEdgeAvailable()) {
        check(TRUE, @"soft scroll edge is not advertised on iOS 18/17");
    } else {
        UIWindow *window = [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, 390, 844)];
        UIViewController *root = [UIViewController new];
        window.rootViewController = root;
        [window makeKeyAndVisible];
        UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 0, 390, 844)];
        [root.view addSubview:scroll];
        [window layoutIfNeeded];
        if (scroll.window == nil) {
            skip(@"soft scroll edge runtime check: scroll view has no window in this CLI process");
        } else if (@available(iOS 26.0, *)) {
            SGSoftenScrollEdge(scroll);
            check(scroll.topEdgeEffect != nil && scroll.topEdgeEffect.style == UIScrollEdgeEffectStyle.softStyle,
                  @"soft scroll edge applies UIScrollEdgeEffectStyle.softStyle on iOS 26+");
        }
    }

    // Liquid Glass surface switches: read live at call time, default on, and fall back safely
    // when the master or a surface switch is off.
    NSArray<NSString *> *glassKeys = @[@"spotifyglass.appearance.liquidGlass", @"spotifyglass.appearance.glassSpotify",
                                       @"spotifyglass.appearance.glassTabBar", @"spotifyglass.appearance.glassNowPlaying",
                                       @"spotifyglass.appearance.glassPlaylist", @"spotifyglass.appearance.glassLyrics"];
    for (NSString *key in glassKeys) [store removeObjectForKey:key];
    check(SGLiquidGlassEnabled() == expectedLiquid, @"master Liquid Glass switch follows runtime availability and defaults on");
    check(SGLiquidGlassSpotifyEnabled() == expectedLiquid, @"Spotify glass switch defaults on");
    check(SGLiquidGlassTabBarEnabled() == expectedLiquid, @"glass tab bar switch defaults on");
    check(SGLiquidGlassNowPlayingEnabled() == expectedLiquid, @"glass now playing switch defaults on");
    check(SGLiquidGlassPlaylistEnabled() == expectedLiquid, @"glass playlist switch defaults on");
    check(SGLiquidGlassLyricsEnabled() == expectedLiquid, @"glass lyrics page switch defaults on");
    if (expectedLiquid) {
        [store setBool:NO forKey:glassKeys[1]];
        check(SGLiquidGlassEnabled() && !SGLiquidGlassSpotifyEnabled() && SGLiquidGlassTabBarEnabled() && SGLiquidGlassNowPlayingEnabled(),
              @"Spotify glass off keeps the other Liquid Glass surfaces on");
        [store setBool:YES forKey:glassKeys[1]];
        [store setBool:NO forKey:glassKeys[2]];
        check(!SGLiquidGlassTabBarEnabled() && SGLiquidGlassEnabled() && SGLiquidGlassNowPlayingEnabled(),
              @"glass tab bar off leaves the other Liquid Glass surfaces on");
        check(SGRGlassCurrentLook() == (SGRReduceTransparency() ? SGRGlassLookSolid : SGRGlassLookLiquid),
              @"glass tab bar off keeps Spotium's own Liquid Glass material");
        [store setBool:YES forKey:glassKeys[2]];
        [store setBool:NO forKey:glassKeys[3]];
        check(!SGLiquidGlassNowPlayingEnabled() && SGLiquidGlassEnabled() && SGLiquidGlassSpotifyEnabled(),
              @"glass now playing off leaves the other Liquid Glass surfaces on");
        [store setBool:YES forKey:glassKeys[3]];
        [store setBool:NO forKey:glassKeys[4]];
        check(!SGLiquidGlassPlaylistEnabled() && SGLiquidGlassEnabled() && SGLiquidGlassLyricsEnabled(),
              @"glass playlist off keeps the other Liquid Glass surfaces on");
        [store setBool:YES forKey:glassKeys[4]];
        [store setBool:NO forKey:glassKeys[5]];
        check(!SGLiquidGlassLyricsEnabled() && SGLiquidGlassEnabled() && SGLiquidGlassPlaylistEnabled(),
              @"glass lyrics page off keeps the other Liquid Glass surfaces on");
        [store setBool:YES forKey:glassKeys[5]];
        [store setBool:NO forKey:glassKeys[0]];
        check(!SGLiquidGlassEnabled() && !SGLiquidGlassSpotifyEnabled() && !SGLiquidGlassTabBarEnabled()
              && !SGLiquidGlassNowPlayingEnabled() && !SGLiquidGlassPlaylistEnabled() && !SGLiquidGlassLyricsEnabled(),
              @"master Liquid Glass off disables every surface switch at call time");
        check([SGGlassEffect() isKindOfClass:UIBlurEffect.class], @"master off falls back to the dark blur for Spotium glass panes");
        check(SGGlassTintedEffect(tint) == nil, @"master off removes tinted Liquid Glass");
        check(SGRGlassCurrentLook() == (SGRReduceTransparency() ? SGRGlassLookSolid : SGRGlassLookBlur),
              @"master off falls back to blur or solid according to Reduce Transparency");
        if (!SGRReduceTransparency()) {
            check(SGRTabBarFallbackAppearance() != nil, @"master off gives the custom tab bar its dark fallback appearance");
            UIButtonConfiguration *masterOffProminent = SGRGlassButtonConfiguration(YES, green);
            check([masterOffProminent.baseBackgroundColor isEqual:green], @"master off returns the fallback prominent glass button configuration");
        }
        [store removeObjectForKey:glassKeys[0]];
        check(SGLiquidGlassEnabled() && SGLiquidGlassSpotifyEnabled() && SGLiquidGlassTabBarEnabled()
              && SGLiquidGlassNowPlayingEnabled() && SGLiquidGlassPlaylistEnabled() && SGLiquidGlassLyricsEnabled(),
              @"clearing Liquid Glass overrides restores the safe defaults");
    }
    for (NSString *key in glassKeys) [store removeObjectForKey:key];
}

int main(int argc, char **argv) {
    @autoreleasepool {
        NSOperatingSystemVersion os = NSProcessInfo.processInfo.operatingSystemVersion;
        BOOL nativeMode = argc > 1 && strcmp(argv[1], "native") == 0;
        printf("compat simulator: iOS %ld.%ld.%ld (%s)\n", (long)os.majorVersion, (long)os.minorVersion, (long)os.patchVersion,
               nativeMode ? "native" : "redesign");
        check(SGDesignedForIPadOnMacFromFlags(NO, NO) == NO, @"simulator is not an iOS app on Mac");
        check(SGDesignedForIPadOnMacFromFlags(NO, YES) == YES, @"iPad app on Mac process flags are detected");
        check(SGDesignedForIPadOnMacFromFlags(YES, YES) == NO, @"Mac Catalyst is excluded from Designed for iPad on Mac");
        check(SGDesignedForIPadOnMac() == NO, @"iOS simulator reports not Designed for iPad on Mac");
        runMode(os, nativeMode);
        printf("compat simulator: %d checks, %d failed, %d skipped\n", checks, failures, skips);
        return failures ? 1 : 0;
    }
}
