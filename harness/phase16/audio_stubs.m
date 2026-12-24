#import "audio_stubs.h"
#import "Shared/AudioEffects/AudioEffectsPresets.h"

static NSArray<NSString *> *sgBuiltIns;
static NSArray<NSString *> *sgUsers;
static BOOL sgFailNextUserLoad;
static NSInteger sgBuiltInLoads;
static NSInteger sgUserLoads;
static NSInteger sgRestoreCount;

static NSString *const kMaster = @"harness.audio.master";
static NSString *const kPreset = @"harness.audio.preset";
static NSString *const kGain = @"harness.audio.gain";

void SGAudioStubReset(void) {
    sgBuiltIns = @[@"Bass boost", @"Concert hall"];
    sgUsers = @[];
    sgFailNextUserLoad = NO;
    sgBuiltInLoads = 0;
    sgUserLoads = 0;
    sgRestoreCount = 0;
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    [defaults removeObjectForKey:kMaster];
    [defaults removeObjectForKey:kPreset];
    [defaults removeObjectForKey:kGain];
}

void SGAudioStubSetBuiltIns(NSArray<NSString *> *names) { sgBuiltIns = [names copy] ?: @[]; }
void SGAudioStubSetUserPresets(NSArray<NSString *> *names) { sgUsers = [names copy] ?: @[]; }
void SGAudioStubSetFailNextUserLoad(BOOL fail) { sgFailNextUserLoad = fail; }
NSInteger SGAudioStubBuiltInLoads(void) { return sgBuiltInLoads; }
NSInteger SGAudioStubUserLoads(void) { return sgUserLoads; }
NSInteger SGAudioStubRestoreCount(void) { return sgRestoreCount; }
BOOL SGAudioStubMaster(void) { return [NSUserDefaults.standardUserDefaults boolForKey:kMaster]; }
NSString *SGAudioStubLoadedPreset(void) { return [NSUserDefaults.standardUserDefaults stringForKey:kPreset] ?: @""; }
double SGAudioStubGain(void) { return [NSUserDefaults.standardUserDefaults doubleForKey:kGain]; }

void SGAudioStubSetState(BOOL master, NSString *preset, double gain) {
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    [defaults setBool:master forKey:kMaster];
    [defaults setObject:preset ?: @"" forKey:kPreset];
    [defaults setDouble:gain forKey:kGain];
}

NSArray<NSString *> *SGDSPBuiltInPresetNames(void) { return sgBuiltIns ?: @[]; }

NSString *SGDSPBuiltInPresetDetail(NSInteger index) {
    if (index < 0 || index >= (NSInteger)sgBuiltIns.count) return nil;
    return [NSString stringWithFormat:@"Built-in audio preset %ld", (long)(index + 1)];
}

NSArray<NSString *> *SGDSPUserPresetNames(void) { return sgUsers ?: @[]; }

void SGDSPLoadBuiltInPreset(NSInteger index) {
    if (index < 0 || index >= (NSInteger)sgBuiltIns.count) return;
    sgBuiltInLoads++;
    SGAudioStubSetState(YES, sgBuiltIns[(NSUInteger)index], 0.5 + 0.25 * (double)index);
}

BOOL SGDSPLoadUserPreset(NSString *name) {
    if (sgFailNextUserLoad) {
        sgFailNextUserLoad = NO;
        return NO;
    }
    if (![sgUsers containsObject:name]) return NO;
    sgUserLoads++;
    SGAudioStubSetState(YES, name, 0.75);
    return YES;
}

NSDictionary<NSString *, id> *SGDSPValuesSnapshot(void) {
    return @{@"master": @(SGAudioStubMaster()), @"preset": SGAudioStubLoadedPreset(), @"gain": @(SGAudioStubGain())};
}

void SGDSPRestoreValues(NSDictionary<NSString *, id> *values) {
    sgRestoreCount++;
    if (![values isKindOfClass:NSDictionary.class]) return;
    SGAudioStubSetState([values[@"master"] boolValue], values[@"preset"] ?: @"", [values[@"gain"] doubleValue]);
}
