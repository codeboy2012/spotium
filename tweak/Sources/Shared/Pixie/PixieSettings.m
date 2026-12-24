// The Pixie row on Spotium's Mod Settings page. The row lives in App/ModSettings.x and opens the
// engine's own settings controller (Pixie Download Manager > Offline Backup, Export, Lyrics,
// Troubleshooting, About) through SGPixieCreateDownloadsSettings(), which resolves the factory
// symbol only from the mapped SpotifyAudioProbe.dylib image (PixieDownloads.m), so the UI and the
// download operations use the same engine state and only one place names the symbol. Without the
// engine the page explains how a build gets it.
#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import "PixieDownloads.h"

UIViewController *SGPixieSettingsPage(void) {
    UIViewController *engine = SGPixieCreateDownloadsSettings();
    if (engine) return engine;
    NSString *intro = SGPixieLoaded()
        ? @"The Pixie engine is loaded, but its settings page could not be created."
        : @"This build does not contain the Pixie download engine. scripts/pipeline.sh adds Pixie 1.5 by default; build from the Spotium repository to include it.";
    SGModSection *section = SGSection(nil, @[
        SGLinkRow(@"Build instructions", @"scripts/pipeline.sh includes Pixie by default", @"https://spotium.dpdns.org/"),
    ]);
    return [[SGModPage alloc] initWithTitle:@"Pixie Download Manager" intro:intro sections:@[section] footer:nil];
}

NSString *SGPixieRowSummary(void) {
    return SGPixieLoaded() ? @"Downloads, export & offline lyrics" : @"Not loaded in this build";
}
