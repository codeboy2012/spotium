// Host (macOS) tests for the Foundation-only parts of Spotium's shader system:
// manifest validation, catalog/import/export/overrides, and the audio analyzer math.
// The simulator app's selftest covers the live Metal renderer and the lyrics adapter.
#import <Foundation/Foundation.h>
#import <math.h>
#import "Shared/Shader/SGShaderDefinition.h"
#import "Shared/Shader/SGShaderCatalog.h"
#import "Shared/Shader/SGShaderAudio.h"

static NSUInteger failures, checks;

static void check(BOOL condition, NSString *name, NSString *detail) {
    checks++;
    if (!condition) failures++;
    printf("%s %s%s%s\n", condition ? "PASS" : "FAIL", name.UTF8String, detail.length ? " — " : "", detail.UTF8String ?: "");
}

static NSData *manifest(NSString *identifier, NSString *template, double speed) {
    NSDictionary *json = @{
        @"format": @"spotium.shader", @"version": @1, @"id": identifier, @"name": @"Test Shader",
        @"author": @"Harness", @"summary": @"Host test", @"template": template,
        @"palette": @[@0x112233, @0x445566, @0x778899], @"speed": @(speed),
        @"intensity": @1, @"artworkMix": @0.5, @"audioReactive": @YES, @"lyricsReactive": @YES,
    };
    return [NSJSONSerialization dataWithJSONObject:json options:0 error:nil];
}

static NSData *json(NSDictionary *dictionary) {
    return [NSJSONSerialization dataWithJSONObject:dictionary options:0 error:nil];
}

int main(void) {
    @autoreleasepool {
        printf("== Shader host checks ==\n");
        // Manifest validation.
        check([SGShaderDefinition builtInDefinitions].count == 5, @"builtin_count", @"5");
        for (SGShaderDefinition *definition in [SGShaderDefinition builtInDefinitions]) {
            NSData *data = [definition manifestDataWithError:nil];
            SGShaderDefinition *round = [SGShaderDefinition definitionWithManifestData:data error:nil];
            check(round && [round.identifier isEqualToString:definition.identifier] && round.templateKind == definition.templateKind,
                  [@"manifest_roundtrip_" stringByAppendingString:definition.identifier], @"");
        }
        check([SGShaderDefinition definitionWithManifestData:[@"{" dataUsingEncoding:NSUTF8StringEncoding] error:nil] == nil, @"reject_broken_json", @"");
        check([SGShaderDefinition definitionWithManifestData:[NSMutableData dataWithLength:SGShaderMaxBytes + 1] error:nil] == nil, @"reject_oversize", @"> 32768");
        NSMutableDictionary *m = [NSJSONSerialization JSONObjectWithData:manifest(@"valid-id", @"prism", 1.0) options:0 error:nil];
        check(m != nil, @"json_fixture", @"");
        NSMutableDictionary *unknown = [m mutableCopy]; unknown[@"script"] = @"alert(1)";
        check([SGShaderDefinition definitionWithManifestData:json(unknown) error:nil] == nil, @"reject_unknown_key", @"script");
        NSMutableDictionary *traversal = [m mutableCopy]; traversal[@"id"] = @"../escape";
        check([SGShaderDefinition definitionWithManifestData:json(traversal) error:nil] == nil, @"reject_path_id", @"../escape");
        NSMutableDictionary *slash = [m mutableCopy]; slash[@"id"] = @"a/b";
        check([SGShaderDefinition definitionWithManifestData:json(slash) error:nil] == nil, @"reject_slash_id", @"a/b");
        NSMutableDictionary *template = [m mutableCopy]; template[@"template"] = @"wgsl";
        check([SGShaderDefinition definitionWithManifestData:json(template) error:nil] == nil, @"reject_unknown_template", @"wgsl");
        NSMutableDictionary *format = [m mutableCopy]; format[@"format"] = @"chroma.shader";
        check([SGShaderDefinition definitionWithManifestData:json(format) error:nil] == nil, @"reject_other_format", @"chroma.shader");
        NSMutableDictionary *version = [m mutableCopy]; version[@"version"] = @2;
        check([SGShaderDefinition definitionWithManifestData:json(version) error:nil] == nil, @"reject_future_version", @"2");
        NSMutableDictionary *speed = [m mutableCopy]; speed[@"speed"] = @99;
        check([SGShaderDefinition definitionWithManifestData:json(speed) error:nil] == nil, @"reject_speed_range", @"99");
        NSMutableDictionary *boolType = [m mutableCopy]; boolType[@"audioReactive"] = @"yes";
        check([SGShaderDefinition definitionWithManifestData:json(boolType) error:nil] == nil, @"reject_non_bool_flag", @"yes");
        NSMutableDictionary *palette = [m mutableCopy]; palette[@"palette"] = @[@1, @2, @0x1000000];
        check([SGShaderDefinition definitionWithManifestData:json(palette) error:nil] == nil, @"reject_palette_range", @"0x1000000");
        NSMutableDictionary *paletteCount = [m mutableCopy]; paletteCount[@"palette"] = @[@1, @2];
        check([SGShaderDefinition definitionWithManifestData:json(paletteCount) error:nil] == nil, @"reject_palette_count", @"2");
        NSMutableDictionary *boolPalette = [m mutableCopy]; boolPalette[@"palette"] = @[@YES, @2, @3];
        check([SGShaderDefinition definitionWithManifestData:json(boolPalette) error:nil] == nil, @"reject_bool_palette", @"");
        NSMutableDictionary *floatVersion = [m mutableCopy]; floatVersion[@"version"] = @1.5;
        check([SGShaderDefinition definitionWithManifestData:json(floatVersion) error:nil] == nil, @"reject_float_version", @"1.5");
        NSMutableDictionary *floatPalette = [m mutableCopy]; floatPalette[@"palette"] = @[@1.5, @2, @3];
        check([SGShaderDefinition definitionWithManifestData:json(floatPalette) error:nil] == nil, @"reject_fractional_palette", @"1.5");
        NSMutableDictionary *lowIntensity = [m mutableCopy]; lowIntensity[@"intensity"] = @0;
        check([SGShaderDefinition definitionWithManifestData:json(lowIntensity) error:nil] == nil, @"reject_intensity_low", @"0");
        NSMutableDictionary *minIntensity = [m mutableCopy]; minIntensity[@"intensity"] = @0.2;
        SGShaderDefinition *minDefinition = [SGShaderDefinition definitionWithManifestData:json(minIntensity) error:nil];
        check(minDefinition && fabs(minDefinition.intensity - 0.2) < 0.001, @"accept_intensity_min", @"0.2");
        NSMutableDictionary *noAuthor = [m mutableCopy]; [noAuthor removeObjectForKey:@"author"];
        SGShaderDefinition *noAuthorDefinition = [SGShaderDefinition definitionWithManifestData:json(noAuthor) error:nil];
        check(noAuthorDefinition && [noAuthorDefinition.author isEqualToString:@"Unknown"], @"optional_author_defaults_unknown", noAuthorDefinition.author ?: @"nil");
        NSMutableDictionary *noFlags = [m mutableCopy]; [noFlags removeObjectForKey:@"audioReactive"]; [noFlags removeObjectForKey:@"lyricsReactive"];
        SGShaderDefinition *noFlagsDefinition = [SGShaderDefinition definitionWithManifestData:json(noFlags) error:nil];
        check(noFlagsDefinition && noFlagsDefinition.audioReactive && noFlagsDefinition.lyricsReactive, @"reactive_flags_default_on", @"");
        NSMutableDictionary *offFlags = [m mutableCopy]; offFlags[@"audioReactive"] = @NO; offFlags[@"lyricsReactive"] = @NO;
        SGShaderDefinition *offFlagsDefinition = [SGShaderDefinition definitionWithManifestData:json(offFlags) error:nil];
        check(offFlagsDefinition && !offFlagsDefinition.audioReactive && !offFlagsDefinition.lyricsReactive, @"reactive_flags_explicit_false", @"");
        check([SGShaderDefinition isValidIdentifier:@"custom/one"] == NO, @"identifier_slash_rejected", @"custom/one");
        check([SGShaderDefinition isValidIdentifier:@"custom.one"] == YES, @"identifier_dot_allowed", @"custom.one");

        // Catalog import/export and state.
        for (NSString *key in @[SGKeyShaderEnabled, SGKeyShaderSelected, SGKeyShaderShuffleOnTrack, @"spotifyglass.shader.favorites", @"spotifyglass.shader.overrides"]) {
            [NSUserDefaults.standardUserDefaults removeObjectForKey:key];
        }
        NSURL *tmp = [NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:[NSString stringWithFormat:@"spotium-shader-host-%@", NSUUID.UUID.UUIDString]] isDirectory:YES];
        SGShaderCatalog *catalog = [[SGShaderCatalog alloc] initWithCustomDirectory:tmp];
        check(catalog.shaders.count == 5, @"catalog_starts_with_five", @"");
        check(![catalog isEnabled], @"enabled_defaults_off", @"");
        [catalog setEnabled:YES];
        check([catalog isEnabled], @"enabled_toggle", @"");
        NSError *error = nil;
        SGShaderDefinition *imported = [catalog importShaderData:manifest(@"custom-one", @"caustics", 1.5) error:&error];
        check(imported != nil && catalog.customShaders.count == 1, @"catalog_import", error.localizedDescription ?: @"");
        check([NSFileManager.defaultManager fileExistsAtPath:[tmp URLByAppendingPathComponent:@"custom-one.json"].path], @"catalog_import_file_written", @"");
        check([catalog importShaderData:manifest(@"custom-one", @"caustics", 1.5) error:nil] == nil, @"catalog_duplicate_rejected", @"");
        check([catalog importShaderData:manifest(@"prism", @"prism", 1.0) error:nil] == nil, @"catalog_builtin_conflict_rejected", @"");
        NSData *exported = [catalog exportDataForIdentifier:@"custom-one" error:nil];
        SGShaderDefinition *reparsed = [SGShaderDefinition definitionWithManifestData:exported error:nil];
        check(reparsed && [reparsed.identifier isEqualToString:@"custom-one"], @"catalog_export_roundtrip", @"");
        check([catalog selectShaderWithIdentifier:@"custom-one"], @"catalog_select", @"");
        check([[catalog selectedDefinition].identifier isEqualToString:@"custom-one"], @"catalog_selected_readback", @"");
        check([catalog selectShaderWithIdentifier:@"missing"] == NO, @"catalog_select_missing_rejected", @"");
        [catalog selectNextShader];
        check(![[catalog selectedDefinition].identifier isEqualToString:@"custom-one"], @"catalog_next_changes_selection", [catalog selectedDefinition].identifier);
        [catalog setOverrideValue:@2.25 forKey:@"speed" identifier:@"custom-one"];
        [catalog setOverrideValue:@YES forKey:@"lyricsReactive" identifier:@"custom-one"];
        [catalog setOverrideValue:@0x112233 forKey:@"palette" identifier:@"custom-one"]; // invalid single value ignored on read
        SGShaderDefinition *effective = [catalog effectiveDefinitionForIdentifier:@"custom-one"];
        check(fabs(effective.speed - 2.25) < 0.001 && effective.lyricsReactive, @"catalog_overrides_effective", @"");
        check(fabs([catalog definitionForIdentifier:@"custom-one"].speed - 1.5) < 0.001, @"catalog_override_keeps_base", @"");
        [catalog resetOverridesForIdentifier:@"custom-one"];
        check(fabs([catalog effectiveDefinitionForIdentifier:@"custom-one"].speed - 1.5) < 0.001, @"catalog_override_reset", @"");
        [catalog setFavorite:YES forIdentifier:@"custom-one"];
        check([catalog isFavorite:@"custom-one"], @"catalog_favorite", @"");
        [catalog selectShaderWithIdentifier:@"prism"];
        [catalog selectRandomShader];
        check([[catalog selectedDefinition].identifier isEqualToString:@"custom-one"], @"catalog_random_prefers_favorite", [catalog selectedDefinition].identifier);
        // Custom manifest reading ignores stray files and symlinks.
        NSURL *stray = [tmp URLByAppendingPathComponent:@"not-a-shader.json"];
        [@"{broken" writeToURL:stray atomically:YES encoding:NSUTF8StringEncoding error:nil];
        [catalog reload];
        check(catalog.customShaders.count == 1 && catalog.loadWarning.length > 0, @"catalog_bad_file_skipped_with_warning", catalog.loadWarning ?: @"");
        // A manifest whose filename does not match its id is skipped with a warning.
        [manifest(@"mismatch-id", @"prism", 1.0) writeToURL:[tmp URLByAppendingPathComponent:@"wrong-name.json"] atomically:YES];
        [catalog reload];
        check([catalog definitionForIdentifier:@"mismatch-id"] == nil && [catalog.loadWarning containsString:@"filename must match"], @"catalog_mismatched_filename_skipped", catalog.loadWarning ?: @"");
        [[NSFileManager defaultManager] removeItemAtURL:[tmp URLByAppendingPathComponent:@"wrong-name.json"] error:nil];
        // A symlink inside the shader folder is ignored (target file is valid but not loaded).
        NSURL *linkTarget = [NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:[NSString stringWithFormat:@"spotium-shader-link-target-%@.json", NSUUID.UUID.UUIDString]]];
        [manifest(@"linked-id", @"prism", 1.0) writeToURL:linkTarget atomically:YES];
        NSURL *link = [tmp URLByAppendingPathComponent:@"linked-id.json"];
        [[NSFileManager defaultManager] createSymbolicLinkAtURL:link withDestinationURL:linkTarget error:nil];
        [catalog reload];
        check([catalog definitionForIdentifier:@"linked-id"] == nil && catalog.customShaders.count == 1, @"catalog_symlink_skipped", catalog.loadWarning ?: @"");
        [[NSFileManager defaultManager] removeItemAtURL:link error:nil];
        [[NSFileManager defaultManager] removeItemAtURL:linkTarget error:nil];
        check([catalog removeCustomShaderWithIdentifier:@"custom-one" error:nil], @"catalog_remove_custom", @"");
        check(catalog.customShaders.count == 0 && [[catalog selectedDefinition].identifier isEqualToString:@"prism"], @"catalog_remove_falls_back_to_prism", [catalog selectedDefinition].identifier);
        check([catalog removeCustomShaderWithIdentifier:@"prism" error:nil] == NO, @"catalog_builtin_not_removable", @"");
        [[NSFileManager defaultManager] removeItemAtURL:tmp error:nil];
        // Import cap: 64 custom shaders are accepted and the 65th is rejected.
        NSURL *capDir = [NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:[NSString stringWithFormat:@"spotium-shader-cap-%@", NSUUID.UUID.UUIDString]] isDirectory:YES];
        SGShaderCatalog *capCatalog = [[SGShaderCatalog alloc] initWithCustomDirectory:capDir];
        BOOL capOK = YES;
        for (int i = 0; i < SGShaderMaxCustomShaders; i++) {
            if (![capCatalog importShaderData:manifest([NSString stringWithFormat:@"cap-%d", i], @"prism", 1.0) error:nil]) capOK = NO;
        }
        check(capOK && capCatalog.customShaders.count == SGShaderMaxCustomShaders, @"catalog_cap_accepts_64", @"");
        NSError *capError = nil;
        check([capCatalog importShaderData:manifest(@"cap-extra", @"prism", 1.0) error:&capError] == nil, @"catalog_cap_rejects_65th", capError.localizedDescription ?: @"");
        check([capError.localizedDescription containsString:@"64"], @"catalog_cap_error_mentions_limit", capError.localizedDescription ?: @"");
        [[NSFileManager defaultManager] removeItemAtURL:capDir error:nil];
        // Import from URL accepts a regular JSON file and rejects a symlink.
        NSURL *urlDir = [NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:[NSString stringWithFormat:@"spotium-shader-url-%@", NSUUID.UUID.UUIDString]] isDirectory:YES];
        [[NSFileManager defaultManager] createDirectoryAtURL:urlDir withIntermediateDirectories:YES attributes:nil error:nil];
        SGShaderCatalog *urlCatalog = [[SGShaderCatalog alloc] initWithCustomDirectory:[urlDir URLByAppendingPathComponent:@"store" isDirectory:YES]];
        NSURL *sourceURL = [urlDir URLByAppendingPathComponent:@"source.json"];
        [manifest(@"url-import", @"prism", 1.0) writeToURL:sourceURL atomically:YES];
        SGShaderDefinition *urlImported = [urlCatalog importShaderFromURL:sourceURL error:nil];
        check(urlImported && [urlImported.identifier isEqualToString:@"url-import"], @"url_import_accepts_regular_file", @"");
        NSURL *sourceLink = [urlDir URLByAppendingPathComponent:@"link.json"];
        [[NSFileManager defaultManager] createSymbolicLinkAtURL:sourceLink withDestinationURL:sourceURL error:nil];
        NSError *linkError = nil;
        check([urlCatalog importShaderFromURL:sourceLink error:&linkError] == nil && [linkError.localizedDescription containsString:@"Symbolic links"], @"url_import_rejects_symlink", linkError.localizedDescription ?: @"");
        [[NSFileManager defaultManager] removeItemAtURL:urlDir error:nil];
        for (NSString *key in @[SGKeyShaderEnabled, SGKeyShaderSelected, SGKeyShaderShuffleOnTrack, @"spotifyglass.shader.favorites", @"spotifyglass.shader.overrides"]) {
            [NSUserDefaults.standardUserDefaults removeObjectForKey:key];
        }

        // Audio analyzer.
        SGShaderAudioReset();
        SGShaderAudioRetainWanted();
        check(SGShaderAudioWanted(), @"audio_wanted_retained", @"");
        SGShaderAudioReleaseWanted();
        check(!SGShaderAudioWanted(), @"audio_wanted_released", @"");
        const double rate = 48000;
        float buffer[512];
        for (int chunk = 0; chunk < 40; chunk++) {
            for (int i = 0; i < 512; i++) {
                double t = (chunk * 512 + i) / rate;
                buffer[i] = (float)(0.55 * sin(2 * M_PI * 70 * t) + 0.08 * sin(2 * M_PI * 4000 * t));
            }
            SGShaderAudioFeed(buffer, 512, rate);
        }
        SGShaderAudioSnapshot snap = SGShaderAudioReadDecayed((SGShaderAudioSnapshot){0}, 0.03, 0);
        check(snap.level > 0.15f && snap.bass > 0.2f, @"audio_level_and_bass", [NSString stringWithFormat:@"level %.2f bass %.2f", snap.level, snap.bass]);
        check(snap.bass > snap.treble, @"audio_bass_above_treble", [NSString stringWithFormat:@"%.2f > %.2f", snap.bass, snap.treble]);
        check(snap.beat > 0.2f, @"audio_beat_transient", [NSString stringWithFormat:@"beat %.2f", snap.beat]);
        for (int chunk = 0; chunk < 12; chunk++) SGShaderAudioFeedSilence(512, rate);
        SGShaderAudioSnapshot quiet = SGShaderAudioReadDecayed(snap, 0.1, 0);
        check(quiet.level < snap.level && quiet.bass < snap.bass, @"audio_silence_decays", [NSString stringWithFormat:@"%.2f -> %.2f", snap.level, quiet.level]);
        SGShaderAudioReset();
        SGShaderAudioSnapshot zero = SGShaderAudioReadDecayed((SGShaderAudioSnapshot){0}, 0.03, 0);
        check(zero.level == 0 && zero.bass == 0 && zero.beat == 0, @"audio_reset_zero", @"");
        SGShaderAudioFeed(NULL, 512, rate);
        SGShaderAudioFeed(buffer, 0, rate);
        check(YES, @"audio_invalid_feed_ignored", @"");
        SGShaderAudioRetainWanted();
        SGShaderAudioReleaseWanted();
        SGShaderAudioReleaseWanted();
        check(!SGShaderAudioWanted(), @"audio_refcount_never_negative", @"");

        printf("== %lu checks, %lu failed ==\n", (unsigned long)checks, (unsigned long)failures);
        return failures ? 1 : 0;
    }
}
