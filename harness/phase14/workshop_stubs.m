// Workshop page stand-ins for the Phase 14 harness only: pages owned by other layers are simple
// real SGModPages here, and the audio effects preset engine is a tiny fixed list. The Workshop
// catalogue, adapters, preset engine and pages are the shipped sources.
#import <UIKit/UIKit.h>
#import "Settings/SGModPage.h"
#import "App/About/About.h"
#import "App/ShaderPages.h"
#import "Shared/AudioEffects/AudioEffectsPage.h"

static UIViewController *phase14StubPage(NSString *title) {
    SGModPage *page = [[SGModPage alloc] initWithTitle:title intro:nil sections:@[] footer:nil];
    page.look = YES;
    return page;
}
UIViewController *SGProblemReportsPage(void) { return phase14StubPage(@"Problem reports"); }
NSString *SGShaderSummary(void) { return @"Prism"; }
UIViewController *SGShaderSettingsPage(void) { return phase14StubPage(@"Shaders"); }
UIViewController *SGDSPPresetsPage(void) { return phase14StubPage(@"Presets"); }
NSString *SGDSPSummary(void) { return @"Off"; }
NSArray<NSString *> *SGDSPBuiltInPresetNames(void) { return @[@"Bass boost", @"Concert hall"]; }
NSString *SGDSPBuiltInPresetDetail(NSInteger index) { return index >= 0 && index < 2 ? @"Built-in audio preset" : nil; }
NSArray<NSString *> *SGDSPUserPresetNames(void) { return @[]; }
void SGDSPLoadBuiltInPreset(NSInteger index) { NSLog(@"[harness] load built-in audio preset %ld", (long)index); }
BOOL SGDSPLoadUserPreset(NSString *name) { (void)name; return YES; }
NSDictionary<NSString *, id> *SGDSPValuesSnapshot(void) { return @{}; }
void SGDSPRestoreValues(NSDictionary<NSString *, id> *values) { (void)values; }
