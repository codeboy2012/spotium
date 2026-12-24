#import "App/WorkshopPages.h"
#import "Core/SGCore.h"
#import "Settings/SGModPage.h"
#import "Settings/SGLook.h"
#import "Shared/LockScreenLyrics/LockScreenLyrics.h"
#import "Shared/Localization/SGLocalization.h"
#import "Shared/Workshop/SGWorkshopCatalog.h"
#import "Shared/Workshop/SGWorkshopPreset.h"
#import "Shared/Shader/SGShaderCatalog.h"
#import "Shared/Shader/SGShaderTypes.h"
#import "Shared/AudioEffects/AudioEffectsPage.h"
#import "Shared/Diagnostics/SGProblemReportStore.h"
#import "App/ShaderPages.h"
#import "Redesigned/Lyrics/LyricsText.h"
#import "Redesigned/Navbar/Navbar.h"

static UIViewController *sgWorkshopTopViewController(void) {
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

static void sgWorkshopAlert(NSString *title, NSString *message) {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIViewController *top = sgWorkshopTopViewController();
        if (!top) return;
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:title message:message
                                                                preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:SGLocalized(@"workshop.ok") style:UIAlertActionStyleDefault handler:nil]];
        [top presentViewController:alert animated:YES completion:nil];
    });
}

static NSString *sgWorkshopCategoryTitle(NSString *type) {
    if ([type isEqualToString:@"shaders"]) return SGLocalized(@"workshop.shaders_title");
    if ([type isEqualToString:@"lyrics-shaders"]) return SGLocalized(@"workshop.lyrics_title");
    if ([type isEqualToString:@"tab-bar-styles"]) return SGLocalized(@"workshop.tabbar_title");
    if ([type isEqualToString:@"lock-screen-styles"]) return SGLocalized(@"workshop.lockscreen_title");
    if ([type isEqualToString:@"presets"]) return SGLocalized(@"workshop.presets_title");
    if ([type isEqualToString:@"audio-presets"]) return SGLocalized(@"workshop.audio_title");
    return SGLocalized(@"workshop.title");
}

static NSString *sgWorkshopCategorySubtitle(NSString *type) {
    if ([type isEqualToString:@"shaders"]) return SGLocalized(@"workshop.shaders_subtitle");
    if ([type isEqualToString:@"lyrics-shaders"]) return SGLocalized(@"workshop.lyrics_subtitle");
    if ([type isEqualToString:@"tab-bar-styles"]) return SGLocalized(@"workshop.tabbar_subtitle");
    if ([type isEqualToString:@"lock-screen-styles"]) return SGLocalized(@"workshop.lockscreen_subtitle");
    if ([type isEqualToString:@"presets"]) return SGLocalized(@"workshop.presets_subtitle");
    if ([type isEqualToString:@"audio-presets"]) return SGLocalized(@"workshop.audio_subtitle");
    return @"";
}

static NSString *sgWorkshopCategoryNote(NSString *type) {
    if ([type isEqualToString:@"shaders"]) return SGLocalized(@"workshop.shaders_note");
    if ([type isEqualToString:@"lyrics-shaders"]) return SGLocalized(@"workshop.lyrics_note");
    if ([type isEqualToString:@"tab-bar-styles"]) return SGLocalized(@"workshop.tabbar_note");
    if ([type isEqualToString:@"lock-screen-styles"]) return SGLocalized(@"workshop.lockscreen_note");
    if ([type isEqualToString:@"presets"]) return SGLocalized(@"workshop.presets_note");
    if ([type isEqualToString:@"audio-presets"]) return SGLocalized(@"workshop.audio_note");
    return @"";
}

static NSString *sgWorkshopCategorySymbol(NSString *type) {
    if ([type isEqualToString:@"shaders"]) return @"sparkles";
    if ([type isEqualToString:@"lyrics-shaders"]) return @"textformat";
    if ([type isEqualToString:@"tab-bar-styles"]) return @"dock.rectangle";
    if ([type isEqualToString:@"lock-screen-styles"]) return @"lock";
    if ([type isEqualToString:@"presets"]) return @"square.stack.3d.up";
    if ([type isEqualToString:@"audio-presets"]) return @"slider.vertical.3";
    return @"square.grid.2x2";
}

static void sgWorkshopAfterApply(NSString *type) {
    SGWorkshopCatalog *catalog = SGWorkshopCatalog.sharedCatalog;
    [catalog reload];
    if ([type isEqualToString:@"lyrics-shaders"] || [type isEqualToString:@"presets"]) {
        [[NSNotificationCenter defaultCenter] postNotificationName:SGRLyricsTextDidChangeNotification object:nil];
    }
    if ([type isEqualToString:@"tab-bar-styles"] || [type isEqualToString:@"presets"]) {
        SGRRefreshTabBar();
    }
}

static NSString *sgWorkshopSubtitleForContent(SGWorkshopContent *content) {
    if (!content.isUsable) {
        return content.validationMessage.length ? content.validationMessage
            : SGLocalized(content.validationStatus == SGWorkshopValidationStatusIncompatible
                          ? @"workshop.incompatible" : @"workshop.invalid");
    }
    NSMutableArray<NSString *> *parts = [NSMutableArray array];
    if (content.summary.length) [parts addObject:content.summary];
    if (content.author.length) [parts addObject:content.author];
    if (content.license.length) [parts addObject:content.license];
    return [parts componentsJoinedByString:@" · "];
}

static NSArray<SGModSection *> *sgWorkshopCategorySections(NSString *type, SGModPage *page);

static void sgWorkshopPromptSavePreset(SGModPage *page) {
    UIViewController *top = sgWorkshopTopViewController();
    if (!top) return;
    __weak SGModPage *weakPage = page;
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:SGLocalized(@"workshop.presets_name_prompt")
                                                                   message:nil preferredStyle:UIAlertControllerStyleAlert];
    [alert addTextFieldWithConfigurationHandler:^(UITextField *field) {
        field.placeholder = SGLocalized(@"workshop.presets_name_placeholder");
        field.clearButtonMode = UITextFieldViewModeWhileEditing;
    }];
    [alert addAction:[UIAlertAction actionWithTitle:SGLocalized(@"workshop.cancel") style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:SGLocalized(@"workshop.presets_save_action") style:UIAlertActionStyleDefault
                                            handler:^(__unused UIAlertAction *action) {
        NSString *name = alert.textFields.firstObject.text ?: @"";
        SGWorkshopCatalog *catalog = SGWorkshopCatalog.sharedCatalog;
        NSError *error = nil;
        if (![catalog saveLocalPresetWithName:name payload:SGWorkshopPresetCurrentPayload() error:&error]) {
            sgWorkshopAlert(SGLocalized(@"workshop.presets_save_failed_title"),
                            error.localizedDescription ?: SGLocalized(@"workshop.invalid"));
            return;
        }
        [catalog reload];
        SGModPage *strong = weakPage;
        if (strong) [strong replaceSections:sgWorkshopCategorySections(@"presets", strong)];
        sgWorkshopAlert(SGLocalized(@"workshop.presets_saved_title"), SGLocalized(@"workshop.presets_saved_message"));
    }]];
    [top presentViewController:alert animated:YES completion:nil];
}

static NSArray<SGModSection *> *sgWorkshopCategorySections(NSString *type, SGModPage *page) {
    SGWorkshopCatalog *catalog = SGWorkshopCatalog.sharedCatalog;
    NSMutableArray<SGModSection *> *sections = [NSMutableArray array];
    __weak SGModPage *weakPage = page;

    if ([type isEqualToString:@"shaders"]) {
        SGModRow *enabled = SGOptionRow(SGLocalized(@"workshop.shader_enabled"),
                                        SGLocalized(@"workshop.shader_enabled_subtitle"), SGKeyShaderEnabled);
        enabled.noRestart = YES; // SGShaderCatalog setEnabled: applies live through its notification.
        enabled.changed = ^(BOOL on) { [SGShaderCatalog.sharedCatalog setEnabled:on]; };
        SGModRow *open = SGPageRow(SGLocalized(@"workshop.open_shader_settings"), ^UIViewController *{
            return SGShaderSettingsPage();
        });
        open.subtitle = SGLocalized(@"workshop.open_shader_settings_subtitle");
        open.value = ^NSString *{ return SGShaderSummary(); };
        [sections addObject:SGNotedSection(nil, @[enabled, SGWithSymbol(open, @"photo.on.rectangle.angled")],
                                           SGLocalized(@"workshop.shaders_note"))];
    }

    NSArray<SGWorkshopContent *> *items = [catalog contentsForTypeIdentifier:type];
    NSMutableArray<SGModRow *> *itemRows = [NSMutableArray arrayWithCapacity:items.count];
    for (SGWorkshopContent *content in items) {
        NSString *subtitle = sgWorkshopSubtitleForContent(content);
        SGModRow *row = SGStatActionRow(content.name, subtitle, ^NSString *{
            if (!content.isUsable) {
                return SGLocalized(content.validationStatus == SGWorkshopValidationStatusIncompatible
                                   ? @"workshop.incompatible" : @"workshop.invalid");
            }
            SGWorkshopContent *selected = [SGWorkshopCatalog.sharedCatalog selectedContentForTypeIdentifier:type];
            if ([selected.stableIdentifier isEqualToString:content.stableIdentifier]) {
                return SGLocalized(@"workshop.selected");
            }
            return @"";
        }, ^{
            NSError *error = nil;
            SGWorkshopCatalog *strongCatalog = SGWorkshopCatalog.sharedCatalog;
            if (![strongCatalog selectContent:content error:&error]) {
                sgWorkshopAlert(SGLocalized(@"workshop.selection_failed_title"),
                                error.localizedDescription ?: SGLocalized(@"workshop.invalid"));
                return;
            }
            if (content.requiresRestart) SGLookNoteRestartNeededFor(SGKeyLockScreenLyrics);
            sgWorkshopAfterApply(type);
            SGModPage *strong = weakPage;
            if (strong) [strong replaceSections:sgWorkshopCategorySections(type, strong)];
        });
        row = SGWithSymbol(row, sgWorkshopCategorySymbol(type));
        [itemRows addObject:row];
    }
    if (itemRows.count == 0) {
        [itemRows addObject:SGStatRow(SGLocalized(@"workshop.no_items"), ^NSString *{ return @""; })];
    }
    [sections addObject:SGSection(SGLocalized(@"workshop.items_section"), itemRows)];

    if ([type isEqualToString:@"presets"]) {
        SGModRow *save = SGActionRow(SGLocalized(@"workshop.presets_save"),
                                     SGLocalized(@"workshop.presets_save_subtitle"), ^{
            SGModPage *strong = weakPage;
            if (strong) sgWorkshopPromptSavePreset(strong);
        });
        [sections addObject:SGSection(nil, @[SGWithSymbol(save, @"plus.circle")])];
    }
    if ([type isEqualToString:@"audio-presets"]) {
        SGModRow *audio = SGPageRow(SGLocalized(@"workshop.audio_settings_row"), ^UIViewController *{
            return SGDSPPresetsPage();
        });
        audio.subtitle = SGLocalized(@"workshop.audio_settings_subtitle");
        audio.value = ^NSString *{ return SGDSPSummary(); };
        [sections addObject:SGSection(nil, @[SGWithSymbol(audio, @"slider.vertical.3")])];
    }
    return sections;
}

static UIViewController *sgWorkshopCategoryPage(NSString *type) {
    SGWorkshopCatalog *catalog = SGWorkshopCatalog.sharedCatalog;
    [catalog reload];
    SGModPage *page = [[SGModPage alloc] initWithTitle:sgWorkshopCategoryTitle(type)
                                                 intro:sgWorkshopCategorySubtitle(type)
                                              sections:@[] footer:sgWorkshopCategoryNote(type)];
    page.look = YES;
    [page replaceSections:sgWorkshopCategorySections(type, page)];
    return page;
}

static NSArray<SGModSection *> *sgWorkshopRootSections(SGModPage *page) {
    SGWorkshopCatalog *catalog = SGWorkshopCatalog.sharedCatalog;
    __weak SGModPage *weakPage = page;
    NSArray<NSString *> *types = @[@"shaders", @"lyrics-shaders", @"tab-bar-styles",
                                   @"lock-screen-styles", @"presets", @"audio-presets"];
    NSMutableArray<SGModRow *> *categoryRows = [NSMutableArray arrayWithCapacity:types.count];
    for (NSString *type in types) {
        SGModRow *row = SGPageRow(sgWorkshopCategoryTitle(type), ^UIViewController *{
            return sgWorkshopCategoryPage(type);
        });
        row.subtitle = sgWorkshopCategorySubtitle(type);
        row.value = ^NSString *{
            SGWorkshopCatalog *current = SGWorkshopCatalog.sharedCatalog;
            SGWorkshopContent *selected = [current selectedContentForTypeIdentifier:type];
            if (selected) return selected.name;
            NSUInteger usable = 0;
            for (SGWorkshopContent *item in [current contentsForTypeIdentifier:type]) if (item.isUsable) usable++;
            return SGLocalizedFormat(@"workshop.items_fmt", (unsigned long)usable);
        };
        [categoryRows addObject:SGWithSymbol(row, sgWorkshopCategorySymbol(type))];
    }
    NSMutableArray<SGModSection *> *sections = [NSMutableArray array];
    [sections addObject:SGSection(SGLocalized(@"workshop.content_section"), categoryRows)];

    SGModRow *reload = SGActionRow(SGLocalized(@"workshop.reload"), SGLocalized(@"workshop.reload_subtitle"), ^{
        SGWorkshopCatalog *current = SGWorkshopCatalog.sharedCatalog;
        [current reload];
        SGModPage *strong = weakPage;
        if (strong) [strong replaceSections:sgWorkshopRootSections(strong)];
    });
    SGModRow *reports = SGPageRow(SGLocalized(@"problem.reports"), ^UIViewController *{
        return SGProblemReportsPage();
    });
    reports.subtitle = SGLocalized(@"workshop.diagnostics_subtitle");
    SGModRow *folder = SGStatRow(SGLocalized(@"workshop.folder"), ^NSString *{
        return SGWorkshopCatalog.sharedCatalog.directory.path ?: @"";
    });
    SGModRow *counts = SGStatRow(SGLocalized(@"workshop.items_section"), ^NSString *{
        NSUInteger usable = 0, total = 0;
        for (SGWorkshopContent *item in SGWorkshopCatalog.sharedCatalog.contents) {
            total++;
            if (item.isUsable) usable++;
        }
        return [NSString stringWithFormat:@"%lu/%lu", (unsigned long)usable, (unsigned long)total];
    });
    [sections addObject:SGSection(SGLocalized(@"workshop.status_section"), @[
        SGWithSymbol(reload, @"arrow.clockwise"),
        SGWithSymbol(reports, @"exclamationmark.bubble"),
        SGWithSymbol(folder, @"folder"),
        SGWithSymbol(counts, @"square.grid.2x2"),
    ])];

    NSArray<NSDictionary *> *issues = catalog.loadIssues;
    if (issues.count) {
        NSMutableArray<SGModRow *> *issueRows = [NSMutableArray array];
        NSUInteger shown = MIN(issues.count, (NSUInteger)8);
        for (NSUInteger i = 0; i < shown; i++) {
            NSDictionary *issue = issues[i];
            NSString *file = issue[@"file"] ?: @"";
            NSString *message = issue[@"message"] ?: @"";
            NSString *path = issue[@"path"] ?: @"";
            SGModRow *row = SGWarningRow(file, message, ^{
                sgWorkshopAlert(file, [NSString stringWithFormat:@"%@\n%@", message, path]);
            });
            [issueRows addObject:row];
        }
        if (issues.count > shown) {
            [issueRows addObject:SGStatRow(SGLocalizedFormat(@"workshop.issues_more_fmt", (unsigned long)(issues.count - shown)),
                                           ^NSString *{ return @""; })];
        }
        [sections addObject:SGSection(SGLocalized(@"workshop.issues_title"), issueRows)];
    }
    return sections;
}

NSString *SGWorkshopSummary(void) {
    SGWorkshopCatalog *catalog = SGWorkshopCatalog.sharedCatalog;
    NSUInteger usable = 0;
    for (SGWorkshopContent *item in catalog.contents) if (item.isUsable) usable++;
    return SGLocalizedFormat(@"workshop.available_fmt", (unsigned long)usable);
}

UIViewController *SGWorkshopPage(void) {
    SGWorkshopCatalog *catalog = SGWorkshopCatalog.sharedCatalog;
    [catalog reload];
    SGModPage *page = [[SGModPage alloc] initWithTitle:SGLocalized(@"workshop.title")
                                                 intro:SGLocalized(@"workshop.intro")
                                              sections:@[] footer:SGLocalized(@"workshop.native_footer")];
    page.look = YES;
    [page replaceSections:sgWorkshopRootSections(page)];
    return page;
}
