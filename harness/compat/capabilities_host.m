// Host (Foundation-only) tests for Core/SGCapabilities.h and the Settings migration in Core/SGUIMode.m.
// These check pure helpers and preference handling; they do not prove runtime UIKit/Swift behaviour.
// harness/compat/run_sim.sh runs the real sources on iOS 17/18/26 simulators.
#import <Foundation/Foundation.h>
#import "Core/SGCapabilities.h"
#import "Core/SGPrefs.h"
#import "Core/SGUIMode.h"

static int checks, failures;

static void check(BOOL condition, NSString *label) {
    checks++;
    if (!condition) {
        failures++;
        printf("FAIL %s\n", label.UTF8String);
    } else {
        printf("ok   %s\n", label.UTF8String);
    }
}

@interface SGFakeGlass : NSObject
+ (id)effectWithStyle:(NSInteger)style;
@end
@implementation SGFakeGlass
+ (id)effectWithStyle:(NSInteger)style { return nil; }
@end

@interface SGFakeGlassNoTint : NSObject
+ (id)effectWithStyle:(NSInteger)style;
@end
@implementation SGFakeGlassNoTint
+ (id)effectWithStyle:(NSInteger)style { return nil; }
@end

@interface SGFakeTintedGlass : NSObject
+ (id)effectWithStyle:(NSInteger)style;
- (void)setTintColor:(id)color;
@end
@implementation SGFakeTintedGlass
+ (id)effectWithStyle:(NSInteger)style { return nil; }
- (void)setTintColor:(id)color {}
@end

@interface SGFakeScrollView : NSObject
- (id)topEdgeEffect;
@end
@implementation SGFakeScrollView
- (id)topEdgeEffect { return nil; }
@end

@interface SGFakeScrollViewNoTop : NSObject
@end
@implementation SGFakeScrollViewNoTop
@end

@interface SGFakeEdgeStyle : NSObject
+ (id)softStyle;
@end
@implementation SGFakeEdgeStyle
+ (id)softStyle { return nil; }
@end

@interface SGFakeEdgeStyleNoSoft : NSObject
@end
@implementation SGFakeEdgeStyleNoSoft
@end

static void testCapabilityDetection(void) {
    check(SGGlassEffectClassAvailable(Nil) == NO, @"nil class has no glass effect");
    check(SGGlassEffectClassAvailable(NSClassFromString(@"NSString")) == NO, @"unrelated class has no glass effect");
    check(SGGlassEffectClassAvailable([SGFakeGlass class]) == YES, @"fake class with +effectWithStyle: is detected");
    check(SGGlassTintedEffectClassAvailable([SGFakeGlass class]) == NO, @"class without -setTintColor: is not tinted");
    check(SGGlassTintedEffectClassAvailable([SGFakeTintedGlass class]) == YES, @"class with +effectWithStyle: and -setTintColor: is tinted");
    check(SGGlassEffectClassAvailable([SGFakeTintedGlass class]) == YES, @"tinted class also passes base glass check");
    check(SGLiquidGlassAvailable() == NO, @"host has no UIGlassEffect class");
    check(SGTintedLiquidGlassAvailable() == NO, @"host has no tinted UIGlassEffect class");

    check(SGScrollEdgeEffectClassAvailable([SGFakeScrollView class], [SGFakeEdgeStyle class]) == YES,
          @"fake scroll view + style with both selectors is detected");
    check(SGScrollEdgeEffectClassAvailable([SGFakeScrollViewNoTop class], [SGFakeEdgeStyle class]) == NO,
          @"scroll view without topEdgeEffect is rejected");
    check(SGScrollEdgeEffectClassAvailable([SGFakeScrollView class], [SGFakeEdgeStyleNoSoft class]) == NO,
          @"style without +softStyle is rejected");
    check(SGScrollEdgeEffectClassAvailable([SGFakeScrollView class], Nil) == NO,
          @"nil style class is rejected");
    check(SGLiquidGlassScrollEdgeAvailable() == NO, @"host has no UIScrollEdgeEffectStyle");
}

static void testMaterialSelection(void) {
    check(SGGlassMaterialFor(YES, NO) == SGGlassMaterialLiquid, @"liquid glass when available and transparency is on");
    check(SGGlassMaterialFor(NO, NO) == SGGlassMaterialBlur, @"system material blur without liquid glass");
    check(SGGlassMaterialFor(YES, YES) == SGGlassMaterialSolid, @"reduce transparency selects solid");
    check(SGGlassMaterialFor(NO, YES) == SGGlassMaterialSolid, @"reduce transparency selects solid without liquid glass too");
}

static void testMacCompatibilityDetection(void) {
    check(SGDesignedForIPadOnMacFromFlags(NO, NO) == NO, @"iPhone/iPad app is not an iOS app on Mac");
    check(SGDesignedForIPadOnMacFromFlags(NO, YES) == YES, @"iPad app in the Mac compatibility environment is detected");
    check(SGDesignedForIPadOnMacFromFlags(YES, YES) == NO, @"Mac Catalyst is not treated as Designed for iPad on Mac");
    check(SGDesignedForIPadOnMacFromFlags(YES, NO) == NO, @"Mac Catalyst off Mac is not Designed for iPad on Mac");
    check(SGDesignedForIPadOnMac() == NO, @"the macOS host is not itself an iOS app on Mac");
}

static void testRedesignFloor(void) {
    NSOperatingSystemVersion v16 = {16, 1, 0}, v17 = {17, 5, 0};
    NSOperatingSystemVersion v18 = {18, 0, 0}, v186 = {18, 6, 0};
    NSOperatingSystemVersion v26 = {26, 0, 0}, v27 = {27, 0, 0};
    check(SGRedesignSupportedOnVersion(v16) == NO, @"iOS 16.1 does not support the redesign");
    check(SGRedesignSupportedOnVersion(v17) == NO, @"iOS 17.5 does not support the redesign");
    check(SGRedesignSupportedOnVersion(v18) == YES, @"iOS 18.0 supports the redesign");
    check(SGRedesignSupportedOnVersion(v186) == YES, @"iOS 18.6 supports the redesign");
    check(SGRedesignSupportedOnVersion(v26) == YES, @"iOS 26.0 supports the redesign");
    check(SGRedesignSupportedOnVersion(v27) == YES, @"iOS 27.0 supports the redesign");
    check(SGRedesignAvailable() == YES, @"macOS host evaluates the iOS 18 availability gate as available");
    check([SGKeyRedesign isEqualToString:@"spotifyglass.redesign"], @"redesign switch key is unchanged");
    check([SGKeyRedesignUntested isEqualToString:@"spotifyglass.redesign.untested"], @"legacy acknowledgement key is spotifyglass.redesign.untested");
}

static void resetDefaults(NSUserDefaults *store) {
    for (NSString *key in @[SGKeyRedesign, SGKeyRedesignUntested, @"spotifyglass.test.unrelated", SGKeyStock]) {
        [store removeObjectForKey:key];
    }
}

static void testSettingsMigration(void) {
    NSUserDefaults *store = NSUserDefaults.standardUserDefaults;
    resetDefaults(store);

    // Upgrade from the previous beta: stored redesign plus the obsolete "untested" acknowledgement.
    [store setBool:YES forKey:SGKeyRedesign];
    [store setBool:YES forKey:SGKeyRedesignUntested];
    [store setObject:@"kept" forKey:@"spotifyglass.test.unrelated"];
    check(SGRedesignedUIStored() == YES, @"stored redesign stays on after cleaning the legacy acknowledgement");
    check([store boolForKey:SGKeyRedesign] == YES, @"stored redesign switch is preserved");
    check([store objectForKey:SGKeyRedesignUntested] == nil, @"obsolete redesign.untested key is removed");
    check([[store objectForKey:@"spotifyglass.test.unrelated"] isEqualToString:@"kept"], @"unrelated preference is preserved");

    // A native-look user keeps their switch off and still loses only the obsolete key.
    resetDefaults(store);
    [store setBool:NO forKey:SGKeyRedesign];
    [store setBool:YES forKey:SGKeyRedesignUntested];
    [store setObject:@YES forKey:@"spotifyglass.test.unrelated"];
    check(SGRedesignedUIStored() == NO, @"stored off switch remains off");
    check([store objectForKey:SGKeyRedesign] != nil && [store boolForKey:SGKeyRedesign] == NO, @"explicit off switch is preserved");
    check([store objectForKey:SGKeyRedesignUntested] == nil, @"obsolete key is removed when the redesign is off");
    check([[store objectForKey:@"spotifyglass.test.unrelated"] boolValue] == YES, @"unrelated false-like preference is preserved");

    // Fresh install: no switch means native.
    resetDefaults(store);
    [store setBool:YES forKey:SGKeyRedesignUntested];
    check(SGRedesignedUIStored() == NO, @"fresh install defaults to the native look");
    check([store objectForKey:SGKeyRedesignUntested] == nil, @"obsolete key is removed on a fresh defaults store");
    check([store objectForKey:SGKeyRedesign] == nil, @"migration does not invent a redesign switch");

    // After the core reset sweep (which removes feature keys and sets SGKeyStock), an unset
    // redesign switch stays off even though its normal fallback is also off.
    resetDefaults(store);
    [store setBool:YES forKey:SGKeyStock];
    check(SGRedesignedUIStored() == NO, @"stock reset keeps an unset redesign switch off");
    resetDefaults(store);
}

int main(void) {
    @autoreleasepool {
        testCapabilityDetection();
        testMaterialSelection();
        testMacCompatibilityDetection();
        testRedesignFloor();
        testSettingsMigration();
        printf("compat host: %d checks, %d failed\n", checks, failures);
        return failures ? 1 : 0;
    }
}
