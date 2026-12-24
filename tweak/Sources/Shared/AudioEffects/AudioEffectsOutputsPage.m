// Per-output audio presets (Phase 7; feature CH-MP-06, partial): the "Preset per output" page the
// Audio effects page opens. Built from SGModPage's rows, so it looks the same under either look.
#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import "Settings/SGPageStyle.h"
#import "AudioEffects.h"
#import "AudioEffectsPresets.h"
#import "AudioEffectsPage.h"
#import "AudioEffectsOutputs.h"

static void chooseAndClose(NSString *uid, NSString *name, NSString *preset) {
    SGDSPChooseOutputPreset(uid, name, preset);
    [SGTopController().navigationController popViewControllerAnimated:YES];
}

static UIViewController *pickerPage(NSString *uid, NSString *name) {
    NSString *current = SGDSPOutputPresetForUID(uid) ?: @"";
    NSMutableArray<SGModSection *> *sections = [NSMutableArray array];
    [sections addObject:SGSection(nil, @[
        SGActionRow(@"Off", current.length ? @"No preset for this output" : @"Current", ^{ chooseAndClose(uid, name, nil); }),
    ])];

    NSArray<NSString *> *builtIn = SGDSPBuiltInPresetNames();
    NSMutableArray<SGModRow *> *rows = [NSMutableArray array];
    for (NSUInteger i = 0; i < builtIn.count; i++) {
        NSString *preset = builtIn[i];
        BOOL selected = [preset isEqualToString:current];
        SGModRow *row = SGActionRow(preset, selected ? @"Current" : SGDSPBuiltInPresetDetail((NSInteger)i), ^{ chooseAndClose(uid, name, preset); });
        [rows addObject:row];
    }
    if (rows.count) [sections addObject:SGSection(@"Built-in", rows)];

    NSMutableArray<SGModRow *> *userRows = [NSMutableArray array];
    for (NSString *preset in SGDSPUserPresetNames()) {
        BOOL selected = [preset isEqualToString:current];
        SGModRow *row = SGActionRow(preset, selected ? @"Current" : @"Your preset", ^{ chooseAndClose(uid, name, preset); });
        [userRows addObject:row];
    }
    if (!userRows.count) [userRows addObject:SGStatRow(@"No saved presets", ^NSString *{ return @""; })];
    [sections addObject:SGSection(@"Yours", userRows)];

    NSString *title = name.length ? name : @"Output";
    return [[SGModPage alloc] initWithTitle:title
                                      intro:@"For this output only, while Audio effects are on. Choosing a preset turns Audio effects on; Off puts back the settings you had before."
                                   sections:sections footer:nil];
}

static void confirmReset(UIViewController *page) {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Reset all outputs?"
                                                                  message:@"Every output forgets its preset. The settings you had before a preset took over come back."
                                                           preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"Reset" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *action) {
        SGDSPResetAllOutputPresets();
        if ([page isKindOfClass:UITableViewController.class]) [((UITableViewController *)page).tableView reloadData];
    }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    [SGTopController() presentViewController:alert animated:YES completion:nil];
}

UIViewController *SGDSPOutputPresetsPage(void) {
    NSMutableArray<SGModSection *> *sections = [NSMutableArray array];
    NSString *uid = SGAutoEqOutputUID(), *name = SGAutoEqOutputName();
    if (uid.length) {
        NSString *output = name.length ? name : uid;
        SGModRow *preset = SGPageRow(@"Preset", ^UIViewController *{ return pickerPage(SGAutoEqOutputUID(), SGAutoEqOutputName()); });
        preset.value = ^NSString *{ return SGDSPOutputPresetForUID(SGAutoEqOutputUID()) ?: @"Off"; };
        [sections addObject:SGNotedSection(@"This output", @[
            SGStatRow(@"Output", ^NSString *{ return output; }),
            preset,
        ], @"For this output only, while Audio effects are on. AirPods, CarPlay and a speaker each keep their own.")];
    } else {
        [sections addObject:SGNotedSection(@"This output", @[
            SGStatRow(@"Output", ^NSString *{ return @"No audio output yet"; }),
        ], @"Audio outputs are read when Spotify starts playing.")];
    }

    NSMutableArray<SGModRow *> *rows = [NSMutableArray array];
    for (NSDictionary<NSString *, NSString *> *entry in SGDSPRememberedOutputPresets()) {
        NSString *entryUID = entry[@"uid"], *entryName = entry[@"name"], *entryPreset = entry[@"preset"];
        SGModRow *row = SGPageRow(entryName, ^UIViewController *{ return pickerPage(entryUID, entryName); });
        row.value = ^NSString *{ return entryPreset; };
        [rows addObject:row];
    }
    if (!rows.count) rows = [@[SGStatRow(@"No outputs remembered", ^NSString *{ return @""; })] mutableCopy];
    [sections addObject:SGSection(@"Outputs with a preset", rows)];

    SGModRow *reset = SGActionRow(@"Reset all outputs", nil, nil);
    reset.color = SGRed();
    [sections addObject:SGSection(nil, @[reset])];

    SGModPage *page = [[SGModPage alloc] initWithTitle:@"Preset per output" intro:nil sections:sections footer:nil];
    reset.action = ^{ confirmReset(page); };
    return page;
}
